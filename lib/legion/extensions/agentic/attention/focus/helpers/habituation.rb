# frozen_string_literal: true

require 'legion/extensions/agentic/attention/helpers/focus_settings'

module Legion
  module Extensions
    module Agentic
      module Attention
        module Focus
          module Helpers
            class Habituation
              def initialize
                @domain_exposure = Hash.new(0.0)
                @domain_last_seen = {}
              end

              def record(domain, policy: Legion::Extensions::Agentic::Attention::Helpers::FocusSettings.current, **)
                domain = domain.to_sym
                @domain_exposure[domain] = [
                  @domain_exposure[domain] + policy[:habituation_rate],
                  policy[:habituation_ceiling]
                ].min
                @domain_last_seen[domain] = Time.now.utc
              end

              def level(domain)
                domain = domain.to_sym
                @domain_exposure[domain]
              end

              def apply_novelty_reset(domain, policy: Legion::Extensions::Agentic::Attention::Helpers::FocusSettings.current,
                                      novelty: policy[:default_novelty], **)
                domain = domain.to_sym
                return unless novelty > policy[:novelty_reset_threshold]

                reduction = (novelty - policy[:novelty_reset_threshold]) * policy[:novelty_reset_factor]
                @domain_exposure[domain] = [@domain_exposure[domain] - reduction, 0.0].max
              end

              def decay_all(policy: Legion::Extensions::Agentic::Attention::Helpers::FocusSettings.current, **)
                @domain_exposure.each_key do |domain|
                  @domain_exposure[domain] = [
                    @domain_exposure[domain] - policy[:habituation_decay],
                    0.0
                  ].max
                end

                @domain_exposure.delete_if { |_, v| v <= 0.0 }
              end

              def stats
                @domain_exposure.transform_values { |v| v.round(3) }
              end

              def habituated_domains(policy: Legion::Extensions::Agentic::Attention::Helpers::FocusSettings.current, threshold: policy[:habituated_threshold],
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
