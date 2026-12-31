# frozen_string_literal: true

require 'legion/logging'

module Legion
  module Extensions
    module Agentic
      module Attention
        module SensoryGating
          module Runners
            module SensoryGating
              include Legion::Logging::Helper
              include Legion::Extensions::Agentic::Attention::SensoryGating::Helpers::Constants

              include Legion::Extensions::Helpers::Lex if defined?(Legion::Extensions::Helpers::Lex)

              def create_filter(modality:, engine: nil, gate_threshold: DEFAULT_GATE_THRESHOLD, **)
                eng = engine || default_engine
                filter = eng.create_filter(modality: modality, gate_threshold: gate_threshold)
                if filter
                  log.debug { "action=create_filter threshold=#{filter.effective_threshold}" }
                else
                  log.warn { 'action=create_filter status=skipped reason=unknown_modality' }
                  return { success: false, reason: :unknown_modality }
                end
                { success: true, filter: filter.to_h }
              end

              def process_stimulus(filter_id:, intensity:, engine: nil, **)
                eng = engine || default_engine
                result = eng.process_stimulus(filter_id: filter_id, intensity: intensity)
                unless result
                  log.debug { 'action=process_stimulus status=skipped reason=filter_not_found' }
                  return { success: false, error: 'filter not found' }
                end

                log.debug { "action=process_stimulus outcome=#{result[:outcome]}" }
                { success: true, outcome: result[:outcome], filter: result[:filter].to_h }
              end

              def open_gate(filter_id:, engine: nil, amount: GATE_ADJUSTMENT, **)
                eng = engine || default_engine
                result = eng.open_gate(filter_id: filter_id, amount: amount)
                unless result
                  log.debug { 'action=open_gate status=skipped reason=filter_not_found' }
                  return { success: false, error: 'filter not found' }
                end

                log.debug { "action=open_gate threshold=#{result.effective_threshold}" }
                { success: true, filter: result.to_h }
              end

              def close_gate(filter_id:, engine: nil, amount: GATE_ADJUSTMENT, **)
                eng = engine || default_engine
                result = eng.close_gate(filter_id: filter_id, amount: amount)
                unless result
                  log.debug { 'action=close_gate status=skipped reason=filter_not_found' }
                  return { success: false, error: 'filter not found' }
                end

                log.debug { "action=close_gate threshold=#{result.effective_threshold}" }
                { success: true, filter: result.to_h }
              end

              def sensitize(filter_id:, engine: nil, amount: SENSITIZATION_RATE, **)
                eng = engine || default_engine
                result = eng.sensitize(filter_id: filter_id, amount: amount)
                unless result
                  log.debug { 'action=sensitize status=skipped reason=filter_not_found' }
                  return { success: false, error: 'filter not found' }
                end

                log.debug { "action=sensitize threshold=#{result.effective_threshold}" }
                { success: true, filter: result.to_h }
              end

              def average_pass_rate(engine: nil, **)
                eng = engine || default_engine
                rate = eng.average_pass_rate
                log.debug { "action=average_pass_rate rate=#{rate}" }
                { success: true, pass_rate: rate }
              end

              def gating_report(engine: nil, **)
                eng = engine || default_engine
                report = eng.gating_report
                log.debug { "action=gating_report filters=#{report[:total_filters]}" }
                { success: true, report: report }
              end

              private

              def default_engine
                @default_engine ||= Legion::Extensions::Agentic::Attention::SensoryGating::Helpers::GatingEngine.new
              end
            end
          end
        end
      end
    end
  end
end
