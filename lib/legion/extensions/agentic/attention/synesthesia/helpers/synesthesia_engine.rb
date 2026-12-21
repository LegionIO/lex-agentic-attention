# frozen_string_literal: true

require 'legion/extensions/agentic/attention/settings'
require 'legion/logging'
require 'legion/extensions/agentic/attention/synesthesia/helpers/constants'
require 'legion/extensions/agentic/attention/synesthesia/helpers/sensory_mapping'
require 'legion/extensions/agentic/attention/synesthesia/helpers/synesthetic_event'

module Legion
  module Extensions
    module Agentic
      module Attention
        module Synesthesia
          module Helpers
            class SynesthesiaEngine
              include Legion::Logging::Helper

              attr_reader :mappings, :events

              def initialize(**)
                @mappings = {}
                @events   = []
              end

              def register_mapping(source_modality:, target_modality:, trigger_pattern:,
                                   response_pattern:, strength: Legion::Extensions::Agentic::Attention.settings[:synesthesia][:default_strength], **)
                modalities = Legion::Extensions::Agentic::Attention::Synesthesia::Helpers::Constants::MODALITIES
                return invalid_modality_error(:source_modality) unless modalities.include?(source_modality)
                return invalid_modality_error(:target_modality) unless modalities.include?(target_modality)

                mapping = Legion::Extensions::Agentic::Attention::Synesthesia::Helpers::SensoryMapping.new(
                  source_modality:  source_modality,
                  target_modality:  target_modality,
                  trigger_pattern:  trigger_pattern,
                  response_pattern: response_pattern,
                  strength:         strength
                )

                update_mappings!(limit: Legion::Extensions::Agentic::Attention.settings[:synesthesia][:max_mappings], pending: mapping)
                return { success: false, error: :capacity_full } unless @mappings.key?(mapping.id)

                log.debug("[cognitive_synesthesia] mapping registered id=#{mapping.id[0..7]} " \
                          "#{source_modality}->#{target_modality} strength=#{strength.round(2)}")

                { success: true, mapping_id: mapping.id, source_modality: source_modality,
                  target_modality: target_modality }
              end

              def trigger(source_modality:, input:, **)
                synesthesia = Legion::Extensions::Agentic::Attention.settings[:synesthesia]
                limit = synesthesia[:max_events]
                raise ArgumentError, 'synesthesia.max_events must be a nonnegative integer' unless limit.is_a?(Integer) && limit >= 0

                update_mappings!(limit: synesthesia[:max_mappings])
                triggered_events = active_mappings_for(source_modality).map { |mapping| fire_event(mapping, input) }
                @events.concat(triggered_events)
                @events.shift(@events.size - limit) if @events.size > limit

                { success: true, events: triggered_events.map(&:to_h), triggered_count: triggered_events.size }
              end

              def decay_mappings!(**)
                @mappings.each_value(&:decay!)
                removed = prune_weak_mappings!

                log.debug("[cognitive_synesthesia] decay_mappings! removed=#{removed} remaining=#{@mappings.size}")
                { success: true, mappings_removed: removed, mappings_remaining: @mappings.size }
              end

              def cross_modal_richness(**)
                return 0.0 if @mappings.empty?

                pairs = active_mapping_pairs
                count = Legion::Extensions::Agentic::Attention::Synesthesia::Helpers::Constants::MODALITIES.size
                total_possible = (count * (count - 1)).to_f
                return 0.0 if total_possible.zero?

                (pairs.size.to_f / total_possible).clamp(0.0, 1.0).round(10)
              end

              def dominant_modality_pairs(limit: Legion::Extensions::Agentic::Attention.settings[:synesthesia][:dominant_pairs_limit], **)
                pair_counts = Hash.new(0)
                @mappings.each_value do |m|
                  next unless m.active?

                  pair_counts["#{m.source_modality}->#{m.target_modality}"] += m.activation_count
                end

                sorted = pair_counts.sort_by { |_, count| -count }.first(limit)
                sorted.map { |pair, count| { pair: pair, activation_count: count } }
              end

              def event_history(limit: Legion::Extensions::Agentic::Attention.settings[:synesthesia][:event_history_limit], **)
                recent = @events.last(limit)
                { success: true, events: recent.map(&:to_h), count: recent.size }
              end

              def modality_coverage(**)
                covered = Set.new
                @mappings.each_value do |m|
                  next unless m.active?

                  covered << m.source_modality
                  covered << m.target_modality
                end
                {
                  covered_modalities: covered.to_a.sort,
                  coverage_count:     covered.size,
                  total_modalities:   Legion::Extensions::Agentic::Attention::Synesthesia::Helpers::Constants::MODALITIES.size
                }
              end

              def synesthesia_report(**)
                richness = cross_modal_richness
                labels = Legion::Extensions::Agentic::Attention::Synesthesia::Helpers::Constants::RICHNESS_LABELS
                {
                  mapping_count:           @mappings.size,
                  active_mapping_count:    @mappings.values.count(&:active?),
                  event_count:             @events.size,
                  cross_modal_richness:    richness,
                  richness_label:          Legion::Extensions::Agentic::Attention::Synesthesia::Helpers::Constants.label_for(labels, richness),
                  dominant_modality_pairs: dominant_modality_pairs,
                  modality_coverage:       modality_coverage
                }
              end

              private

              def invalid_modality_error(field)
                { success: false, error: :invalid_modality, field: field,
                  valid_modalities: Legion::Extensions::Agentic::Attention::Synesthesia::Helpers::Constants::MODALITIES }
              end

              def active_mappings_for(source_modality)
                @mappings.values.select { |m| m.source_modality == source_modality && m.active? }
              end

              def fire_event(mapping, input)
                mapping.activate!
                intensity = mapping.strength.clamp(0.0, 1.0)
                event = Legion::Extensions::Agentic::Attention::Synesthesia::Helpers::SynestheticEvent.new(
                  mapping_id:    mapping.id,
                  source_input:  input,
                  target_output: build_target_output(mapping, input),
                  intensity:     intensity
                )

                log.debug("[cognitive_synesthesia] event fired id=#{event.id[0..7]} " \
                          "mapping=#{mapping.id[0..7]} intensity=#{intensity.round(2)}")
                event
              end

              def build_target_output(mapping, input)
                {
                  modality:         mapping.target_modality,
                  response_pattern: mapping.response_pattern,
                  source_input:     input,
                  source_modality:  mapping.source_modality
                }
              end

              def active_mapping_pairs
                @mappings.values.select(&:active?).map do |m|
                  [m.source_modality, m.target_modality]
                end.uniq
              end

              def update_mappings!(limit:, pending: nil)
                raise ArgumentError, 'synesthesia.max_mappings must be a nonnegative integer' unless limit.is_a?(Integer) && limit >= 0

                @mappings[pending.id] = pending if pending
                overflow = @mappings.size - limit
                return if overflow <= 0

                ids_to_prune = @mappings.min_by(overflow) { |_, m| m.strength }.map(&:first)
                ids_to_prune.each { |id| @mappings.delete(id) }
              end

              def prune_weak_mappings!
                before = @mappings.size
                @mappings.reject! { |_, m| m.strength <= 0.0 }
                before - @mappings.size
              end
            end
          end
        end
      end
    end
  end
end
