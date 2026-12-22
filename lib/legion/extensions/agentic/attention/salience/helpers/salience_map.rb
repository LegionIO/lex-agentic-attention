# frozen_string_literal: true

require 'legion/extensions/agentic/attention/settings'
require 'legion/extensions/agentic/attention/salience/helpers/constants'
require 'legion/extensions/agentic/attention/salience/helpers/signal_integrator'

module Legion
  module Extensions
    module Agentic
      module Attention
        module Salience
          module Helpers
            class SalienceMap
              attr_reader :current_map, :baseline, :history

              def initialize(**)
                @current_map   = {}
                @baseline      = 0.0
                @history       = []
                @novel_sources = {}
              end

              def update(integrated_signals:, **)
                return unless Legion::Extensions::Agentic::Attention::Salience::Helpers::SignalIntegrator.observed?(integrated_signals: integrated_signals)

                salience = Legion::Extensions::Agentic::Attention.settings[:salience]
                limit = salience[:max_history]
                raise ArgumentError, 'salience.max_history must be a nonnegative integer' unless limit.is_a?(Integer) && limit >= 0

                @current_map = integrated_signals.transform_values { |v| v[:weighted] }
                apply_novelty_boost(boost: salience[:novelty_boost])
                overall = overall_salience
                alpha = salience[:integration_alpha]
                @baseline = (alpha * overall) + ((1.0 - alpha) * @baseline)
                snapshot = {
                  timestamp:    Time.now.utc.to_f,
                  overall:      overall,
                  urgency:      urgency_level,
                  dominant:     dominant_source,
                  map_snapshot: @current_map.dup
                }
                @history << snapshot
                @history.shift(@history.size - limit) if @history.size > limit
                snapshot
              end

              def overall_salience(**)
                @current_map.values.sum.round(6)
              end

              def urgency_level(**)
                score = overall_salience
                thresholds = Legion::Extensions::Agentic::Attention.settings[:salience][:urgency_thresholds]
                Legion::Extensions::Agentic::Attention::Salience::Helpers::Constants::URGENCY_LEVELS.find do |level|
                  score >= thresholds[level]
                end || :background
              end

              def dominant_source(**)
                return nil unless @current_map.values.any?(&:positive?)

                @current_map.max_by { |_k, v| v }&.first
              end

              def above_baseline?(**)
                overall_salience > @baseline
              end

              def conflict_signals(**)
                values = @current_map.values
                return [] if values.size < 2

                threshold = Legion::Extensions::Agentic::Attention.settings[:salience][:conflict_threshold]
                pairs = []
                keys  = @current_map.keys
                keys.each_with_index do |key_a, i|
                  keys[(i + 1)..].each do |key_b|
                    diff = (@current_map[key_a] - @current_map[key_b]).abs
                    pairs << [key_a, key_b] if diff > threshold
                  end
                end
                pairs
              end

              def salience_trend(**)
                return :stable if @history.size < 2

                salience = Legion::Extensions::Agentic::Attention.settings[:salience]
                window = @history.last(salience[:trend_window])
                return :stable if window.size < 2

                delta = window.last[:overall] - window.first[:overall]
                if delta > salience[:trend_delta]
                  :rising
                elsif delta < -salience[:trend_delta]
                  :falling
                else
                  :stable
                end
              end

              def to_h(**)
                {
                  current_map:    @current_map,
                  overall:        overall_salience,
                  baseline:       @baseline,
                  urgency:        urgency_level,
                  dominant:       dominant_source,
                  above_baseline: above_baseline?,
                  conflicts:      conflict_signals,
                  trend:          salience_trend,
                  history_size:   @history.size
                }
              end

              private

              def apply_novelty_boost(boost:)
                @current_map.each do |source, current|
                  next unless current.positive?
                  next if @novel_sources.key?(source)

                  @novel_sources[source] = true
                  boosted = [current + boost, 1.0].min
                  @current_map[source] = boosted
                end
              end
            end
          end
        end
      end
    end
  end
end
