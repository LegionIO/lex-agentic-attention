# frozen_string_literal: true

require 'legion/logging'

module Legion
  module Extensions
    module Agentic
      module Attention
        module RelevanceTheory
          module Runners
            module RelevanceTheory
              include Legion::Logging::Helper
              include Legion::Extensions::Helpers::Lex if Legion::Extensions.const_defined?(:Helpers, false) &&
                                                          Legion::Extensions::Helpers.const_defined?(:Lex, false)

              def submit_relevance_input(content:, input_type:, context:, cognitive_effect: nil,
                                         processing_effort: nil, effect_type: nil, source_id: nil, **)
                input = engine.submit_input(
                  content:           content,
                  input_type:        input_type.to_sym,
                  context:           context.to_sym,
                  cognitive_effect:  cognitive_effect || Legion::Extensions::Agentic::Attention::RelevanceTheory::Helpers::Constants::DEFAULT_EFFECT,
                  processing_effort: processing_effort || Legion::Extensions::Agentic::Attention::RelevanceTheory::Helpers::Constants::DEFAULT_EFFORT,
                  effect_type:       (effect_type || :new_implication).to_sym,
                  source_id:         source_id
                )
                if input
                  log.debug { "action=submit_relevance_input relevance=#{input.normalized_relevance.round(3)}" }
                  { success: true, input: input.to_h }
                else
                  log.warn { 'action=submit_relevance_input status=skipped reason=invalid_input_or_effect_type' }
                  { success: false, reason: :invalid_input_or_effect_type }
                end
              end

              def assess_input_relevance(input_id:, **)
                result = engine.assess_relevance(input_id: input_id)
                if result[:success]
                  log.debug { "action=assess_input_relevance relevance=#{result[:relevance]}" }
                else
                  log.debug { "action=assess_input_relevance status=skipped reason=#{result[:reason]}" }
                end
                result
              end

              def strengthen_relevance(input_id:, amount: 0.1, **)
                result = engine.strengthen_input(input_id: input_id, amount: amount)
                if result[:success]
                  log.debug { "action=strengthen_relevance relevance=#{result[:relevance]}" }
                else
                  log.debug { "action=strengthen_relevance status=skipped reason=#{result[:reason]}" }
                end
                result
              end

              def weaken_relevance(input_id:, amount: 0.1, **)
                result = engine.weaken_input(input_id: input_id, amount: amount)
                if result[:success]
                  log.debug { "action=weaken_relevance relevance=#{result[:relevance]}" }
                else
                  log.debug { "action=weaken_relevance status=skipped reason=#{result[:reason]}" }
                end
                result
              end

              def worth_processing_report(**)
                inputs = engine.worth_processing
                log.debug { "action=worth_processing_report count=#{inputs.size}" }
                { success: true, inputs: inputs.map(&:to_h), count: inputs.size }
              end

              def most_relevant_inputs(limit: 5, **)
                inputs = engine.most_relevant(limit: limit)
                log.debug { "action=most_relevant_inputs count=#{inputs.size}" }
                { success: true, inputs: inputs.map(&:to_h), count: inputs.size }
              end

              def context_relevance_report(context:, **)
                score = engine.context_relevance(context: context.to_sym)
                log.debug { "action=context_relevance_report relevance=#{score.round(3)}" }
                { success: true, context: context, relevance: score.round(3) }
              end

              def attention_budget_report(**)
                budget = engine.attention_budget
                log.debug do
                  "action=attention_budget_report total=#{budget[:total_inputs]} filtered=#{budget[:filtered_out]} " \
                    "ratio=#{budget[:processing_ratio]}"
                end
                { success: true }.merge(budget)
              end

              def update_relevance_theory(**)
                engine.decay_all
                pruned = engine.prune_irrelevant
                log.debug { "action=update_relevance_theory pruned=#{pruned}" } if pruned.positive?
                { success: true, pruned: pruned }
              end

              def relevance_theory_stats(**)
                stats = engine.to_h
                log.debug { "action=relevance_theory_stats inputs=#{stats[:total_inputs]}" }
                { success: true }.merge(stats)
              end

              private

              def engine
                @engine ||= Legion::Extensions::Agentic::Attention::RelevanceTheory::Helpers::RelevanceEngine.new
              end
            end
          end
        end
      end
    end
  end
end
