# frozen_string_literal: true

require 'legion/logging'

module Legion
  module Extensions
    module Agentic
      module Attention
        module Telescope
          module Runners
            module CognitiveTelescope
              include Legion::Logging::Helper
              extend self

              include Legion::Extensions::Helpers::Lex if defined?(Legion::Extensions::Helpers::Lex)

              def create_telescope(lens_type:, aperture: 0.5, magnification: 1.0,
                                   tracking: false, engine: nil, **)
                eng   = resolve_engine(engine)
                scope = eng.create_telescope(
                  lens_type:     lens_type,
                  aperture:      aperture,
                  magnification: magnification,
                  tracking:      tracking
                )
                log.debug { "action=create_telescope magnification=#{scope.magnification}" }
                { success: true, telescope: scope.to_h }
              rescue ArgumentError => e
                handle_exception(e, level: :warn, operation: :create_telescope)
                { success: false, error: e.message }
              end

              def zoom_in(telescope_id:, factor: 2.0, engine: nil, **)
                eng   = resolve_engine(engine)
                scope = eng.zoom_in(telescope_id: telescope_id, factor: factor)
                log.debug { "action=zoom_in magnification=#{scope.magnification}" }
                { success: true, telescope: scope.to_h }
              rescue ArgumentError => e
                handle_exception(e, level: :warn, operation: :zoom_in)
                { success: false, error: e.message }
              end

              def zoom_out(telescope_id:, factor: 2.0, engine: nil, **)
                eng   = resolve_engine(engine)
                scope = eng.zoom_out(telescope_id: telescope_id, factor: factor)
                log.debug { "action=zoom_out magnification=#{scope.magnification}" }
                { success: true, telescope: scope.to_h }
              rescue ArgumentError => e
                handle_exception(e, level: :warn, operation: :zoom_out)
                { success: false, error: e.message }
              end

              def observe(telescope_id:, target:, distance: 0.5, engine: nil, **)
                eng = resolve_engine(engine)
                obs = eng.observe(telescope_id: telescope_id, target: target, distance: distance)
                log.debug { "action=observe significant=#{obs.significant?} faint=#{obs.faint?}" }
                { success: true, observation: obs.to_h }
              rescue ArgumentError => e
                handle_exception(e, level: :warn, operation: :observe)
                { success: false, error: e.message }
              end

              def focus(telescope_id:, target_distance:, engine: nil, **)
                eng   = resolve_engine(engine)
                scope = eng.focus_telescope(telescope_id:    telescope_id,
                                            target_distance: target_distance)
                log.debug { "action=focus clarity=#{scope.clarity_label}" }
                { success: true, telescope: scope.to_h }
              rescue ArgumentError => e
                handle_exception(e, level: :warn, operation: :focus)
                { success: false, error: e.message }
              end

              def survey_mode(telescope_id:, engine: nil, **)
                eng   = resolve_engine(engine)
                scope = eng.survey_mode!(telescope_id: telescope_id)
                log.debug { "action=survey_mode magnification=#{scope.magnification}" }
                { success: true, telescope: scope.to_h }
              rescue ArgumentError => e
                handle_exception(e, level: :warn, operation: :survey_mode)
                { success: false, error: e.message }
              end

              def deep_focus(telescope_id:, engine: nil, **)
                eng   = resolve_engine(engine)
                scope = eng.deep_focus!(telescope_id: telescope_id)
                log.debug { "action=deep_focus magnification=#{scope.magnification}" }
                { success: true, telescope: scope.to_h }
              rescue ArgumentError => e
                handle_exception(e, level: :warn, operation: :deep_focus)
                { success: false, error: e.message }
              end

              def list_observations(engine: nil, significant_only: false, **)
                eng  = resolve_engine(engine)
                list = significant_only ? eng.significant_observations : eng.all_observations
                log.debug { "action=list_observations count=#{list.size}" }
                { success: true, observations: list.map(&:to_h), count: list.size }
              end

              def observatory_status(engine: nil, **)
                eng = resolve_engine(engine)
                report = eng.observatory_report
                log.debug do
                  "action=observatory_status telescopes=#{report[:total_telescopes]} " \
                    "observations=#{report[:total_observations]}"
                end
                { success: true, report: report }
              end

              private

              def resolve_engine(engine)
                engine || default_engine
              end

              def default_engine
                @default_engine ||= Legion::Extensions::Agentic::Attention::Telescope::Helpers::ObservatoryEngine.new
              end
            end
          end
        end
      end
    end
  end
end
