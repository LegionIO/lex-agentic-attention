# frozen_string_literal: true

module Legion
  module Extensions
    module Agentic
      module Attention
        def self.reference_cues(content:, **)
          Legion::Extensions::Agentic::Attention::References.cues(content: content)
        end

        def self.rank_references(candidates:, cues:, limit:, recent_ids: [], **)
          Legion::Extensions::Agentic::Attention::References.rank(
            candidates: candidates, cues: cues, limit: limit, recent_ids: recent_ids
          )
        end

        # A single call sees only the references the host has already authorized.
        # This ranker holds no state across calls and emits no logs or model requests.
        module References
          MAX_REFERENCES = 10
          MAX_CUES = 64
          MAX_RECENT = 2
          MAX_BYTES = 8192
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
          FILLER = %w[
            about again am an and any are as at be can could did do for from have help how if in is it like me my
            need of on one or our please prefer should some that the their there these they this those to us want
            was we what when which will with would you your tell give more know regarding
            al algo ayuda ayudas ayúdame cada como cómo con de del dime el él ella en entre esa ese eso esta está
            este esto favor hay la las lo los más mi mí mis necesito no nos para por prefiero puede puedes
            que qué quiero se si su sus te tú un una unos yo sobre es soy también gracias
            au aux avec ce ceci cela celle celles celui ceux cette ci comment dans des du elle est et il ils je
            là le lequel laquelle les leur ma mes moi mon ne nous ou où pas pour qu quel quelle qui quoi
            son sur ta toi ton tu une vous ça bien dire plus mais aussi pouvez peux
            auf das den der die ein eine für ich mit möchte und wie noch
            com da dos eu preciso quero uma
            как это этот эта эти что тот та оно мне мой моя можно пожалуйста еще ещё про
            هذا هذه ذلك تلك كيف هو هي هل عن في من ما
          ].freeze

          module_function

          def cues(content:, **)
            return [] unless usable_text?(content)

            normalized = content.encode(Encoding::UTF_8).unicode_normalize(:nfkc).downcase(:fold)
            tokens = normalized.scan(/[\p{L}\p{M}\p{N}]+/u).flat_map { |token| terms(token) }.uniq
            return tokens if tokens.size <= MAX_CUES

            # Preserve both the topic opening and the question at the end.
            tokens.first(MAX_CUES / 2) + tokens.last(MAX_CUES / 2)
          end

          def usable_text?(text)
            text.is_a?(String) && text.bytesize.between?(1, MAX_BYTES) && text.valid_encoding? &&
              (text.encoding == Encoding::UTF_8 || text.ascii_only?) && !text.strip.empty?
          end
          private_class_method :usable_text?

          def terms(token)
            return token.split(DISCOURSE).flat_map { |part| part.scan(/\X/u).each_cons(2).map(&:join) } if token.match?(UNSEGMENTED)
            return [] if token.size < 2 || token.bytesize > 64 || FILLER.include?(token) || !token.match?(/\p{L}/u)

            [token]
          end
          private_class_method :terms

          def rank(candidates:, cues:, limit:, recent_ids:, **)
            return [] unless candidates.is_a?(Array) && cues.is_a?(Array) && recent_ids.is_a?(Array)
            return [] unless limit.is_a?(Integer) && limit.positive?

            rows = eligible_rows(candidates)
            return [] if rows.empty?

            query = cues.first(MAX_CUES).flat_map { |cue| cues(content: cue) }.uniq.first(MAX_CUES)
            recent = recent_ids.first(MAX_RECENT) & rows.map { |row| row[:id] }
            matches = rows.map { |row| matching_terms(row, query) }
            frequencies = matches.flat_map(&:keys).tally
            ranked = ranked_ids(rows, matches, frequencies, recent)
            select_ids(ranked, recent, [limit, MAX_REFERENCES].min)
          end

          def eligible_rows(candidates)
            grouped = candidates.select { |row| row.is_a?(Hash) && identifier?(row[:id]) }.group_by { |row| row[:id] }
            grouped.values.filter_map do |copies|
              row = copies.first
              next unless copies.all?(row)
              next if row.values_at(:revoked, :superseded, :deleted, :vetoed).any? || INACTIVE.include?(row[:status].to_s)
              next unless usable_text?(row[:topic]) || usable_text?(row[:value])

              row
            end
          end
          private_class_method :eligible_rows

          def identifier?(value)
            value.is_a?(String) && value.bytesize == 64 && value.ascii_only? && ID.match?(value)
          end
          private_class_method :identifier?

          def matching_terms(row, query)
            fields = [[row[:value]], Array(row[:cues]).first(6), [row[:topic]]]
            matches = {}
            fields.each_with_index do |values, index|
              values.each do |field|
                (cues(content: field) & query).each { |term| matches[term] = index + 1 }
              end
            end
            matches
          end
          private_class_method :matching_terms

          def ranked_ids(rows, matches, frequencies, recent)
            ranked = rows.each_with_index.filter_map do |row, index|
              next if matches[index].empty?

              # Count each term once, weighting a topic above a cue or value.
              score = matches[index].sum do |term, weight|
                weight * (1 + ::Math.log((rows.size + 1).fdiv(frequencies.fetch(term) + 1)))
              end
              evidence = Array(row[:evidence_ids]).select { |id| identifier?(id) }.uniq.size
              [row[:id], -score, recent.index(row[:id]) || recent.size, row[:reason] ? 1 : 0,
               row[:source] == 'explicit' ? 0 : 1, -evidence, index]
            end
            ranked.sort_by { |item| item.drop(1) }.map(&:first)
          end
          private_class_method :ranked_ids

          def select_ids(ranked, recent, limit)
            # A pronoun can refer back to the immediate episode. Never fill
            # unused slots with an unrelated fact from a different conversation.
            fallback = recent - ranked
            reserve = [fallback.size, limit / 3].min
            (ranked.first(limit - reserve) + fallback).first(limit).map(&:dup)
          end
          private_class_method :select_ids
        end
      end
    end
  end
end
