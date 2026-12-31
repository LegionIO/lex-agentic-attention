# Changelog

## [0.1.16] - 2026-12-31

### Fixed
- Reject unsupported blindspot discovery methods, sensory modalities and switching task types without reporting a successful registration or changing stored state.
- Propagate unexpected Spotlight programming errors instead of converting them into normal failure results.
- Fully qualify sibling helper references in the runners changed by this release.

## [0.1.15] - 2026-12-26

### Fixed
- Return `success: false` when a relevance input is rejected so the dispatch fails the task instead of completing without storing the input.
- Read each configured timer interval through the actor's injected settings scope instead of the root Attention module.

## [0.1.14] - 2026-12-24

### Fixed
- Read Arousal, Feature Binding, Regulation, Schema and Signal Detection intervals from Legion Settings. Keep the original cadences and reject invalid intervals before scheduling.
- Return `success: false` when a relevance input is rejected so the dispatch fails the task instead of completing without storing the input.
- Read each configured timer interval through the actor's injected settings scope instead of the root Attention module.

## [0.1.13] - 2026-12-22
### Changed
- Report attention decisions, observed salience, reference selection, rejection reasons and active maintenance through the native logger. Debug fields are computed lazily. Empty timers stay quiet.
- Record manual focus changes and capacity refusals without logging domains, labels, exchanged text or record IDs. Route handled runner exceptions through `handle_exception`.

## [0.1.12] - 2026-12-22
### Fixed
- Keep repeated or interleaved project observations from changing another project's attention score. Supply `domain_counts:` to score current signals using committed prior exposures and the current agenda. An empty map starts with no prior exposure. Omitting the keyword preserves standalone focus and habituation history.

## [0.1.11] - 2026-12-21
### Fixed
- Keep empty Salience ticks at background urgency without changing the measured map, baseline, history or novelty. Ignore missing and unrelated inputs. Explicit zero readings still count as observations.

## [0.1.10] - 2026-12-18
### Changed
- Configure Blink, Lens, Priming, Salience and Synesthesia in `extensions.agentic.attention`. Their runners and helpers read the current scoring, decay, activation and retention settings. Blink and Salience timers read their cadence at startup.
- Register the extension defaults once for hosted and standalone callers. Focus and reference ranking use the active settings, including request overlays and reloads.
- Use `domain:` for FocusManager and Habituation helpers and `integrated_signals:` for salience map updates. Focus, Salience and Blink runner responses include `success:`.
- Read focus capacity, scoring weights, tier thresholds, novelty and habituation from `extensions.agentic.attention.focus` once per input batch. Configure the share of ranked slots reserved for recent context with `references.recent_share`.
- Move reference selection to `Legion::Extensions::Agentic::Attention::Helpers::References`. The helper accepts the same keywords and returns cues or opaque IDs without retaining conversation state.
- Configure reference budgets, stop words and field weights under `extensions.agentic.attention.references`. A repeated term counts once at its strongest field weight. Require `legion-settings` 1.4.5 for nested defaults.
- Focus scoring, tagging and goal relevance now accept `signal:`, deduplication accepts `signals:`, and tier selection accepts `score:` with an optional `source_type:`. These helpers tolerate extra context.

### Fixed
- Honor zero retention and smaller limits on updates. Blink miss rates now use the retained stimuli, and Priming and Synesthesia report when capacity prevents a new association or mapping.
- Load Attention and Priming without a running host. Keep the Priming network on the client and expose only operations on the runner.
- Keep equal scores in input order and apply novelty only to active salience sources. An empty timer tick reports background urgency with no dominant source.
- Let the Blink and Salience timers use the same receiver-local state as their runners. Preserve independent clients and injected salience maps.
- Load the native logging helper when a standalone focus client filters direct requests.

### Added
- Validate a supplied reference settings hash with `Legion::Extensions::Agentic::Attention::Helpers::References.validate!(references:)` before combining limits across extensions.
- Rank already authorized references locally with Unicode cues, topic rarity and distinct evidence. Cross-thread references require a matching cue. Only the immediately preceding same-thread episode can supply up to two unmatched IDs for disambiguation.

## [0.1.9] - 2026-12-18
### Fixed
- Retain direct human requests at least in the peripheral tier while preserving their measured scores, ambient habituation and spotlight capacity.
- Deduplicate a repeated exchange within one batch by owner and conversation. Keep separate turns, frames and channels distinct and rank retained signals by score within each tier.

## [0.1.8] - 2026-10-29
### Fixed
- Preserve principal, channel, and frame identity when deduplicating attention signals.
- Return retained spotlight and peripheral signals in priority order, including batches below spotlight capacity.

## [0.1.7] - 2026-04-22
### Fixed
- Renamed Economy `attention_status` to `attention_economy_status` to resolve method collision with Focus
- Renamed Spotlight `release_focus` to `release_spotlight` to resolve method collision with Focus
### Added
- 5 new maintenance actors: Salience::Compute (12s), Arousal::Update (30s), SignalDetection::Update (60s), Regulation::Update (60s), Blink::Decay (15s)
- `decay_blink` method for attentional blink recovery

## [0.1.6] - 2026-04-15
### Changed
- Set `mcp_tools?`, `mcp_tools_deferred?`, and `transport_required?` to `false` — internal cognitive pipeline extension

## [0.1.5] - 2026-03-30

### Changed
- update to rubocop-legion 0.1.7, resolve all offenses

## [0.1.4] - 2026-03-26

### Changed
- fix remote_invocable? to use class method for local dispatch

## [0.1.3] - 2026-03-22

### Changed
- Add 7 runtime sub-gem dependencies to gemspec (legion-cache, legion-crypt, legion-data, legion-json, legion-logging, legion-settings, legion-transport)
- Replace spec_helper stubs with real sub-gem helper requires and real Helpers::Lex module

## [0.1.2] - 2026-03-18

### Changed
- Enforce TASK_SET_TYPES validation in SwitchingEngine#register_task (returns nil for invalid task_type)
- Enforce INPUT_TYPES validation in RelevanceEngine#submit_input (returns nil for invalid input_type)
- Enforce EFFECT_TYPES validation in RelevanceEngine#submit_input (returns nil for invalid effect_type)
- ATTENTION_MODES and TARGET_STATES in Regulation skipped: internally computed by state machine, not external input params

## [0.1.1] - 2026-03-18

### Changed
- Enforce FEATURE_DIMENSIONS validation in BindingField#register_feature (returns nil for invalid dimension)
- Enforce MODALITY_TYPES validation in GatingEngine#create_filter (returns nil for invalid modality)
- Enforce DISCOVERY_METHODS validation in BlindspotEngine#register_blindspot (returns nil for invalid discovered_by)

## [0.1.0] - 2026-03-18

### Added
- Initial release as domain consolidation gem
- Consolidated source extensions into unified domain gem under `Legion::Extensions::Agentic::<Domain>`
- All sub-modules loaded from single entry point
- Full spec suite with zero failures
- RuboCop compliance across all files
