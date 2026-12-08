# D-22006: Add Missing Lyra English Pairings

Date: 2026-12-09

## Decision

The D-22005 review standardized the spelling of the English name `Lyra` as
`라이라`, but deliberately limited that pass to spelling and preserved the
existing English-parenthetical coverage. The user then pointed out that
`default:19837` still showed only `라이라`. The same omission was present at
`default:30708`.

Add `(Lyra)` to both short-name mentions for consistent name identification:
`라이라(Lyra)가`. English names `Lyra`, aligned Japanese `ライラ`, and aligned
Chinese `里拉` identify the same name at both IDs. This is a scoped follow-up,
not a blanket first-occurrence or per-row annotation rule.

## Scope and Edits

- `default:19837`: `라이라가` → `라이라(Lyra)가`
- `default:30708`: `라이라가` → `라이라(Lyra)가`

The surrounding Korean wording, including the unfinished sentence at
`default:30708`, is unchanged. Exact four-language evidence is recorded in
[`proper-name-edits-D22006.tsv`](proper-name-edits-D22006.tsv).

## Verification

- Both active Korean cells were changed with the guarded ID-specific
  preservation editor.
- Only the two corresponding dialogue-ledger `source_fingerprint` fields were
  refreshed; review judgments and group assignments were preserved.
- The exact-English occurrence index was regenerated and checked against its
  language inputs.
- No proper-name identity relationship was added; the Lyra short-name
  occurrences remain outside the explicitly confirmed Lyra Vogard and Lyra
  Turrelm identities.
