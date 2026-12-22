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
              extend self

              include Legion::Logging::Helper

              def filter_signals(signals: [], active_wonders: [], domain_counts: nil, **)
                unless domain_counts.nil?
                  counts = Legion::Extensions::Agentic::Attention::Focus::Helpers::Habituation.prior_counts(domain_counts: domain_counts)
                end
                return { success: true, filtered: [], spotlight: 0, peripheral: 0, background: 0, dropped: 0 } if signals.empty?

                focus = Legion::Extensions::Agentic::Attention.settings[:focus]
                Legion::Extensions::Agentic::Attention::Focus::Helpers::Focus.validate!(focus: focus)
                unique = Legion::Extensions::Agentic::Attention::Focus::Helpers::Focus.deduplicate(signals: signals)
                scored = score_all(signals: unique, active_wonders: active_wonders, focus: focus, counts: counts)
                categorized = categorize(scored_signals: scored, capacity: focus[:capacity])

                habituation_model.decay_all(focus: focus) if counts.nil?

                log.debug do
                  "action=filter_signals input=#{signals.size} duplicates=#{signals.size - unique.size} scoped=#{!counts.nil?} " \
                    "spotlight=#{categorized[:spotlight].size} peripheral=#{categorized[:peripheral].size} " \
                    "background=#{categorized[:background].size} dropped=#{categorized[:dropped]}"
                end
                {
                  success:    true,
                  filtered:   categorized[:spotlight] + categorized[:peripheral],
                  spotlight:  categorized[:spotlight].size,
                  peripheral: categorized[:peripheral].size,
                  background: categorized[:background].size,
                  dropped:    categorized[:dropped]
                }
              end

              def attention_status(**)
                focus = Legion::Extensions::Agentic::Attention.settings[:focus]
                Legion::Extensions::Agentic::Attention::Focus::Helpers::Focus.validate!(focus: focus)
                log.debug { "action=attention_status focused=#{focus_manager.manual_focus.size} capacity=#{focus[:capacity]}" }
                {
                  success:            true,
                  manual_focus:       focus_manager.manual_focus,
                  habituated_domains: habituation_model.habituated_domains(focus: focus),
                  habituation_stats:  habituation_model.stats,
                  capacity:           focus[:capacity],
                  focus_count:        focus_manager.manual_focus.size
                }
              end

              def focus_on(domain:, reason: nil, **)
                result = focus_manager.focus_on(domain: domain, reason: reason)
                case result
                when :capacity_full
                  log.warn { 'action=focus_on status=capacity_full setting=focus.max_manual_focus' }
                when :focused
                  log.info { "action=focus_on status=focused count=#{focus_manager.manual_focus.size}" }
                else
                  log.debug { "action=focus_on status=#{result}" }
                end
                { success: result != :capacity_full, status: result, domain: domain }
              end

              def release_focus(domain:, **)
                result = focus_manager.release(domain: domain)
                if result == :released
                  log.info { "action=release_focus status=released count=#{focus_manager.manual_focus.size}" }
                else
                  log.debug { "action=release_focus status=#{result}" }
                end
                { success: result == :released, status: result, domain: domain }
              end

              def habituation_stats(**)
                focus = Legion::Extensions::Agentic::Attention.settings[:focus]
                Legion::Extensions::Agentic::Attention::Focus::Helpers::Focus.validate!(focus: focus)
                domains = habituation_model.stats
                log.debug { "action=habituation_stats domains=#{domains.size}" }
                { success: true, domains: domains, habituated: habituation_model.habituated_domains(focus: focus) }
              end

              private

              def focus_manager
                @focus_manager ||= Legion::Extensions::Agentic::Attention::Focus::Helpers::FocusManager.new
              end

              def habituation_model
                @habituation_model ||= Legion::Extensions::Agentic::Attention::Focus::Helpers::Habituation.new
              end

              def score_all(signals:, active_wonders:, focus:, counts:, **)
                # Scoped calls only use the caller's active agenda. A manual
                # focus held by the receiver belongs to its standalone history.
                manager = counts.nil? ? focus_manager : Legion::Extensions::Agentic::Attention::Focus::Helpers::FocusManager.new
                signals.map do |signal|
                  domain = Legion::Extensions::Agentic::Attention::Focus::Helpers::Focus.extract_domain(signal: signal)
                  novelty = Legion::Extensions::Agentic::Attention::Focus::Helpers::Focus.extract_novelty(signal: signal, focus: focus)
                  goal_rel = manager.goal_relevance(signal: signal, active_wonders: active_wonders, focus: focus)
                  hab_level = if counts.nil?
                                habituation_model.record(domain: domain, focus: focus)
                                habituation_model.apply_novelty_reset(domain: domain, novelty: novelty, focus: focus)
                                habituation_model.level(domain: domain)
                              else
                                Legion::Extensions::Agentic::Attention::Focus::Helpers::Habituation.measured_level(
                                  count: counts.fetch(domain.to_s, 0), novelty: novelty, focus: focus
                                )
                              end
                  score = Legion::Extensions::Agentic::Attention::Focus::Helpers::Focus.score_signal(
                    signal: signal, habituation_level: hab_level, goal_relevance: goal_rel, focus: focus
                  )
                  tier = Legion::Extensions::Agentic::Attention::Focus::Helpers::Focus.attention_tier(
                    score: score, source_type: signal[:source_type], focus: focus
                  )

                  Legion::Extensions::Agentic::Attention::Focus::Helpers::Focus.tag_signal(
                    signal: signal, attention_score: score, attention_tier: tier
                  )
                end
              end

              def categorize(scored_signals:, capacity:, **)
                result = { spotlight: [], peripheral: [], background: [], dropped: 0 }

                scored_signals.each do |signal|
                  case signal[:attention_tier]
                  when :spotlight  then result[:spotlight] << signal
                  when :peripheral then result[:peripheral] << signal
                  when :background then result[:background] << signal
                  else result[:dropped] += 1
                  end
                end

                enforce_capacity(categorized: result, capacity: capacity)
              end

              def enforce_capacity(categorized:, capacity:, **)
                spotlight = categorized[:spotlight]
                spotlight.sort_by!.with_index { |signal, index| [-signal[:attention_score], index] }
                overflow = spotlight.slice!([capacity, spotlight.size].min..)
                overflow.each { |signal| signal[:attention_tier] = :peripheral }
                categorized[:peripheral].concat(overflow)
                categorized[:peripheral].sort_by!.with_index { |signal, index| [-signal[:attention_score], index] }

                categorized
              end
            end
          end
        end
      end
    end
  end
end
