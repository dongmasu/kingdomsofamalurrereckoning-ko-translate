# D-22004: Cranalt Spelling and Parentheticals

Date: 2026-12-08

## Decision

Use `크라날트(Cranalt)` for the place name Cranalt. English is the identity
anchor; Japanese uses `クラナルト` consistently across the 23 aligned rows.
Chinese supports the identity but varies in transliteration. Do not use the
variant `크래널트`.

Include `(Cranalt)` at every Korean occurrence in a row, not only the first.
This includes repeated mentions within a single row and the place-name span in
`크라날트 유물`.

## Scope and Edits

The English-led inventory found 23 rows: `base:907` and 22 `default` IDs:
`1743`, `7460`, `10118`, `11181`, `11300`, `28125`, `29025`, `32981`,
`35189`, `37375`, `38187`, `40278`, `41917`, `45733`, `46249`, `49069`,
`49590`, `51644`, `54365`, `57518`, `57940`, and `64189`.

Six `default` rows and `base:907` already used the canonical spelling and
complete parenthetical coverage. Sixteen `default` cells were changed. All
old/new Korean cells are recorded in
[`proper-name-edits-D22004.tsv`](proper-name-edits-D22004.tsv). No unrelated
sentence wording was changed.

The glossary now records `place:cranalt`. The proper-name occurrence index
received 23 accepted Cranalt records; existing rows and their order were
preserved, and the 14 existing snapshots linked to changed rows were refreshed.
The dialogue-context ledger fingerprints were refreshed for the 16 changed
IDs in [`dialogue-context-fingerprint-updates-D22004.tsv`](dialogue-context-fingerprint-updates-D22004.tsv).

## Validation

- The English-led inventory matched exactly the 23 listed IDs across
  `affix`, `base`, and `default`; all aligned Japanese rows contain
  `クラナルト`.
- English and Korean Cranalt occurrence counts match in every listed row;
  every Korean occurrence is paired with `(Cranalt)`.
- No `크래널트`, `크라널트`, or `크래날트` remains in the active Korean
  resources.
- `build_exact_english_default_groups.py --check` passed.
- `build_dialogue_context_index.py --check-review-ledger` passed for all
  65,135 reviewed IDs.
- `python3 -m unittest tools/test_replace_text_preserve_eol.py` passed
  (11 tests).
- In-game display was not checked.
