# frozen_string_literal: true

require 'legion/extensions/agentic/attention/settings'

module Legion
  module Extensions
    module Agentic
      module Attention
        module Focus
          module Helpers
            class Habituation
              def initialize(**)
                @domain_exposure = Hash.new(0.0)
              end

              def record(domain:, focus: Legion::Extensions::Agentic::Attention.settings[:focus], **)
                domain = domain.to_sym
                @domain_exposure[domain] = [
                  @domain_exposure[domain] + focus[:habituation_rate],
                  focus[:habituation_ceiling]
                ].min
              end

              def level(domain:, **)
                domain = domain.to_sym
                @domain_exposure[domain]
              end

              def apply_novelty_reset(domain:, focus: Legion::Extensions::Agentic::Attention.settings[:focus],
                                      novelty: focus[:default_novelty], **)
                domain = domain.to_sym
                return unless novelty > focus[:novelty_reset_threshold]

                reduction = (novelty - focus[:novelty_reset_threshold]) * focus[:novelty_reset_factor]
                @domain_exposure[domain] = [@domain_exposure[domain] - reduction, 0.0].max
              end

              def decay_all(focus: Legion::Extensions::Agentic::Attention.settings[:focus], **)
                @domain_exposure.each_key do |domain|
                  @domain_exposure[domain] = [
                    @domain_exposure[domain] - focus[:habituation_decay],
                    0.0
                  ].max
                end

                @domain_exposure.delete_if { |_, v| v <= 0.0 }
              end

              def stats(**)
                @domain_exposure.transform_values { |v| v.round(3) }
              end

              def habituated_domains(focus: Legion::Extensions::Agentic::Attention.settings[:focus], threshold: focus[:habituated_threshold],
                                     **)
                @domain_exposure.select { |_, v| v >= threshold }.keys
              end
            end
          end
        end
      end
    end
  end
end
