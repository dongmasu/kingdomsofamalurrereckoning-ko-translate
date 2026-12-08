# Translation Edit: `default:50680`

- Date: 2026-12-09.
- Scope: adjust the spoken register of the lodging question without changing
  its meaning.

## Decision

English asks, “Are you enjoying your stay?” Japanese uses the soft,
conversational question `くつろいて頂けてるかな？`, followed by a plain-form
comment about the bed. The existing Korean `-십니까` and `-지요` sounded
stiffer and more deferential than this delivery. The revised line uses a
gentle `-가요?` question and a conversational `-죠` ending:

> 여기 묵는 건 괜찮은가요? 침대가 고급스럽진 않아도 땅바닥에서 자는 것보단 낫죠.

The linked `1309621.quest_bxml` asset contains multiple NPC symbols but does
not map this localization key to a speaker or playback order; no character-
specific voice is inferred.

## Verification

- Changed only the `Texto` field for `default:50680` with
  `tools/replace_text_preserve_eol.py`, verifying the exact previous text.
- Updated only `default:50680`'s four-language `source_fingerprint`; ledger
  judgments, grouping, and order were preserved.
- `python3 -m unittest tools.test_replace_text_preserve_eol`: 11 tests passed.
- `python3 -m unittest discover -s work/zh_cn/audit -p
  'test_build_dialogue_context_index.py'`: 14 tests passed.
- `build_dialogue_context_index.py --check-review-ledger`: all 65,135 reviewed
  IDs and four-language fingerprints passed.
- `git -c core.whitespace=cr-at-eol diff --check` passed for the edited CSV
  and ledger.
- No source CSV or extracted game asset changed; no commit was made.
