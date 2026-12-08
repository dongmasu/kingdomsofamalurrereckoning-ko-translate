# D-22005: Lyra Spelling Consistency

Date: 2026-12-08

## Decision

Standardize the English given name `Lyra` as `라이라`. The English source
contains 21 occurrences in `default`; Japanese uses both `ライラ` and `リラ`,
while Chinese uses `里拉`. Existing Korean rows also mix `라이라` and `리라`.
The aligned readings support one Korean spelling for the same English name.

This is an orthographic decision only. Keep Lyra Vogard and Lyra Turrelm as
distinct people; do not infer relationships or merge their glossary entities.
Do not alter Lila (`라일라`) or the goddess Lyria (`리리아`). The request is
limited to spelling, so existing English-parenthetical coverage is preserved
without adding parentheticals to rows that lack them.

## Scope and Edits

Reviewed all 21 exact English-source IDs:
`1835`, `2034`, `5388`, `8274`, `9190`, `10033`, `18712`, `19837`, `24209`,
`24485`, `30708`, `33255`, `34870`, `41345`, `43760`, `44354`, `52754`,
`53626`, `55900`, `62233`, and `63491`.

Six Korean cells used `리라`; these were changed to `라이라`:
`default:2034`, `default:19837`, `default:30708`, `default:34870`,
`default:41345`, and `default:63491`. All other occurrences already used
`라이라`, including both full names. The exact old and new cells and aligned
English, Japanese, and Chinese evidence are recorded in
[`proper-name-edits-D22005.tsv`](proper-name-edits-D22005.tsv).

The glossary's canonical Korean form for Lyra Vogard was updated to
`라이라 보가드(Lyra Vogard)`. The separate Lyra Turrelm entry remains
`라이라 터렐름(Lyra Turrelm)`. Five existing occurrence-index snapshots
linked to changed IDs (for Ommer Vogard, Vogard, and Tuatha) were refreshed;
the existing Lyra Vogard record's rationale was also updated. No uncertain
short-name identity links were added. Dialogue fingerprints for the six
changed IDs are recorded in
[`dialogue-context-fingerprint-updates-D22005.tsv`](dialogue-context-fingerprint-updates-D22005.tsv).

## Validation

- English inventory: exactly 21 `Lyra` IDs; Japanese and Chinese evidence was
  checked at each aligned ID.
- All 21 Korean occurrences use `라이라`; no `리라` remains for these IDs.
- Lila and Lyria entries and text remain unchanged.
- The byte-preserving editor's 11 regression tests, repeated-source index
  check, and full dialogue review-ledger fingerprint check passed.
- Targeted glossary and occurrence-snapshot checks passed. The full
  `validate-proper-name-data.rb` check remains blocked by a Ruby 2.6 CSV parse
  error at line 10872; this broader validator issue was not changed here.
- In-game display was not checked.
