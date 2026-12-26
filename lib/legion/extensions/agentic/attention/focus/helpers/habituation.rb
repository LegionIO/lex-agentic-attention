# frozen_string_literal: true

require 'legion/extensions/agentic/attention/settings'

module Legion
  module Extensions
    module Agentic
      module Attention
        module Focus
          module Helpers
            class Habituation
              def self.prior_counts(domain_counts:, **)
                raise ArgumentError, 'domain_counts must be a hash' unless domain_counts.is_a?(Hash)

                domain_counts.each_with_object({}) do |(domain, count), prior|
                  unless (domain.is_a?(String) || domain.is_a?(Symbol)) && domain.to_s.valid_encoding? && !domain.to_s.strip.empty?
                    raise ArgumentError, 'domain_counts keys must be nonempty domain names'
                  end
                  raise ArgumentError, 'domain_counts repeats a domain' if prior.key?(domain.to_s)
                  raise ArgumentError, 'domain_counts must contain nonnegative integers' unless count.is_a?(Integer) && count >= 0

                  prior[domain.to_s] = count
                end
              end

              # Each prior observation contributes its net exposure after
              # decay. The current signal contributes once before decay.
              def self.measured_level(count:, novelty:, focus:, **)
                rate = focus[:habituation_rate]
                net = rate - focus[:habituation_decay]
                prior = net.positive? ? count * net : 0.0
                level = [prior + rate, focus[:habituation_ceiling]].min
                novelty_adjusted(level: level, novelty: novelty, focus: focus)
              end

              def self.novelty_adjusted(level:, novelty:, focus:, **)
                reduction = [novelty - focus[:novelty_reset_threshold], 0.0].max * focus[:novelty_reset_factor]
                [level - reduction, 0.0].max
              end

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

                @domain_exposure[domain] = self.class.novelty_adjusted(level: @domain_exposure[domain], novelty: novelty, focus: focus)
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
