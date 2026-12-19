# frozen_string_literal: true

require 'legion/logging'
require 'legion/extensions/agentic/attention/focus/helpers/focus'
require 'legion/extensions/agentic/attention/focus/helpers/focus_manager'
require 'legion/extensions/agentic/attention/focus/helpers/habituation'

module Legion
  module Extensions
    module Agentic
      module Attention
        module Focus
          module Runners
            module Attention
              # Standalone clients load the runner without the optional LegionIO host.
              include Legion::Logging::Helper
              include Legion::Extensions::Helpers::Lex if Legion::Extensions.const_defined?(:Helpers, false) &&
                                                          Legion::Extensions::Helpers.const_defined?(:Lex, false)

              def filter_signals(signals: [], active_wonders: [], **)
                return { filtered: [], spotlight: 0, peripheral: 0, background: 0, dropped: 0 } if signals.empty?

                policy = Legion::Extensions::Agentic::Attention::Helpers::FocusSettings.current
                unique = Legion::Extensions::Agentic::Attention::Focus::Helpers::Focus.deduplicate(signals: signals)
                scored = score_all(unique, active_wonders, policy: policy)
                categorized = categorize(scored, capacity: policy[:capacity])

                habituation_model.decay_all(policy: policy)

                log.debug("[attention] filtered #{signals.size}->#{categorized[:spotlight].size + categorized[:peripheral].size} " \
                          "(spotlight=#{categorized[:spotlight].size} peripheral=#{categorized[:peripheral].size} " \
                          "background=#{categorized[:background].size} dropped=#{categorized[:dropped]})")

                {
                  filtered:   categorized[:spotlight] + categorized[:peripheral],
                  spotlight:  categorized[:spotlight].size,
                  peripheral: categorized[:peripheral].size,
                  background: categorized[:background].size,
                  dropped:    categorized[:dropped]
                }
              end

              def attention_status(**)
                policy = Legion::Extensions::Agentic::Attention::Helpers::FocusSettings.current
                {
                  manual_focus:       focus_manager.manual_focus,
                  habituated_domains: habituation_model.habituated_domains(policy: policy),
                  habituation_stats:  habituation_model.stats,
                  capacity:           policy[:capacity],
                  focus_count:        focus_manager.manual_focus.size
                }
              end

              def focus_on(domain:, reason: nil, **)
                result = focus_manager.focus_on(domain, reason: reason)
                log.info("[attention] focus_on #{domain}: #{result}")
                { status: result, domain: domain }
              end

              def release_focus(domain:, **)
                result = focus_manager.release(domain)
                log.info("[attention] release_focus #{domain}: #{result}")
                { status: result, domain: domain }
              end

              def habituation_stats(**)
                { domains: habituation_model.stats, habituated: habituation_model.habituated_domains }
              end

              private

              def focus_manager
                @focus_manager ||= Legion::Extensions::Agentic::Attention::Focus::Helpers::FocusManager.new
              end

              def habituation_model
                @habituation_model ||= Legion::Extensions::Agentic::Attention::Focus::Helpers::Habituation.new
              end

              def score_all(signals, active_wonders, policy:)
                signals.map do |signal|
                  domain = Legion::Extensions::Agentic::Attention::Focus::Helpers::Focus.extract_domain(signal: signal)
                  habituation_model.record(domain, policy: policy)

                  novelty = Legion::Extensions::Agentic::Attention::Focus::Helpers::Focus.extract_novelty(signal: signal, policy: policy)
                  habituation_model.apply_novelty_reset(domain, novelty: novelty, policy: policy)

                  goal_rel = focus_manager.goal_relevance(signal: signal, active_wonders: active_wonders, policy: policy)
                  hab_level = habituation_model.level(domain)
                  score = Legion::Extensions::Agentic::Attention::Focus::Helpers::Focus.score_signal(
                    signal: signal, habituation_level: hab_level, goal_relevance: goal_rel, policy: policy
                  )
                  tier = Legion::Extensions::Agentic::Attention::Focus::Helpers::Focus.attention_tier(
                    score: score, source_type: signal[:source_type], policy: policy
                  )

                  Legion::Extensions::Agentic::Attention::Focus::Helpers::Focus.tag_signal(
                    signal: signal, attention_score: score, attention_tier: tier
                  )
                end
              end

              def categorize(scored_signals, capacity:)
                result = { spotlight: [], peripheral: [], background: [], dropped: 0 }

                scored_signals.each do |signal|
                  case signal[:attention_tier]
                  when :spotlight  then result[:spotlight] << signal
                  when :peripheral then result[:peripheral] << signal
                  when :background then result[:background] << signal
                  else result[:dropped] += 1
                  end
                end

                enforce_capacity(result, capacity: capacity)
              end

              def enforce_capacity(categorized, capacity:)
                spotlight = categorized[:spotlight]
                spotlight.sort_by! { |signal| -(signal[:attention_score] || 0) }
                overflow = spotlight.slice!([capacity, spotlight.size].min..)
                overflow.each { |signal| signal[:attention_tier] = :peripheral }
                categorized[:peripheral].concat(overflow)
                categorized[:peripheral].sort_by! { |signal| -(signal[:attention_score] || 0) }

                categorized
              end
            end
          end
        end
      end
    end
  end
end
