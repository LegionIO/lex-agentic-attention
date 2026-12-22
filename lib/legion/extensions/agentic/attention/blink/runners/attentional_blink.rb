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
                { success: true }.merge(stimulus.to_h)
              end

              def check_blink_status(**)
                {
                  success:        true,
                  blink_active:   engine.blink_active?,
                  recovery_level: engine.recovery_level,
                  recovery_label: engine.recovery_label
                }
              end

              def force_blink(duration: nil, **)
                result = duration.nil? ? engine.force_blink! : engine.force_blink!(duration: duration)
                { success: true }.merge(result)
              end

              def force_recover(**)
                result = engine.force_recover!
                { success: true }.merge(result)
              end

              def adjust_blink_duration(duration:, **)
                adjusted = engine.adjust_blink_duration(duration: duration)
                { success: true, blink_duration: adjusted }
              end

              def recent_stimuli_report(limit: Legion::Extensions::Agentic::Attention.settings[:blink][:recent_limit], **)
                stimuli = engine.recent_stimuli(limit: limit)
                { success: true, count: stimuli.size, stimuli: stimuli.map(&:to_h) }
              end

              def missed_stimuli_report(**)
                missed = engine.missed_stimuli
                { success: true, count: missed.size, stimuli: missed.map(&:to_h) }
              end

              def stimuli_by_type_report(stimulus_type:, **)
                stimuli = engine.stimuli_by_type(stimulus_type: stimulus_type)
                { success: true, stimulus_type: stimulus_type.to_sym, count: stimuli.size,
                  stimuli: stimuli.map(&:to_h) }
              end

              def blink_report(**)
                engine.blink_report.merge(success: true)
              end

              def attentional_blink_stats(**)
                engine.to_h.merge(success: true)
              end

              def decay_blink(**)
                active = engine.blink_active?
                level  = engine.recovery_level
                log.debug("[attentional_blink] decay tick: active=#{active} recovery=#{level.round(3)}")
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
