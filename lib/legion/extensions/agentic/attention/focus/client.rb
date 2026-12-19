# frozen_string_literal: true

require 'legion/extensions/agentic/attention/helpers/focus_settings'
require 'legion/extensions/agentic/attention/focus/helpers/focus'
require 'legion/extensions/agentic/attention/focus/helpers/focus_manager'
require 'legion/extensions/agentic/attention/focus/helpers/habituation'
require 'legion/extensions/agentic/attention/focus/runners/attention'

module Legion
  module Extensions
    module Agentic
      module Attention
        module Focus
          class Client
            include Legion::Extensions::Agentic::Attention::Focus::Runners::Attention

            def initialize(**)
              @focus_manager = Legion::Extensions::Agentic::Attention::Focus::Helpers::FocusManager.new
              @habituation_model = Legion::Extensions::Agentic::Attention::Focus::Helpers::Habituation.new
            end

            private

            attr_reader :focus_manager, :habituation_model
          end
        end
      end
    end
  end
end
