# frozen_string_literal: true

require 'legion/extensions/agentic/attention/salience/actors/compute'

RSpec.describe Legion::Extensions::Agentic::Attention::Salience::Actor::Compute do
  subject(:actor) { described_class.new }

  it 'keeps idle timers neutral without manufacturing history or a dominant source' do
    runner = Module.new.extend(actor.runner_class)
    2.times do
      expect(runner.public_send(actor.runner_function)).to include(success: true, overall: 0.0, urgency: :background, dominant_source: nil)
    end

    expect(runner.salience_stats).to include(history_size: 0, overall: 0.0, baseline: 0.0, dominant: nil)
    expect(runner.salience_history[:entries]).to be_empty
    2.times { runner.compute_salience(tick_results: { emotion: { arousal: 0.5 } }) }
    expect(runner.salience_stats).to include(history_size: 2)
    expect(Module.new.extend(actor.runner_class).salience_stats).to include(history_size: 0)
    expect(runner).not_to respond_to(:salience_map)
  end

  it 'applies novelty once when a real source follows an empty timer tick' do
    runner = Module.new.extend(actor.runner_class)
    runner.public_send(actor.runner_function)
    signals = { emotion: { arousal: 0.5 } }
    expect(runner.compute_salience(tick_results: signals)).to include(overall: 0.3, dominant_source: :emotion)
    expect(runner.compute_salience(tick_results: signals)).to include(overall: 0.1)
  end

  it 'does not erase measured state or evict history when the timer has no observations' do
    runner = Module.new.extend(actor.runner_class)
    signals = { emotion: { arousal: 0.5 } }
    runner.compute_salience(tick_results: signals)
    runner.compute_salience(tick_results: { emotion: { arousal: 1.0 } })
    status = runner.salience_status
    history = runner.salience_history
    expect(status).to include(overall: 0.2, dominant: :emotion, trend: :falling)

    3.times do
      idle = runner.public_send(actor.runner_function)
      expect(idle).to include(success: true, overall: 0.0, urgency: :background, dominant_source: nil, conflicts: [], above_baseline: false)
    end

    expect(runner.salience_status).to eq(status)
    expect(runner.salience_history).to eq(history)
    expect(runner.salience_for(source: :emotion)).to include(salience: 0.2)
    expect(runner.compute_salience(tick_results: signals)).to include(overall: 0.1)
    expect(runner.salience_history[:entries].map { |entry| entry[:overall] }).to eq([0.3, 0.2, 0.1])
  end

  describe '#runner_class' do
    it 'points to the Salience runner' do
      expect(actor.runner_class).to eq Legion::Extensions::Agentic::Attention::Salience::Runners::Salience
    end
  end

  describe '#runner_function' do
    it 'is compute_salience' do
      expect(actor.runner_function).to eq 'compute_salience'
    end
  end

  describe '#time' do
    it 'runs every 12 seconds' do
      expect(actor.time).to eq 12
    end
  end

  it 'reads the configured cadence and first-run flag directly from the extension' do
    Legion::Settings.with_overlay(extensions: { agentic: { attention: { salience: { interval_seconds: 3.5, run_now: true } } } }) do
      expect(actor.time).to eq(3.5)
      expect(actor.run_now?).to be(true)
    end
    expect(actor.time).to eq(12)
    expect(actor.run_now?).to be(false)
  end

  it 'rejects a nonpositive timer interval' do
    Legion::Settings.with_overlay(extensions: { agentic: { attention: { salience: { interval_seconds: 0 } } } }) do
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
