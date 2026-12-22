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
                log.debug("[cognitive_lens] created lens id=#{lens.id} type=#{lens_type} " \
                          "mag=#{lens.magnification.round(2)} clarity=#{lens.clarity.round(2)}")
                { success: true, lens: lens.to_h }
              rescue ArgumentError => e
                handle_exception(e, level: :warn, operation: :create_lens)
                { success: false, error: e.message }
              end

              def stack_lenses(lens_ids:, stack_id: nil, engine: nil, **)
                raise ArgumentError, 'lens_ids must be an array' unless lens_ids.is_a?(Array)

                eng    = engine || lens_engine
                result = eng.stack_lenses(lens_ids: lens_ids, stack_id: stack_id)
                log.debug("[cognitive_lens] stacked #{lens_ids.size} lenses stack_id=#{result[:stack_id]}")
                { success: true, stack_id: result[:stack_id], stack: result[:stack].to_h }
              rescue ArgumentError => e
                handle_exception(e, level: :warn, operation: :stack_lenses)
                { success: false, error: e.message }
              end

              def view_through_stack(stack_id:, content:, engine: nil, **)
                eng    = engine || lens_engine
                result = eng.view_through_stack(stack_id: stack_id, content: content)
                { success: true, **result }
              rescue ArgumentError => e
                handle_exception(e, level: :warn, operation: :view_through_stack)
                { success: false, error: e.message }
              end

              def degrade_all(rate: Legion::Extensions::Agentic::Attention.settings[:lens][:smudge_rate], engine: nil, **)
                eng    = engine || lens_engine
                result = eng.degrade_all!(rate: rate)
                log.debug("[cognitive_lens] degraded #{result[:degraded]} lenses at rate=#{rate}")
                { success: true, **result }
              end

              def lens_report(engine: nil, **)
                eng    = engine || lens_engine
                report = eng.lens_report
                { success: true, **report }
              end

              def clearest_lenses(limit: Legion::Extensions::Agentic::Attention.settings[:lens][:report_limit], engine: nil, **)
                eng = engine || lens_engine
                lenses = eng.clearest_lenses(limit: limit)
                { success: true, lenses: lenses }
              end

              def most_distorted(limit: Legion::Extensions::Agentic::Attention.settings[:lens][:report_limit], engine: nil, **)
                eng = engine || lens_engine
                lenses = eng.most_distorted(limit: limit)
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
