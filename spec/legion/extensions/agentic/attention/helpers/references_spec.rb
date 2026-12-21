# frozen_string_literal: true

require 'legion/extensions/agentic/attention/helpers/references'

RSpec.describe Legion::Extensions::Agentic::Attention::Helpers::References do
  def digest(number)
    format('%064x', number)
  end

  def reference(number, **attributes)
    { id: digest(number), topic: 'service', value: 'baseline', source: 'inferred' }.merge(attributes)
  end

  def ranked(candidates, content:, limit: 10, recent_ids: [])
    cues = described_class.reference_cues(content: content)
    described_class.rank_references(candidates: candidates, cues: cues, limit: limit, recent_ids: recent_ids)
  end

  private :digest, :reference, :ranked

  around do |example|
    agentic = Legion::Settings[:extensions][:agentic]
    previous = agentic[:attention]
    agentic[:attention] = Legion::Extensions::Agentic::Attention.default_settings
    example.run
  ensure
    agentic[:attention] = previous
  end

  it 'keeps selection on the helper with no entry point wrappers or retained data' do
    expect(Legion::Extensions::Agentic::Attention).not_to respond_to(:reference_cues)
    expect(Legion::Extensions::Agentic::Attention).not_to respond_to(:rank_references)
    expect(Legion::Extensions::Agentic::Attention.const_defined?(:References, false)).to be(false)
    expect(described_class).not_to respond_to(:reference_policy)
    expect(described_class.instance_variables).to be_empty
    expect(described_class.settings).to equal(Legion::Settings[:extensions][:agentic][:attention])
  end

  describe 'extension settings' do
    let(:configured) { Legion::Settings[:extensions][:agentic][:attention] }

    it 'reserves only the configured share for unmatched recent references' do
      rows = [reference(1), reference(2), reference(3, topic: 'unrelated')]
      configured[:references] = configured[:references].merge(recent_share: 0.5)
      expect(ranked(rows, content: 'service', limit: 2, recent_ids: [digest(3)])).to eq([digest(1), digest(3)])
      configured[:references][:recent_share] = 0
      expect(ranked(rows, content: 'service', limit: 2, recent_ids: [digest(3)])).to eq([digest(1), digest(2)])
      configured[:references][:recent_share] = 1.1
      expect { ranked(rows, content: 'service') }.to raise_error(ArgumentError, /recent_share/)
    end

    it 'uses the registered nested defaults for reference selection' do
      defaults = Legion::Extensions::Agentic::Attention.default_settings
      expect(defaults.fetch(:references)).to include(max_references: 10, max_cues: 64, max_recent: 2, max_bytes: 8192)
      initial = described_class.reference_cues(content: 'How about release rollback?')
      expect(initial).to eq(%w[release rollback])
      expect(configured).to eq(defaults)
      expect(Legion::Settings.get.merged_modules[:extensions][:agentic][:attention]).to eq(defaults)
      expect(described_class.reference_cues(content: 'How about release rollback?')).to eq(initial)
    end

    it 'reads fresh partial settings without changing them or accepting override keywords' do
      configured[:references] = configured[:references].merge(max_cues: 3, max_bytes: 40).freeze
      text = 'alpha beta gamma delta'
      expect(described_class.reference_cues(content: text, max_cues: 1)).to eq(%w[alpha beta delta])
      expect(described_class.reference_cues(content: 'é' * 21)).to eq([])
      configured[:references] = configured[:references].merge(max_cues: 1)
      expect(described_class.reference_cues(content: text)).to eq(%w[alpha])
    end

    it 'limits both references and recent context without spilling in older IDs' do
      rows = Array.new(12) { |index| reference(index) }
      recent = [digest(9), digest(8), digest(7)]
      expect(ranked(rows, content: 'service', limit: 50).size).to eq(10)
      configured[:references] = configured[:references].merge(max_references: 3, max_recent: 1)
      expect(ranked(rows, content: 'service', limit: 50).size).to eq(3)
      expect(ranked(rows, content: 'service', limit: 2).size).to eq(2)
      expect(ranked(rows, content: 'What about that?', recent_ids: recent)).to eq([digest(9)])
      configured[:references] = configured[:references].merge(max_recent: 0)
      expect(ranked(rows, content: 'What about that?', recent_ids: recent)).to be_empty
    end

    it 'replaces the default stop words and normalizes configured vocabulary' do
      configured[:references] = configured[:references].merge(stop_words: %w[ＦＯＣＵＳ Straße])
      expect(described_class.reference_cues(content: 'HOW focus STRASSE backup')).to eq(%w[how backup])
      configured[:references] = configured[:references].merge(stop_words: [])
      expect(described_class.reference_cues(content: 'how focus')).to eq(%w[how focus])
    end

    it 'counts a cue once at the strongest configured field weight, regardless of repeats or order' do
      rows = [
        reference(1, value: 'disk'),
        reference(2, topic: 'disk', cues: %w[disk disk], value: 'disk disk'),
        reference(3, topic: 'disk')
      ]
      expect(ranked(rows, content: 'disk')).to eq([digest(2), digest(3), digest(1)])
      overrides = { field_weights: { value: 5 } }
      Legion::Settings.with_overlay(extensions: { agentic: { attention: { references: overrides } } }) do
        expect(ranked(rows, content: 'disk')).to eq([digest(1), digest(2), digest(3)])
      end
      expect(overrides[:field_weights]).to eq(value: 5)
      expect(configured[:references][:field_weights][:value]).to eq(1)
    end

    it 'rejects invalid limits, field weights and vocabulary before processing content' do
      invalid = [
        nil, { max_cues: -1 }, { max_cues: 1.5 }, { max_cues: 65 },
        { max_references: '2' }, { max_references: 11 }, { max_recent: 3 }, { max_recent: -1 },
        { max_bytes: 0 }, { max_bytes: 8193 }, { field_weights: [] }, { field_weights: { topic: 0 } },
        { field_weights: { value: Float::NAN } }, { stop_words: 'input' }, { stop_words: [''] }, { stop_words: [nil] }
      ]
      invalid.each do |value|
        Legion::Settings.with_overlay(extensions: { agentic: { attention: { references: value } } }) do
          expect { described_class.validate!(references: described_class.settings[:references]) }.to raise_error(ArgumentError, /references/)
          expect { described_class.reference_cues(content: 'release') }.to raise_error(ArgumentError, /references/)
          expect { described_class.rank_references(candidates: [], cues: [], limit: 1) }.to raise_error(ArgumentError, /references/)
        end
      end
    end
  end

  it 'accepts extra turn context in both selection stages' do
    cues = described_class.reference_cues(content: 'rollback', exchange_id: 'turn')
    ids = described_class.rank_references(
      candidates: [reference(1, topic: 'rollback')], cues: cues, limit: 2, recent_ids: [], exchange_id: 'turn'
    )
    expect(ids).to eq([digest(1)])
  end

  describe '.reference_cues' do
    it 'uses normalized Unicode including combining marks, mixed widths and unsegmented text' do
      result = described_class.reference_cues(content: "ＲＯＬＬＢＡＣＫ re\u0301sume\u0301 Straße 备份策略")
      expect(result).to include('rollback', 'résumé', 'strasse', '备份', '策略')
    end

    it 'keeps the stored cue size limit in bytes after normalization' do
      fitting = 'é' * 32
      expect(described_class.reference_cues(content: "#{fitting} #{fitting}a")).to eq([fitting])
    end

    it 'keeps the end of a long turn, drops repeated terms and limits input and output' do
      text = "rollback rollback #{Array.new(100) { |n| "task#{n}" }.join(' ')} observability"
      result = described_class.reference_cues(content: text)
      expect(result).to include('rollback', 'observability')
      expect(result.uniq.size).to eq(result.size)
      expect(result.size).to be <= 64
      expect(described_class.reference_cues(content: 'a' * 8193)).to eq([])
      expect(described_class.reference_cues(content: "\xFF".b.force_encoding('UTF-8'))).to eq([])
    end
  end

  describe '.rank_references' do
    it 'reads at most six stored cues per record even when more query cues are allowed' do
      padding = Array.new(5, 'baseline')
      rows = [reference(1, cues: padding + %w[rollback]), reference(2, cues: padding + %w[service rollback])]
      expect(ranked(rows, content: 'rollback')).to eq([digest(1)])
    end

    it 'finds older specific topics across the whole authorized candidate set' do
      candidates = Array.new(200) { |n| reference(n, topic: 'release') }
      candidates << reference(888, topic: 'rollback')
      result = ranked(candidates, content: 'Can you help me review the release and check rollback?', limit: 3)
      expect(result.first).to eq(digest(888))
      expect(result.size).to eq(3)
    end

    it 'gives topics more weight than repeated words in a value' do
      candidates = [reference(1, value: 'checks checks checks'), reference(2, cues: %w[checks]),
                    reference(3, topic: 'checks')]
      expect(ranked(candidates, content: 'checks')).to eq([digest(3), digest(2), digest(1)])
    end

    it 'breaks ties with current thread, established sources and independent evidence' do
      candidates = [
        reference(1, evidence_ids: [digest(10)] * 10),
        reference(2, evidence_ids: [digest(10), digest(11)]),
        reference(3, reason: 'conflicting_values'), reference(4, source: 'explicit'),
        reference(5, source: 'explicit', reason: 'needs_confirmation')
      ]
      result = ranked(candidates, content: 'service', recent_ids: [digest(3)])
      expect(result).to eq([digest(3), digest(4), digest(2), digest(1), digest(5)])
    end

    it 'reserves a small amount of room for indirect references without filling every slot' do
      candidates = Array.new(12) { |n| reference(n) }
      recent = [digest(11), digest(8), digest(3)]
      expect(ranked(candidates, content: 'What about that?', recent_ids: recent)).to eq(recent.first(2))
      expect(ranked(candidates, content: 'Et celui-là ?', limit: 1, recent_ids: recent)).to eq(recent.first(1))
      expect(ranked(candidates, content: 'それはどうですか？', recent_ids: recent)).to eq(recent.first(2))
      expect(ranked(candidates, content: 'それはどうですか？')).to eq([])
    end

    it 'never fills unused slots with unrelated private records from another thread' do
      records = [reference(1, topic: 'Informe de inventario', value: 'Necesito ayuda con el informe para mi equipo'),
                 reference(2, topic: 'Paella valenciana', value: 'Receta de arroz')]
      question = '¿Puedes darme una receta para cocinar paella con mi familia?'
      expect(ranked(records.first(1), content: question)).to eq([])
      expect(ranked(records, content: question)).to eq([digest(2)])
      expect(ranked(records, content: 'Dime más', recent_ids: [digest(999)])).to eq([])
    end

    it 'does not reuse French pronouns and generic multilingual question fragments as a topic' do
      records = [
        reference(1, topic: 'Le rapport de stock', value: 'Et celui-ci est pour nous.'),
        reference(2, topic: '¿Y eso?', value: 'Para mí, por favor'),
        reference(3, topic: '収支はどうですか？', value: 'それについて教えてください。'),
        reference(4, topic: '可以检查库存吗？', value: '这个问题')
      ]
      ['Et celui-là ?', 'Qu’en est-il de celui-ci ?', '¿Y eso?', 'それはどうですか？', '这个怎么样？'].each do |question|
        expect(ranked(records, content: question)).to be_empty
      end
      expect(ranked(records, content: 'Quel est le stock disponible ?')).to eq([digest(1)])
      expect(ranked(records, content: '库存还有多少？')).to eq([digest(4)])
    end

    it 'never substitutes an older row for an unavailable immediate antecedent' do
      rows = [reference(1, revoked: true), reference(2), reference(3)]
      recent = [digest(1), digest(999), digest(2)]
      expect(ranked(rows, content: 'What about that?', recent_ids: recent)).to be_empty
    end

    it 'keeps an indirect same-thread alternative beside strong matches' do
      candidates = Array.new(8) { |n| reference(n) }
      candidates << reference(9, topic: 'project')
      result = ranked(candidates, content: 'service', limit: 3, recent_ids: [digest(9)])
      expect(result).to eq([digest(0), digest(1), digest(9)])
    end

    it 'does not use stale references, untrusted identifiers or conflicting duplicates' do
      candidates = [reference(1), reference(1, topic: 'other'), reference(2, revoked: true),
                    reference(3, status: 'resolved'), reference(4, superseded: true), reference(5, id: 'plaintext'),
                    reference(6), reference(6).dup, nil]
      expect(ranked(candidates, content: 'service', recent_ids: [digest(2), digest(999)])).to eq([digest(6)])
    end

    it 'does not retain prior calls or modify caller records and returns copies of opaque IDs only' do
      rows = [reference(7, topic: '数据库备份').freeze, reference(8, topic: 'rollback').freeze].freeze
      result = ranked(rows, content: '可以讨论备份策略吗？', limit: 1)
      expect(result).to eq([digest(7)])
      result.first.clear
      expect(rows.first[:id]).to eq(digest(7))
      expect(ranked([], content: '备份', recent_ids: [digest(7)])).to eq([])
      expect(ranked(rows, content: 'rollback', limit: 0)).to eq([])
      expect(ranked(rows, content: 'rollback', limit: 1)).to eq([digest(8)])
    end
  end
end
