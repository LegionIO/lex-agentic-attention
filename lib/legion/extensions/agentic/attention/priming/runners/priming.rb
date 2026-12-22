# frozen_string_literal: true

require 'legion/logging'
require 'legion/extensions/agentic/attention/settings'
require 'legion/extensions/agentic/attention/priming/helpers/concept_node'
require 'legion/extensions/agentic/attention/priming/helpers/activation_network'

module Legion
  module Extensions
    module Agentic
      module Attention
        module Priming
          module Runners
            module Priming
              extend self

              include Legion::Logging::Helper

              def prime_concept(name:, boost: nil, source: nil, spread: Legion::Extensions::Agentic::Attention.settings[:priming][:spread], **)
                boost = Legion::Extensions::Agentic::Attention.settings[:priming][:prime_boost] if boost.nil?
                network.add_concept(name: name)
                concept = network.prime(name, boost: boost, source: source, spread: spread)
                return { success: false, reason: :not_found } unless concept

                log.debug("[priming] primed #{name} activation=#{concept.activation.round(4)} spread=#{spread}")
                { success: true, concept: concept.to_h, active_primes: network.active_prime_count }
              end

              def add_concept(name:, domain: Legion::Extensions::Agentic::Attention.settings[:priming][:default_domain].to_sym, **)
                concept = network.add_concept(name: name, domain: domain)
                return { success: false, reason: :capacity_full } unless concept

                { success: true, concept: concept.to_h }
              end

              def link_concepts(name_a:, name_b:, strength: nil, **)
                strength = Legion::Extensions::Agentic::Attention.settings[:priming][:default_association_strength] if strength.nil?
                linked = network.link(name_a, name_b, strength: strength)
                return { success: false, reason: :capacity_full } if linked == false

                log.debug("[priming] linked #{name_a} <-> #{name_b} strength=#{strength}")
                { success: true, name_a: name_a, name_b: name_b, strength: strength }
              end

              def update_priming(**)
                network.decay_all
                primed = network.primed_concepts
                log.debug("[priming] tick: concepts=#{network.concept_count} active=#{primed.size}")
                { success: true, active_primes: primed.size, concept_count: network.concept_count }
              end

              def check_primed(name:, **)
                activation = network.activation_for(name)
                concept = network.concepts[name]
                {
                  success:    true,
                  name:       name,
                  activation: activation.round(4),
                  primed:     concept ? concept.primed? : false,
                  source:     concept&.prime_source
                }
              end

              def primed_concepts(domain: nil, **)
                concepts = domain ? network.primed_in_domain(domain) : network.primed_concepts
                {
                  success:  true,
                  concepts: concepts.map { |c| { name: c.name, activation: c.activation.round(4), domain: c.domain } },
                  count:    concepts.size
                }
              end

              def strongest_primes(count: Legion::Extensions::Agentic::Attention.settings[:priming][:strongest_limit], **)
                top = network.strongest_primes(count)
                {
                  success: true,
                  primes:  top.map { |c| { name: c.name, activation: c.activation.round(4), domain: c.domain } },
                  count:   top.size
                }
              end

              def neighbors_for(name:, **)
                nbrs = network.neighbors(name)
                {
                  success:   true,
                  name:      name,
                  neighbors: nbrs.map { |c| { name: c.name, activation: c.activation.round(4), primed: c.primed? } },
                  count:     nbrs.size
                }
              end

              def priming_stats(**)
                { success: true, stats: network.to_h }
              end

              private

              def network(**)
                @network ||= Legion::Extensions::Agentic::Attention::Priming::Helpers::ActivationNetwork.new
              end
            end
          end
        end
      end
    end
  end
end
