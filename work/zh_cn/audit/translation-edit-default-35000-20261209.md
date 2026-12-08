# Translation Edit: `default:35000`

- Date: 2026-12-09.
- Scope: make the explanatory line sound like spoken dialogue while
  preserving the Century Plants reference.

## Decision

English says the Century Plants' blooming is the fastest route of recovery;
Japanese states the same as a plain explanatory sentence ending in `なのだ`.
The prior Korean nominal phrasing and `-다` ending sounded written. Related
Century Plants dialogue establishes that the land recovers when the plants
bloom, so the revised line states that relation naturally:

> 백년초(Century Plants)가 꽃을 피우는 게 땅을 회복시키는 가장 빠른 방법이야.

The linked quest asset contains multiple NPC symbols but does not map this
key to a specific speaker or playback order; no character-specific voice is
inferred.

## Verification

- Changed only the `Texto` field for `default:35000` with
  `tools/replace_text_preserve_eol.py`, verifying the exact previous text.
- Updated only `default:35000`'s four-language `source_fingerprint`; ledger
  judgments, grouping, and order were preserved.
- No matching exact-English duplicate group or proper-name occurrence
  snapshot was found for this ID.
- `python3 -m unittest tools.test_replace_text_preserve_eol`: 11 tests passed.
- `python3 -m unittest discover -s work/zh_cn/audit -p
  'test_build_dialogue_context_index.py'`: 14 tests passed.
- `build_dialogue_context_index.py --check-review-ledger`: all 65,135 reviewed
  IDs and four-language fingerprints passed.
- `git -c core.whitespace=cr-at-eol diff --check` passed for the edited CSV
  and ledger.
- No source CSV or extracted game asset changed; no commit was made.
