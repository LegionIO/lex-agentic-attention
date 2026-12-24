# frozen_string_literal: true

require 'legion/settings'

module Legion
  module Extensions
    module Agentic
      module Attention
        extend Legion::Settings::Helper

        def self.default_settings(**)
          {
            arousal: { interval_seconds: 30 }, feature_binding: { interval_seconds: 30 }, regulation: { interval_seconds: 60 },
            schema: { interval_seconds: 30 }, signal_detection: { interval_seconds: 60 },
            focus:       {
              capacity: 7, max_manual_focus: 3, weights: { intrinsic: 0.3, goal_relevance: 0.3, novelty: 0.2, habituation: 0.2 },
              spotlight_threshold: 0.7, peripheral_threshold: 0.4, background_threshold: 0.2, default_novelty: 0.5, focus_boost: 0.3,
              wonder_weight: 0.5, default_wonder_salience: 0.5, habituation_rate: 0.15, habituation_decay: 0.05, habituation_ceiling: 0.95,
              habituated_threshold: 0.5, novelty_reset_threshold: 0.5, novelty_reset_factor: 0.3
            },
            blink:       {
              interval_seconds: 15, run_now: false, default_blink_duration: 3.0, duration_salience_weight: 0.5,
              default_salience: 0.5, salience_threshold: 0.6, miss_threshold: 0.2, baseline_quality: 0.6,
              lag1_sparing_threshold: 0.3, lag1_sparing_boost: 0.3, recovery_weight: 0.5, salience_weight: 0.3,
              max_stimuli: 500, recent_limit: 10, recent_missed_limit: 5
            },
            lens:        {
              default_clarity: 1.0, smudge_rate: 0.05, clean_boost: 0.1, sharp_threshold: 0.7, blurry_threshold: 0.35,
              max_lenses: 8, report_limit: 3, depth_aperture_weight: 0.6, distortion_scale: 0.2,
              stack_magnification_exponent: 0.8, stack_distortion_blend: 0.6, stack_clarity_decay: 0.9,
              types: {
                magnifying:  { magnification: 2.0, aperture: 0.6, distortion: 0.1 },
                wide_angle:  { magnification: 0.5, aperture: 0.9, distortion: 0.2 },
                fish_eye:    { magnification: 0.3, aperture: 1.0, distortion: 0.8 },
                polarized:   { magnification: 1.0, aperture: 0.4, distortion: 0.0 },
                telescopic:  { magnification: 8.0, aperture: 0.3, distortion: 0.15 },
                microscopic: { magnification: 9.0, aperture: 0.5, distortion: 0.05 }
              }
            },
            priming:     {
              prime_boost: 0.3, prime_decay: 0.08, prime_threshold: 0.1, spread: true, spread_factor: 0.5, max_spread_hops: 3,
              max_concepts: 500, max_associations: 20, strongest_limit: 5, default_domain: :general, default_association_strength: 0.5,
              association_strengthen: 0.05, association_decay: 0.01, association_floor: 0.05, association_ceiling: 1.0
            },
            salience:    {
              interval_seconds: 12, run_now: false, integration_alpha: 0.3, novelty_boost: 0.2, conflict_threshold: 0.3,
              max_history: 50, history_limit: 10, trend_window: 5, trend_delta: 0.02, violation_weight: 0.3,
              source_weights: { emotion: 0.20, mood: 0.10, attention: 0.15, curiosity: 0.15,
                                homeostasis: 0.15, trust: 0.10, empathy: 0.05, volition: 0.10 }.freeze,
              empathy_climate_scores: { adversarial: 1.0, tense: 0.5, neutral: 0.1, harmonious: 0.0 },
              urgency_thresholds: { critical: 0.9, high: 0.7, moderate: 0.4, low: 0.2, background: 0.0 }
            },
            synesthesia: {
              max_mappings: 200, max_events: 500, dominant_pairs_limit: 5, event_history_limit: 20,
              default_strength: 0.5, strength_boost: 0.1, strength_decay: 0.02, trigger_threshold: 0.3
            },
            references:  {
              max_references: 10, max_cues: 64, max_recent: 2, max_bytes: 8192, recent_share: 1.0 / 3,
              field_weights: { topic: 3, cues: 2, value: 1 }, stop_words: default_stop_words
            }
          }
        end

        def self.default_stop_words(**)
          %w[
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
        end
        private_class_method :default_stop_words
      end
    end
  end
end

# GAIA and standalone clients can load these helpers before host discovery.
Legion::Settings.get.load_module_settings(
  extensions: { agentic: { attention: Legion::Extensions::Agentic::Attention.default_settings } }
)
