# D-22003: Banraun English Parentheticals

Date: 2026-12-08

## Scope and Decision

The English `default` source contains nine rows naming Banraun: `9398`,
`12269`, `15213`, `17132`, `20545`, `20847`, `41938`, `44396`, and `47897`.
The Korean text already paired `반라운(Banraun)` in six rows. Add the missing
English form in the remaining three; do not alter surrounding wording or
introduce a first-occurrence-only rule.

English is the identity anchor. Japanese and Chinese refer to the same smith,
though Japanese transliteration varies (`バンロン`/`バンラウン`) and Chinese
also varies in `20545`. The existing Korean spelling `반라운` is retained.

## Applied Changes

- `default:9398`: `대장장이 반라운` -> `대장장이 반라운(Banraun)`
- `default:20545`: `반라운의 대장간` -> `반라운(Banraun)의 대장간`
- `default:20847`: `대장장이 반라운` -> `대장장이 반라운(Banraun)`

The three exact-ID edits are recorded in
[`proper-name-edits-D22003.tsv`](proper-name-edits-D22003.tsv). No glossary
entity or generated occurrence-index record was added: this request only
restores missing parenthetical source names in already-established Korean
forms.

## Validation

- Re-inventoried English `default`: exactly nine Banraun rows; all nine Korean
  rows now contain `반라운(Banraun)`.
- Updated review fingerprints for `9398`, `20545`, and `20847`; the full
  dialogue-context ledger check passed for 65,135 reviewed IDs.
- `python3 -m unittest tools/test_replace_text_preserve_eol.py`: 11 tests
  passed.
