# frozen_string_literal: true

module Legion
  module Extensions
    module Agentic
      module Attention
        module Blink
          module Helpers
            module Constants
              # Keep recovery finite and bound the suppression window irrespective of configuration.
              DURATION_RANGE = (0.5..10.0)

              PROCESSING_LABELS = {
                (0.8..)     => :fully_available,
                (0.6...0.8) => :mostly_available,
                (0.4...0.6) => :partially_suppressed,
                (0.2...0.4) => :mostly_suppressed,
                (..0.2)     => :blinked
              }.freeze

              RECOVERY_LABELS = {
                (0.8..)     => :recovered,
                (0.6...0.8) => :recovering,
                (0.4...0.6) => :refractory,
                (0.2...0.4) => :deep_blink,
                (..0.2)     => :saturated
              }.freeze

              STIMULUS_TYPES = %i[
                visual auditory semantic emotional
                social threat reward novelty
              ].freeze
            end
          end
        end
      end
    end
  end
end
