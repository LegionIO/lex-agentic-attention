# frozen_string_literal: true

require 'legion/extensions/agentic/attention/salience/runners/salience'

module Legion
  module Extensions
    module Agentic
      module Attention
        module Salience
          class Client
            include Legion::Extensions::Agentic::Attention::Salience::Runners::Salience

            public :salience_map

            def initialize(salience_map: nil, **)
              @salience_map = salience_map
            end
          end
        end
      end
    end
  end
end
