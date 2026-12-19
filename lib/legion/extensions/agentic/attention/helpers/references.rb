# frozen_string_literal: true

require 'legion/settings'
require 'legion/settings/helper'
require 'legion/settings/deep_merge'
require 'legion/extensions/agentic/attention/settings'

module Legion
  module Extensions
    module Agentic
      module Attention
        module Helpers
          # The caller supplies authorized rows for one agent, person and project.
          # Queries, matches and evidence remain local to a single call.
          module References
            extend Legion::Settings::Helper

            # Fixed record format shared with Language and Memory.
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

            def self.reference_cues(content:, **)
              extract_cues(content: content, policy: reference_policy)
            end

            def self.rank_references(candidates:, cues:, limit:, recent_ids: [], **)
              return [] unless candidates.is_a?(Array) && cues.is_a?(Array) && recent_ids.is_a?(Array)
              return [] unless limit.is_a?(Integer) && limit.positive?

              policy = reference_policy
              rows = eligible_rows(candidates: candidates, max_bytes: policy[:max_bytes])
              return [] if rows.empty?

              query = cues.first(policy[:max_cues]).flat_map { |cue| extract_cues(content: cue, policy: policy) }.uniq.first(policy[:max_cues])
              recent = recent_ids.first(policy[:max_recent]) & rows.map { |row| row[:id] }
              matches = rows.map { |row| matching_terms(row: row, query: query, policy: policy) }
              ranked = ranked_ids(rows: rows, matches: matches, recent: recent)
              select_ids(ranked: ranked, recent: recent, limit: [limit, policy[:max_references]].min, recent_share: policy[:recent_share])
            end

            # Standalone callers can load this helper before host defaults are merged.
            # The operator can lower the protocol budgets but cannot expand them.
            def self.reference_policy(**)
              defaults = Legion::Extensions::Agentic::Attention.default_settings
              policy = Legion::Settings::DeepMerge.merge_defaults(defaults: defaults, settings: settings)[:references]
              raise ArgumentError, 'references must be a hash' unless policy.is_a?(Hash)

              defaults[:references].slice(:max_references, :max_cues, :max_recent, :max_bytes).each do |key, maximum|
                minimum = key == :max_recent ? 0 : 1
                next if policy[key].is_a?(Integer) && policy[key].between?(minimum, maximum)

                raise ArgumentError, "references.#{key} must be an integer in #{minimum}..#{maximum}"
              end
              share = policy[:recent_share]
              raise ArgumentError, 'references.recent_share must be a fraction' unless share.is_a?(Numeric) && share.real? && share.between?(0, 1)

              validate_weights!(weights: policy[:field_weights], fields: defaults[:references][:field_weights].keys)
              words = policy[:stop_words]
              unless words.is_a?(Array) && words.all? { |word| usable_text?(text: word, max_bytes: CUE_BYTES) }
                raise ArgumentError, 'references.stop_words must be an array of nonblank UTF-8 words of up to 64 bytes'
              end

              policy.merge(stop_words: words.to_set { |word| normalize(text: word) })
            end

            def self.validate_weights!(weights:, fields:, **)
              raise ArgumentError, 'references.field_weights must be a hash' unless weights.is_a?(Hash)

              fields.each do |field|
                next if weights[field].is_a?(Integer) && weights[field].between?(1, 100)

                raise ArgumentError, "references.field_weights.#{field} must be an integer in 1..100"
              end
            end

            def self.normalize(text:, **)
              text.encode(Encoding::UTF_8).unicode_normalize(:nfkc).downcase(:fold)
            end

            def self.extract_cues(content:, policy:, **)
              return [] unless usable_text?(text: content, max_bytes: policy[:max_bytes])

              tokens = normalize(text: content).scan(/[\p{L}\p{M}\p{N}]+/u).flat_map { |token| terms(token: token) }
              tokens = tokens.uniq.reject { |token| token.bytesize > CUE_BYTES || policy[:stop_words].include?(token) }
              limit = policy[:max_cues]
              return tokens if tokens.size <= limit

              # Keep both the opening topic and the closing question, including for odd limits.
              tokens.first(limit - (limit / 2)) + tokens.last(limit / 2)
            end

            def self.usable_text?(text:, max_bytes:, **)
              text.is_a?(String) && text.bytesize.between?(1, max_bytes) && text.valid_encoding? &&
                (text.encoding == Encoding::UTF_8 || text.ascii_only?) && !text.strip.empty?
            end

            def self.terms(token:, **)
              return token.split(DISCOURSE).flat_map { |part| part.scan(/\X/u).each_cons(2).map(&:join) } if token.match?(UNSEGMENTED)
              return [] if token.size < 2 || !token.match?(/\p{L}/u)

              [token]
            end

            def self.eligible_rows(candidates:, max_bytes:, **)
              grouped = candidates.select { |row| row.is_a?(Hash) && identifier?(value: row[:id]) }.group_by { |row| row[:id] }
              grouped.values.filter_map do |copies|
                row = copies.first
                next unless copies.all?(row)
                next if row.values_at(:revoked, :superseded, :deleted, :vetoed).any? || INACTIVE.include?(row[:status].to_s)
                next unless usable_text?(text: row[:topic], max_bytes: max_bytes) || usable_text?(text: row[:value], max_bytes: max_bytes)

                row
              end
            end

            def self.identifier?(value:, **)
              value.is_a?(String) && value.bytesize == 64 && value.ascii_only? && ID.match?(value)
            end

            # A term can occur in several fields. Count it once at the strongest
            # configured field weight, independent of repetition or traversal order.
            def self.matching_terms(row:, query:, policy:, **)
              fields = { topic: [row[:topic]], cues: Array(row[:cues]).first(CUES_PER_RECORD), value: [row[:value]] }
              fields.each_with_object({}) do |(field, texts), matches|
                weight = policy[:field_weights].fetch(field)
                texts.each do |text|
                  (extract_cues(content: text, policy: policy) & query).each do |term|
                    matches[term] = weight if !matches.key?(term) || weight > matches[term]
                  end
                end
              end
            end

            def self.ranked_ids(rows:, matches:, recent:, **)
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

            def self.select_ids(ranked:, recent:, limit:, recent_share:, **)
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
