# frozen_string_literal: true

require 'legion/extensions/agentic/attention/arousal/actors/update'
require 'legion/extensions/agentic/attention/feature_binding/actors/decay'
require 'legion/extensions/agentic/attention/regulation/actors/update'
require 'legion/extensions/agentic/attention/schema/actors/decay'
require 'legion/extensions/agentic/attention/signal_detection/actors/update'

RSpec.describe Legion::Extensions::Agentic::Attention, 'actor intervals' do
  [
    [Legion::Extensions::Agentic::Attention::Arousal::Actor::Update, :arousal, :interval_seconds, 30],
    [Legion::Extensions::Agentic::Attention::FeatureBinding::Actor::Decay, :feature_binding, :interval_seconds, 30],
    [Legion::Extensions::Agentic::Attention::Regulation::Actor::Update, :regulation, :interval_seconds, 60],
    [Legion::Extensions::Agentic::Attention::Schema::Actor::Decay, :schema, :interval_seconds, 30],
    [Legion::Extensions::Agentic::Attention::SignalDetection::Actor::Update, :signal_detection, :interval_seconds, 60]
  ].each do |actor, section, key, seconds|
    it "uses #{section}.#{key} at timer startup and preserves its original default" do
      target = actor.allocate
      expect(target.time).to eq(seconds)
      settings = { agentic: { attention: { section => { key => 17.5 } } } }
      Legion::Settings.with_overlay(extensions: settings) { expect(target.time).to eq(17.5) }
      expect(target.time).to eq(seconds)
    end

    it "rejects an invalid #{section}.#{key} before scheduling work" do
      [0, -1, nil, false, '30', Float::NAN, Float::INFINITY].each do |value|
        settings = { agentic: { attention: { section => { key => value } } } }
        Legion::Settings.with_overlay(extensions: settings) do
          expect { actor.allocate.time }.to raise_error(ArgumentError, /#{section}\.#{key}/)
        end
      end
    end
  end
end
