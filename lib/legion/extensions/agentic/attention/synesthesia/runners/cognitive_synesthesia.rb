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
                result = target.register_mapping(
                  source_modality:  source_modality,
                  target_modality:  target_modality,
                  trigger_pattern:  trigger_pattern,
                  response_pattern: response_pattern,
                  strength:         strength
                )
                if result[:success]
                  log.debug { "action=register_mapping strength=#{strength.round(3)}" }
                else
                  log.warn { "action=register_mapping status=skipped reason=#{result[:error]}" }
                end
                result
              end

              def trigger(source_modality:, input:, engine: nil, **)
                target = engine || synesthesia_engine
                result = target.trigger(source_modality: source_modality, input: input)
                log.debug { "action=trigger events=#{result[:triggered_count]}" }
                result
              end

              def decay_mappings(engine: nil, **)
                target = engine || synesthesia_engine
                result = target.decay_mappings!
                if result[:mappings_removed].positive? || result[:mappings_remaining].positive?
                  log.debug do
                    "action=decay_mappings removed=#{result[:mappings_removed]} " \
                      "remaining=#{result[:mappings_remaining]}"
                  end
                end
                result
              end

              def cross_modal_richness(engine: nil, **)
                target = engine || synesthesia_engine
                richness = target.cross_modal_richness
                labels = Legion::Extensions::Agentic::Attention::Synesthesia::Helpers::Constants::RICHNESS_LABELS
                label = Legion::Extensions::Agentic::Attention::Synesthesia::Helpers::Constants.label_for(labels, richness)
                log.debug { "action=cross_modal_richness richness=#{richness.round(4)} label=#{label}" }
                { success: true, richness: richness, richness_label: label }
              end

              def dominant_modality_pairs(limit: Legion::Extensions::Agentic::Attention.settings[:synesthesia][:dominant_pairs_limit], engine: nil, **)
                target = engine || synesthesia_engine
                pairs  = target.dominant_modality_pairs(limit: limit)
                log.debug { "action=dominant_modality_pairs count=#{pairs.size}" }
                { success: true, pairs: pairs, count: pairs.size }
              end

              def event_history(limit: Legion::Extensions::Agentic::Attention.settings[:synesthesia][:event_history_limit], engine: nil, **)
                target = engine || synesthesia_engine
                result = target.event_history(limit: limit)
                log.debug { "action=event_history count=#{result[:count]}" }
                result
              end

              def modality_coverage(engine: nil, **)
                target = engine || synesthesia_engine
                coverage = target.modality_coverage
                log.debug { "action=modality_coverage count=#{coverage[:coverage_count]}" }
                { success: true }.merge(coverage)
              end

              def synesthesia_report(engine: nil, **)
                target = engine || synesthesia_engine
                report = target.synesthesia_report
                log.debug { "action=synesthesia_report active=#{report[:active_mapping_count]} events=#{report[:event_count]}" }
                { success: true }.merge(report)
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
