# frozen_string_literal: true

require 'legion/extensions/agentic/attention/priming/runners/priming'

module Legion
  module Extensions
    module Agentic
      module Attention
        module Priming
          class Client
            include Legion::Extensions::Agentic::Attention::Priming::Runners::Priming

            attr_reader :network

            def initialize(network: nil, **)
              @network = network || Legion::Extensions::Agentic::Attention::Priming::Helpers::ActivationNetwork.new
            end
          end
        end
      end
    end
  end
end
