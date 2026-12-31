# frozen_string_literal: true

require 'legion/logging'
require 'legion/extensions/agentic/attention/settings'
require 'legion/extensions/agentic/attention/lens/helpers/lens_engine'

module Legion
  module Extensions
    module Agentic
      module Attention
        module Lens
          module Runners
            module CognitiveLens
              extend self

              include Legion::Logging::Helper

              def create_lens(lens_type:, magnification: nil, clarity: Legion::Extensions::Agentic::Attention.settings[:lens][:default_clarity],
                              distortion: nil, aperture: nil, engine: nil, **)
                eng  = engine || lens_engine
                lens = eng.create_lens(
                  lens_type:     lens_type,
                  magnification: magnification,
                  clarity:       clarity,
                  distortion:    distortion,
                  aperture:      aperture
                )
                log.debug { "action=create_lens magnification=#{lens.magnification.round(2)} clarity=#{lens.clarity.round(2)}" }
                { success: true, lens: lens.to_h }
              rescue ArgumentError => e
                handle_exception(e, level: :warn, operation: :create_lens)
                { success: false, error: e.message }
              end

              def stack_lenses(lens_ids:, stack_id: nil, engine: nil, **)
                raise ArgumentError, 'lens_ids must be an array' unless lens_ids.is_a?(Array)

                eng    = engine || lens_engine
                result = eng.stack_lenses(lens_ids: lens_ids, stack_id: stack_id)
                log.debug { "action=stack_lenses count=#{lens_ids.size}" }
                { success: true, stack_id: result[:stack_id], stack: result[:stack].to_h }
              rescue ArgumentError => e
                handle_exception(e, level: :warn, operation: :stack_lenses)
                { success: false, error: e.message }
              end

              def view_through_stack(stack_id:, content:, engine: nil, **)
                eng    = engine || lens_engine
                result = eng.view_through_stack(stack_id: stack_id, content: content)
                log.debug do
                  "action=view_through_stack magnification=#{result[:combined_magnification]} " \
                    "clarity=#{result[:stack_clarity]}"
                end
                { success: true, **result }
              rescue ArgumentError => e
                handle_exception(e, level: :warn, operation: :view_through_stack)
                { success: false, error: e.message }
              end

              def degrade_all(rate: Legion::Extensions::Agentic::Attention.settings[:lens][:smudge_rate], engine: nil, **)
                eng    = engine || lens_engine
                result = eng.degrade_all!(rate: rate)
                log.debug { "action=degrade_all degraded=#{result[:degraded]}" } if result[:degraded].positive?
                { success: true, **result }
              end

              def lens_report(engine: nil, **)
                eng    = engine || lens_engine
                report = eng.lens_report
                log.debug { "action=lens_report lenses=#{report[:lens_count]} stacks=#{report[:stack_count]}" }
                { success: true, **report }
              end

              def clearest_lenses(limit: Legion::Extensions::Agentic::Attention.settings[:lens][:report_limit], engine: nil, **)
                eng = engine || lens_engine
                lenses = eng.clearest_lenses(limit: limit)
                log.debug { "action=clearest_lenses count=#{lenses.size}" }
                { success: true, lenses: lenses }
              end

              def most_distorted(limit: Legion::Extensions::Agentic::Attention.settings[:lens][:report_limit], engine: nil, **)
                eng = engine || lens_engine
                lenses = eng.most_distorted(limit: limit)
                log.debug { "action=most_distorted count=#{lenses.size}" }
                { success: true, lenses: lenses }
              end

              private

              def lens_engine
                @lens_engine ||= Legion::Extensions::Agentic::Attention::Lens::Helpers::LensEngine.new
              end
            end
          end
        end
      end
    end
  end
end
