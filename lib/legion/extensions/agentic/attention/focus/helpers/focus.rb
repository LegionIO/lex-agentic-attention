# frozen_string_literal: true

require 'legion/extensions/agentic/attention/focus/helpers/constants'

module Legion
  module Extensions
    module Agentic
      module Attention
        module Focus
          module Helpers
            module Focus
              module_function

              def score_signal(signal:, habituation_level: 0.0, goal_relevance: 0.0, **)
                intrinsic = extract_salience(signal: signal)
                novelty = extract_novelty(signal: signal)

                weighted = (intrinsic * Legion::Extensions::Agentic::Attention::Focus::Helpers::Constants::INTRINSIC_WEIGHT) +
                           (goal_relevance * Legion::Extensions::Agentic::Attention::Focus::Helpers::Constants::GOAL_RELEVANCE_WEIGHT) +
                           (novelty * Legion::Extensions::Agentic::Attention::Focus::Helpers::Constants::NOVELTY_WEIGHT) +
                           ((1.0 - habituation_level) * Legion::Extensions::Agentic::Attention::Focus::Helpers::Constants::HABITUATION_WEIGHT)

                weighted.clamp(0.0, 1.0)
              end

              def extract_salience(signal:, **)
                return 0.0 unless signal.is_a?(Hash)

                signal[:salience] || signal[:attention_score] || 0.0
              end

              def extract_novelty(signal:, **)
                return 0.5 unless signal.is_a?(Hash)

                signal[:novelty] || 0.5
              end

              def extract_domain(signal:, **)
                return :general unless signal.is_a?(Hash)

                signal[:domain] || signal[:source_type] || :general
              end

              def tag_signal(signal:, attention_score:, attention_tier:, **)
                return signal unless signal.is_a?(Hash)

                signal.merge(attention_score: attention_score, attention_tier: attention_tier)
              end

              def attention_tier(score:, source_type: nil, **)
                return :spotlight if score >= 0.7
                # Familiarity can lower priority without obscuring a direct request.
                return :peripheral if score >= 0.4 || source_type == :human_direct

                score >= Legion::Extensions::Agentic::Attention::Focus::Helpers::Constants::BACKGROUND_THRESHOLD ? :background : :filtered
              end

              def deduplicate(signals:, **)
                seen = {}
                signals.each_with_object([]) do |signal, unique|
                  key = signal_identity(signal: signal)
                  unless seen[key]
                    seen[key] = true
                    unique << signal
                  end
                end
              end

              def signal_identity(signal:, **)
                return signal.object_id unless signal.is_a?(Hash)

                owner = signal[:principal_id] || signal[:identity]
                scope = [signal[:source_type], owner, signal[:conversation_id]]
                return [*scope, :exchange, signal[:exchange_id].to_s] if signal[:source_type] == :human_direct && !signal[:exchange_id].to_s.strip.empty?

                [*scope, :frame, signal[:channel_id], signal[:frame_id], signal[:domain], signal.fetch(:value, signal[:content])]
              end
            end
          end
        end
      end
    end
  end
end
