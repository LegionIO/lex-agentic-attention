# lex-agentic-attention

Domain consolidation gem for attention, perception, and signal processing. Bundles 24 source extensions into one loadable unit under `Legion::Extensions::Agentic::Attention`.

## Key Sub-Modules

| Sub-Module | Purpose |
|---|---|
| `Attention::Focus` | Selective attention filter — Miller's Law (7+-2), habituation, goal-directed amplification |
| `Attention::Economy` | Attention as scarce resource — allocation budgets, ROI tracking |
| `Attention::Spotlight` | Spotlight metaphor — illumination radius, dimmer control |
| `Attention::Arousal` | Yerkes-Dodson inverted-U — optimal performance at moderate arousal |
| `Attention::Salience` | Weighted integration from eight cognitive sources |
| `Attention::SensoryGating` | Pre-attentive filtering of redundant stimuli (P50 model) |
| `Attention::SignalDetection` | SDT modeling — sensitivity (d'), response bias (beta) |

## Tick Integration

`Attention::Focus` maps to the `sensory_processing` tick phase via `filter_signals`. Returns `{ filtered:, spotlight:, peripheral:, background:, dropped: }` which is also read by `Core::Runners::Homeostasis#regulate` via `:sensory_processing` in `tick_results`.
