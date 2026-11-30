# Korean Dialogue Register Re-review

- Date: 2026-11-30.
- Scope: Revisited the full-text `-다` dialogue extraction (1,959 rows /
  2,593 sentence-level units) and adjudicated its 13 prioritized candidates
  against the current English, Japanese, Chinese, and Korean rows. The exact
  English duplicate of `30207`, `54735`, was added to the edit scope.
- Evidence roles: English anchors meaning; Japanese guides spoken voice and
  register; Chinese supports cross-checking. Asset links and serialized
  order do not establish an individual speaker or line sequence.

## Decisions

Changed 13 Korean rows through `tools/replace_text_preserve_eol.py`:

| ID | Current Korean after review | Decision |
| --- | --- | --- |
| `13096` | 초기 버전이라 불안정했고 잠재적인 위험도 많았어. 우리의 공통된 적인 투아사(Tuatha)에 맞서 알파르(Alfar)가 사용할 무기를 개발하는 게 내 바람이야. | Japanese gives a plain spoken recollection and English shifts from past description to the speaker's present hope. Recast the endings as conversational while retaining that shift. |
| `17456` | 새로 나타난 광기 어린 페이(Fae) 무리가 겨울 궁정(Court of Winter)을 장악했어. 여름 궁정(Summer Court)과 겨울 궁정만 존재할 수 있어. 균형을 원한다 해도 제3의 질서는 있을 수 없어. | English and Japanese present a spoken explanation. Use consistent informal endings and spell out the two Courts without changing the no-third-order claim. Pair the first occurrence of Summer Court. |
| `17502` | 니스카루(Niskaru)는 주인의 선봉대로 1년 전에 나타났어. 혼돈의 왕이 무시무시하게 모습을 드러낸 건 얼마 전이야. | Japanese uses plain explanatory speech; make the first clause agree with the conversational second clause. |
| `28118` | 여기서 우리와 시간을 허비하지 마. 우리가 최근 사건을 조사하는 동안 도서관에 가 줘. | Japanese is a direct, non-polite instruction. Keep the prohibition and request in the same natural conversational register; retain that the speakers are investigating. |
| `30207`, `54735` | 의식의 마법은 지원자가 자기 잠재력과 마주하게 해. 그래서 사람마다 겪는 경험이 달라. | These rows have identical English, Japanese, and Chinese text. Apply the same conversational explanation to both exact-source occurrences. |
| `32238` | 비사라네(Bisarane)가 계속 시간을 끌고 모욕을 일삼는 걸 더는 참을 수 없어. 가문을 전쟁으로 이끌어야 해. 그가 하지 않는다면 다른 누군가가 해야 해. | Preserve the complaint and call for war; replace the written declarative chain with direct conversational speech, consistent with Japanese's blunt delivery. |
| `32574` | 그는 여름 궁정(Summer Court)의 순수함과 정의를 모두 상징해. 생명의 활력 그 자체야. 겨울 궁정(Winter Court)은 늘 퇴락한 방식으로 그 생명력을 흐리려 했지. | Japanese is plain conversational exposition. Keep the life-vibrancy metaphor and recast the three clauses as spoken Korean. |
| `33307` | 사막의 우화가 생각나. 자랑스럽고 사나운 독수리에게 태양보다 높이 나는 새는 없고, 태양은 모든 걸 지켜본다는 말을 들려줬어. | Japanese tells the fable in plain speech. Replace the stiff `-군`/written-past sequence with a consistent spoken account. |
| `38523` | 이 요새는 포지파이어 요새(Forgefire Keep)의 폐허 위에 세워졌어. 그 요새는 위대한 바라니(Varani) 전쟁 사원인 해머 록(Hammer Rock)에 남아 있던 마지막 몇 개의 돌로 지은 거야. | Japanese frames this as spoken explanation. Split the dense sentence while preserving the construction sequence: current fort, Forgefire Keep, then Hammer Rock. |
| `50321` | 미스로스(Mithros)에 가야 해. 진실을 알아내야 해. 죽음보다 끔찍한 운명에서 우리 모두를 구해야 해. | Japanese uses three urgent directives. Keep the repeated obligation and solemn urgency, but use natural spoken Korean rather than flat written `-다` statements. This supersedes the earlier register-only disposition. |
| `63155` | 여기선 널 반기지 않아. | Replace the literal passive wording with the natural direct rejection supported by English and Japanese. |
| `64438` | 제법 방해되는구나, 더스트링(Dustling). 사그렐(Sagrell)이 죽었어. '전승(The Telling)'에서 이런 비극은 드물어. 정말 드문 일이야. | English and Japanese give a blunt spoken interruption followed by an explanation. Keep the interruption and repeated rarity while removing the stiff written-past clause. |

`12245` was retained unchanged: `모두 오시오, 모두 모여라! 경기가 곧
시작된다!` The English and Japanese are a theatrical call to a crowd, not
ordinary conversational dialogue; the declarative ending supports that
announcer-like delivery.

## Repeated Sources And Context

- `30207` and `54735` share identical English, Japanese, and Chinese source
  text. Both Korean occurrences were updated together. The generated
  exact-English occurrence index was rebuilt from the active four-language
  CSVs.
- Dialogue-context records associate many reviewed rows with quest assets or
  broad review groups, but do not map these individual keys to a speaker or
  playback order. No speaker identity or adjacent-line sequence was inferred.
- The revised sentences preserve named entities, source meaning, and the
  existing row structure. No source CSV or extracted asset was edited.

## Verification

- The active `default` CSV retains 65,135 ordered rows, its UTF-8 BOM, and its
  pre-edit line-ending distribution: 71,839 CRLF, 242 LF-only, and no bare CR.
- Post-edit `default` CSV SHA-256:
  `100cb951d74b08b7a2ce4e5014683e99a03d3c20a817bb8687cd16c08a86bd0c`.
- Only the 13 edited rows' four-language `source_fingerprint` fields were
  refreshed; all 65,135 review-ledger fingerprints validate.
- `build_exact_english_default_groups.py --check` confirms the regenerated
  repeated-source index matches its inputs.
- Translation regression and CSV-preservation tests passed (15 tests);
  dialogue-context index tests passed (14 tests).
- CRLF-aware `git diff --check` passed. No in-game runtime check was performed.
