# frozen_string_literal: true

require 'legion/extensions/actors/every'
require 'legion/extensions/agentic/attention/settings'

module Legion
  module Extensions
    module Agentic
      module Attention
        module Arousal
          module Actor
            class Update < Legion::Extensions::Actors::Every
              def runner_class
                Legion::Extensions::Agentic::Attention::Arousal::Runners::Arousal
              end

              def runner_function
                'update_arousal'
              end

              def time(**)
                seconds = Legion::Extensions::Agentic::Attention.settings[:arousal][:interval_seconds]
                return seconds if seconds.is_a?(Numeric) && seconds.real? && seconds.finite? && seconds.positive?

                raise ArgumentError, 'arousal.interval_seconds must be a positive finite number of seconds'
              end

              def run_now?
                false
              end

              def use_runner?
                false
              end

              def check_subtask?
                false
              end

              def generate_task?
                false
              end
            end
          end
        end
      end
    end
  end
end
