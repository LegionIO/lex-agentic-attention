# frozen_string_literal: true

require 'legion/extensions/agentic/attention/settings'
require 'legion/extensions/agentic/attention/priming/helpers/concept_node'

module Legion
  module Extensions
    module Agentic
      module Attention
        module Priming
          module Helpers
            class ActivationNetwork
              attr_reader :concepts

              def initialize(**)
                @concepts = {}
              end

              def add_concept(name:, domain: Legion::Extensions::Agentic::Attention.settings[:priming][:default_domain].to_sym, **)
                limit = Legion::Extensions::Agentic::Attention.settings[:priming][:max_concepts]
                raise ArgumentError, 'priming.max_concepts must be a nonnegative integer' unless limit.is_a?(Integer) && limit >= 0

                @concepts[name] ||= Legion::Extensions::Agentic::Attention::Priming::Helpers::ConceptNode.new(name: name, domain: domain)
                trim_concepts!(limit: limit)
                @concepts[name]
              end

              def link(name_a, name_b, strength: Legion::Extensions::Agentic::Attention.settings[:priming][:default_association_strength], **)
                add_concept(name: name_a)
                add_concept(name: name_b)
                return false unless @concepts.key?(name_a) && @concepts.key?(name_b)

                [[name_a, name_b], [name_b, name_a]].each do |source, target|
                  node = @concepts[source]
                  previous = node.associated_names
                  node.associate(target, strength: strength)
                  (previous - node.associated_names).each { |removed| @concepts[removed]&.associations&.delete(source) }
                end
                return true if @concepts[name_a].associations.key?(name_b) && @concepts[name_b].associations.key?(name_a)

                # A new edge can lose to a stronger existing association at either end.
                @concepts[name_a].associations.delete(name_b)
                @concepts[name_b].associations.delete(name_a)
                false
              end

              def prime(name, boost: Legion::Extensions::Agentic::Attention.settings[:priming][:prime_boost], source: nil,
                        spread: Legion::Extensions::Agentic::Attention.settings[:priming][:spread], **)
                concept = @concepts[name]
                return nil unless concept

                concept.prime(boost: boost, source: source)
                spread_activation(name, boost) if spread
                concept
              end

              def activation_for(name)
                concept = @concepts[name]
                concept ? concept.activation : 0.0
              end

              def primed_concepts
                @concepts.values.select(&:primed?)
              end

              def primed_in_domain(domain)
                @concepts.values.select { |c| c.domain == domain && c.primed? }
              end

              def decay_all
                @concepts.each_value do |concept|
                  concept.decay_activation
                  concept.decay_associations
                end
              end

              def neighbors(name)
                concept = @concepts[name]
                return [] unless concept

                concept.associated_names.filter_map { |n| @concepts[n] }
              end

              def concept_count
                @concepts.size
              end

              def active_prime_count
                primed_concepts.size
              end

              def strongest_primes(count = Legion::Extensions::Agentic::Attention.settings[:priming][:strongest_limit], **)
                primed_concepts.sort_by { |c| -c.activation }.first(count)
              end

              def to_h
                {
                  concept_count:   @concepts.size,
                  active_primes:   active_prime_count,
                  primed_concepts: primed_concepts.map { |c| { name: c.name, activation: c.activation.round(4) } },
                  domains:         @concepts.values.map(&:domain).uniq
                }
              end

              private

              def spread_activation(source_name, initial_boost)
                priming = Legion::Extensions::Agentic::Attention.settings[:priming]
                visited = Set.new([source_name])
                queue = [[source_name, initial_boost, 0]]

                # Each concept enters the queue at most once.
                @concepts.size.times do
                  break if queue.empty?

                  current_name, current_boost, depth = queue.shift
                  next if depth >= priming[:max_spread_hops]

                  concept = @concepts[current_name]
                  next unless concept

                  concept.associated_names.each do |neighbor_name|
                    next if visited.include?(neighbor_name)

                    visited.add(neighbor_name)
                    neighbor = @concepts[neighbor_name]
                    next unless neighbor

                    strength = concept.association_strength(neighbor_name)
                    spread_boost = current_boost * priming[:spread_factor] * strength
                    next if spread_boost < priming[:prime_threshold]

                    neighbor.prime(boost: spread_boost, source: source_name)
                    concept.strengthen_association(neighbor_name)
                    queue << [neighbor_name, spread_boost, depth + 1]
                  end
                end
              end

              def trim_concepts!(limit:)
                overflow = @concepts.size - limit
                return unless overflow.positive?

                removed = @concepts.min_by(overflow) { |_, concept| concept.activation }.map(&:first)
                removed.each { |name| @concepts.delete(name) }
                @concepts.each_value { |concept| removed.each { |name| concept.associations.delete(name) } }
              end
            end
          end
        end
      end
    end
  end
end
