# frozen_string_literal: true

require 'legion/settings'
require 'legion/settings/helper'
require 'legion/settings/deep_merge'
require 'legion/extensions/agentic/attention/settings'

module Legion
  module Extensions
    module Agentic
      module Attention
        module Helpers
          # Resolve one policy per batch so a reload cannot change tiers halfway
          # through scoring or partially update the habituation history.
          module FocusSettings
            extend Legion::Settings::Helper

            def self.current(**)
              defaults = Legion::Extensions::Agentic::Attention.default_settings.fetch(:focus)
              policy = Legion::Settings::DeepMerge.merge_defaults(defaults: { focus: defaults }, settings: settings)[:focus]
              raise ArgumentError, 'focus must be a hash' unless policy.is_a?(Hash)

              %i[capacity max_manual_focus].each do |key|
                raise ArgumentError, "focus.#{key} must be a nonnegative integer" unless policy[key].is_a?(Integer) && policy[key] >= 0
              end
              defaults.except(:capacity, :max_manual_focus, :weights).each_key do |key|
                raise ArgumentError, "focus.#{key} must be a fraction" unless fraction?(value: policy[key])
              end
              unless policy[:peripheral_threshold].between?(policy[:background_threshold], policy[:spotlight_threshold])
                raise ArgumentError, 'focus thresholds must increase from background to peripheral to spotlight'
              end

              weights = policy[:weights]
              unless weights.is_a?(Hash) && defaults[:weights].each_key.all? { |key| fraction?(value: weights[key]) }
                raise ArgumentError, 'focus.weights must be a hash of fractions'
              end

              policy.merge(weights: weights.freeze).freeze
            end

            def self.fraction?(value:, **)
              value.is_a?(Numeric) && value.real? && value.finite? && value.between?(0.0, 1.0)
            end
          end
        end
      end
    end
  end
end
