# frozen_string_literal: true

require 'legion/extensions/agentic/attention/settings'

module Legion
  module Extensions
    module Agentic
      module Attention
        module Priming
          module Helpers
            class ConceptNode
              attr_reader :name, :domain, :associations
              attr_accessor :activation, :prime_source

              def initialize(name:, domain: Legion::Extensions::Agentic::Attention.settings[:priming][:default_domain].to_sym, **)
                @name         = name
                @domain       = domain
                @activation   = 0.0
                @prime_source = nil
                @associations = {}
              end

              def primed?
                @activation >= Legion::Extensions::Agentic::Attention.settings[:priming][:prime_threshold]
              end

              def associate(other_name, strength: Legion::Extensions::Agentic::Attention.settings[:priming][:default_association_strength], **)
                priming = Legion::Extensions::Agentic::Attention.settings[:priming]
                limit = priming[:max_associations]
                raise ArgumentError, 'priming.max_associations must be a nonnegative integer' unless limit.is_a?(Integer) && limit >= 0

                @associations[other_name] = strength.clamp(priming[:association_floor], priming[:association_ceiling])
                trim_associations!(limit: limit)
              end

              def strengthen_association(other_name)
                return unless @associations.key?(other_name)

                priming = Legion::Extensions::Agentic::Attention.settings[:priming]
                @associations[other_name] = [
                  @associations[other_name] + priming[:association_strengthen],
                  priming[:association_ceiling]
                ].min
              end

              def decay_associations
                priming = Legion::Extensions::Agentic::Attention.settings[:priming]
                @associations.each_key do |key|
                  @associations[key] = [
                    @associations[key] - priming[:association_decay],
                    priming[:association_floor]
                  ].max
                end
              end

              def decay_activation
                @activation = [@activation - Legion::Extensions::Agentic::Attention.settings[:priming][:prime_decay], 0.0].max
                @prime_source = nil unless primed?
              end

              def prime(boost: Legion::Extensions::Agentic::Attention.settings[:priming][:prime_boost], source: nil, **)
                @activation = [@activation + boost, 1.0].min
                @prime_source = source
              end

              def association_strength(other_name)
                @associations[other_name] || 0.0
              end

              def associated_names
                @associations.keys
              end

              def to_h
                {
                  name:         @name,
                  domain:       @domain,
                  activation:   @activation.round(4),
                  primed:       primed?,
                  prime_source: @prime_source,
                  associations: @associations.transform_values { |v| v.round(4) }
                }
              end

              private

              def trim_associations!(limit:)
                overflow = @associations.size - limit
                return unless overflow.positive?

                @associations.min_by(overflow) { |_, strength| strength }.map(&:first).each { |name| @associations.delete(name) }
              end
            end
          end
        end
      end
    end
  end
end
