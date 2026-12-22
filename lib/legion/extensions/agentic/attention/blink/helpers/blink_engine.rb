# frozen_string_literal: true

require 'legion/extensions/agentic/attention/settings'
require 'legion/extensions/agentic/attention/blink/helpers/constants'
require 'legion/extensions/agentic/attention/blink/helpers/stimulus'

module Legion
  module Extensions
    module Agentic
      module Attention
        module Blink
          module Helpers
            class BlinkEngine
              def initialize(**)
                @stimuli = {}
                @blink_active = false
                @blink_start = nil
                @blink_duration = nil
                @adjusted_duration = nil
                @total_blinks = 0
              end

              def submit_stimulus(stimulus_type:, content:, salience: Legion::Extensions::Agentic::Attention.settings[:blink][:default_salience], **)
                blink = Legion::Extensions::Agentic::Attention.settings[:blink]
                limit = blink[:max_stimuli]
                raise ArgumentError, 'blink.max_stimuli must be a nonnegative integer' unless limit.is_a?(Integer) && limit >= 0

                stimulus = Legion::Extensions::Agentic::Attention::Blink::Helpers::Stimulus.new(
                  stimulus_type: stimulus_type,
                  content:       content,
                  salience:      salience
                )

                quality = compute_processing_quality(stimulus: stimulus, blink: blink)
                stimulus.process!(quality: quality)

                trigger_blink!(stimulus: stimulus, blink: blink) if stimulus.salient? && !@blink_active
                @stimuli[stimulus.id] = stimulus
                (@stimuli.size - limit).times { @stimuli.shift }
                stimulus
              end

              def blink_active?(**)
                return false unless @blink_active

                elapsed = Time.now.utc.to_f - @blink_start
                if elapsed >= @blink_duration
                  @blink_active = false
                  return false
                end

                true
              end

              def recovery_level(**)
                return 1.0 unless @blink_active

                elapsed = Time.now.utc.to_f - @blink_start
                progress = (elapsed / @blink_duration).clamp(0.0, 1.0)
                ::Math.sqrt(progress).round(10)
              end

              def recovery_label(**)
                labels = Legion::Extensions::Agentic::Attention::Blink::Helpers::Constants::RECOVERY_LABELS
                level = recovery_level
                match = labels.find { |range, _| range.cover?(level) }
                match ? match.last : :saturated
              end

              def force_blink!(duration: Legion::Extensions::Agentic::Attention.settings[:blink][:default_blink_duration], **)
                @blink_active = true
                @blink_start = Time.now.utc.to_f
                @blink_duration = duration.to_f.clamp(Legion::Extensions::Agentic::Attention::Blink::Helpers::Constants::DURATION_RANGE)
                @total_blinks += 1
                { blink_active: true, duration: @blink_duration, total_blinks: @total_blinks }
              end

              def force_recover!(**)
                @blink_active = false
                @blink_start = nil
                { blink_active: false, recovery: 1.0 }
              end

              def adjust_blink_duration(duration:, **)
                @adjusted_duration = duration.to_f.clamp(Legion::Extensions::Agentic::Attention::Blink::Helpers::Constants::DURATION_RANGE)
                @blink_duration = @adjusted_duration if @blink_active
                @adjusted_duration
              end

              def miss_rate(**)
                return 0.0 if @stimuli.empty?

                missed_stimuli.size.fdiv(@stimuli.size).round(10)
              end

              def recent_stimuli(limit: Legion::Extensions::Agentic::Attention.settings[:blink][:recent_limit], **)
                @stimuli.values.sort_by { |s| -s.arrival_time }.first(limit)
              end

              def missed_stimuli(**)
                @stimuli.values.select(&:missed?)
              end

              def stimuli_by_type(stimulus_type:, **)
                st = stimulus_type.to_sym
                @stimuli.values.select { |s| s.stimulus_type == st }
              end

              def processing_quality_average(**)
                return 0.0 if @stimuli.empty?

                qualities = @stimuli.values.map(&:processing_quality)
                (qualities.sum / qualities.size).round(10)
              end

              def blink_report(**)
                blink = Legion::Extensions::Agentic::Attention.settings[:blink]
                active = blink_active?
                bounds = Legion::Extensions::Agentic::Attention::Blink::Helpers::Constants::DURATION_RANGE
                duration = @adjusted_duration || blink[:default_blink_duration].to_f.clamp(bounds)
                missed = missed_stimuli
                {
                  total_stimuli:  @stimuli.size,
                  total_blinks:   @total_blinks,
                  total_misses:   missed.size,
                  miss_rate:      miss_rate,
                  blink_active:   active,
                  recovery_level: recovery_level,
                  recovery_label: recovery_label,
                  blink_duration: active ? @blink_duration : duration,
                  avg_quality:    processing_quality_average,
                  recent_missed:  missed.last(blink[:recent_missed_limit]).map(&:to_h)
                }
              end

              def to_h(**)
                {
                  total_stimuli: @stimuli.size,
                  total_blinks:  @total_blinks,
                  miss_rate:     miss_rate,
                  blink_active:  blink_active?,
                  avg_quality:   processing_quality_average
                }
              end

              private

              def compute_processing_quality(stimulus:, blink:)
                if blink_active?
                  lag1_sparing = stimulus.salience >= (1.0 - blink[:lag1_sparing_threshold]) ? blink[:lag1_sparing_boost] : 0.0
                  base = (recovery_level * blink[:recovery_weight]) + lag1_sparing
                  [base, stimulus.salience * blink[:salience_weight]].max.clamp(0.0, 1.0).round(10)
                else
                  base = blink[:baseline_quality]
                  (base + (stimulus.salience * (1.0 - base))).clamp(0.0, 1.0).round(10)
                end
              end

              def trigger_blink!(stimulus:, blink:)
                weight = blink[:duration_salience_weight]
                bounds = Legion::Extensions::Agentic::Attention::Blink::Helpers::Constants::DURATION_RANGE
                duration = @adjusted_duration || blink[:default_blink_duration].to_f.clamp(bounds)
                force_blink!(duration: duration * (1.0 - weight + (stimulus.salience * weight)))
              end
            end
          end
        end
      end
    end
  end
end
