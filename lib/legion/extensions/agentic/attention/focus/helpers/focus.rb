# frozen_string_literal: true

require 'legion/extensions/agentic/attention/settings'

module Legion
  module Extensions
    module Agentic
      module Attention
        module Focus
          module Helpers
            module Focus
              module_function

              def validate!(focus:, **)
                raise ArgumentError, 'focus must be a hash' unless focus.is_a?(Hash)

                %i[capacity max_manual_focus].each do |key|
                  next if focus[key].is_a?(Integer) && focus[key] >= 0

                  raise ArgumentError, "focus.#{key} must be a nonnegative integer"
                end
                %i[
                  spotlight_threshold peripheral_threshold background_threshold default_novelty focus_boost
                  wonder_weight default_wonder_salience habituation_rate habituation_decay habituation_ceiling
                  habituated_threshold novelty_reset_threshold novelty_reset_factor
                ].each do |key|
                  raise ArgumentError, "focus.#{key} must be a fraction" unless fraction?(value: focus[key])
                end
                unless focus[:peripheral_threshold].between?(focus[:background_threshold], focus[:spotlight_threshold])
                  raise ArgumentError, 'focus thresholds must increase from background to peripheral to spotlight'
                end

                weights = focus[:weights]
                return if weights.is_a?(Hash) && %i[intrinsic goal_relevance novelty habituation].all? { |key| fraction?(value: weights[key]) }

                raise ArgumentError, 'focus.weights must be a hash of fractions'
              end

              def fraction?(value:, **)
                value.is_a?(Numeric) && value.real? && value.finite? && value.between?(0.0, 1.0)
              end
              private_class_method :fraction?

              def score_signal(signal:, habituation_level: 0.0, goal_relevance: 0.0,
                               focus: Legion::Extensions::Agentic::Attention.settings[:focus], **)
                intrinsic = extract_salience(signal: signal)
                novelty = extract_novelty(signal: signal, focus: focus)
                weights = focus[:weights]

                weighted = (intrinsic * weights[:intrinsic]) + (goal_relevance * weights[:goal_relevance]) +
                           (novelty * weights[:novelty]) + ((1.0 - habituation_level) * weights[:habituation])

                weighted.clamp(0.0, 1.0)
              end

              def extract_salience(signal:, **)
                return 0.0 unless signal.is_a?(Hash)

                signal[:salience] || signal[:attention_score] || 0.0
              end

              def extract_novelty(signal:, focus: Legion::Extensions::Agentic::Attention.settings[:focus], **)
                return focus[:default_novelty] unless signal.is_a?(Hash)

                signal[:novelty] || focus[:default_novelty]
              end

              def extract_domain(signal:, **)
                return :general unless signal.is_a?(Hash)

                signal[:domain] || signal[:source_type] || :general
              end

              def tag_signal(signal:, attention_score:, attention_tier:, **)
                return signal unless signal.is_a?(Hash)

                signal.merge(attention_score: attention_score, attention_tier: attention_tier)
              end

              def attention_tier(score:, source_type: nil, focus: Legion::Extensions::Agentic::Attention.settings[:focus], **)
                return :spotlight if score >= focus[:spotlight_threshold]
                # Familiarity can lower priority without obscuring a direct request.
                return :peripheral if score >= focus[:peripheral_threshold] || source_type == :human_direct

                score >= focus[:background_threshold] ? :background : :filtered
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
