# frozen_string_literal: true

require 'legion/extensions/agentic/attention/helpers/references'

RSpec.describe Legion::Extensions::Agentic::Attention do
  let(:events) { [] }

  def record(receiver:, **)
    logger = receiver.log
    %i[debug info warn].each do |level|
      allow(logger).to receive(level) do |*args, &message|
        expect(args).to be_empty
        events << [level, message.call]
      end
    end
  end

  it 'reports the scoped batch decision without identifying the signal' do
    client = Legion::Extensions::Agentic::Attention::Focus::Client.new
    record(receiver: client)
    signal = { source_type: :human_direct, domain: 'hidden_domain', exchange_id: 'hidden_exchange', salience: 0.9 }
    output = client.filter_signals(signals: [signal, signal], domain_counts: {})
    expect(output[:filtered].size).to eq(1)
    expect(events).to match([[:debug, a_string_including('action=filter_signals', 'input=2 duplicates=1 scoped=true', 'peripheral=1')]])
    expect(events.to_s).not_to include('hidden_')
  end

  it 'distinguishes recent fallback from query matches without logging cues or opaque IDs' do
    references = Legion::Extensions::Agentic::Attention::Helpers::References
    record(receiver: references)
    rows = [{ id: 'a' * 64, topic: 'sundial' }, { id: 'b' * 64, topic: 'rehearsal' }]
    cues = references.reference_cues(content: 'sundial')
    selected = references.rank_references(candidates: rows, cues: cues, recent_ids: [rows.last[:id]], limit: 4)
    expect(selected).to eq(rows.map { |row| row[:id] })
    expect(events.last).to match([:debug, a_string_including('matches=1 recent_fallback=1 selected=2')])
    expect(events.to_s).not_to match(/sundial|rehearsal|[ab]{64}/)
  end

  it 'uses info for a manual change and warns only on a refused allocation' do
    client = Legion::Extensions::Agentic::Attention::Focus::Client.new
    Legion::Settings.with_overlay(extensions: { agentic: { attention: { focus: { max_manual_focus: 1 } } } }) do
      record(receiver: client)
      expect(client.focus_on(domain: :first)).to include(status: :focused)
      expect(client.focus_on(domain: :first)).to include(status: :already_focused)
      expect(client.focus_on(domain: :second)).to include(status: :capacity_full, success: false)
      expect(client.release_focus(domain: :first)).to include(status: :released)
    end
    expect(events.map(&:first)).to eq(%i[info debug warn info])
    expect(events[2].last).to include('capacity_full', 'focus.max_manual_focus')
  end

  it 'distinguishes no observation from a real zero reading' do
    client = Legion::Extensions::Agentic::Attention::Salience::Client.new
    record(receiver: client)
    client.compute_salience(tick_results: { unrelated: {} })
    client.compute_salience(tick_results: { emotion: { gut_strength: 0 } })
    expect(events.map(&:last)).to match([a_string_including('reason=no_observed_source'), a_string_including('overall=0.0')])
  end

  it 'leaves empty timer targets quiet' do
    {
      Legion::Extensions::Agentic::Attention::Arousal::Client.new         => :update_arousal,
      Legion::Extensions::Agentic::Attention::Blink::Client.new           => :decay_blink,
      Legion::Extensions::Agentic::Attention::FeatureBinding::Client.new  => :update_feature_binding,
      Legion::Extensions::Agentic::Attention::Regulation::Client.new      => :update_attention,
      Legion::Extensions::Agentic::Attention::Salience::Client.new        => :compute_salience,
      Legion::Extensions::Agentic::Attention::Schema::Client.new          => :decay_schema,
      Legion::Extensions::Agentic::Attention::SignalDetection::Client.new => :update_signal_detection
    }.each do |client, function|
      record(receiver: client)
      client.public_send(function)
    end
    expect(events).to be_empty
  end

  it 'sends the original handled failure to the native exception reporter' do
    client = Legion::Extensions::Agentic::Attention::SignalDetection::Client.new
    expect(client).to receive(:handle_exception).with(instance_of(KeyError), level: :warn, operation: :compute_detector_sensitivity)
    expect(client.compute_detector_sensitivity(detector_id: 'unknown')).to eq(found: false, reason: :not_found)
  end
end
