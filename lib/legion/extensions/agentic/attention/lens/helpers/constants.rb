# frozen_string_literal: true

module Legion
  module Extensions
    module Agentic
      module Attention
        module Lens
          module Helpers
            module Constants
              LENS_TYPES = %i[magnifying wide_angle fish_eye polarized telescopic microscopic].freeze

              DISTORTION_TYPES = %i[none barrel pincushion mustache wave spiral].freeze

              CLARITY_LABELS = [
                [0.0..0.2, :opaque],
                [0.2..0.4, :foggy],
                [0.4..0.6, :hazy],
                [0.6..0.8, :clear],
                [0.8..1.0, :crystal]
              ].freeze

              MAGNIFICATION_LABELS = [
                [0.1..0.5,  :micro],
                [0.5..1.0,  :normal],
                [1.0..2.0,  :zoom],
                [2.0..5.0,  :telephoto],
                [5.0..10.0, :extreme]
              ].freeze
            end
          end
        end
      end
    end
  end
end
