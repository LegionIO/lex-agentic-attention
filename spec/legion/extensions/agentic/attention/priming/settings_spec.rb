# frozen_string_literal: true

require 'spec_helper'

RSpec.describe Legion::Extensions::Agentic::Attention::Priming do
  let(:defaults) { Legion::Extensions::Agentic::Attention.default_settings[:priming] }

  describe 'prime boost' do
    it 'is a positive float' do
      expect(defaults[:prime_boost]).to be > 0.0
      expect(defaults[:prime_boost]).to be <= 1.0
    end
  end

  describe 'prime decay' do
    it 'is a positive float less than boost' do
      expect(defaults[:prime_decay]).to be > 0.0
      expect(defaults[:prime_decay]).to be < defaults[:prime_boost]
    end
  end

  describe 'spread factor' do
    it 'is between 0 and 1' do
      expect(defaults[:spread_factor]).to be_between(0.0, 1.0).exclusive
    end
  end

  describe 'max spread hops' do
    it 'is a positive integer' do
      expect(defaults[:max_spread_hops]).to be_a(Integer)
      expect(defaults[:max_spread_hops]).to be > 0
    end
  end

  describe 'prime threshold' do
    it 'is a small positive float' do
      expect(defaults[:prime_threshold]).to be > 0.0
      expect(defaults[:prime_threshold]).to be < defaults[:prime_boost]
    end
  end

  describe 'association defaults' do
    it 'has floor less than ceiling' do
      expect(defaults[:association_floor]).to be < defaults[:association_ceiling]
    end

    it 'has default between floor and ceiling' do
      expect(defaults[:default_association_strength]).to be_between(
        defaults[:association_floor], defaults[:association_ceiling]
      )
    end
  end
end
