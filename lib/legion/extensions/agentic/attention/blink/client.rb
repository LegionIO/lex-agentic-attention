# frozen_string_literal: true

require 'legion/extensions/agentic/attention/blink/runners/attentional_blink'

module Legion
  module Extensions
    module Agentic
      module Attention
        module Blink
          class Client
            include Legion::Extensions::Agentic::Attention::Blink::Runners::AttentionalBlink

            public :engine
          end
        end
      end
    end
  end
end
