# frozen_string_literal: true

require 'legion/extensions/agentic/attention/settings'
require 'legion/extensions/actors/every'

module Legion
  module Extensions
    module Agentic
      module Attention
        module Blink
          module Actor
            class Decay < Legion::Extensions::Actors::Every
              def runner_class
                Legion::Extensions::Agentic::Attention::Blink::Runners::AttentionalBlink
              end

              def runner_function
                'decay_blink'
              end

              def time
                seconds = Legion::Extensions::Agentic::Attention.settings[:blink][:interval_seconds]
                return seconds if seconds.is_a?(Numeric) && seconds.real? && seconds.finite? && seconds.positive?

                raise ArgumentError, 'blink.interval_seconds must be positive'
              end

              def run_now?
                Legion::Extensions::Agentic::Attention.settings[:blink][:run_now]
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
