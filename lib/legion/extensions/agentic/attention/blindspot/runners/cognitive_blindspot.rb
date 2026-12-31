# frozen_string_literal: true

require 'legion/logging'

module Legion
  module Extensions
    module Agentic
      module Attention
        module Blindspot
          module Runners
            module CognitiveBlindspot
              include Legion::Logging::Helper
              include Legion::Extensions::Helpers::Lex if defined?(Legion::Extensions::Helpers::Lex)

              def register_blindspot(domain:, discovered_by:, description:,
                                     severity: nil, **)
                sev = severity || Legion::Extensions::Agentic::Attention::Blindspot::Helpers::Constants::DEFAULT_SEVERITY
                spot = engine.register_blindspot(
                  domain:        domain,
                  discovered_by: discovered_by,
                  description:   description,
                  severity:      sev
                )
                if spot
                  log.info { "action=register_blindspot severity=#{spot.severity}" }
                else
                  log.warn { 'action=register_blindspot status=skipped reason=unknown_discovery_method' }
                  return { success: false, reason: :unknown_discovery_method }
                end
                { success: true }.merge(spot.to_h)
              end

              def acknowledge_blindspot(blindspot_id:, **)
                result = engine.acknowledge_blindspot(blindspot_id: blindspot_id)
                unless result[:found]
                  log.debug { 'action=acknowledge_blindspot status=skipped reason=not_found' }
                  return { success: false, error: 'blindspot not found' }
                end

                log.info { "action=acknowledge_blindspot status=#{result[:status]}" }
                { success: true }.merge(result)
              end

              def mitigate_blindspot(blindspot_id:, boost: nil, **)
                b = boost || Legion::Extensions::Agentic::Attention::Blindspot::Helpers::Constants::SEVERITY_BOOST
                result = engine.mitigate_blindspot(blindspot_id: blindspot_id, boost: b)
                unless result[:found]
                  log.debug { 'action=mitigate_blindspot status=skipped reason=not_found' }
                  return { success: false, error: 'blindspot not found' }
                end

                log.info { "action=mitigate_blindspot severity=#{result[:severity]}" }
                { success: true }.merge(result)
              end

              def resolve_blindspot(blindspot_id:, **)
                result = engine.resolve_blindspot(blindspot_id: blindspot_id)
                unless result[:found]
                  log.debug { 'action=resolve_blindspot status=skipped reason=not_found' }
                  return { success: false, error: 'blindspot not found' }
                end

                log.info { "action=resolve_blindspot status=#{result[:status]}" }
                { success: true }.merge(result)
              end

              def set_knowledge_boundary(domain:, confidence: 0.5, coverage_estimate: 0.5, **)
                boundary = engine.set_boundary(
                  domain:            domain,
                  confidence:        confidence,
                  coverage_estimate: coverage_estimate
                )
                log.debug do
                  "action=set_knowledge_boundary confidence=#{boundary.confidence} " \
                    "coverage=#{boundary.coverage_estimate}"
                end
                { success: true }.merge(boundary.to_h)
              end

              def detect_boundary_gap(domain:, error_occurred: false, **)
                result = engine.detect_boundary_gap(domain: domain, error_occurred: error_occurred)
                log.debug { "action=detect_boundary_gap gap=#{result[:gap_detected]} boundary=#{!result.key?(:reason)}" }
                { success: true }.merge(result)
              end

              def active_blindspots_report(**)
                spots = engine.active_blindspots
                log.debug { "action=active_blindspots_report count=#{spots.size}" }
                { success: true, count: spots.size, blindspots: spots.map(&:to_h) }
              end

              def most_severe_report(limit: 5, **)
                spots = engine.most_severe(limit: limit)
                log.debug { "action=most_severe_report count=#{spots.size}" }
                { success: true, limit: limit, blindspots: spots.map(&:to_h) }
              end

              def mitigation_strategies_report(domain: nil, **)
                strategies = engine.mitigation_strategies(domain: domain)
                log.debug { "action=mitigation_strategies_report count=#{strategies.size}" }
                { success: true, count: strategies.size, strategies: strategies }
              end

              def coverage_report(**)
                boundaries = engine.coverage_report
                log.debug { "action=coverage_report boundaries=#{boundaries.size}" }
                { success: true, count: boundaries.size, boundaries: boundaries }
              end

              def johari_report(**)
                report = engine.johari_report
                log.debug { "action=johari_report blindspots=#{report[:total_blindspots]}" }
                report
              end

              def awareness_score_report(**)
                score = engine.awareness_score
                log.debug { "action=awareness_score_report score=#{score.round(3)}" }
                {
                  success:         true,
                  awareness_score: score.round(10),
                  awareness_label: engine.awareness_label,
                  awareness_gap:   engine.awareness_gap
                }
              end

              def blindspot_stats(**)
                stats = engine.to_h
                log.debug { "action=blindspot_stats blindspots=#{stats[:total_blindspots]} awareness=#{stats[:awareness_score]}" }
                stats
              end
            end
          end
        end
      end
    end
  end
end
