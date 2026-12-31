# frozen_string_literal: true

require 'legion/logging'

module Legion
  module Extensions
    module Agentic
      module Attention
        module Arousal
          module Runners
            module Arousal
              include Legion::Logging::Helper
              include Legion::Extensions::Helpers::Lex if Legion::Extensions.const_defined?(:Helpers, false) &&
                                                          Legion::Extensions::Helpers.const_defined?(:Lex, false)

              def stimulate(amount: nil, source: :unknown, **)
                model = arousal_model
                amount ||= Legion::Extensions::Agentic::Attention::Arousal::Helpers::Constants::BOOST_FACTOR
                new_level = model.stimulate(amount: amount, source: source)
                log.debug { "action=stimulate level=#{new_level.round(3)} label=#{model.arousal_label}" }
                {
                  success: true,
                  arousal: new_level,
                  label:   model.arousal_label,
                  source:  source
                }
              end

              def calm(amount: nil, **)
                model = arousal_model
                amount ||= Legion::Extensions::Agentic::Attention::Arousal::Helpers::Constants::CALM_FACTOR
                new_level = model.calm(amount: amount)
                log.debug { "action=calm level=#{new_level.round(3)} label=#{model.arousal_label}" }
                {
                  success: true,
                  arousal: new_level,
                  label:   model.arousal_label
                }
              end

              def update_arousal(**)
                model = arousal_model
                before = model.arousal
                model.decay
                perf = model.performance
                log.debug { "action=update_arousal level=#{model.arousal.round(3)} performance=#{perf.round(3)}" } if before != model.arousal
                {
                  success:     true,
                  arousal:     model.arousal,
                  label:       model.arousal_label,
                  performance: perf
                }
              end

              def check_performance(task_complexity: :moderate, **)
                model = arousal_model
                perf = model.performance(task_complexity: task_complexity)
                optimal = model.optimal_for(task_complexity)
                log.debug { "action=check_performance optimal=#{optimal} score=#{perf.round(3)}" }
                {
                  success:         true,
                  performance:     perf,
                  arousal:         model.arousal,
                  optimal_arousal: optimal,
                  task_complexity: task_complexity
                }
              end

              def arousal_status(**)
                model = arousal_model
                perf = model.performance
                log.debug { "action=arousal_status level=#{model.arousal.round(3)} label=#{model.arousal_label}" }
                {
                  success:      true,
                  arousal:      model.arousal,
                  label:        model.arousal_label,
                  performance:  perf,
                  history_size: model.arousal_history.size
                }
              end

              def arousal_guidance(task_complexity: :moderate, **)
                model = arousal_model
                current = model.arousal
                optimal = model.optimal_for(task_complexity)
                perf = model.performance(task_complexity: task_complexity)
                guidance = compute_guidance(current, optimal)
                log.debug { "action=arousal_guidance level=#{current.round(3)} optimal=#{optimal} guidance=#{guidance}" }
                {
                  success:         true,
                  guidance:        guidance,
                  arousal:         current,
                  optimal_arousal: optimal,
                  performance:     perf,
                  task_complexity: task_complexity
                }
              end

              private

              def arousal_model
                @arousal_model ||= Legion::Extensions::Agentic::Attention::Arousal::Helpers::ArousalModel.new
              end

              def compute_guidance(current, optimal)
                gap = current - optimal
                if gap > 0.15
                  :throttle
                elsif gap < -0.15
                  :boost
                else
                  :maintain
                end
              end
            end
          end
        end
      end
    end
  end
end
