# frozen_string_literal: true

require 'legion/extensions/agentic/attention/settings'
require 'legion/logging'
require 'legion/extensions/agentic/attention/blink/helpers/constants'
require 'legion/extensions/agentic/attention/blink/helpers/stimulus'
require 'legion/extensions/agentic/attention/blink/helpers/blink_engine'

module Legion
  module Extensions
    module Agentic
      module Attention
        module Blink
          module Runners
            module AttentionalBlink
              extend self

              include Legion::Logging::Helper

              def submit_stimulus(stimulus_type:, content:, salience: Legion::Extensions::Agentic::Attention.settings[:blink][:default_salience], **)
                stimulus = engine.submit_stimulus(
                  stimulus_type: stimulus_type,
                  content:       content,
                  salience:      salience
                )
                log.debug { "action=submit_stimulus processed=#{stimulus.processed} quality=#{stimulus.processing_label}" }
                { success: true }.merge(stimulus.to_h)
              end

              def check_blink_status(**)
                active = engine.blink_active?
                log.debug { "action=check_blink_status active=#{active}" }
                {
                  success:        true,
                  blink_active:   active,
                  recovery_level: engine.recovery_level,
                  recovery_label: engine.recovery_label
                }
              end

              def force_blink(duration: nil, **)
                result = duration.nil? ? engine.force_blink! : engine.force_blink!(duration: duration)
                log.info { "action=force_blink duration=#{result[:duration]} total=#{result[:total_blinks]}" }
                { success: true }.merge(result)
              end

              def force_recover(**)
                result = engine.force_recover!
                log.info { "action=force_recover active=#{result[:blink_active]}" }
                { success: true }.merge(result)
              end

              def adjust_blink_duration(duration:, **)
                adjusted = engine.adjust_blink_duration(duration: duration)
                log.debug { "action=adjust_blink_duration duration=#{adjusted}" }
                { success: true, blink_duration: adjusted }
              end

              def recent_stimuli_report(limit: Legion::Extensions::Agentic::Attention.settings[:blink][:recent_limit], **)
                stimuli = engine.recent_stimuli(limit: limit)
                log.debug { "action=recent_stimuli_report count=#{stimuli.size}" }
                { success: true, count: stimuli.size, stimuli: stimuli.map(&:to_h) }
              end

              def missed_stimuli_report(**)
                missed = engine.missed_stimuli
                log.debug { "action=missed_stimuli_report count=#{missed.size}" }
                { success: true, count: missed.size, stimuli: missed.map(&:to_h) }
              end

              def stimuli_by_type_report(stimulus_type:, **)
                stimuli = engine.stimuli_by_type(stimulus_type: stimulus_type)
                log.debug { "action=stimuli_by_type_report count=#{stimuli.size}" }
                { success: true, stimulus_type: stimulus_type.to_sym, count: stimuli.size,
                  stimuli: stimuli.map(&:to_h) }
              end

              def blink_report(**)
                report = engine.blink_report
                log.debug { "action=blink_report stimuli=#{report[:total_stimuli]} blinks=#{report[:total_blinks]}" }
                report.merge(success: true)
              end

              def attentional_blink_stats(**)
                stats = engine.to_h
                log.debug { "action=attentional_blink_stats stimuli=#{stats[:total_stimuli]} blinks=#{stats[:total_blinks]}" }
                stats.merge(success: true)
              end

              def decay_blink(**)
                active = engine.blink_active?
                level  = engine.recovery_level
                log.debug { "action=decay_blink recovery=#{level.round(3)}" } if active
                { success: true, blink_active: active, recovery_level: level }
              end

              private

              # Serialize first access only. Each client and runner host owns its own state.
              init_lock = Mutex.new
              define_method(:engine) do |**|
                @engine || init_lock.synchronize do
                  @engine ||= Legion::Extensions::Agentic::Attention::Blink::Helpers::BlinkEngine.new
                end
              end
            end
          end
        end
      end
    end
  end
end
