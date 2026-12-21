# frozen_string_literal: true

require 'open3'
require 'legion/extensions/agentic/attention/settings'

RSpec.describe Legion::Extensions::Agentic::Attention do
  let(:client) { Legion::Extensions::Agentic::Attention::Focus::Client.new }
  let(:signals) do
    [0.9, 0.6, 0.4, 0.1].map.with_index { |score, i| { salience: score, value: i, domain: :"d#{i}" } }
  end
  let(:weights) { { intrinsic: 1.0, novelty: 0.0, goal_relevance: 0.0, habituation: 0.0 } }

  it 'registers defaults before discovery, preserves existing overrides and replays defaults on reload' do
    program = <<~RUBY
      require 'legion/settings'
      Legion::Settings[:extensions][:agentic][:attention] = {
        focus: { capacity: 0, weights: { novelty: 0.8 } },
        references: { max_recent: 0, field_weights: { value: 5 }, stop_words: [] }
      }
      require 'legion/extensions/agentic/attention/helpers/references'
      require 'legion/extensions/agentic/attention/focus/client'
      attention = Legion::Extensions::Agentic::Attention
      references = Legion::Extensions::Agentic::Attention::Helpers::References
      client = Legion::Extensions::Agentic::Attention::Focus::Client.new
      raise unless client.attention_status[:capacity].zero?
      raise unless attention.settings[:focus][:weights] == { intrinsic: 0.3, novelty: 0.8, goal_relevance: 0.3, habituation: 0.2 }
      raise unless references.settings[:references][:field_weights] == { topic: 3, cues: 2, value: 5 }
      raise unless references.settings[:references][:max_recent].zero?
      raise unless references.reference_cues(content: 'how about rollback') == %w[how about rollback]
      require 'legion/extensions/agentic/attention'
      raise unless Legion::Extensions::Agentic::Attention::Priming::Client.new.prime_concept(name: :rollback)[:success]
      raise unless client.attention_status[:capacity].zero?
      Legion::Settings.reload!
      raise unless attention.settings == attention.default_settings
      raise unless client.attention_status[:capacity] == 7
      raise unless references.reference_cues(content: 'how about rollback') == %w[rollback]
    RUBY
    _stdout, stderr, status = Open3.capture3({ 'LEGION_DNS_BOOTSTRAP' => 'false' }, RbConfig.ruby, '-Ilib', '-e', program)
    expect(status).to be_success, stderr
  end

  it 'fills partial overrides without mutating configuration or freezing the host settings' do
    expect(described_class.settings).to equal(Legion::Settings[:extensions][:agentic][:attention])
    expect(described_class.settings[:focus]).to include(capacity: 7, max_manual_focus: 3, spotlight_threshold: 0.7, peripheral_threshold: 0.4)
    overrides = { weights: { novelty: 0.8 } }
    Legion::Settings.with_overlay(extensions: { agentic: { attention: { focus: overrides } } }) do
      expect(described_class.settings[:focus][:weights]).to eq(intrinsic: 0.3, novelty: 0.8, goal_relevance: 0.3, habituation: 0.2)
      client.filter_signals(signals: signals)
    end
    expect(overrides).to eq(weights: { novelty: 0.8 })
    expect(overrides[:weights]).not_to be_frozen
    expect(described_class.settings[:focus][:weights]).not_to be_frozen
  end

  it 'reads focus once per batch and applies a new capacity on the next call' do
    overrides = { capacity: 1, weights: weights, spotlight_threshold: 0.6, peripheral_threshold: 0.5, background_threshold: 0.3 }
    expect(described_class).to receive(:settings).twice.and_call_original
    Legion::Settings.with_overlay(extensions: { agentic: { attention: { focus: overrides } } }) do
      expect(client.filter_signals(signals: signals, capacity: 4)).to include(success: true, spotlight: 1, peripheral: 1, background: 1, dropped: 1)
      Legion::Settings.with_overlay(extensions: { agentic: { attention: { focus: { capacity: 2 } } } }) do
        expect(client.filter_signals(signals: signals)).to include(success: true, spotlight: 2, peripheral: 0, background: 1, dropped: 1)
      end
    end
  end

  it 'isolates concurrent runner overlays and restores the extension defaults' do
    capacities = [0, 1, 3].map do |capacity|
      Thread.new do
        Legion::Settings.with_overlay(extensions: { agentic: { attention: { focus: { capacity: capacity } } } }) do
          runner = Object.new.extend(Legion::Extensions::Agentic::Attention::Focus::Runners::Attention)
          runner.attention_status[:capacity]
        end
      end
    end
    expect(capacities.map(&:value)).to eq([0, 1, 3])
    expect(client.attention_status[:capacity]).to eq(7)
  end

  it 'keeps direct requests visible when spotlight is disabled and thresholds are high' do
    overrides = { capacity: 0, weights: weights, spotlight_threshold: 1.0, peripheral_threshold: 1.0 }
    rows = signals.map { |signal| signal.merge(source_type: :human_direct) }
    Legion::Settings.with_overlay(extensions: { agentic: { attention: { focus: overrides } } }) do
      expect(client.filter_signals(signals: rows)).to include(spotlight: 0, peripheral: 4, dropped: 0)
    end
  end

  it 'uses the configured focus limit, novelty reset and habituation rates' do
    overrides = { max_manual_focus: 1, habituation_rate: 0.7, habituation_ceiling: 0.6, habituation_decay: 0.1,
                  novelty_reset_threshold: 0.4, novelty_reset_factor: 0.5, default_novelty: 0.8, habituated_threshold: 0.25 }
    Legion::Settings.with_overlay(extensions: { agentic: { attention: { focus: overrides } } }) do
      expect(client.focus_on(domain: :d0)).to include(success: true, status: :focused)
      expect(client.focus_on(domain: :d1)).to include(success: false, status: :capacity_full)
      client.filter_signals(signals: signals.first(1))
      expect(client.habituation_stats).to include(habituated: [:d0], domains: { d0: 0.3 })
    end
    Legion::Settings.with_overlay(extensions: { agentic: { attention: { focus: { max_manual_focus: 0 } } } }) do
      expect(client.release_focus(domain: :d0)).to include(success: true, status: :released)
    end
  end

  it 'rejects invalid settings before recording any signals' do
    [false, { capacity: -1 }, { max_manual_focus: 1.5 }, { peripheral_threshold: 0.9 },
     { weights: nil }, { weights: { novelty: -1 } }, { default_novelty: Float::NAN }, { habituation_rate: 'bad' }].each do |invalid|
      Legion::Settings.with_overlay(extensions: { agentic: { attention: { focus: invalid } } }) do
        expect { client.filter_signals(signals: signals) }.to raise_error(ArgumentError, /focus/)
      end
    end
    expect(client.habituation_stats[:domains]).to be_empty
  end
end
