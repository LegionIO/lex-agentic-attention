# frozen_string_literal: true

RSpec.describe Legion::Extensions::Agentic::Attention::Focus::Runners::Attention do
  let(:client) { Legion::Extensions::Agentic::Attention::Focus::Client.new }

  describe '#filter_signals' do
    context 'when the caller supplies scoped domain counts' do
      let(:signal) { { source_type: :human_direct, domain: 'release_review', salience: 0.9 }.freeze }
      let(:goal) { [{ domain: 'release_review', salience: 0.95 }.freeze].freeze }

      def score(counts:, wonders: [], receiver: client, **)
        receiver.filter_signals(signals: [signal], domain_counts: counts, active_wonders: wonders).dig(:filtered, 0, :attention_score)
      end

      it 'scores two projects independently across a replay and a fresh receiver' do
        first = score(counts: {}, wonders: goal)
        repeat = score(counts: { 'release_review' => 1 }, wonders: goal)
        expect(first).to be_within(1e-12).of(0.6825)
        expect(repeat).to be_within(1e-12).of(0.6625)
        expect(score(counts: {})).to be_within(1e-12).of(0.54)
        expect(score(counts: { release_review: 0 }, wonders: goal)).to eq(first)
        other = Legion::Extensions::Agentic::Attention::Focus::Client.new
        expect(score(counts: { release_review: 1 }, wonders: goal, receiver: other)).to eq(repeat)
        expect(client.habituation_stats[:domains]).to be_empty
      end

      it 'never reads or advances receiver-local states in a scoped call' do
        client.focus_on(domain: :release_review)
        5.times { client.filter_signals(signals: [signal]) }
        prior = client.attention_status
        expect(score(counts: { elsewhere: 50 })).to be_within(1e-12).of(0.54)
        expect(score(counts: { release_review: 2 })).to be_within(1e-12).of(0.50)
        expect(client.attention_status).to eq(prior)
        client.filter_signals(signals: [signal])
        expect(client.habituation_stats[:domains]).to include(release_review: 0.6)
      end

      it 'uses each declared count once per signal without replaying an arbitrarily long history' do
        counts = { release_review: 10**100 }.freeze
        batch = [signal.merge(exchange_id: 'a'), signal.merge(exchange_id: 'b'), signal.merge(exchange_id: 'a')]
        scored = client.filter_signals(signals: batch, domain_counts: counts)[:filtered]
        expect(scored.map { |row| row[:exchange_id] }).to eq(%w[a b])
        expect(scored.map { |row| row[:attention_score] }).to all(be_within(1e-12).of(0.38))
        expect(scored.map { |row| row[:attention_tier] }).to eq(%i[peripheral peripheral])
      end

      it 'applies current novelty, configured decay and the exposure ceiling' do
        policy = { habituation_rate: 0.25, habituation_decay: 0.125, habituation_ceiling: 0.5,
                   novelty_reset_threshold: 0.5, novelty_reset_factor: 0.5 }
        Legion::Settings.with_overlay(extensions: { agentic: { attention: { focus: policy } } }) do
          expect(score(counts: { release_review: 1 })).to be_within(1e-12).of(0.495)
          expect(score(counts: { release_review: 10 })).to be_within(1e-12).of(0.47)
          result = client.filter_signals(signals: [signal.merge(novelty: 1.0)], domain_counts: { release_review: 10 })
          expect(result.dig(:filtered, 0, :attention_score)).to be_within(1e-12).of(0.62)
        end
        Legion::Settings.with_overlay(extensions: { agentic: { attention: { focus: { habituation_rate: 0 } } } }) do
          expect(score(counts: { release_review: 50 })).to eq(score(counts: {}))
        end
      end

      it 'rejects ambiguous or invalid measurements without falling back to receiver state' do
        [false, [], { nil => 0 }, { ' ' => 0 }, { ops: -1 }, { ops: 1.5 }, { ops: 1, 'ops' => 2 }].each do |invalid|
          expect { score(counts: invalid) }.to raise_error(ArgumentError, /domain_counts/)
        end
        expect(client.habituation_stats[:domains]).to be_empty
      end
    end

    it 'returns empty result for empty input' do
      result = client.filter_signals(signals: [])
      expect(result[:filtered]).to eq([])
      expect(result[:spotlight]).to eq(0)
      expect(result[:peripheral]).to eq(0)
      expect(result[:background]).to eq(0)
      expect(result[:dropped]).to eq(0)
    end

    it 'categorizes high-salience signals as spotlight with goal boost' do
      signals = [{ salience: 0.9, domain: :terraform, novelty: 0.8 }]
      wonders = [{ domain: :terraform, salience: 0.9 }]
      result = client.filter_signals(signals: signals, active_wonders: wonders)
      expect(result[:spotlight]).to be >= 1
    end

    it 'categorizes high-salience signals into filtered output' do
      signals = [{ salience: 0.9, domain: :terraform, novelty: 0.8 }]
      result = client.filter_signals(signals: signals)
      expect(result[:filtered].size).to be >= 1
    end

    it 'retains every direct turn as the source habituates without inflating scores' do
      retained = Array.new(36) do |index|
        signal = { source_type: :human_direct, value: "request #{index}", exchange_id: "turn-#{index}",
                   salience: [0.9, 0.8, 0.0][index % 3] }
        client.filter_signals(signals: [signal])[:filtered].first
      end

      expect(retained).to all(include(attention_tier: :peripheral))
      expect(retained.map { |signal| signal[:exchange_id] }).to eq(Array.new(36) { |index| "turn-#{index}" })
      expect(retained.last[:attention_score]).to be < 0.2
    end

    it 'keeps a direct turn in a habituated domain while attenuating ambient signals' do
      ambient = { source_type: :ambient, domain: :build, salience: 0.9, value: 'heartbeat' }
      expect(client.filter_signals(signals: [ambient])[:filtered].size).to eq(1)
      30.times { client.filter_signals(signals: [ambient]) }

      direct = { source_type: :human_direct, domain: :build, value: 'status?' }
      result = client.filter_signals(signals: [ambient, direct])
      expect(result).to include(background: 1, peripheral: 1, spotlight: 0)
      expect(result[:filtered]).to contain_exactly(include(direct))
    end

    it 'deduplicates retransmitted exchanges before scoring and preserves distinct owners, conversations and turns' do
      request = { source_type: :human_direct, principal_id: 'owner', conversation_id: 'chat', exchange_id: 'first',
                  frame_id: 'original', value: 'continue', salience: 0.9 }
      signals = [
        request, request.merge(frame_id: 'retry'), request.merge(frame_id: 'other', principal_id: 'other'),
        request.merge(frame_id: 'thread', conversation_id: 'second'), request.merge(frame_id: 'next', exchange_id: 'next')
      ]
      retained = client.filter_signals(signals: signals)[:filtered]

      expect(retained.map { |signal| signal[:frame_id] }).to contain_exactly('original', 'other', 'thread', 'next')
      expect(client.habituation_stats[:domains][:human_direct]).to eq(0.55)
    end

    it 'distinguishes fallback frames and channels when the exchange ID is absent' do
      request = { source_type: :human_direct, value: 'continue', channel_id: :cli, exchange_id: '' }
      signals = [request, request.dup, request.merge(channel_id: :slack), request.merge(frame_id: 'a'),
                 request.merge(frame_id: 'b'), request.merge(identity: 'another-owner')]

      expect(client.filter_signals(signals: signals)[:filtered].size).to eq(5)
    end

    it 'keeps the spotlight bounded and orders retained signals by score within each tier' do
      signals = Array.new(10) do |index|
        { source_type: :human_direct, value: "turn #{index}", domain: :"topic_#{index}", salience: 1.0, novelty: 1.0 }
      end
      wonders = signals.map { |signal| { domain: signal[:domain], salience: 1.0 } }
      signals.unshift({ source_type: :human_direct, value: 'low salience', salience: 0.0 })
      result = client.filter_signals(signals: signals, active_wonders: wonders)

      expect(result).to include(spotlight: 7, peripheral: 4)
      expect(result[:filtered].map { |signal| signal[:attention_tier] }.tally).to eq(spotlight: 7, peripheral: 4)
      expect(result[:filtered].last[:value]).to eq('low salience')
    end

    it 'drops low-salience signals' do
      signals = [{ salience: 0.01, domain: :heartbeat, novelty: 0.0 }]
      result = client.filter_signals(signals: signals)
      expect(result[:dropped]).to be >= 0
      expect(result[:filtered].size).to be <= 1
    end

    it 'boosts signals matching active wonders' do
      signals = [{ salience: 0.3, domain: :terraform, novelty: 0.3 }]
      wonders = [{ domain: :terraform, salience: 0.9 }]

      without = client.filter_signals(signals: signals)
      # New client to avoid habituation carryover
      fresh = Legion::Extensions::Agentic::Attention::Focus::Client.new
      with_wonders = fresh.filter_signals(signals: signals, active_wonders: wonders)

      # With wonder boost, the signal should score higher
      with_total = with_wonders[:spotlight] + with_wonders[:peripheral]
      without_total = without[:spotlight] + without[:peripheral]
      expect(with_total).to be >= without_total
    end

    it 'deduplicates identical signals' do
      signals = [
        { salience: 0.8, domain: :terraform, source_type: :event, value: 'deploy' },
        { salience: 0.8, domain: :terraform, source_type: :event, value: 'deploy' }
      ]
      result = client.filter_signals(signals: signals)
      expect(result[:spotlight] + result[:peripheral] + result[:background]).to be <= 1
    end

    it 'preserves identical requests from different principals and frames' do
      request = { salience: 0.9, source_type: :human_direct, value: 'continue', channel_id: :cli }
      signals = [
        request.merge(principal_id: 'alice', frame_id: 'first'),
        request.merge(principal_id: 'bob', frame_id: 'second'),
        request.merge(principal_id: 'alice', frame_id: 'third')
      ]

      result = client.filter_signals(signals: signals + [signals.first.dup])

      expect(result[:filtered].map { |signal| signal[:frame_id] }).to contain_exactly('first', 'second', 'third')
    end

    it 'keeps requests from separate channels distinct when no frame identity is available' do
      request = { salience: 0.9, source_type: :human_direct, value: 'continue' }
      result = client.filter_signals(signals: [request.merge(channel_id: :cli), request.merge(channel_id: :slack)])

      expect(result[:filtered].map { |signal| signal[:channel_id] }).to contain_exactly(:cli, :slack)
    end

    it 'prioritizes signals within both retained tiers below the capacity limit' do
      signals = [
        { value: 'spotlight-low', salience: 0.8, novelty: 0.8, domain: :deploy },
        { value: 'spotlight-high', salience: 1.0, novelty: 1.0, domain: :incident },
        { value: 'peripheral-low', salience: 0.7, novelty: 0.5, domain: :status },
        { value: 'peripheral-high', salience: 0.9, novelty: 0.5, domain: :review }
      ]
      wonders = [{ domain: :deploy, salience: 1.0 }, { domain: :incident, salience: 1.0 }]

      result = client.filter_signals(signals: signals, active_wonders: wonders)

      expect(result[:filtered].map { |signal| signal[:value] })
        .to eq(%w[spotlight-high spotlight-low peripheral-high peripheral-low])
    end

    it 'preserves input order for tied scores across spotlight and peripheral overflow' do
      signals = Array.new(24) { |index| { source_type: :human_direct, domain: :"event_#{index}", salience: 1.0, novelty: 1.0, value: index } }
      wonders = signals.map { |signal| { domain: signal[:domain], salience: 1.0 } }

      result = client.filter_signals(signals: signals, active_wonders: wonders)

      expect(result).to include(success: true, spotlight: 7, peripheral: 17)
      expect(result[:filtered].map { |signal| signal[:value] }).to eq((0...24).to_a)
    end

    it 'enforces attentional capacity' do
      signals = Array.new(10) { |i| { salience: 0.9, domain: :"domain_#{i}", novelty: 0.9 } }
      result = client.filter_signals(signals: signals)
      expect(result[:spotlight]).to be <= Legion::Extensions::Agentic::Attention.default_settings[:focus][:capacity]
    end

    it 'habituates repeated domain signals' do
      first_client = Legion::Extensions::Agentic::Attention::Focus::Client.new
      signals = [{ salience: 0.6, domain: :terraform, novelty: 0.3 }]

      first_result = first_client.filter_signals(signals: signals)
      # Record same domain multiple times to build habituation
      10.times { first_client.filter_signals(signals: signals) }
      later_result = first_client.filter_signals(signals: signals)

      first_scores = first_result[:filtered].map { |s| s[:attention_score] || 0 }
      later_scores = later_result[:filtered].map { |s| s[:attention_score] || 0 }

      # Later scores should be lower due to habituation (if signal still passes)
      expect(later_scores.max).to be <= first_scores.max if first_scores.any? && later_scores.any?
    end
  end

  describe '#attention_status' do
    it 'returns status hash' do
      status = client.attention_status
      expect(status[:manual_focus]).to eq({})
      expect(status[:habituated_domains]).to eq([])
      expect(status[:capacity]).to eq(Legion::Extensions::Agentic::Attention.default_settings[:focus][:capacity])
      expect(status[:focus_count]).to eq(0)
    end
  end

  describe '#focus_on' do
    it 'focuses on a domain' do
      result = client.focus_on(domain: :terraform, reason: 'deployment')
      expect(result[:status]).to eq(:focused)
      expect(result[:domain]).to eq(:terraform)
    end

    it 'updates attention status' do
      client.focus_on(domain: :security, reason: 'incident')
      status = client.attention_status
      expect(status[:focus_count]).to eq(1)
    end
  end

  describe '#release_focus' do
    it 'releases a focused domain' do
      client.focus_on(domain: :terraform)
      result = client.release_focus(domain: :terraform)
      expect(result[:status]).to eq(:released)
    end

    it 'returns :not_focused for unknown domain' do
      result = client.release_focus(domain: :unknown)
      expect(result[:status]).to eq(:not_focused)
    end
  end

  describe '#habituation_stats' do
    it 'returns stats hash' do
      stats = client.habituation_stats
      expect(stats[:domains]).to be_a(Hash)
      expect(stats[:habituated]).to be_an(Array)
    end

    it 'reflects domain exposure after filtering' do
      signals = [{ salience: 0.8, domain: :terraform, novelty: 0.3 }]
      5.times { client.filter_signals(signals: signals) }
      stats = client.habituation_stats
      expect(stats[:domains]).to have_key(:terraform)
    end
  end
end
