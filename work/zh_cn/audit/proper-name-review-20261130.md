# English-led proper-name consistency check, 2026-11-30

This is a scoped follow-up to D-22000, not an exhaustive review. The
73,430-row aligned inventory (SHA-256
`476a5c397b0a69fe57688e6500dfc653494eb0d144607b9cf0e8d7707672436e`)
covered affix, base, and default. Candidate extraction used English;
Japanese and Chinese were checked against the aligned IDs.

- `default:34560`: use 화이트 닐(White Nil), the confirmed short form of
  White Nil Kern. The guard and Priestess context matches the other short
  occurrences. Do not add Kern where the source omits it.
- `default:48783`: use 미린(Myrrine), matching the two standalone labels
  at `45493` and `57652`. Keep the remainder of the title unchanged.
- `default:55520`: use 웨일런(Walen) and 제이버(Jeibir). `21438` shares
  the same duel and conscription setup; `27645` and `61973` link both names
  to that plan, and `9845` ties Walen to the promised reward. This resolves
  the two D-20598 identity holds for this row, without changing the
  unrelated Klurikon disposition. Retain the English pairing at both source
  mentions; this is a row-specific correction, not a global pairing rule.
- Gunnar already uses 군나르 in the active CSVs. The glossary's six
  affected entries now reflect the 2026-11-03 decision in `3673f9f`,
  including the key and journal titles. Preserve distinct people and the
  historical variants; do not add a global entity alias for Gunnar.

Exact old/new cells and multilingual evidence are in
[`proper-name-edits-20261130.tsv`](proper-name-edits-20261130.tsv).
The byte-preserving editor and separate verifier checked three target
cells among 65,135 ordered default records, including BOM, mixed line
endings, runtime tokens, and inverse reconstruction. The existing
inventory normalizer was used only on the in-memory parsing view; the
original CSV bytes were not normalized. The second Walen annotation was
restored after review because the first-mention-only treatment was not an
approved general rule. Default SHA-256 changed from
`100cb951d74b08b7a2ce4e5014683e99a03d3c20a817bb8687cd16c08a86bd0c` to
`8928e1b3c1ad9d212ab17fc23af07c974f19e3642d485590f68accf23789cdc0`.
The base and affix CSVs were unchanged. No game build or release was run.
