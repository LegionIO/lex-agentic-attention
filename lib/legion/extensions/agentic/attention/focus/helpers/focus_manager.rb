# frozen_string_literal: true

require 'legion/extensions/agentic/attention/focus/helpers/focus'

module Legion
  module Extensions
    module Agentic
      module Attention
        module Focus
          module Helpers
            class FocusManager
              attr_reader :manual_focus

              def initialize
                @manual_focus = {}
              end

              def focus_on(domain, reason: nil, **)
                domain = domain.to_sym
                return :already_focused if @manual_focus.key?(domain)
                return :capacity_full if @manual_focus.size >= Legion::Extensions::Agentic::Attention::Helpers::FocusSettings.current[:max_manual_focus]

                @manual_focus[domain] = { reason: reason, focused_at: Time.now.utc }
                :focused
              end

              def release(domain)
                domain = domain.to_sym
                return :not_focused unless @manual_focus.key?(domain)

                @manual_focus.delete(domain)
                :released
              end

              def focused?(domain)
                @manual_focus.key?(domain.to_sym)
              end

              def focus_boost(domain, policy: Legion::Extensions::Agentic::Attention::Helpers::FocusSettings.current, **)
                focused?(domain) ? policy[:focus_boost] : 0.0
              end

              def goal_relevance(signal:, active_wonders: [], policy: Legion::Extensions::Agentic::Attention::Helpers::FocusSettings.current, **)
                domain = Legion::Extensions::Agentic::Attention::Focus::Helpers::Focus.extract_domain(signal: signal)
                base_relevance = focus_boost(domain, policy: policy)

                wonder_relevance = compute_wonder_relevance(signal, active_wonders, policy: policy)
                [base_relevance + wonder_relevance, 1.0].min
              end

              private

              def compute_wonder_relevance(signal, active_wonders, policy:)
                return 0.0 if active_wonders.empty?

                domain = Legion::Extensions::Agentic::Attention::Focus::Helpers::Focus.extract_domain(signal: signal)
                matching = active_wonders.select { |w| w.is_a?(Hash) && w[:domain] == domain }
                return 0.0 if matching.empty?

                max_score = matching.map { |w| w[:salience] || policy[:default_wonder_salience] }.max
                max_score * policy[:wonder_weight]
              end
            end
          end
        end
      end
    end
  end
end
