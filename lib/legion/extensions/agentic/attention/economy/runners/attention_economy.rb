# frozen_string_literal: true

require 'legion/logging'

module Legion
  module Extensions
    module Agentic
      module Attention
        module Economy
          module Runners
            module AttentionEconomy
              include Legion::Logging::Helper
              include Legion::Extensions::Helpers::Lex if Legion::Extensions.const_defined?(:Helpers, false) &&
                                                          Legion::Extensions::Helpers.const_defined?(:Lex, false)

              def add_demand(label:, demand_type:, priority:, cost:, roi: 0.5, **)
                d = attention_budget.create_demand(
                  label:       label,
                  demand_type: demand_type,
                  priority:    priority,
                  cost:        cost,
                  roi:         roi
                )
                log.info { "action=add_demand priority=#{d.priority} cost=#{d.cost}" }
                { created: true, demand: d.to_h }
              rescue ArgumentError => e
                handle_exception(e, level: :warn, operation: :add_demand)
                { created: false, reason: e.message }
              end

              def allocate_demand(demand_id:, amount: nil, **)
                result = attention_budget.allocate(demand_id: demand_id, amount: amount)
                if result[:allocated]
                  log.info { "action=allocate_demand amount=#{result[:amount]} remaining=#{result[:remaining]}" }
                else
                  log.debug { "action=allocate_demand status=skipped reason=#{result[:reason]}" }
                end
                result
              end

              def deallocate_demand(demand_id:, **)
                result = attention_budget.deallocate(demand_id: demand_id)
                if result[:deallocated]
                  log.info { "action=deallocate_demand freed=#{result[:freed]} remaining=#{result[:remaining]}" }
                else
                  log.debug { "action=deallocate_demand status=skipped reason=#{result[:reason]}" }
                end
                result
              end

              def recover_budget(amount: nil, **)
                opts   = amount ? { amount: amount } : {}
                result = attention_budget.recover!(**opts)
                log.debug { "action=recover_budget recovered=#{result[:recovered]} spent=#{result[:spent]}" } if result[:recovered].positive?
                result
              end

              def prioritized_demands(**)
                demands = attention_budget.prioritized_demands
                log.debug { "action=prioritized_demands count=#{demands.size}" }
                { demands: demands.map(&:to_h), count: demands.size }
              end

              def best_roi_demands(limit: 5, **)
                demands = attention_budget.best_roi(limit: limit)
                log.debug { "action=best_roi_demands count=#{demands.size}" }
                { demands: demands.map(&:to_h), count: demands.size }
              end

              def rebalance_budget(**)
                result = attention_budget.rebalance
                log.info { "action=rebalance_budget freed=#{result[:rebalanced]} spent=#{result[:spent]}" } if result[:rebalanced].positive?
                result
              end

              def attention_economy_status(**)
                report = attention_budget.budget_report
                log.debug do
                  "action=attention_economy_status utilization=#{report[:utilization]} " \
                    "demands=#{report[:demand_count]}"
                end
                report
              end

              def attention_snapshot(**)
                state = attention_budget.to_h
                log.debug { "action=attention_snapshot demands=#{state[:demand_count]} available=#{state[:available]}" }
                state
              end

              private

              def attention_budget
                @attention_budget ||= Legion::Extensions::Agentic::Attention::Economy::Helpers::AttentionBudget.new
              end
            end
          end
        end
      end
    end
  end
end
