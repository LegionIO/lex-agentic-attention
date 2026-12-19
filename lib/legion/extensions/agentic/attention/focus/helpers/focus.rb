# frozen_string_literal: true

require 'legion/extensions/agentic/attention/helpers/focus_settings'

module Legion
  module Extensions
    module Agentic
      module Attention
        module Focus
          module Helpers
            module Focus
              module_function

              def score_signal(signal:, habituation_level: 0.0, goal_relevance: 0.0,
                               policy: Legion::Extensions::Agentic::Attention::Helpers::FocusSettings.current, **)
                intrinsic = extract_salience(signal: signal)
                novelty = extract_novelty(signal: signal, policy: policy)
                weights = policy[:weights]

                weighted = (intrinsic * weights[:intrinsic]) + (goal_relevance * weights[:goal_relevance]) +
                           (novelty * weights[:novelty]) + ((1.0 - habituation_level) * weights[:habituation])

                weighted.clamp(0.0, 1.0)
              end

              def extract_salience(signal:, **)
                return 0.0 unless signal.is_a?(Hash)

                signal[:salience] || signal[:attention_score] || 0.0
              end

              def extract_novelty(signal:, policy: Legion::Extensions::Agentic::Attention::Helpers::FocusSettings.current, **)
                return policy[:default_novelty] unless signal.is_a?(Hash)

                signal[:novelty] || policy[:default_novelty]
              end

              def extract_domain(signal:, **)
                return :general unless signal.is_a?(Hash)

                signal[:domain] || signal[:source_type] || :general
              end

              def tag_signal(signal:, attention_score:, attention_tier:, **)
                return signal unless signal.is_a?(Hash)

                signal.merge(attention_score: attention_score, attention_tier: attention_tier)
              end

              def attention_tier(score:, source_type: nil, policy: Legion::Extensions::Agentic::Attention::Helpers::FocusSettings.current, **)
                return :spotlight if score >= policy[:spotlight_threshold]
                # Familiarity can lower priority without obscuring a direct request.
                return :peripheral if score >= policy[:peripheral_threshold] || source_type == :human_direct

                score >= policy[:background_threshold] ? :background : :filtered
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
