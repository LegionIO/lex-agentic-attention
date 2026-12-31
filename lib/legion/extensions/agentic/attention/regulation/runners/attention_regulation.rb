# frozen_string_literal: true

require 'legion/logging'

module Legion
  module Extensions
    module Agentic
      module Attention
        module Regulation
          module Runners
            module AttentionRegulation
              include Legion::Logging::Helper
              include Legion::Extensions::Agentic::Attention::Regulation::Helpers::Constants
              include Legion::Extensions::Helpers::Lex if defined?(Legion::Extensions::Helpers::Lex)

              def add_attention_target(name:, domain: :general, salience: 0.5, **)
                target = controller.add_target(name: name, domain: domain, salience: salience)
                unless target
                  log.warn { 'action=add_attention_target status=skipped reason=limit_reached' }
                  return { success: false, reason: :limit_reached }
                end

                log.debug { "action=add_attention_target salience=#{target.salience}" }
                { success: true, target_id: target.id, name: target.name, salience: target.salience }
              end

              def focus_attention(target_id:, **)
                target = controller.focus_on(target_id: target_id)
                unless target
                  log.debug { 'action=focus_attention status=skipped reason=not_found' }
                  return { success: false, reason: :not_found }
                end

                log.info { 'action=focus_attention mode=focused' }
                { success: true, target_id: target.id, mode: :focused }
              end

              def defocus_attention(**)
                controller.defocus
                log.info { 'action=defocus_attention mode=diffuse' }
                { success: true, mode: :diffuse }
              end

              def scan_attention(**)
                captured = controller.scan
                result = { success: true, mode: :scanning }
                result[:captured_target_id] = captured.id if captured
                log.debug { "action=scan_attention captured=#{!captured.nil?}" }
                result
              end

              def rest_attention(**)
                controller.rest
                log.info { 'action=rest_attention mode=resting' }
                { success: true, mode: :resting }
              end

              def zoom_attention_in(amount: 0.1, **)
                zoom = controller.zoom_in(amount: amount)
                log.debug { "action=zoom_attention_in zoom=#{zoom.round(4)}" }
                { success: true, zoom: zoom.round(4) }
              end

              def zoom_attention_out(amount: 0.1, **)
                zoom = controller.zoom_out(amount: amount)
                log.debug { "action=zoom_attention_out zoom=#{zoom.round(4)}" }
                { success: true, zoom: zoom.round(4) }
              end

              def current_attention_target(**)
                target = controller.current_target
                log.debug { "action=current_attention_target found=#{!target.nil?}" }
                return { success: true, target: nil } unless target

                { success: true, target: target.to_h }
              end

              def most_salient_target(**)
                target = controller.most_salient
                log.debug { "action=most_salient_target found=#{!target.nil?}" }
                return { success: true, target: nil } unless target

                { success: true, target: target.to_h }
              end

              def update_attention(**)
                controller.tick
                state = controller.to_h
                if state[:target_count].positive?
                  log.debug do
                    "action=update_attention mode=#{state[:mode]} targets=#{state[:target_count]} " \
                      "resource=#{state[:resource]}"
                  end
                end
                { success: true }.merge(state)
              end

              def attention_regulation_stats(**)
                state = controller.to_h
                log.debug do
                  "action=attention_regulation_stats mode=#{state[:mode]} targets=#{state[:target_count]} " \
                    "attended=#{state[:attended_count]}"
                end
                { success: true }.merge(state)
              end

              private

              def controller
                @controller ||= Legion::Extensions::Agentic::Attention::Regulation::Helpers::AttentionController.new
              end
            end
          end
        end
      end
    end
  end
end
