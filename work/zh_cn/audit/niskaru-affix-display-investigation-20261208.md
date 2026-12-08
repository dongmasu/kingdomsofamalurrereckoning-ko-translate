# Niskaru Affix Display Investigation

Date: 2026-12-08

## Source Cross-Check

- `default:18390` is English `vs. Niskaru`; Japanese has `(vs.ニスカル)`,
  while Chinese and the checked European locales use an unparenthesized
  equivalent.
- `default:28524` is a stat template with `{3}%`, health amount `{1}`, and
  trailing `{5}`. The same role pattern is visible across the checked source
  locales, although German orders `{5}` before the health amount.
- `base:3492` names the item `Burial Torc`; the reported defect is in this
  item's assembled description, not in the standalone display of `28524`.

## In-Game Verification

In the `Burial Torc` item description, the Korean game display was reported as
placing `(니스카루(Niskaru) 상대)` immediately before `% 확률`. The user then
switched the game to English and confirmed that `vs. Niskaru` also appears
before the percentage. This reproduces the same malformed item-description
composition outside Korean, so the defect is in the game's runtime
display/composition path, not a Korean-only translation issue.

The observed order is consistent with the matchup text associated with `{5}`
being inserted before the percentage represented by `{3}` while assembling
the item description. However, the exact internal placeholder/argument
mapping has not been independently verified. The checked extracted corpus did
not expose a `Burial Torc` item-definition record or an argument mapping for
this exact effect.

No translation CSV was changed. Altering `18390` or moving placeholders in
`28524` would only mask a game-side item-description defect and could break
other effects. The runtime composition bug is confirmed in both Korean and
English; its precise internal cause remains unresolved.
