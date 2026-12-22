# frozen_string_literal: true

require 'legion/logging'
require 'legion/extensions/agentic/attention/salience/helpers/constants'
require 'legion/extensions/agentic/attention/salience/helpers/signal_integrator'
require 'legion/extensions/agentic/attention/salience/helpers/salience_map'

module Legion
  module Extensions
    module Agentic
      module Attention
        module Salience
          module Runners
            module Salience
              extend self

              include Legion::Logging::Helper

              def compute_salience(tick_results: {}, **)
                integrated = Legion::Extensions::Agentic::Attention::Salience::Helpers::SignalIntegrator.integrate(tick_results: tick_results)
                # A timer has no input of its own. Keep its neutral response
                # separate from the receiver's last measured state, including injected maps.
                unless Legion::Extensions::Agentic::Attention::Salience::Helpers::SignalIntegrator.observed?(integrated_signals: integrated)
                  log.debug { 'action=compute_salience status=skipped reason=no_observed_source' } if tick_results.is_a?(Hash) && tick_results.any?
                  return { success: true, overall: 0.0, urgency: :background, dominant_source: nil,
                           above_baseline: false, conflicts: [], sources: integrated, trend: :stable }
                end

                salience_map.update(integrated_signals: integrated)

                log.debug do
                  "action=compute_salience overall=#{salience_map.overall_salience.round(3)} urgency=#{salience_map.urgency_level} " \
                    "dominant=#{salience_map.dominant_source}"
                end
                {
                  success:         true,
                  overall:         salience_map.overall_salience,
                  urgency:         salience_map.urgency_level,
                  dominant_source: salience_map.dominant_source,
                  above_baseline:  salience_map.above_baseline?,
                  conflicts:       salience_map.conflict_signals,
                  sources:         integrated,
                  trend:           salience_map.salience_trend
                }
              end

              def salience_status(**)
                log.debug { "action=salience_status urgency=#{salience_map.urgency_level} trend=#{salience_map.salience_trend}" }
                {
                  success:        true,
                  overall:        salience_map.overall_salience,
                  urgency:        salience_map.urgency_level,
                  dominant:       salience_map.dominant_source,
                  baseline:       salience_map.baseline,
                  trend:          salience_map.salience_trend,
                  above_baseline: salience_map.above_baseline?
                }
              end

              def salience_for(source:, **)
                data = salience_map.current_map[source]
                log.debug { "action=salience_for observed=#{!data.nil?} salience=#{data || 0.0}" }
                { success: true, source: source, salience: data || 0.0, urgency: salience_map.urgency_level }
              end

              def salience_history(limit: Legion::Extensions::Agentic::Attention.settings[:salience][:history_limit], **)
                entries = salience_map.history.last(limit)
                log.debug { "action=salience_history count=#{entries.size}" }
                { success: true, entries: entries }
              end

              def salience_stats(**)
                log.debug do
                  "action=salience_stats history=#{salience_map.history.size} " \
                    "conflicts=#{salience_map.conflict_signals.size}"
                end
                {
                  success:        true,
                  overall:        salience_map.overall_salience,
                  baseline:       salience_map.baseline,
                  urgency:        salience_map.urgency_level,
                  dominant:       salience_map.dominant_source,
                  history_size:   salience_map.history.size,
                  conflict_count: salience_map.conflict_signals.size,
                  trend:          salience_map.salience_trend
                }
              end

              private

              # Serialize first access only. Each client and runner host owns its own state.
              init_lock = Mutex.new
              define_method(:salience_map) do |**|
                @salience_map || init_lock.synchronize do
                  @salience_map ||= Legion::Extensions::Agentic::Attention::Salience::Helpers::SalienceMap.new
                end
              end
            end
          end
        end
      end
    end
  end
end
