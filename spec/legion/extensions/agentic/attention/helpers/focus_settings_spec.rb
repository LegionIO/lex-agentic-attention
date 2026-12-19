# frozen_string_literal: true

require 'legion/extensions/agentic/attention/helpers/focus_settings'

RSpec.describe Legion::Extensions::Agentic::Attention::Helpers::FocusSettings do
  let(:client) { Legion::Extensions::Agentic::Attention::Focus::Client.new }
  let(:config) { {} }
  let(:signals) do
    [0.9, 0.6, 0.4, 0.1].map.with_index { |score, i| { salience: score, value: i, domain: :"d#{i}" } }
  end
  let(:weights) { { intrinsic: 1.0, novelty: 0.0, goal_relevance: 0.0, habituation: 0.0 } }

  before do
    allow(Legion::Settings).to receive(:[]).and_call_original
    allow(Legion::Settings).to receive(:[]).with(:extensions).and_return({ agentic: { attention: config } })
  end

  it 'retains standalone scoring defaults and fills partial overrides without mutating configuration' do
    expect(described_class.current).to include(capacity: 7, max_manual_focus: 3, spotlight_threshold: 0.7, peripheral_threshold: 0.4)
    config[:focus] = { weights: { novelty: 0.8 } }
    expect(described_class.current[:weights]).to eq(intrinsic: 0.3, novelty: 0.8, goal_relevance: 0.3, habituation: 0.2)
    expect(config[:focus]).to eq(weights: { novelty: 0.8 })
    expect(config[:focus][:weights]).not_to be_frozen
  end

  it 'uses one policy per batch and applies a new capacity on the next call' do
    config[:focus] = { capacity: 1, weights: weights, spotlight_threshold: 0.6, peripheral_threshold: 0.5, background_threshold: 0.3 }
    expect(described_class).to receive(:current).twice.and_call_original
    expect(client.filter_signals(signals: signals, capacity: 4)).to include(spotlight: 1, peripheral: 1, background: 1, dropped: 1)
    config[:focus][:capacity] = 2
    expect(client.filter_signals(signals: signals)).to include(spotlight: 2, peripheral: 0, background: 1, dropped: 1)
  end

  it 'keeps direct requests visible when spotlight is disabled and thresholds are high' do
    config[:focus] = { capacity: 0, weights: weights, spotlight_threshold: 1.0, peripheral_threshold: 1.0 }
    rows = signals.map { |signal| signal.merge(source_type: :human_direct) }
    expect(client.filter_signals(signals: rows)).to include(spotlight: 0, peripheral: 4, dropped: 0)
  end

  it 'uses the configured focus limit, novelty reset and habituation rates' do
    config[:focus] = { max_manual_focus: 1, habituation_rate: 0.7, habituation_ceiling: 0.6, habituation_decay: 0.1,
                       novelty_reset_threshold: 0.4, novelty_reset_factor: 0.5, default_novelty: 0.8, habituated_threshold: 0.25 }
    expect(client.focus_on(domain: :d0)[:status]).to eq(:focused)
    expect(client.focus_on(domain: :d1)[:status]).to eq(:capacity_full)
    client.filter_signals(signals: signals.first(1))
    expect(client.habituation_stats).to include(habituated: [:d0], domains: { d0: 0.3 })
    config[:focus][:max_manual_focus] = 0
    expect(client.release_focus(domain: :d0)[:status]).to eq(:released)
  end

  it 'rejects invalid settings before recording any signals' do
    [false, { capacity: -1 }, { max_manual_focus: 1.5 }, { peripheral_threshold: 0.9 },
     { weights: nil }, { weights: { novelty: -1 } }, { default_novelty: Float::NAN }, { habituation_rate: 'bad' }].each do |invalid|
      config[:focus] = invalid
      expect { client.filter_signals(signals: signals) }.to raise_error(ArgumentError, /focus/)
    end
    config.clear
    expect(client.habituation_stats[:domains]).to be_empty
  end
end
