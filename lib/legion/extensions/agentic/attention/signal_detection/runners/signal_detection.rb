# frozen_string_literal: true

require 'legion/logging'

module Legion
  module Extensions
    module Agentic
      module Attention
        module SignalDetection
          module Runners
            module SignalDetection
              include Legion::Logging::Helper
              include Legion::Extensions::Helpers::Lex if Legion::Extensions.const_defined?(:Helpers, false) &&
                                                          Legion::Extensions::Helpers.const_defined?(:Lex, false)

              def create_detector(domain:, **)
                detector = detection_engine.create_detector(domain: domain)
                log.info { "action=create_detector count=#{detection_engine.count}" }
                { created: true, detector_id: detector.id, domain: domain }
              rescue ArgumentError => e
                handle_exception(e, level: :warn, operation: :create_detector)
                { created: false, reason: e.message }
              end

              def record_detection_trial(detector_id:, signal_present:, responded_present:, **)
                result = detection_engine.record_trial(
                  detector_id:       detector_id,
                  signal_present:    signal_present,
                  responded_present: responded_present
                )
                log.debug { "action=record_detection_trial outcome=#{result[:outcome]} trials=#{result[:trial_count]}" }
                result
              rescue KeyError => e
                handle_exception(e, level: :warn, operation: :record_detection_trial)
                { recorded: false, reason: :not_found }
              end

              def compute_detector_sensitivity(detector_id:, **)
                result = detection_engine.compute_sensitivity(detector_id: detector_id)
                log.debug do
                  "action=compute_detector_sensitivity d_prime=#{result[:d_prime].round(3)} " \
                    "label=#{result[:sensitivity_label]}"
                end
                result
              rescue KeyError => e
                handle_exception(e, level: :warn, operation: :compute_detector_sensitivity)
                { found: false, reason: :not_found }
              end

              def adjust_detector_bias(detector_id:, amount:, **)
                result = detection_engine.adjust_bias(detector_id: detector_id, amount: amount)
                log.debug { "action=adjust_detector_bias criterion=#{result[:criterion].round(3)} label=#{result[:bias_label]}" }
                result
              rescue KeyError => e
                handle_exception(e, level: :warn, operation: :adjust_detector_bias)
                { adjusted: false, reason: :not_found }
              end

              def best_detectors(limit: 5, **)
                detectors = detection_engine.best_detectors(limit: limit)
                log.debug { "action=best_detectors count=#{detectors.size}" }
                { detectors: detectors, count: detectors.size }
              end

              def domain_detectors(domain:, **)
                detectors = detection_engine.by_domain(domain: domain)
                log.debug { "action=domain_detectors count=#{detectors.size}" }
                { detectors: detectors, count: detectors.size, domain: domain }
              end

              def optimal_detector_criterion(detector_id:, signal_probability: 0.5, **)
                result = detection_engine.optimal_criterion(
                  detector_id:        detector_id,
                  signal_probability: signal_probability
                )
                log.debug { "action=optimal_detector_criterion optimal=#{result[:optimal_criterion].round(3)}" }
                result
              rescue KeyError => e
                handle_exception(e, level: :warn, operation: :optimal_detector_criterion)
                { found: false, reason: :not_found }
              end

              def detector_roc_point(detector_id:, **)
                result = detection_engine.roc_point(detector_id: detector_id)
                log.debug do
                  "action=detector_roc_point hit=#{result[:hit_rate].round(3)} " \
                    "false_alarm=#{result[:false_alarm_rate].round(3)}"
                end
                result
              rescue KeyError => e
                handle_exception(e, level: :warn, operation: :detector_roc_point)
                { found: false, reason: :not_found }
              end

              def update_signal_detection(**)
                decayed = detection_engine.decay_all
                log.debug { "action=update_signal_detection detectors=#{decayed}" } if decayed.positive?
                { decayed: decayed }
              end

              def signal_detection_stats(**)
                log.debug { "action=signal_detection_stats detectors=#{detection_engine.count}" }
                {
                  total_detectors: detection_engine.count,
                  top_detectors:   detection_engine.best_detectors(limit: 3)
                }
              end

              private

              def detection_engine
                @detection_engine ||= Legion::Extensions::Agentic::Attention::SignalDetection::Helpers::DetectionEngine.new
              end
            end
          end
        end
      end
    end
  end
end
