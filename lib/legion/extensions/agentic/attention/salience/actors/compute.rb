# frozen_string_literal: true

require 'legion/extensions/agentic/attention/settings'
require 'legion/extensions/actors/every'

module Legion
  module Extensions
    module Agentic
      module Attention
        module Salience
          module Actor
            class Compute < Legion::Extensions::Actors::Every
              def runner_class
                Legion::Extensions::Agentic::Attention::Salience::Runners::Salience
              end

              def runner_function
                'compute_salience'
              end

              def time
                seconds = Legion::Extensions::Agentic::Attention.settings[:salience][:interval_seconds]
                return seconds if seconds.is_a?(Numeric) && seconds.real? && seconds.finite? && seconds.positive?

                raise ArgumentError, 'salience.interval_seconds must be positive'
              end

              def run_now?
                Legion::Extensions::Agentic::Attention.settings[:salience][:run_now]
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
