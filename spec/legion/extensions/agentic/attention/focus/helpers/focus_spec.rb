# frozen_string_literal: true

RSpec.describe Legion::Extensions::Agentic::Attention::Focus::Helpers::Focus do
  it 'accepts new context throughout keyword-based scoring and deduplication' do
    request = { source_type: :human_direct, value: 'resume' }
    expect(described_class.deduplicate(signals: [request, request], exchange_id: 'turn')).to eq([request])
    expect(described_class.score_signal(signal: request, exchange_id: 'turn')).to be_between(0.0, 1.0)
  end

  describe '.score_signal' do
    it 'returns a float between 0 and 1' do
      score = described_class.score_signal(signal: { salience: 0.5, novelty: 0.5 })
      expect(score).to be_between(0.0, 1.0)
    end

    it 'returns higher scores for high salience signals' do
      high = described_class.score_signal(signal: { salience: 0.9, novelty: 0.5 })
      low = described_class.score_signal(signal: { salience: 0.1, novelty: 0.5 })
      expect(high).to be > low
    end

    it 'reduces score with high habituation' do
      fresh = described_class.score_signal(signal: { salience: 0.5 }, habituation_level: 0.0)
      habituated = described_class.score_signal(signal: { salience: 0.5 }, habituation_level: 0.9)
      expect(fresh).to be > habituated
    end

    it 'increases score with goal relevance' do
      no_goal = described_class.score_signal(signal: { salience: 0.5 }, goal_relevance: 0.0)
      with_goal = described_class.score_signal(signal: { salience: 0.5 }, goal_relevance: 1.0)
      expect(with_goal).to be > no_goal
    end

    it 'clamps result to 1.0 max' do
      score = described_class.score_signal(signal: { salience: 1.0, novelty: 1.0 },
                                           habituation_level: 0.0, goal_relevance: 1.0)
      expect(score).to eq(1.0)
    end
  end

  describe '.extract_salience' do
    it 'returns salience from signal hash' do
      expect(described_class.extract_salience(signal: { salience: 0.7 })).to eq(0.7)
    end

    it 'falls back to attention_score' do
      expect(described_class.extract_salience(signal: { attention_score: 0.4 })).to eq(0.4)
    end

    it 'defaults to 0.0 for non-hash' do
      expect(described_class.extract_salience(signal: 'not a hash')).to eq(0.0)
    end

    it 'defaults to 0.0 for missing key' do
      expect(described_class.extract_salience(signal: {})).to eq(0.0)
    end
  end

  describe '.extract_novelty' do
    it 'returns novelty from signal hash' do
      expect(described_class.extract_novelty(signal: { novelty: 0.8 })).to eq(0.8)
    end

    it 'defaults to 0.5' do
      expect(described_class.extract_novelty(signal: {})).to eq(0.5)
    end

    it 'defaults to 0.5 for non-hash' do
      expect(described_class.extract_novelty(signal: 42)).to eq(0.5)
    end
  end

  describe '.extract_domain' do
    it 'returns domain from signal hash' do
      expect(described_class.extract_domain(signal: { domain: :terraform })).to eq(:terraform)
    end

    it 'falls back to source_type' do
      expect(described_class.extract_domain(signal: { source_type: :consul })).to eq(:consul)
    end

    it 'defaults to :general' do
      expect(described_class.extract_domain(signal: {})).to eq(:general)
    end

    it 'defaults to :general for non-hash' do
      expect(described_class.extract_domain(signal: nil)).to eq(:general)
    end
  end

  describe '.tag_signal' do
    it 'merges attention metadata into the signal' do
      signal = { salience: 0.8, domain: :terraform }
      tagged = described_class.tag_signal(signal: signal, attention_score: 0.75, attention_tier: :spotlight)
      expect(tagged[:attention_score]).to eq(0.75)
      expect(tagged[:attention_tier]).to eq(:spotlight)
      expect(tagged[:salience]).to eq(0.8)
    end

    it 'returns non-hash signals unchanged' do
      result = described_class.tag_signal(signal: 'string', attention_score: 0.5, attention_tier: :peripheral)
      expect(result).to eq('string')
    end
  end

  describe '.attention_tier' do
    it 'returns :spotlight for >= 0.7' do
      expect(described_class.attention_tier(score: 0.7)).to eq(:spotlight)
      expect(described_class.attention_tier(score: 0.95)).to eq(:spotlight)
    end

    it 'keeps a low-scored direct request visible and tolerates additional context' do
      expect(described_class.attention_tier(score: 0.01, source_type: :human_direct, exchange_id: 'turn')).to eq(:peripheral)
    end

    it 'returns :peripheral for >= 0.4' do
      expect(described_class.attention_tier(score: 0.4)).to eq(:peripheral)
      expect(described_class.attention_tier(score: 0.69)).to eq(:peripheral)
    end

    it 'returns :background for >= BACKGROUND_THRESHOLD' do
      expect(described_class.attention_tier(score: 0.2)).to eq(:background)
      expect(described_class.attention_tier(score: 0.39)).to eq(:background)
    end

    it 'returns :filtered for below BACKGROUND_THRESHOLD' do
      expect(described_class.attention_tier(score: 0.19)).to eq(:filtered)
      expect(described_class.attention_tier(score: 0.0)).to eq(:filtered)
    end
  end

  describe '.deduplicate' do
    it 'removes duplicate signals by identity' do
      signals = [
        { domain: :terraform, source_type: :event, value: 'deploy' },
        { domain: :terraform, source_type: :event, value: 'deploy' },
        { domain: :vault, source_type: :event, value: 'rotate' }
      ]
      result = described_class.deduplicate(signals: signals)
      expect(result.size).to eq(2)
    end

    it 'preserves unique signals' do
      signals = [
        { domain: :a, value: 1 },
        { domain: :b, value: 2 },
        { domain: :c, value: 3 }
      ]
      expect(described_class.deduplicate(signals: signals).size).to eq(3)
    end

    it 'returns empty array for empty input' do
      expect(described_class.deduplicate(signals: [])).to eq([])
    end
  end
end
