# frozen_string_literal: true

require 'legion/logging'

module Legion
  module Extensions
    module Agentic
      module Attention
        module Subliminal
          module Runners
            module Subliminal
              include Legion::Logging::Helper
              include Legion::Extensions::Helpers::Lex if defined?(Legion::Extensions::Helpers::Lex)

              def create_subliminal_trace(content:, trace_type: :associative, domain: :general, activation: nil,
                                          influence_target: :attention, engine: nil, **)
                eng = engine || @default_engine
                trace = eng.create_trace(content: content, trace_type: trace_type, domain: domain,
                                         activation: activation || Legion::Extensions::Agentic::Attention::Subliminal::Helpers::Constants::DEFAULT_ACTIVATION,
                                         influence_target: influence_target)
                log.debug { "action=create_subliminal_trace activation=#{trace.activation}" }
                { success: true, trace: trace.to_h }
              end

              def boost_trace(trace_id:, amount: nil, engine: nil, **)
                eng = engine || @default_engine
                trace = eng.boost_trace(trace_id: trace_id, amount: amount || Legion::Extensions::Agentic::Attention::Subliminal::Helpers::Constants::ACTIVATION_BOOST)
                unless trace
                  log.debug { 'action=boost_trace status=skipped reason=trace_not_found' }
                  return { success: false, error: 'trace not found' }
                end

                log.debug { "action=boost_trace activation=#{trace.activation}" }
                { success: true, trace: trace.to_h }
              end

              def process_influences(engine: nil, **)
                eng = engine || @default_engine
                result = eng.process_influences!
                log.debug { "action=process_influences generated=#{result[:influences_generated]}" }
                { success: true, **result }
              end

              def decay_all(engine: nil, **)
                eng = engine || @default_engine
                result = eng.decay_all!
                log.debug { "action=decay_all remaining=#{result[:traces_remaining]}" }
                { success: true, **result }
              end

              def active_traces(engine: nil, **)
                eng = engine || @default_engine
                traces = eng.active_traces
                log.debug { "action=active_traces count=#{traces.size}" }
                { success: true, count: traces.size, traces: traces.map(&:to_h) }
              end

              def near_threshold(engine: nil, **)
                eng = engine || @default_engine
                traces = eng.near_threshold_traces
                log.debug { "action=near_threshold count=#{traces.size}" }
                { success: true, count: traces.size, traces: traces.map(&:to_h) }
              end

              def influence_on(target:, engine: nil, **)
                eng = engine || @default_engine
                level = eng.influence_on(target: target)
                label = Legion::Extensions::Agentic::Attention::Subliminal::Helpers::Constants.label_for(
                  Legion::Extensions::Agentic::Attention::Subliminal::Helpers::Constants::INFLUENCE_LABELS, level
                )
                log.debug { "action=influence_on level=#{level} label=#{label}" }
                { success: true, target: target, influence: level, label: label }
              end

              def subliminal_status(engine: nil, **)
                eng = engine || @default_engine
                report = eng.subliminal_report
                log.debug { "action=subliminal_status traces=#{report[:total_traces]} active=#{report[:active_count]}" }
                { success: true, **report }
              end
            end
          end
        end
      end
    end
  end
end
