# frozen_string_literal: true

require 'legion/logging'
require 'legion/extensions/agentic/attention/settings'

module Legion
  module Extensions
    module Agentic
      module Attention
        module Helpers
          # The caller supplies authorized rows for one agent, person and project.
          # Queries, matches and evidence remain local to a single call.
          module References
            extend self
            include Legion::Logging::Helper
            extend Legion::Settings::Helper

            # Fixed record format shared with Language and Memory.
            INPUT_BOUNDS = { max_references: 1..10, max_cues: 1..64, max_recent: 0..2, max_bytes: 1..8192 }.freeze
            CUES_PER_RECORD = 6
            CUE_BYTES = 64
            ID = /\A[a-f0-9]{64}\z/
            UNSEGMENTED = /[\p{Han}\p{Hiragana}\p{Katakana}\p{Hangul}\p{Thai}]/u
            # Strip short question and reference phrases before making character
            # pairs. Otherwise a pair spanning an adjacent particle can match.
            DISCOURSE = /
              これ|それ|あれ|どれ|どう|です|ます|でしょう|について|ください|お願いします|教えて
              |这个|那个|这些|那些|怎么样|怎么|可以|如何|请问|你能|能否|告诉我|我的
              |這個|那個|這些|那些|怎麼樣|怎麼|請問|告訴我
              |이것|그것|저것|어떻게|อะไร|อย่างไร
            /ux
            INACTIVE = %w[revoked superseded rejected forgotten deleted resolved abandoned closed completed].freeze

            def reference_cues(content:, **)
              references = settings[:references]
              validate!(references: references)
              words = references[:stop_words].to_set { |word| normalize(text: word) }
              cues = extract_cues(content: content, references: references, stop_words: words)
              log.debug { "action=reference_cues count=#{cues.size}" } if content.is_a?(String) && !content.empty?
              cues
            end

            def rank_references(candidates:, cues:, limit:, recent_ids: [], **)
              unless candidates.is_a?(Array) && cues.is_a?(Array) && recent_ids.is_a?(Array)
                log.warn { 'action=rank_references status=skipped reason=invalid_collections' }
                return []
              end
              unless limit.is_a?(Integer) && limit.positive?
                log.debug { 'action=rank_references status=skipped reason=invalid_limit' }
                return []
              end

              references = settings[:references]
              validate!(references: references)
              rows = eligible_rows(candidates: candidates, max_bytes: references[:max_bytes])
              if rows.empty?
                log.debug { 'action=rank_references status=skipped reason=no_eligible_rows' } unless candidates.empty?
                return []
              end

              words = references[:stop_words].to_set { |word| normalize(text: word) }
              query = cues.first(references[:max_cues]).flat_map do |cue|
                extract_cues(content: cue, references: references, stop_words: words)
              end.uniq.first(references[:max_cues])
              recent = recent_ids.first(references[:max_recent]) & rows.map { |row| row[:id] }
              matches = rows.map { |row| matching_terms(row: row, query: query, references: references, stop_words: words) }
              ranked = ranked_ids(rows: rows, matches: matches, recent: recent)
              selected = select_ids(ranked: ranked, recent: recent, limit: [limit, references[:max_references]].min,
                                    recent_share: references[:recent_share])
              log.debug do
                "action=rank_references candidates=#{candidates.size} eligible=#{rows.size} matches=#{ranked.size} " \
                  "recent_fallback=#{(selected - ranked).size} selected=#{selected.size}"
              end
              selected
            end

            # Callers that combine limits with another extension can validate before comparison.
            def validate!(references:, **)
              raise ArgumentError, 'references must be a hash' unless references.is_a?(Hash)

              INPUT_BOUNDS.each do |key, range|
                next if references[key].is_a?(Integer) && range.cover?(references[key])

                raise ArgumentError, "references.#{key} must be an integer in #{range}"
              end
              share = references[:recent_share]
              raise ArgumentError, 'references.recent_share must be a fraction' unless share.is_a?(Numeric) && share.real? && share.between?(0, 1)

              validate_weights!(weights: references[:field_weights])
              words = references[:stop_words]
              return if words.is_a?(Array) && words.all? { |word| usable_text?(text: word, max_bytes: CUE_BYTES) }

              raise ArgumentError, 'references.stop_words must be an array of nonblank UTF-8 words of up to 64 bytes'
            end

            private

            def validate_weights!(weights:, **)
              raise ArgumentError, 'references.field_weights must be a hash' unless weights.is_a?(Hash)

              %i[topic cues value].each do |field|
                next if weights[field].is_a?(Integer) && weights[field].between?(1, 100)

                raise ArgumentError, "references.field_weights.#{field} must be an integer in 1..100"
              end
            end

            def normalize(text:, **)
              text.encode(Encoding::UTF_8).unicode_normalize(:nfkc).downcase(:fold)
            end

            def extract_cues(content:, references:, stop_words:, **)
              return [] unless usable_text?(text: content, max_bytes: references[:max_bytes])

              tokens = normalize(text: content).scan(/[\p{L}\p{M}\p{N}]+/u).flat_map { |token| terms(token: token) }
              tokens = tokens.uniq.reject { |token| token.bytesize > CUE_BYTES || stop_words.include?(token) }
              limit = references[:max_cues]
              return tokens if tokens.size <= limit

              # Keep both the opening topic and the closing question, including for odd limits.
              tokens.first(limit - (limit / 2)) + tokens.last(limit / 2)
            end

            def usable_text?(text:, max_bytes:, **)
              text.is_a?(String) && text.bytesize.between?(1, max_bytes) && text.valid_encoding? &&
                (text.encoding == Encoding::UTF_8 || text.ascii_only?) && !text.strip.empty?
            end

            def terms(token:, **)
              return token.split(DISCOURSE).flat_map { |part| part.scan(/\X/u).each_cons(2).map(&:join) } if token.match?(UNSEGMENTED)
              return [] if token.size < 2 || !token.match?(/\p{L}/u)

              [token]
            end

            def eligible_rows(candidates:, max_bytes:, **)
              grouped = candidates.select { |row| row.is_a?(Hash) && identifier?(value: row[:id]) }.group_by { |row| row[:id] }
              grouped.values.filter_map do |copies|
                row = copies.first
                next unless copies.all?(row)
                next if row.values_at(:revoked, :superseded, :deleted, :vetoed).any? || INACTIVE.include?(row[:status].to_s)
                next unless usable_text?(text: row[:topic], max_bytes: max_bytes) || usable_text?(text: row[:value], max_bytes: max_bytes)

                row
              end
            end

            def identifier?(value:, **)
              value.is_a?(String) && value.bytesize == 64 && value.ascii_only? && ID.match?(value)
            end

            # A term can occur in several fields. Count it once at the strongest
            # configured field weight, independent of repetition or traversal order.
            def matching_terms(row:, query:, references:, stop_words:, **)
              fields = { topic: [row[:topic]], cues: Array(row[:cues]).first(CUES_PER_RECORD), value: [row[:value]] }
              fields.each_with_object({}) do |(field, texts), matches|
                weight = references[:field_weights][field]
                texts.each do |text|
                  (extract_cues(content: text, references: references, stop_words: stop_words) & query).each do |term|
                    matches[term] = weight if !matches.key?(term) || weight > matches[term]
                  end
                end
              end
            end

            def ranked_ids(rows:, matches:, recent:, **)
              frequencies = matches.flat_map(&:keys).tally
              ranked = rows.each_with_index.filter_map do |row, index|
                next if matches[index].empty?

                score = matches[index].sum do |term, weight|
                  weight * (1 + ::Math.log((rows.size + 1).fdiv(frequencies.fetch(term) + 1)))
                end
                evidence = Array(row[:evidence_ids]).select { |id| identifier?(value: id) }.uniq.size
                [row[:id], -score, recent.index(row[:id]) || recent.size, row[:reason] ? 1 : 0,
                 row[:source] == 'explicit' ? 0 : 1, -evidence, index]
              end
              ranked.sort_by { |item| item.drop(1) }.map(&:first)
            end

            def select_ids(ranked:, recent:, limit:, recent_share:, **)
              # A pronoun can refer back to the immediate episode. Never fill
              # unused slots with an unrelated fact from a different conversation.
              fallback = recent - ranked
              reserve = [fallback.size, (limit * recent_share).floor].min
              (ranked.first(limit - reserve) + fallback).first(limit).map(&:dup)
            end
          end
        end
      end
    end
  end
end
