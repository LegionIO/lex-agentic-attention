# frozen_string_literal: true

RSpec.describe Legion::Extensions::Agentic::Attention::Salience::Helpers::Constants do
  let(:defaults) { Legion::Extensions::Agentic::Attention.default_settings[:salience] }

  describe 'SALIENCE_SOURCES' do
    it 'defines exactly 8 sources' do
      expect(described_class::SALIENCE_SOURCES.size).to eq(8)
    end

    it 'includes all expected sources' do
      %i[emotion mood attention curiosity homeostasis trust empathy volition].each do |source|
        expect(described_class::SALIENCE_SOURCES).to include(source)
      end
    end

    it 'is frozen' do
      expect(described_class::SALIENCE_SOURCES).to be_frozen
    end
  end

  describe 'default source weights' do
    it 'has a weight for every source' do
      described_class::SALIENCE_SOURCES.each do |source|
        expect(defaults[:source_weights]).to have_key(source)
      end
    end

    it 'weights sum to 1.0' do
      total = defaults[:source_weights].values.sum
      expect(total).to be_within(0.001).of(1.0)
    end

    it 'assigns emotion the highest weight' do
      expect(defaults[:source_weights][:emotion]).to eq(0.20)
    end

    it 'is frozen' do
      expect(defaults[:source_weights]).to be_frozen
    end
  end

  describe 'URGENCY_LEVELS' do
    it 'defines exactly 5 levels' do
      expect(described_class::URGENCY_LEVELS.size).to eq(5)
    end

    it 'includes critical, high, moderate, low, background' do
      %i[critical high moderate low background].each do |level|
        expect(described_class::URGENCY_LEVELS).to include(level)
      end
    end

    it 'is frozen' do
      expect(described_class::URGENCY_LEVELS).to be_frozen
    end
  end

  describe 'default urgency thresholds' do
    it 'has a threshold for every urgency level' do
      described_class::URGENCY_LEVELS.each do |level|
        expect(defaults[:urgency_thresholds]).to have_key(level)
      end
    end

    it 'covers the full range from 0 to 1' do
      thresholds = defaults[:urgency_thresholds].values
      expect(thresholds.min).to eq(0.0)
      expect(thresholds.max).to eq(0.9)
    end

    it 'sets critical at 0.9' do
      expect(defaults[:urgency_thresholds][:critical]).to eq(0.9)
    end

    it 'sets background at 0.0' do
      expect(defaults[:urgency_thresholds][:background]).to eq(0.0)
    end
  end

  describe 'numeric settings' do
    it 'limits history reports to the 10 latest entries by default' do
      expect(defaults[:history_limit]).to eq(10)
    end

    it 'retains up to 50 entries by default' do
      expect(defaults[:max_history]).to eq(50)
    end

    it 'defaults the integration alpha to 0.3' do
      expect(defaults[:integration_alpha]).to eq(0.3)
    end

    it 'defaults the novelty boost to 0.2' do
      expect(defaults[:novelty_boost]).to eq(0.2)
    end

    it 'defaults the conflict threshold to 0.3' do
      expect(defaults[:conflict_threshold]).to eq(0.3)
    end
  end
end
