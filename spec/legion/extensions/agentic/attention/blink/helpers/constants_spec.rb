# frozen_string_literal: true

RSpec.describe Legion::Extensions::Agentic::Attention::Blink::Helpers::Constants do
  let(:klass) { Class.new { include Legion::Extensions::Agentic::Attention::Blink::Helpers::Constants } }

  it 'defaults to 500 retained stimuli' do
    expect(Legion::Extensions::Agentic::Attention.default_settings[:blink][:max_stimuli]).to eq(500)
  end

  it 'defaults to a three-second blink' do
    expect(Legion::Extensions::Agentic::Attention.default_settings[:blink][:default_blink_duration]).to eq(3.0)
  end

  it 'defines PROCESSING_LABELS as frozen hash' do
    expect(klass::PROCESSING_LABELS).to be_frozen
    expect(klass::PROCESSING_LABELS.size).to eq(5)
  end

  it 'defines RECOVERY_LABELS as frozen hash' do
    expect(klass::RECOVERY_LABELS).to be_frozen
  end

  it 'defines STIMULUS_TYPES as frozen array' do
    expect(klass::STIMULUS_TYPES).to be_frozen
    expect(klass::STIMULUS_TYPES).to include(:visual, :auditory, :threat)
  end
end
