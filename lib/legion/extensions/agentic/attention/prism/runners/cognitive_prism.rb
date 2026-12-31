# frozen_string_literal: true

require 'legion/logging'

module Legion
  module Extensions
    module Agentic
      module Attention
        module Prism
          module Runners
            module CognitivePrism
              include Legion::Logging::Helper
              extend self

              include Legion::Extensions::Helpers::Lex if defined?(Legion::Extensions::Helpers::Lex)

              def create_beam(domain:, content:, beam_id: nil, engine: nil, **)
                prism = engine || default_engine
                result = prism.create_beam(domain: domain, content: content, beam_id: beam_id)
                log.debug { "action=create_beam success=#{result[:success]}" }
                result
              rescue ArgumentError => e
                handle_exception(e, level: :warn, operation: :create_beam)
                { success: false, error: e.message }
              end

              def decompose(beam_id:, engine: nil, **)
                prism = engine || default_engine
                result = prism.decompose(beam_id)
                if result[:success]
                  log.debug { "action=decompose components=#{result[:component_count]} purity=#{result[:purity]}" }
                else
                  log.debug { 'action=decompose status=skipped reason=beam_not_found' }
                end
                result
              rescue ArgumentError => e
                handle_exception(e, level: :warn, operation: :decompose)
                { success: false, error: e.message }
              end

              def recompose(component_ids:, engine: nil, **)
                prism = engine || default_engine
                result = prism.recompose(component_ids)
                log.debug { "action=recompose requested=#{component_ids.size} active=#{result[:active_count]}" }
                result
              rescue ArgumentError => e
                handle_exception(e, level: :warn, operation: :recompose)
                { success: false, error: e.message }
              end

              def attenuate_all(rate: Legion::Extensions::Agentic::Attention::Prism::Helpers::SpectralComponent::ATTENUATION_RATE_DEFAULT, engine: nil, **)
                prism = engine || default_engine
                result = prism.attenuate_all!(rate: rate)
                log.debug { "action=attenuate_all attenuated=#{result[:attenuated]}" } if result[:attenuated].positive?
                result
              rescue ArgumentError => e
                handle_exception(e, level: :warn, operation: :attenuate_all)
                { success: false, error: e.message }
              end

              def dominant_bands(engine: nil, **)
                prism = engine || default_engine
                bands = prism.dominant_bands
                log.debug { "action=dominant_bands count=#{bands.size}" }
                { success: true, bands: bands }
              rescue ArgumentError => e
                handle_exception(e, level: :warn, operation: :dominant_bands)
                { success: false, error: e.message }
              end

              def most_intense(limit: 5, engine: nil, **)
                prism = engine || default_engine
                components = prism.most_intense(limit: limit)
                log.debug { "action=most_intense count=#{components.size}" }
                { success: true, components: components }
              rescue ArgumentError => e
                handle_exception(e, level: :warn, operation: :most_intense)
                { success: false, error: e.message }
              end

              def spectral_report(engine: nil, **)
                prism = engine || default_engine
                report = prism.spectral_report
                log.debug { "action=spectral_report beams=#{report[:total_beams]} components=#{report[:total_components]}" }
                { success: true }.merge(report)
              rescue ArgumentError => e
                handle_exception(e, level: :warn, operation: :spectral_report)
                { success: false, error: e.message }
              end

              private

              def default_engine
                @default_engine ||= Legion::Extensions::Agentic::Attention::Prism::Helpers::PrismEngine.new
              end
            end
          end
        end
      end
    end
  end
end
