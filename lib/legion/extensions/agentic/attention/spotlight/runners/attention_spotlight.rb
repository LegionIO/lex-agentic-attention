# frozen_string_literal: true

require 'legion/logging'

module Legion
  module Extensions
    module Agentic
      module Attention
        module Spotlight
          module Runners
            module AttentionSpotlight
              include Legion::Logging::Helper
              include Legion::Extensions::Helpers::Lex if Legion::Extensions.const_defined?(:Helpers, false) &&
                                                          Legion::Extensions::Helpers.const_defined?(:Lex, false)

              def register_target(label:, domain:, salience: 0.5, relevance: 0.5, **)
                result = engine.register_target(label: label, domain: domain,
                                                salience: salience, relevance: relevance)
                if result[:registered]
                  log.debug { 'action=register_target status=registered' }
                else
                  log.warn { "action=register_target status=skipped reason=#{result[:reason]}" }
                end
                { success: result[:registered], **result }
              rescue StandardError => e
                handle_exception(e, level: :error, operation: :register_target)
                { success: false, error: e.message }
              end

              def focus_spotlight(target_id:, **)
                result = engine.focus(target_id: target_id)
                if result[:focused]
                  log.info { 'action=focus_spotlight status=focused' }
                else
                  log.debug { "action=focus_spotlight status=skipped reason=#{result[:reason]}" }
                end
                { success: result[:focused], **result }
              rescue StandardError => e
                handle_exception(e, level: :error, operation: :focus_spotlight)
                { success: false, error: e.message }
              end

              def broaden_spotlight(**)
                result = engine.broaden
                log.debug { "action=broaden_spotlight breadth=#{result[:breadth]} zoom=#{result[:zoom_level]}" }
                { success: true, **result }
              rescue StandardError => e
                handle_exception(e, level: :error, operation: :broaden_spotlight)
                { success: false, error: e.message }
              end

              def narrow_spotlight(**)
                result = engine.narrow
                log.debug { "action=narrow_spotlight breadth=#{result[:breadth]} zoom=#{result[:zoom_level]}" }
                { success: true, **result }
              rescue StandardError => e
                handle_exception(e, level: :error, operation: :narrow_spotlight)
                { success: false, error: e.message }
              end

              def scan_targets(**)
                result = engine.scan
                log.debug { "action=scan_targets swept=#{result[:targets_swept]}" }
                { success: true, **result }
              rescue StandardError => e
                handle_exception(e, level: :error, operation: :scan_targets)
                { success: false, error: e.message }
              end

              def check_peripheral(**)
                result = engine.check_peripheral
                log.debug { "action=check_peripheral detected=#{result[:detected]}" }
                { success: true, **result }
              rescue StandardError => e
                handle_exception(e, level: :error, operation: :check_peripheral)
                { success: false, error: e.message }
              end

              def check_capture(**)
                result = engine.check_capture
                log.debug { "action=check_capture captured=#{result[:captured]}" }
                { success: true, **result }
              rescue StandardError => e
                handle_exception(e, level: :error, operation: :check_capture)
                { success: false, error: e.message }
              end

              def release_spotlight(**)
                result = engine.release_focus
                log.debug { "action=release_spotlight released=#{result[:released]}" }
                { success: true, **result }
              rescue StandardError => e
                handle_exception(e, level: :error, operation: :release_spotlight)
                { success: false, error: e.message }
              end

              def spotlight_report(**)
                report = engine.spotlight_report
                log.debug { "action=spotlight_report targets=#{report[:total_targets]} peripheral=#{report[:peripheral_count]}" }
                { success: true, **report }
              rescue StandardError => e
                handle_exception(e, level: :error, operation: :spotlight_report)
                { success: false, error: e.message }
              end

              def most_salient(limit: 5, **)
                targets = engine.most_salient(limit: limit)
                log.debug { "action=most_salient count=#{targets.size}" }
                { success: true, targets: targets.map(&:to_h), count: targets.size }
              rescue StandardError => e
                handle_exception(e, level: :error, operation: :most_salient)
                { success: false, error: e.message }
              end

              def spotlight_state(**)
                state = engine.to_h
                log.debug { "action=spotlight_state targets=#{state[:target_count]} peripheral=#{state[:peripheral_count]}" }
                { success: true, **state }
              rescue StandardError => e
                handle_exception(e, level: :error, operation: :spotlight_state)
                { success: false, error: e.message }
              end

              private

              def engine
                @engine ||= Helpers::SpotlightEngine.new
              end
            end
          end
        end
      end
    end
  end
end
