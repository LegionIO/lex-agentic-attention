# lex-agentic-attention

Domain consolidation gem for attention, perception, and signal processing. Bundles 24 source extensions into one loadable unit under `Legion::Extensions::Agentic::Attention`.

## Overview

**Gem**: `lex-agentic-attention`
**Version**: 0.1.16
**Namespace**: `Legion::Extensions::Agentic::Attention`

## Sub-Modules

| Sub-Module | Source Gem | Purpose |
|---|---|---|
| `Attention::Focus` | `lex-attention` | Selective attention filter — Miller's Law (7±2), habituation, goal-directed amplification |
| `Attention::Economy` | `lex-attention-economy` | Attention as scarce resource — allocation budgets, ROI tracking |
| `Attention::Regulation` | `lex-attention-regulation` | Top-down and bottom-up attention regulation |
| `Attention::Schema` | `lex-attention-schema` | Self-model of the attention system itself |
| `Attention::Spotlight` | `lex-attention-spotlight` | Spotlight metaphor — illumination radius, dimmer control |
| `Attention::Switching` | `lex-attention-switching` | Voluntary/involuntary attention shifts, switch cost tracking |
| `Attention::Blink` | `lex-attentional-blink` | Rapid succession signal suppression — temporal attention limits |
| `Attention::Telescope` | `lex-cognitive-telescope` | Long-range attentional focus |
| `Attention::Lens` | `lex-cognitive-lens` | Attentional focus shaping |
| `Attention::Prism` | `lex-cognitive-prism` | Multi-spectrum signal decomposition |
| `Attention::Lighthouse` | `lex-cognitive-lighthouse` | Beacon-based attentional guidance |
| `Attention::Blindspot` | `lex-cognitive-blindspot` | Attentional blind spots and gaps |
| `Attention::Kaleidoscope` | `lex-cognitive-kaleidoscope` | Multi-faceted attentional patterns |
| `Attention::Synesthesia` | `lex-cognitive-synesthesia` | Cross-modal attentional blending |
| `Attention::Arousal` | `lex-arousal` | Yerkes-Dodson inverted-U — optimal performance at moderate arousal |
| `Attention::Salience` | `lex-salience` | Weighted integration from eight cognitive sources |
| `Attention::SensoryGating` | `lex-sensory-gating` | Pre-attentive filtering of redundant stimuli (P50 model) |
| `Attention::SignalDetection` | `lex-signal-detection` | SDT modeling — sensitivity (d'), response bias (beta) |
| `Attention::Subliminal` | `lex-subliminal` | Below-threshold signal processing |
| `Attention::LatentInhibition` | `lex-latent-inhibition` | Learned irrelevance — reduced processing of previously irrelevant stimuli |
| `Attention::Surprise` | `lex-surprise` | Surprise signal computation from violated expectations |
| `Attention::RelevanceTheory` | `lex-relevance-theory` | Cognitive effort vs. contextual effect optimization |
| `Attention::Priming` | `lex-priming` | Prior exposure boosts related processing |
| `Attention::FeatureBinding` | `lex-feature-binding` | Binding separately-processed features into unified percepts |

## Actors

| Actor | Default interval | What It Does |
|-------|----------|--------------|
| `Arousal::Actor::Update` | Every 30s | Updates arousal level using Yerkes-Dodson model |
| `Blink::Actor::Decay` | Every 15s | Decays attentional blink suppression window |
| `FeatureBinding::Actor::Decay` | Every 30s | Decays bound feature groups |
| `Regulation::Actor::Update` | Every 60s | Applies top-down/bottom-up regulation updates |
| `Salience::Actor::Compute` | Every 12s | An idle tick reports background urgency and preserves the last measured state. |
| `Schema::Actor::Decay` | Every 30s | Decays attention schema entries |
| `SignalDetection::Actor::Update` | Every 60s | Updates SDT sensitivity (d') and response bias (beta) |

## Installation

```ruby
gem 'lex-agentic-attention'
```

## Usage

Focus keeps each `:human_direct` request in the spotlight or peripheral output even
when its measured attention score falls through habituation. Ambient signals
still pass through the usual thresholds. Within a batch, the first direct
signal for each owner, conversation and exchange wins. Distinct exchanges can
repeat the same words. Callers own replay protection across batches.

A standalone client keeps its manual focus and habituation history in memory.
Use a separate client for each independent owner when you omit `domain_counts:`.

```ruby
require 'legion/extensions/agentic/attention/focus/client'

client = Legion::Extensions::Agentic::Attention::Focus::Client.new
incoming = [{ source_type: :human_direct, value: 'Review rollback', exchange_id: 'turn-1' }]
result = client.filter_signals(signals: incoming)
# => { success: true, filtered: [...], spotlight: 0, peripheral: 1, background: 0, dropped: 0 }
```

When one receiver serves multiple projects, pass `domain_counts:` for each
batch. The caller selects the current owner and project and supplies counts of
previously accepted observations. Use `{}` for a new project. Keys must be unique
nonempty domain names and counts must be nonnegative integers.

```ruby
client.filter_signals(
  signals: [{ source_type: :human_direct, domain: 'release_review', salience: 0.9 }],
  domain_counts: { 'release_review' => 2 },
  active_wonders: [{ domain: 'release_review', salience: 0.95 }]
)
```

Each prior observation contributes the configured rate less decay, floored
at zero. The current signal adds one exposure before the ceiling and its own
novelty adjustment apply. Only the supplied agenda can add a goal boost.
Scoring leaves receiver state unchanged, so retries and restarts with the
same history give the same result.

In a LegionIO host with the extension loaded, the Economy and Spotlight
clients also use the host's injected helpers.

```ruby
# Check attention economy status
economy = Legion::Extensions::Agentic::Attention::Economy::Client.new
economy.attention_economy_status
# => { total_budget:, spent:, available:, utilization:, demand_count:, ... }

# Focus the spotlight on a specific target
spotlight = Legion::Extensions::Agentic::Attention::Spotlight::Client.new
target = spotlight.register_target(label: 'critical_alert', domain: :safety, salience: 0.9, relevance: 0.9)
spotlight.focus_spotlight(target_id: target[:target_id])
spotlight.release_spotlight
```

### Choosing references for a conversation

Pass facts and hypotheses for one authorized agent, person and project, newest
first. Supply only IDs grounded in the immediately preceding episode of this
conversation. Leave `recent_ids` empty for new threads or missing evidence.
The caller authenticates the person and performs consent, visibility, and deletion
checks before selection and again before using the result.

```ruby
require 'legion/extensions/agentic/attention/helpers/references'

records = [{ id: 'a' * 64, topic: 'migration rollback' }, { id: 'b' * 64, topic: 'storage' }]
cues = Legion::Extensions::Agentic::Attention::Helpers::References.reference_cues(content: 'Could we revisit the migration rollback?')
ids = Legion::Extensions::Agentic::Attention::Helpers::References.rank_references(
  candidates: records, cues: cues, recent_ids: [], limit: 6
)
# => ['a' * 64]
```

Each candidate has a 64-character lowercase hexadecimal `id` and a `topic` or
`value`. Optional fields include `cues`, `evidence_ids`, `source` and `reason`.
Unicode normalization and case folding handle alternate spellings of the
same characters. Adjacent character pairs support scripts that commonly omit
word spaces. Each distinct matching term contributes only its strongest field
weight. A term repeated in the topic, stored cues and value therefore counts
once. Rarer terms carry more weight across the authorized records. Thread
recency, established evidence, explicit source, distinct support and original
order break ties. Conflicting copies of the same ID are excluded.

The result contains at most ten IDs. Cross-thread references require a matching
cue. Up to two verified same-thread IDs can still help resolve “what about that
one?” when the wording or language changes. Recency cannot prove equivalence
or confirm a hypothesis. Cues contain words from the input and must stay local.
Neither method retains state, logs content, invokes a model or sends data.

### Focus settings

Set any subset under `extensions.agentic.attention.focus`. The extension registers
its defaults once when its settings file loads. Existing values take precedence.
The settings loader replays defaults on reload. Each batch reads and validates
the current values before recording exposure. A lower capacity affects the next batch or
manual focus request. Existing manual focus entries remain available for release.

| Setting | Default |
| --- | --- |
| `capacity`, `max_manual_focus` | 7, 3 |
| `weights.intrinsic`, `weights.goal_relevance`, `weights.novelty`, `weights.habituation` | 0.3, 0.3, 0.2, 0.2 |
| `spotlight_threshold`, `peripheral_threshold`, `background_threshold` | 0.7, 0.4, 0.2 |
| `focus_boost`, `wonder_weight`, `default_wonder_salience` | 0.3, 0.5, 0.5 |
| `habituation_rate`, `habituation_decay`, `habituation_ceiling`, `habituated_threshold` | 0.15, 0.05, 0.95, 0.5 |
| `default_novelty`, `novelty_reset_threshold`, `novelty_reset_factor` | 0.5, 0.5, 0.3 |

Capacities are nonnegative integers. Other values are finite numbers between
zero and one. Background cannot exceed peripheral, and peripheral cannot exceed
spotlight. Scores stay within zero and one. Direct human requests stay visible
even below the configured peripheral threshold.

### Reference settings

Configure `extensions.agentic.attention.references`. The helper reads the native
settings on each call. A standalone caller can require the helper directly.
Hosted and standalone callers share the same registered defaults. Invalid values raise
`ArgumentError` with the offending setting. To validate limits before combining
them with other constraints, pass the complete section to
`Legion::Extensions::Agentic::Attention::Helpers::References.validate!(references:)`.
This local helper registers no jobs, routes, timers or subscriptions.

| Setting | Default | Accepted values |
| --- | --- | --- |
| `max_references` | 10 | Integer from 1 to 10. The caller's `limit:` can reduce it further. |
| `max_cues` | 64 | Integer from 1 to 64. Truncation retains both ends of the input. |
| `max_recent` | 2 | Integer from 0 to 2. Zero disables recent-ID fallback. |
| `recent_share` | 1/3 | Fraction of available slots to reserve for unmatched same-thread references, rounded down. Zero reserves none. |
| `max_bytes` | 8192 | Integer from 1 to 8192 for each input text field. |
| `field_weights` | `{ topic: 3, cues: 2, value: 1 }` | Integer weights from 1 to 100. Each field can be set separately. |
| `stop_words` | Multilingual list in [settings.rb](lib/legion/extensions/agentic/attention/settings.rb) | Array of nonblank UTF-8 strings up to 64 bytes. An empty array clears the list. |

The 64-character ID format, invalidation rules, Unicode segmentation, and
Memory's six-cue record format stay fixed. The helper requires
`legion-settings` 1.4.5 or later for nested defaults.

### Blink, Lens, Priming, Salience and Synesthesia settings

Configure these sections under `extensions.agentic.attention`. Each key can be
overridden independently, including individual lens properties, source weights
and urgency thresholds. For example, this configuration pauses lens degradation,
disables automatic activation spreading and keeps the last 12 salience snapshots.

```json
{
  "extensions": {
    "agentic": {
      "attention": {
        "lens": { "smudge_rate": 0 },
        "priming": { "spread": false },
        "salience": { "max_history": 12, "source_weights": { "mood": 0 } }
      }
    }
  }
}
```

| Section | What to configure |
| --- | --- |
| `blink` | `default_blink_duration` starts at 3 seconds. `default_salience`, `salience_threshold`, `miss_threshold` and suppression weights control processing. `max_stimuli` retains 500 stimuli. `recent_limit` and `recent_missed_limit` control report size. |
| `lens` | `types` holds the default magnification, aperture and distortion for each type. `smudge_rate` defaults to 0.05 and `clean_boost` to 0.1. `max_lenses` limits a stack to 8. Stack weights, clarity thresholds and `report_limit` are configurable. |
| `priming` | `prime_boost`, `prime_decay` and `prime_threshold` govern activation. `spread`, `spread_factor` and `max_spread_hops` govern propagation. `default_association_strength` starts at 0.5. `max_concepts` and `max_associations` default to 500 and 20. |
| `salience` | `source_weights`, `violation_weight` and `empathy_climate_scores` govern scoring. `integration_alpha` defaults to 0.3. Tune `novelty_boost`, `conflict_threshold`, `urgency_thresholds`, `trend_window` and `trend_delta` independently. `max_history` retains 50 snapshots and `history_limit` returns 10. |
| `synesthesia` | `default_strength`, `strength_boost`, `strength_decay` and `trigger_threshold` govern mappings. `max_mappings` and `max_events` default to 200 and 500. `dominant_pairs_limit` and `event_history_limit` control report size. |

Use nonnegative integer limits. Zero history capacity disables retention while
still allowing the current operation to return its result. A smaller limit
applies on the next update to the collection. Blink miss counts and rates use
the retained stimuli. Blink duration stays within 0.5 to 10 seconds.

Salience records a snapshot only when a recognized source supplies a measurement.
An idle timer or unrelated tick returns zero overall salience, background urgency
and no dominant source. It leaves the last measured status, baseline, trend and
history intact. Explicit zero readings count, including a stable mood or zero
violations. Only a positive weighted score consumes a source's first novelty boost.

Under `extensions.agentic.attention`, set `interval_seconds` independently for
`arousal`, `blink`, `feature_binding`, `regulation`, `salience`, `schema` and
`signal_detection`. Each timer requires a positive finite number of seconds.
Blink and Salience also read `run_now`, which defaults to false. Restart the
timer to apply a cadence change. See [settings.rb](lib/legion/extensions/agentic/attention/settings.rb)
for every key and default.

### Helper API changes in 0.1.10

Pass `domain:` to the FocusManager and Habituation helpers. Clients keep their
existing `focus_on(domain:)` and `release_focus(domain:)` calls. A custom map
passed to `Salience::Client.new(salience_map:)` must accept
`update(integrated_signals:)`. Use the Priming client to inspect its network.

## Reading the logs

With debug logging enabled, follow `action=reference_cues` and `action=rank_references` to see how many candidates were eligible, matched the query or filled recent slots. The counts omit query text and record IDs. `action=filter_signals` reports deduplication, whether the caller supplied prior exposures, and the number of signals in each tier.

An empty timer produces no attention event. An unrelated nonempty salience input reports `reason=no_observed_source`. A real zero reading produces a score. Manual focus changes appear at info level. A full focus list produces a warning naming `focus.max_manual_focus` so the operator can release a slot or adjust the limit.

## Development

```bash
bundle install
mkdir -p tmp
bundle exec rspec --format json --out tmp/rspec_results.json --format progress --out tmp/rspec_progress.txt
bundle exec rubocop -A
```

## License

MIT
