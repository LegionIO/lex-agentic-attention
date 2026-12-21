# frozen_string_literal: true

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
              include Legion::Logging::Helper
              # Standalone clients can load this runner without the LegionIO host.
              include Legion::Extensions::Helpers::Lex if Legion::Extensions.const_defined?(:Helpers, false) &&
                                                          Legion::Extensions::Helpers.const_defined?(:Lex, false)

              ENGINE_INIT_LOCK = Mutex.new
              private_constant :ENGINE_INIT_LOCK

              def submit_stimulus(stimulus_type:, content:, salience: 0.5, **)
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
                d = duration || Legion::Extensions::Agentic::Attention::Blink::Helpers::Constants::DEFAULT_BLINK_DURATION
                result = engine.force_blink!(duration: d)
                { success: true }.merge(result)
              end

              def force_recover(**)
                result = engine.force_recover!
                { success: true }.merge(result)
              end

              def adjust_blink_duration(duration:, **)
                engine.adjust_blink_duration(duration: duration)
                { success: true, blink_duration: duration }
              end

              def recent_stimuli_report(limit: 10, **)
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
                engine.blink_report
              end

              def attentional_blink_stats(**)
                engine.to_h
              end

              def decay_blink(**)
                active = engine.blink_active?
                level  = engine.recovery_level
                log.debug("[attentional_blink] decay tick: active=#{active} recovery=#{level.round(3)}")
                { success: true, blink_active: active, recovery_level: level }
              end

              private

              def engine(**)
                @engine || ENGINE_INIT_LOCK.synchronize do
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
