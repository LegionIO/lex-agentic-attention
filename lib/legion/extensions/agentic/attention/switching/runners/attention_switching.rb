# frozen_string_literal: true

require 'legion/logging'

module Legion
  module Extensions
    module Agentic
      module Attention
        module Switching
          module Runners
            module AttentionSwitching
              include Legion::Logging::Helper
              include Legion::Extensions::Helpers::Lex if defined?(Legion::Extensions::Helpers::Lex)

              def register_task(name:, task_type: :analytical, complexity: 0.5, engine: nil, **)
                eng = engine || default_engine
                task = eng.register_task(name: name, task_type: task_type, complexity: complexity)
                if task
                  log.debug { "action=register_task complexity=#{task.complexity}" }
                else
                  log.warn { 'action=register_task status=skipped reason=unknown_task_type' }
                  return { success: false, reason: :unknown_task_type }
                end
                { success: true, task: task.to_h }
              end

              def switch_to(task_id:, engine: nil, **)
                eng = engine || default_engine
                result = eng.switch_to(task_id: task_id)
                unless result
                  log.debug { 'action=switch_to status=skipped reason=task_not_found' }
                  return { success: false, error: 'task not found' }
                end

                log.debug { "action=switch_to switched=#{!result[:switch_event].nil?} readiness=#{result[:task][:readiness]}" }
                { success: true, **result }
              end

              def warmup(engine: nil, **)
                eng = engine || default_engine
                task = eng.warmup_active
                unless task
                  log.debug { 'action=warmup status=skipped reason=no_active_task' }
                  return { success: false, error: 'no active task' }
                end

                log.debug { "action=warmup readiness=#{task.readiness}" }
                { success: true, task: task.to_h }
              end

              def decay_residuals(engine: nil, **)
                eng = engine || default_engine
                result = eng.decay_all_residuals!
                log.debug { "action=decay_residuals tasks=#{result[:tasks_decayed]}" } if result[:tasks_decayed].positive?
                { success: true, **result }
              end

              def active_task(engine: nil, **)
                eng = engine || default_engine
                task = eng.active_task
                unless task
                  log.debug { 'action=active_task status=skipped reason=no_active_task' }
                  return { success: false, error: 'no active task' }
                end

                log.debug { "action=active_task readiness=#{task.readiness}" }
                { success: true, task: task.to_h }
              end

              def residual_tasks(engine: nil, **)
                eng = engine || default_engine
                tasks = eng.tasks_with_residual.map(&:to_h)
                log.debug { "action=residual_tasks count=#{tasks.size}" }
                { success: true, tasks: tasks }
              end

              def recent_switches(limit: 10, engine: nil, **)
                eng = engine || default_engine
                switches = eng.recent_switches(limit: limit).map(&:to_h)
                log.debug { "action=recent_switches count=#{switches.size}" }
                { success: true, switches: switches }
              end

              def average_switch_cost(engine: nil, **)
                eng = engine || default_engine
                cost = eng.average_switch_cost
                log.debug { "action=average_switch_cost cost=#{cost}" }
                { success: true, average_cost: cost }
              end

              def switch_cost_between(from_id:, to_id:, engine: nil, **)
                eng = engine || default_engine
                cost = eng.switch_cost_between(from_id: from_id, to_id: to_id)
                unless cost
                  log.debug { 'action=switch_cost_between status=skipped reason=no_previous_switch' }
                  return { success: false, error: 'no switches found for this pair' }
                end

                log.debug { "action=switch_cost_between cost=#{cost}" }
                { success: true, cost: cost }
              end

              def switching_report(engine: nil, **)
                eng = engine || default_engine
                report = eng.switching_report
                log.debug { "action=switching_report switches=#{report[:total_switches]} costly=#{report[:costly_count]}" }
                { success: true, report: report }
              end

              def status(engine: nil, **)
                eng = engine || default_engine
                stats = eng.to_h
                log.debug { "action=status tasks=#{stats[:total_tasks]} switches=#{stats[:total_switches]}" }
                { success: true, **stats }
              end

              private

              def default_engine
                @default_engine ||= Legion::Extensions::Agentic::Attention::Switching::Helpers::SwitchingEngine.new
              end
            end
          end
        end
      end
    end
  end
end
