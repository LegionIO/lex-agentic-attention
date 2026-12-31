# frozen_string_literal: true

require 'legion/logging'

module Legion
  module Extensions
    module Agentic
      module Attention
        module LatentInhibition
          module Runners
            module LatentInhibition
              include Legion::Logging::Helper
              include Legion::Extensions::Helpers::Lex if Legion::Extensions.const_defined?(:Helpers, false) &&
                                                          Legion::Extensions::Helpers.const_defined?(:Lex, false)

              def expose(label:, engine: nil, **)
                eng = engine || default_engine
                result = eng.expose_stimulus(label: label)

                log.debug do
                  "action=expose exposures=#{result[:exposure_count]} inhibition=#{result[:inhibition_score].round(4)} " \
                    "novel=#{result[:novel]}"
                end
                result
              end

              def associate(label:, outcome:, engine: nil, **)
                eng = engine || default_engine
                result = eng.attempt_association(label: label, outcome: outcome)

                log.debug { "action=associate effectiveness=#{result[:effectiveness].round(4)} blocked=#{result[:blocked]}" }
                result
              end

              def disinhibit(label:, intensity: 1.0, engine: nil, **)
                eng = engine || default_engine
                result = eng.disinhibit(label: label, intensity: intensity)

                if result[:status] == :not_found
                  log.debug { 'action=disinhibit status=skipped reason=not_found' }
                else
                  log.debug { "action=disinhibit reduction=#{result[:reduction]}" }
                end
                result
              end

              def novel_stimuli(engine: nil, **)
                eng = engine || default_engine
                stimuli = eng.novel_stimuli

                log.debug { "action=novel_stimuli count=#{stimuli.size}" }
                { stimuli: stimuli, count: stimuli.size }
              end

              def most_inhibited(limit: 10, engine: nil, **)
                eng = engine || default_engine
                stimuli = eng.most_inhibited(limit: limit)

                log.debug { "action=most_inhibited count=#{stimuli.size}" }
                { stimuli: stimuli, count: stimuli.size }
              end

              def inhibition_report(engine: nil, **)
                eng = engine || default_engine
                report = eng.inhibition_report

                log.debug do
                  "action=inhibition_report total=#{report[:total_stimuli]} novel=#{report[:novel_count]} " \
                    "mean=#{report[:mean_inhibition]&.round(4)}"
                end
                report
              end

              private

              def default_engine
                @default_engine ||= Legion::Extensions::Agentic::Attention::LatentInhibition::Helpers::InhibitionEngine.new
              end
            end
          end
        end
      end
    end
  end
end
