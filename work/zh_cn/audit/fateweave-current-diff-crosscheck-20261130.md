# Fateweave Current-Diff Cross-Check

- Date: 2026-11-30.
- Scope: the 165 Korean `default` rows changed in the current working diff,
  reviewed against aligned English, Japanese, Chinese, and Korean rows.
- Authority: English for meaning; Japanese for voice and context; Chinese as
  supporting evidence.

## Findings

- Rechecked the full changed-row set rather than treating terminology
  replacement as proof of sentence accuracy. Kept all prior ledger
  dispositions; uncertain source readings remain unresolved.
- At `default:35831`, English says Fateweavers are “quick to explain” that
  The Beast means change rather than death. The current Korean says they
  “explain” this; it does not add a “right away” time meaning. No edit was
  needed.
- `default:45514` and `default:63186` have identical English, Japanese, and
  Chinese source text. In both Korean rows, changed `어떤 때는 괜찮다가도`
  to `가끔은 그런 마음이 안 들다가도`, matching the source's ambivalence
  about going to a Fateweaver. Kept the existing rendering of “not when it's
  so close”; the referent remains uncertain in context.
- At `default:9265`, removed the unsupported `나도`. At `default:15317`,
  rendered the Fateweaver as the subject's retained practitioner, supported
  by Japanese `お抱え` and the aligned Chinese ownership wording.
- Kept `default:7957` unresolved because “control of the Fateweavers” does
  not establish whether the dispute concerns leadership or control of their
  power. Kept `default:14798` unresolved because Japanese specifies books
  while English and Chinese support readings/divination.
- A source-first pairing scan found 175 rows containing a Fateweave-family
  term. The only apparent parenthetical-count gaps were `default:34098` and
  `default:56256`, where the relevant English matches are part of the
  organization name `Fateweaver Order` / `Order of Fateweavers`; the
  corresponding Korean preserves the organization name and separately pairs
  the individual role where it occurs. No standalone role pairing gap was
  identified.

## Integrity and Validation

- Refreshed only `source_fingerprint` values for the 165 changed Korean IDs;
  ledger decisions and all other fields were preserved.
- Revalidated the three previously stale rows against English as the meaning
  source, with Japanese for voice/context and Chinese as supporting evidence:
  `34560` retains the door restriction and its two exceptions; `48783`
  renders Myrrine's burden as `짐`; `55520` correctly identifies Walen's
  `second` as a duel supporter, following English and Japanese where Chinese
  differs. No Korean text or prior ledger disposition was changed.
- The stale hashes traced to Korean edits already present in history:
  `34560` and `55520` were updated in `d91467a` (November 15, 2026), and
  `48783` was transliterated as `미린` in `8360812` (November 30, 2026).
  Refreshed only these three `source_fingerprint` fields.
- The ledger index/catalog `--check` passed.
- `python3 -m unittest tools/test_replace_text_preserve_eol.py` passed all
  11 tests. The CRLF-aware `git diff --check` passed.
- `--check-review-ledger` now validates all 65,135 ledger fingerprints.
- No source CSVs, extracted game assets, runtime files, or release artifacts
  were modified.
