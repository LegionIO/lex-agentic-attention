# frozen_string_literal: true

require 'legion/extensions/agentic/attention/version'
require 'legion/extensions/agentic/attention/settings'
require 'legion/extensions/agentic/attention/focus'
require 'legion/extensions/agentic/attention/economy'
require 'legion/extensions/agentic/attention/regulation'
require 'legion/extensions/agentic/attention/schema'
require 'legion/extensions/agentic/attention/spotlight'
require 'legion/extensions/agentic/attention/switching'
require 'legion/extensions/agentic/attention/blink'
require 'legion/extensions/agentic/attention/telescope'
require 'legion/extensions/agentic/attention/lens'
require 'legion/extensions/agentic/attention/prism'
require 'legion/extensions/agentic/attention/lighthouse'
require 'legion/extensions/agentic/attention/blindspot'
require 'legion/extensions/agentic/attention/kaleidoscope'
require 'legion/extensions/agentic/attention/synesthesia'
require 'legion/extensions/agentic/attention/arousal'
require 'legion/extensions/agentic/attention/salience'
require 'legion/extensions/agentic/attention/sensory_gating'
require 'legion/extensions/agentic/attention/signal_detection'
require 'legion/extensions/agentic/attention/subliminal'
require 'legion/extensions/agentic/attention/latent_inhibition'
require 'legion/extensions/agentic/attention/surprise'
require 'legion/extensions/agentic/attention/relevance_theory'
require 'legion/extensions/agentic/attention/priming'
require 'legion/extensions/agentic/attention/feature_binding'

module Legion
  module Extensions
    module Agentic
      module Attention
        extend Legion::Extensions::Core if Legion::Extensions.const_defined? :Core, false

        def self.transport_required? = false
        def self.skills_required? = false
        def self.remote_invocable? = false
        def self.mcp_tools? = false
        def self.mcp_tools_deferred? = false
        def self.sticky_tools? = false
      end
    end
  end
end
