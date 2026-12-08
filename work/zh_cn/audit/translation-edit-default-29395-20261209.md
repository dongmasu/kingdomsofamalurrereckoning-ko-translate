# Translation Edit: `default:29395`

- Date: 2026-12-09.
- Scope: clarify the sentence's vertical relation and render Reverie as a
  dreaming state, not a physical location.

## Decision

English says, “Now, I alone walk here, while Aurenda dreams in Reverie below.”
Japanese likewise places Aurenda underground and uses a solemn plain style:
`だが今はオーレンダが地下の瞑想で夢見る間、ここを歩むのは私1人だ`.
The existing Korean made Reverie sound like a place (“아래 몽상에서”) and
repeated the same idea with “몽상” and “꿈꾸는.” The revised sentence keeps
the restrained declarative voice while making Aurenda's underground dreaming
the temporal contrast:

> 이제는 아우렌다(Aurenda)가 지하에서 몽상(Reverie)에 잠든 동안, 이곳을 거니는 이는 나뿐이다.

The linked quest asset contains multiple NPC symbols but does not map this
key to a speaker or playback order; no character-specific voice is inferred.
The glossary occurrence snapshot was updated to match the revised sentence.
The term-level decision for `Reverie` remains unchanged.

## Verification

- Changed only the `Texto` field for `default:29395` with
  `tools/replace_text_preserve_eol.py`, verifying the exact previous text.
- Updated only `default:29395`'s four-language `source_fingerprint`; ledger
  judgments, grouping, and order were preserved.
- Updated the Korean-text snapshot for `default:29395` in
  `proper-name-occurrences.tsv`; no exact-English duplicate group contains
  this ID.
- `python3 -m unittest tools.test_replace_text_preserve_eol`: 11 tests passed.
- `python3 -m unittest discover -s work/zh_cn/audit -p
  'test_build_dialogue_context_index.py'`: 14 tests passed.
- `build_dialogue_context_index.py --check-review-ledger`: all 65,135 reviewed
  IDs and four-language fingerprints passed.
- `git -c core.whitespace=cr-at-eol diff --check` passed.
- No source CSV or extracted game asset changed; no commit was made.
