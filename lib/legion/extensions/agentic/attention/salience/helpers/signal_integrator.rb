# frozen_string_literal: true

require 'legion/extensions/agentic/attention/settings'
require 'legion/extensions/agentic/attention/salience/helpers/constants'

module Legion
  module Extensions
    module Agentic
      module Attention
        module Salience
          module Helpers
            module SignalIntegrator
              module_function

              def integrate(tick_results: {}, **)
                weights = Legion::Extensions::Agentic::Attention.settings[:salience][:source_weights]
                Legion::Extensions::Agentic::Attention::Salience::Helpers::Constants::SALIENCE_SOURCES.each_with_object({}) do |source, result|
                  data = tick_results[source] if tick_results.is_a?(Hash)
                  reading = extract_raw(source, data) if data.is_a?(Hash)
                  raw = reading || 0.0
                  weight = weights[source]

                  result[source] = {
                    raw_salience: raw,
                    weighted:     (raw * weight).round(6),
                    signal_data:  reading.nil? ? {} : data
                  }
                end
              end

              # Empty source data marks a placeholder. A genuine measurement
              # can have zero salience or a configured weight of zero.
              def observed?(integrated_signals:, **)
                integrated_signals.any? do |_, row|
                  next false unless row.key?(:weighted)

                  !row[:weighted].zero? || !row.key?(:signal_data) || row[:signal_data]&.any?
                end
              end

              def extract_raw(source, data)
                case source
                when :emotion     then extract_emotion(data)
                when :mood        then extract_mood(data)
                when :attention   then extract_attention(data)
                when :curiosity   then extract_curiosity(data)
                when :homeostasis then extract_homeostasis(data)
                when :trust       then extract_trust(data)
                when :empathy     then extract_empathy(data)
                when :volition    then extract_volition(data)
                else 0.0
                end
              end

              def extract_emotion(data)
                values = data.values_at(:arousal, :gut_strength).filter_map { |value| measurement(value: value) }
                clamp(values.max) if values.any?
              end

              def extract_mood(data)
                stability = measurement(value: data[:stability])
                clamp(1.0 - stability) if stability
              end

              def extract_attention(data)
                spotlight_count = measurement(value: data[:spotlight_count])
                return unless spotlight_count

                total = measurement(value: data[:total])
                clamp(spotlight_count / [total.to_f, 1.0].max)
              end

              def extract_curiosity(data)
                top_salience = measurement(value: data[:top_salience])
                clamp(top_salience) if top_salience
              end

              def extract_homeostasis(data)
                worst_deviation = measurement(value: data[:worst_deviation])
                clamp(worst_deviation) if worst_deviation
              end

              def extract_trust(data)
                violation_count = measurement(value: data[:violation_count])
                clamp(violation_count * Legion::Extensions::Agentic::Attention.settings[:salience][:violation_weight]) if violation_count
              end

              def extract_empathy(data)
                scores = Legion::Extensions::Agentic::Attention.settings[:salience][:empathy_climate_scores]
                scores[data[:climate]]
              end

              def extract_volition(data)
                intention_salience = measurement(value: data[:intention_salience])
                clamp(intention_salience) if intention_salience
              end

              def measurement(value:, **)
                number = Float(value, exception: false)
                number if number&.finite?
              end
              private_class_method :measurement

              def clamp(value, min = 0.0, max = 1.0)
                value.clamp(min, max)
              end
            end
          end
        end
      end
    end
  end
end
