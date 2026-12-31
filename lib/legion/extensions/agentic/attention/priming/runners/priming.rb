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
                unless concept
                  log.warn { 'action=prime_concept status=skipped reason=not_found' }
                  return { success: false, reason: :not_found }
                end

                log.debug do
                  "action=prime_concept activation=#{concept.activation.round(4)} " \
                    "active=#{network.active_prime_count}"
                end
                { success: true, concept: concept.to_h, active_primes: network.active_prime_count }
              end

              def add_concept(name:, domain: Legion::Extensions::Agentic::Attention.settings[:priming][:default_domain].to_sym, **)
                concept = network.add_concept(name: name, domain: domain)
                unless concept
                  log.warn { 'action=add_concept status=skipped reason=capacity_full' }
                  return { success: false, reason: :capacity_full }
                end

                log.debug { "action=add_concept concepts=#{network.concept_count}" }
                { success: true, concept: concept.to_h }
              end

              def link_concepts(name_a:, name_b:, strength: nil, **)
                strength = Legion::Extensions::Agentic::Attention.settings[:priming][:default_association_strength] if strength.nil?
                linked = network.link(name_a, name_b, strength: strength)
                if linked == false
                  log.warn { 'action=link_concepts status=skipped reason=capacity_full' }
                  return { success: false, reason: :capacity_full }
                end

                log.debug { "action=link_concepts strength=#{strength}" }
                { success: true, name_a: name_a, name_b: name_b, strength: strength }
              end

              def update_priming(**)
                network.decay_all
                primed = network.primed_concepts
                log.debug { "action=update_priming concepts=#{network.concept_count} active=#{primed.size}" } if network.concept_count.positive?
                { success: true, active_primes: primed.size, concept_count: network.concept_count }
              end

              def check_primed(name:, **)
                activation = network.activation_for(name)
                concept = network.concepts[name]
                log.debug { "action=check_primed found=#{!concept.nil?} activation=#{activation.round(4)}" }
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
                log.debug { "action=primed_concepts count=#{concepts.size}" }
                {
                  success:  true,
                  concepts: concepts.map { |c| { name: c.name, activation: c.activation.round(4), domain: c.domain } },
                  count:    concepts.size
                }
              end

              def strongest_primes(count: Legion::Extensions::Agentic::Attention.settings[:priming][:strongest_limit], **)
                top = network.strongest_primes(count)
                log.debug { "action=strongest_primes count=#{top.size}" }
                {
                  success: true,
                  primes:  top.map { |c| { name: c.name, activation: c.activation.round(4), domain: c.domain } },
                  count:   top.size
                }
              end

              def neighbors_for(name:, **)
                nbrs = network.neighbors(name)
                log.debug { "action=neighbors_for count=#{nbrs.size}" }
                {
                  success:   true,
                  name:      name,
                  neighbors: nbrs.map { |c| { name: c.name, activation: c.activation.round(4), primed: c.primed? } },
                  count:     nbrs.size
                }
              end

              def priming_stats(**)
                log.debug { "action=priming_stats concepts=#{network.concept_count}" }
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
