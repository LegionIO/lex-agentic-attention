# frozen_string_literal: true

require 'legion/extensions/agentic/attention/blink/actors/decay'

RSpec.describe Legion::Extensions::Agentic::Attention::Blink::Actor::Decay do
  subject(:actor) { described_class.new }

  it 'uses the same blink state as the runner without a client constructor' do
    runner = Module.new.extend(actor.runner_class)
    allow(Time).to receive(:now).and_return(Time.utc(2026, 1, 1))
    runner.force_blink

    expect(runner.public_send(actor.runner_function)).to include(success: true, blink_active: true, recovery_level: 0.0)
    expect(Module.new.extend(actor.runner_class).public_send(actor.runner_function)).to include(blink_active: false)
    expect(runner).not_to respond_to(:engine)
  end

  describe '#runner_class' do
    it 'points to the AttentionalBlink runner' do
      expect(actor.runner_class).to eq Legion::Extensions::Agentic::Attention::Blink::Runners::AttentionalBlink
    end
  end

  describe '#runner_function' do
    it 'is decay_blink' do
      expect(actor.runner_function).to eq 'decay_blink'
    end
  end

  describe '#time' do
    it 'runs every 15 seconds' do
      expect(actor.time).to eq 15
    end
  end

  it 'reads the configured cadence and first-run flag directly from the extension' do
    Legion::Settings.with_overlay(extensions: { agentic: { attention: { blink: { interval_seconds: 3.5, run_now: true } } } }) do
      expect(actor.time).to eq(3.5)
      expect(actor.run_now?).to be(true)
    end
    expect(actor.time).to eq(15)
    expect(actor.run_now?).to be(false)
  end

  it 'rejects a nonpositive timer interval' do
    Legion::Settings.with_overlay(extensions: { agentic: { attention: { blink: { interval_seconds: 0 } } } }) do
      expect { actor.time }.to raise_error(ArgumentError, /interval_seconds/)
    end
  end

  describe '#run_now?' do
    it { expect(actor.run_now?).to be false }
  end

  describe '#use_runner?' do
    it { expect(actor.use_runner?).to be false }
  end

  describe '#check_subtask?' do
    it { expect(actor.check_subtask?).to be false }
  end

  describe '#generate_task?' do
    it { expect(actor.generate_task?).to be false }
  end
end
