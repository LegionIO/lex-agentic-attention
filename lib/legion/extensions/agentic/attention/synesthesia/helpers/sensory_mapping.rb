# frozen_string_literal: true

require 'legion/extensions/agentic/attention/settings'
require 'legion/extensions/agentic/attention/synesthesia/helpers/constants'
require 'securerandom'

module Legion
  module Extensions
    module Agentic
      module Attention
        module Synesthesia
          module Helpers
            class SensoryMapping
              attr_reader :id, :source_modality, :target_modality,
                          :trigger_pattern, :response_pattern,
                          :strength, :activation_count, :created_at, :last_activated_at

              def initialize(source_modality:, target_modality:, trigger_pattern:, response_pattern:,
                             strength: Legion::Extensions::Agentic::Attention.settings[:synesthesia][:default_strength], **)
                @id               = SecureRandom.uuid
                @source_modality  = source_modality
                @target_modality  = target_modality
                @trigger_pattern  = trigger_pattern
                @response_pattern = response_pattern
                @strength         = strength.clamp(0.0, 1.0)
                @activation_count = 0
                @created_at       = Time.now.utc
                @last_activated_at = nil
              end

              def activate!
                @activation_count += 1
                @last_activated_at = Time.now.utc
                @strength = (@strength + Legion::Extensions::Agentic::Attention.settings[:synesthesia][:strength_boost]).clamp(0.0, 1.0).round(10)
              end

              def decay!
                @strength = (@strength - Legion::Extensions::Agentic::Attention.settings[:synesthesia][:strength_decay]).clamp(0.0, 1.0).round(10)
              end

              def active?
                @strength >= Legion::Extensions::Agentic::Attention.settings[:synesthesia][:trigger_threshold]
              end

              def strength_label
                labels = Legion::Extensions::Agentic::Attention::Synesthesia::Helpers::Constants::STRENGTH_LABELS
                Legion::Extensions::Agentic::Attention::Synesthesia::Helpers::Constants.label_for(labels, @strength)
              end

              def to_h
                {
                  id:                @id,
                  source_modality:   @source_modality,
                  target_modality:   @target_modality,
                  trigger_pattern:   @trigger_pattern,
                  response_pattern:  @response_pattern,
                  strength:          @strength,
                  activation_count:  @activation_count,
                  strength_label:    strength_label,
                  active:            active?,
                  created_at:        @created_at,
                  last_activated_at: @last_activated_at
                }
              end
            end
          end
        end
      end
    end
  end
end
