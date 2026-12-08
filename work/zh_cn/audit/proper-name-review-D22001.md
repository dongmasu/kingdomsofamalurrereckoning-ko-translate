# D-22001: Askel Thorin Pronunciation and Pairing

Date: 2026-12-08

## Decision

Standardize all 17 English-indexed occurrences to `애스켈(Askel)` when the
source uses `Askel`, and `애스켈 소린(Askel Thorin)` when it uses
`Askel Thorin`. The user reports that the in-game pronunciation is closer to
`애스켈`. Keep the family-name rendering `소린`; this decision supersedes
D-20834 only for Askel's Korean pronunciation. Include the English name at
each occurrence, including possessive uses.

## Cross-Language Evidence

English identifies the same alchemist as `Askel` or `Askel Thorin` across all
17 rows. Japanese uses `アスケル` for every short-name occurrence and
`アスケル・ソリン` for every full-name occurrence. Chinese confirms the
identity, but its transliteration varies by row: short-name rows use
`阿斯克尔`; full-name rows use `阿斯克尔·索林` (`2031`, `10304`),
`艾斯克尔·索林` (`9831`, `35202`), or `阿斯克·索林`
(`27513`, `55134`, `62635`). The Chinese variants are evidence of identity,
not a basis for changing the Korean pronunciation.

## Occurrences

- Full name, 7 IDs: `2031`, `9831`, `10304`, `27513`, `35202`, `55134`,
  `62635` -> `애스켈 소린(Askel Thorin)`.
- Short name, 10 IDs: `5142`, `9429`, `11156`, `12269`, `17870`, `20545`,
  `41420`, `43285`, `49840`, `50811` -> `애스켈(Askel)`.
- 16 Korean cells changed. `5142` already had the approved pronunciation and
  English pairing.

The exact old/new rows are recorded in
[`proper-name-edits-D22001.tsv`](proper-name-edits-D22001.tsv). The occurrence
index now records all 17 IDs and refreshed Korean snapshots for 22 linked
rows. The four-language review-ledger fingerprints were refreshed only for
the 16 changed IDs in
[`dialogue-context-fingerprint-updates-D22001.tsv`](dialogue-context-fingerprint-updates-D22001.tsv).

## Validation

- The audit script checked all 17 English occurrences, their Japanese and
  Chinese name evidence, the canonical Korean form, and English pairing.
- `build_dialogue_context_index.py --check-review-ledger` passed for all
  65,135 reviewed IDs after the 16 scoped fingerprint updates.
- `git -c core.whitespace=cr-at-eol diff --check` passed.
- Cross-language source CSVs under `src/` were read only.
