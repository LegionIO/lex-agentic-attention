# frozen_string_literal: true

require 'legion/settings'

module Legion
  module Extensions
    module Agentic
      module Attention
        extend Legion::Settings::Helper

        def self.default_settings(**)
          {
            focus:      {
              capacity: 7, max_manual_focus: 3,
              weights: { intrinsic: 0.3, goal_relevance: 0.3, novelty: 0.2, habituation: 0.2 },
              spotlight_threshold: 0.7, peripheral_threshold: 0.4, background_threshold: 0.2,
              default_novelty: 0.5, focus_boost: 0.3, wonder_weight: 0.5, default_wonder_salience: 0.5,
              habituation_rate: 0.15, habituation_decay: 0.05, habituation_ceiling: 0.95,
              habituated_threshold: 0.5, novelty_reset_threshold: 0.5, novelty_reset_factor: 0.3
            },
            references: {
              max_references: 10,
              max_cues:       64,
              max_recent:     2,
              max_bytes:      8192,
              recent_share:   1.0 / 3,
              field_weights:  { topic: 3, cues: 2, value: 1 },
              stop_words:     %w[
                about again am an and any are as at be can could did do for from have help how if in is it like me my
                need of on one or our please prefer should some that the their there these they this those to us want
                was we what when which will with would you your tell give more know regarding
                al algo ayuda ayudas ayúdame cada como cómo con de del dime el él ella en entre esa ese eso esta está
                este esto favor hay la las lo los más mi mí mis necesito no nos para por prefiero puede puedes
                que qué quiero se si su sus te tú un una unos yo sobre es soy también gracias
                au aux avec ce ceci cela celle celles celui ceux cette ci comment dans des du elle est et il ils je
                là le lequel laquelle les leur ma mes moi mon ne nous ou où pas pour qu quel quelle qui quoi
                son sur ta toi ton tu une vous ça bien dire plus mais aussi pouvez peux
                auf das den der die ein eine für ich mit möchte und wie noch
                com da dos eu preciso quero uma
                как это этот эта эти что тот та оно мне мой моя можно пожалуйста еще ещё про
                هذا هذه ذلك تلك كيف هو هي هل عن في من ما
              ]
            }
          }
        end
      end
    end
  end
end

# GAIA and standalone clients can load these helpers before host discovery.
Legion::Settings.get.load_module_settings(
  extensions: { agentic: { attention: Legion::Extensions::Agentic::Attention.default_settings } }
)
