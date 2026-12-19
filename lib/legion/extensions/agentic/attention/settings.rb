# frozen_string_literal: true

module Legion
  module Extensions
    module Agentic
      module Attention
        def self.default_settings(**)
          {
            references: {
              max_references: 10,
              max_cues:       64,
              max_recent:     2,
              max_bytes:      8192,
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
