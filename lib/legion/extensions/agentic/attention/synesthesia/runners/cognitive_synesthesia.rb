# frozen_string_literal: true

require 'legion/logging'
require 'legion/extensions/agentic/attention/settings'
require 'legion/extensions/agentic/attention/synesthesia/helpers/synesthesia_engine'

module Legion
  module Extensions
    module Agentic
      module Attention
        module Synesthesia
          module Runners
            module CognitiveSynesthesia
              extend self

              include Legion::Logging::Helper

              def register_mapping(source_modality:, target_modality:, trigger_pattern:,
                                   response_pattern:, strength: Legion::Extensions::Agentic::Attention.settings[:synesthesia][:default_strength],
                                   engine: nil, **)
                target = engine || synesthesia_engine
                log.debug("[cognitive_synesthesia] runner register_mapping #{source_modality}->#{target_modality}")
                target.register_mapping(
                  source_modality:  source_modality,
                  target_modality:  target_modality,
                  trigger_pattern:  trigger_pattern,
                  response_pattern: response_pattern,
                  strength:         strength
                )
              end

              def trigger(source_modality:, input:, engine: nil, **)
                target = engine || synesthesia_engine
                log.debug("[cognitive_synesthesia] runner trigger modality=#{source_modality}")
                target.trigger(source_modality: source_modality, input: input)
              end

              def decay_mappings(engine: nil, **)
                target = engine || synesthesia_engine
                log.debug('[cognitive_synesthesia] runner decay_mappings')
                target.decay_mappings!
              end

              def cross_modal_richness(engine: nil, **)
                target = engine || synesthesia_engine
                richness = target.cross_modal_richness
                labels = Legion::Extensions::Agentic::Attention::Synesthesia::Helpers::Constants::RICHNESS_LABELS
                label = Legion::Extensions::Agentic::Attention::Synesthesia::Helpers::Constants.label_for(labels, richness)
                log.debug("[cognitive_synesthesia] runner cross_modal_richness=#{richness.round(4)} label=#{label}")
                { success: true, richness: richness, richness_label: label }
              end

              def dominant_modality_pairs(limit: Legion::Extensions::Agentic::Attention.settings[:synesthesia][:dominant_pairs_limit], engine: nil, **)
                target = engine || synesthesia_engine
                pairs  = target.dominant_modality_pairs(limit: limit)
                log.debug("[cognitive_synesthesia] runner dominant_modality_pairs limit=#{limit}")
                { success: true, pairs: pairs, count: pairs.size }
              end

              def event_history(limit: Legion::Extensions::Agentic::Attention.settings[:synesthesia][:event_history_limit], engine: nil, **)
                target = engine || synesthesia_engine
                log.debug("[cognitive_synesthesia] runner event_history limit=#{limit}")
                target.event_history(limit: limit)
              end

              def modality_coverage(engine: nil, **)
                target = engine || synesthesia_engine
                log.debug('[cognitive_synesthesia] runner modality_coverage')
                { success: true }.merge(target.modality_coverage)
              end

              def synesthesia_report(engine: nil, **)
                target = engine || synesthesia_engine
                log.debug('[cognitive_synesthesia] runner synesthesia_report')
                { success: true }.merge(target.synesthesia_report)
              end

              private

              def synesthesia_engine
                @synesthesia_engine ||= Legion::Extensions::Agentic::Attention::Synesthesia::Helpers::SynesthesiaEngine.new
              end
            end
          end
        end
      end
    end
  end
end
