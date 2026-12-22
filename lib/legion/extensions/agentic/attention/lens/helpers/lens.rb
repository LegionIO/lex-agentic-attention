# frozen_string_literal: true

require 'securerandom'
require 'legion/extensions/agentic/attention/settings'
require 'legion/extensions/agentic/attention/lens/helpers/constants'

module Legion
  module Extensions
    module Agentic
      module Attention
        module Lens
          module Helpers
            class Lens
              attr_reader :id, :lens_type, :magnification, :clarity, :distortion, :aperture,
                          :focus_target, :created_at

              def initialize(lens_type:, magnification: nil, clarity: Legion::Extensions::Agentic::Attention.settings[:lens][:default_clarity],
                             distortion: nil, aperture: nil, **)
                types = Legion::Extensions::Agentic::Attention::Lens::Helpers::Constants::LENS_TYPES
                raise ArgumentError, "unknown lens_type: #{lens_type}" unless types.include?(lens_type)

                defaults = Legion::Extensions::Agentic::Attention.settings[:lens][:types][lens_type]

                @id            = SecureRandom.uuid
                @lens_type     = lens_type
                @magnification = (magnification || defaults[:magnification]).clamp(0.1, 10.0).round(10)
                @clarity       = clarity.clamp(0.0, 1.0).round(10)
                @distortion    = (distortion || defaults[:distortion]).clamp(0.0, 1.0).round(10)
                @aperture      = (aperture || defaults[:aperture]).clamp(0.0, 1.0).round(10)
                @focus_target  = nil
                @created_at    = Time.now.utc
              end

              def focus!(target)
                @focus_target = target
                self
              end

              def defocus!
                @focus_target = nil
                self
              end

              def smudge!(rate = Legion::Extensions::Agentic::Attention.settings[:lens][:smudge_rate], **)
                @clarity = (@clarity - rate.clamp(0.0, 1.0)).clamp(0.0, 1.0).round(10)
                self
              end

              def clean!(boost = Legion::Extensions::Agentic::Attention.settings[:lens][:clean_boost], **)
                @clarity = (@clarity + boost.clamp(0.0, 1.0)).clamp(0.0, 1.0).round(10)
                self
              end

              def sharp?
                @clarity >= Legion::Extensions::Agentic::Attention.settings[:lens][:sharp_threshold]
              end

              def blurry?
                @clarity <= Legion::Extensions::Agentic::Attention.settings[:lens][:blurry_threshold]
              end

              def clarity_label
                labels = Legion::Extensions::Agentic::Attention::Lens::Helpers::Constants::CLARITY_LABELS
                labels.find { |range, _| range.cover?(@clarity) }&.last || :crystal
              end

              def magnification_label
                labels = Legion::Extensions::Agentic::Attention::Lens::Helpers::Constants::MAGNIFICATION_LABELS
                labels.find { |range, _| range.cover?(@magnification) }&.last || :extreme
              end

              def focused?
                !@focus_target.nil?
              end

              def depth_of_field
                # Larger aperture = shallower depth of field; higher magnification = shallower
                base = 1.0 - @aperture
                mag_factor = 1.0 / [magnification, 0.1].max
                weight = Legion::Extensions::Agentic::Attention.settings[:lens][:depth_aperture_weight]
                ((base * weight) + (mag_factor * (1.0 - weight))).clamp(0.0, 1.0).round(10)
              end

              def to_h
                {
                  id:                  @id,
                  lens_type:           @lens_type,
                  magnification:       @magnification,
                  clarity:             @clarity,
                  distortion:          @distortion,
                  aperture:            @aperture,
                  focus_target:        @focus_target,
                  sharp:               sharp?,
                  blurry:              blurry?,
                  clarity_label:       clarity_label,
                  magnification_label: magnification_label,
                  depth_of_field:      depth_of_field
                }
              end
            end
          end
        end
      end
    end
  end
end
