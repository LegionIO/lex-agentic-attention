# frozen_string_literal: true

require 'legion/extensions/agentic/attention'

RSpec.describe Legion::Extensions::Agentic::Attention do
  it 'applies partial optical defaults and live clarity and stack settings through the lens runner' do
    client = Legion::Extensions::Agentic::Attention::Lens::Client.new
    engine = Legion::Extensions::Agentic::Attention::Lens::Helpers::LensEngine.new
    lens = {
      types: { magnifying: { magnification: 4.0, distortion: 0.0 } }, default_clarity: 0.6,
      smudge_rate: 0.0, clean_boost: 0.2, sharp_threshold: 0.55, depth_aperture_weight: 1.0,
      stack_magnification_exponent: 1.0, stack_distortion_blend: 0.0, stack_clarity_decay: 0.5,
      max_lenses: 2, report_limit: 1, distortion_scale: 0.0
    }

    Legion::Settings.with_overlay(extensions: { agentic: { attention: { lens: lens } } }) do
      first = client.create_lens(lens_type: :magnifying, engine: engine)[:lens]
      second = client.create_lens(lens_type: :wide_angle, engine: engine)[:lens]
      expect(first).to include(magnification: 4.0, distortion: 0.0, aperture: 0.6, clarity: 0.6, sharp: true, depth_of_field: 0.4)
      expect(client.degrade_all(engine: engine)).to include(degraded: 2, rate: 0.0)
      expect(client.clearest_lenses(engine: engine)[:lenses].size).to eq(1)
      expect(client.most_distorted(engine: engine)[:lenses].size).to eq(1)
      ids = [first[:id], second[:id]]
      stack = client.stack_lenses(lens_ids: ids, engine: engine)
      expect(stack[:stack]).to include(combined_magnification: 2.0, combined_distortion: 0.1, stack_clarity: 0.3)
      expect(client.view_through_stack(stack_id: stack[:stack_id], content: 0.6, engine: engine)[:perceived]).to eq(0.56)
      expect { engine.stack_lenses(lens_ids: ids + [first[:id]]) }.to raise_error(ArgumentError, /stack is full/)
      expect(engine.lenses[first[:id]].clean!.clarity).to eq(0.8)
    end

    expect(client.degrade_all(engine: engine)).to include(rate: 0.05)
    expect(engine.lenses.values.map(&:clarity)).to eq([0.75, 0.55])
    expect(client.create_lens(lens_type: :magnifying)[:lens]).to include(magnification: 2.0, clarity: 1.0)
  end

  it 'uses the configured blink duration, suppression weights and retention on an existing client' do
    client = Legion::Extensions::Agentic::Attention::Blink::Client.new
    allow(Time).to receive(:now).and_return(Time.utc(2026, 1, 1))
    expect(client.blink_report[:blink_duration]).to eq(3.0)
    blink = {
      default_salience: 0.4, salience_threshold: 0.3, default_blink_duration: 4.0, duration_salience_weight: 0.0,
      baseline_quality: 0.5, lag1_sparing_threshold: 0.8, lag1_sparing_boost: 0.25, salience_weight: 0.1,
      recovery_weight: 0.0, miss_threshold: 0.3, max_stimuli: 1, recent_limit: 0, recent_missed_limit: 0
    }

    Legion::Settings.with_overlay(extensions: { agentic: { attention: { blink: blink } } }) do
      first = client.submit_stimulus(stimulus_type: :visual, content: 'first')
      expect(first).to include(salience: 0.4, processing_quality: 0.7, salient: true)
      2.times do
        expect(client.submit_stimulus(stimulus_type: :visual, content: 'next')).to include(processing_quality: 0.25, missed: true)
      end
      expect(client.blink_report).to include(blink_duration: 4.0, total_stimuli: 1, total_misses: 1, miss_rate: 1.0, recent_missed: [])
      expect(client.recent_stimuli_report[:count]).to eq(0)
      expect(client.recent_stimuli_report(limit: 2)[:count]).to eq(1)
    end

    client.force_recover
    expect(client.force_blink[:duration]).to eq(3.0)
    Legion::Settings.with_overlay(extensions: { agentic: { attention: { blink: { max_stimuli: 0 } } } }) do
      client.submit_stimulus(stimulus_type: :visual, content: 'last')
      expect(client.blink_report).to include(total_stimuli: 0, total_misses: 0, miss_rate: 0.0)
    end
  end

  it 'honors disabled spreading, explicit activation, hop limits and strength changes' do
    client = Legion::Extensions::Agentic::Attention::Priming::Client.new
    priming = {
      prime_boost: 0.6, prime_threshold: 0.2, prime_decay: 0.0, spread: false, spread_factor: 1.0, max_spread_hops: 1,
      default_domain: 'review', default_association_strength: 0.7, association_strengthen: 0.1, association_ceiling: 0.75, association_decay: 0.4,
      association_floor: 0.1, strongest_limit: 1
    }
    Legion::Settings.with_overlay(extensions: { agentic: { attention: { priming: priming } } }) do
      expect(client.link_concepts(name_a: :a, name_b: :b)).to include(success: true, strength: 0.7)
      client.link_concepts(name_a: :b, name_b: :c)
      expect(client.prime_concept(name: :a)[:concept]).to include(activation: 0.6, domain: :review)
      expect(client.check_primed(name: :b)).to include(primed: false, activation: 0.0)
      client.prime_concept(name: :a, spread: true)
      expect(client.check_primed(name: :b)).to include(primed: true, activation: 0.42)
      expect(client.check_primed(name: :c)).to include(primed: false, activation: 0.0)
      expect(client.strongest_primes[:count]).to eq(1)
      expect(client.network.concepts[:a].association_strength(:b)).to eq(0.75)
      client.update_priming
      expect(client.network.concepts[:a].association_strength(:b)).to be_within(0.0001).of(0.35)
      expect(client.check_primed(name: :b)[:activation]).to eq(0.42)
    end

    client.update_priming
    expect(client.check_primed(name: :b)[:activation]).to eq(0.34)
  end

  it 'bounds concept storage and connections, including zero capacities' do
    client = Legion::Extensions::Agentic::Attention::Priming::Client.new
    Legion::Settings.with_overlay(extensions: { agentic: { attention: { priming: { max_concepts: 3, max_associations: 1 } } } }) do
      client.link_concepts(name_a: :a, name_b: :b, strength: 0.3)
      client.link_concepts(name_a: :a, name_b: :c, strength: 0.9)
      expect(client.network.concepts[:a].associated_names).to eq([:c])
      expect(client.network.concepts[:b].associated_names).to be_empty
      expect(client.link_concepts(name_a: :a, name_b: :b, strength: 0.1)).to include(success: false, reason: :capacity_full)
      expect(client.network.concepts[:b].associated_names).not_to include(:a)
      client.add_concept(name: :d)
      expect(client.network.concept_count).to eq(3)
    end
    Legion::Settings.with_overlay(extensions: { agentic: { attention: { priming: { max_associations: 0 } } } }) do
      expect(client.link_concepts(name_a: :x, name_b: :y)).to include(success: false, reason: :capacity_full)
      expect(client.neighbors_for(name: :x)[:count]).to eq(0)
    end
    Legion::Settings.with_overlay(extensions: { agentic: { attention: { priming: { max_concepts: 0 } } } }) do
      expect(client.add_concept(name: :new)).to include(success: false, reason: :capacity_full)
      expect(client.link_concepts(name_a: :a, name_b: :b)).to include(success: false, reason: :capacity_full)
      expect(client.network.concept_count).to eq(0)
    end
  end

  it 'uses partial source and urgency settings and applies a smaller history cap on the next tick' do
    client = Legion::Extensions::Agentic::Attention::Salience::Client.new
    3.times { client.compute_salience(tick_results: { mood: { stability: 1.0 } }) }
    salience = {
      source_weights: { emotion: 0.6, mood: 0.0 }, urgency_thresholds: { critical: 0.6, high: 0.5, moderate: 0.3 },
      integration_alpha: 1.0, novelty_boost: 0.0, max_history: 2, history_limit: 1, trend_window: 2,
      trend_delta: 0.3, conflict_threshold: 0.5, violation_weight: 0.5, empathy_climate_scores: { neutral: 0.2 }
    }
    Legion::Settings.with_overlay(extensions: { agentic: { attention: { salience: salience } } }) do
      signals = { emotion: { arousal: 0.5 }, mood: { stability: 0.2 }, trust: { violation_count: 1 }, empathy: { climate: :neutral } }
      first = client.compute_salience(tick_results: signals)
      expect(first).to include(overall: 0.36, urgency: :moderate, conflicts: [])
      expect(first[:sources][:trust][:weighted]).to eq(0.05)
      expect(client.salience_stats).to include(baseline: 0.36, history_size: 2)
      second = client.compute_salience(tick_results: { emotion: { arousal: 1.0 } })
      expect(second).to include(overall: 0.6, urgency: :critical, trend: :stable)
      expect(second[:conflicts]).to include(%i[emotion mood])
      expect(client.salience_history[:entries].size).to eq(1)
    end

    expect(client.salience_status).to include(urgency: :moderate, trend: :rising)
    Legion::Settings.with_overlay(extensions: { agentic: { attention: { salience: { max_history: 0 } } } }) do
      client.compute_salience(tick_results: { mood: { stability: 1.0 } })
      expect(client.salience_history[:entries]).to be_empty
    end
  end

  it 'uses live mapping thresholds and retains only the configured synesthesia events' do
    client = Legion::Extensions::Agentic::Attention::Synesthesia::Client.new
    synesthesia = {
      max_mappings: 1, max_events: 1, dominant_pairs_limit: 0, event_history_limit: 0,
      default_strength: 0.4, trigger_threshold: 0.35, strength_boost: 0.05, strength_decay: 0.18
    }
    Legion::Settings.with_overlay(extensions: { agentic: { attention: { synesthesia: synesthesia } } }) do
      client.register_mapping(source_modality: :auditory, target_modality: :visual, trigger_pattern: {}, response_pattern: {}, strength: 0.2)
      result = client.register_mapping(source_modality: :auditory, target_modality: :visual, trigger_pattern: {}, response_pattern: {})
      expect(client.synesthesia_report[:mapping_count]).to eq(1)
      event = client.trigger(source_modality: :auditory, input: 'first')[:events].first
      expect(event).to include(mapping_id: result[:mapping_id], intensity: 0.45)
      client.trigger(source_modality: :auditory, input: 'second')
      expect(client.event_history[:events]).to be_empty
      expect(client.event_history(limit: 5)[:events]).to contain_exactly(include(source_input: 'second'))
      expect(client.dominant_modality_pairs[:pairs]).to be_empty
      client.decay_mappings
      expect(client.trigger(source_modality: :auditory, input: 'suppressed')[:triggered_count]).to eq(0)
    end

    Legion::Settings.with_overlay(extensions: { agentic: { attention: { synesthesia: { max_events: 0 } } } }) do
      expect(client.trigger(source_modality: :auditory, input: 'unrecorded')[:triggered_count]).to eq(1)
      expect(client.event_history[:count]).to eq(0)
    end
    Legion::Settings.with_overlay(extensions: { agentic: { attention: { synesthesia: { max_mappings: 0 } } } }) do
      expect(client.trigger(source_modality: :auditory, input: 'disabled')[:triggered_count]).to eq(0)
      result = client.register_mapping(source_modality: :auditory, target_modality: :visual, trigger_pattern: {}, response_pattern: {})
      expect(result).to include(success: false, error: :capacity_full)
      expect(client.synesthesia_report[:mapping_count]).to eq(0)
    end
  end
end
