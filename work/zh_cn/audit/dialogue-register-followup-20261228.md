# Dialogue Register Follow-up

## Scope

- This is an incomplete follow-up, not a full dialogue review.
- The starting Korean `default` CSV SHA-256 was
  `404b63b92f709e7f53aae715feafed3a8c54282d5b92c285e04db947ea7455ac`.
  It already included the separate Faitir-related working-tree changes.
- A scan of all 65,135 `default` rows before this follow-up found 8,516
  rows matching `다(?:[.!?…]|$|\r?\n)` anywhere in their Korean text.
  These are search matches, not confirmed defects: they include polite
  endings, journals, books, descriptions, and intentional declarations.
  The same scan found 12 matches in 4,844 `base` rows and none in 3,451
  `affix` rows. Other punctuation and endings are not covered by this
  expression, so these counts are not an exhaustive inventory of errors.
- The November 30 record describes an extraction of 1,959 rows and 2,593
  sentence units, but identifies only 13 prioritized candidates as
  adjudicated. It does not establish individual decisions for the entire
  extraction. The older October 25 classification used a different Korean
  snapshot and must not be treated as proof of current content quality.
- The searches in this follow-up did not adjudicate all matches or all
  speaker-linked dialogue. Unreviewed matches remain outstanding.

## Corrections

| ID | Evidence and decision |
| --- | --- |
| `2329` | The English and Japanese describe the Primos emerging from seclusion, followed by a spoken exclamation. The existing second sentence uses conversational `-야`; changed `드러냈다` to `드러냈어`. The linked citizen-topic asset does not establish an individual speaker. |
| `7151` | The English and Japanese explicitly identify the speaker as Airmer, who asserts having recovered Rhyderk's sword and defeated Nix. Changed `난 에어머(Airmer)다!` to `난 에어머(Airmer)야!` to match the surrounding `-야/-어` speech. His separate self-introductions at `24246` and `47557` also use conversational endings; this does not establish playback order. |

Both English source strings are unique in `default`. The two review-ledger
fingerprints and four linked proper-name occurrence snapshots were updated;
older ledger dispositions were not reclassified. The exact-English index
was regenerated because its metadata includes the Korean CSV hash.

## Unresolved Examples

- `755`: the sentence mixes conversational speech and a dramatic
  declaration. Whether the latter is intentional requires more character
  and scene evidence.
- `9083`: the first clause uses `-다` while the remainder is conversational.
  The asset association alone does not establish whether the row is spoken
  dialogue or a journal entry, so it was not changed in this follow-up.
- Other matches, including matches classified as non-dialogue in older
  records, have not been exhaustively adjudicated.

## Verification

- The `default` table retains 65,135 ordered IDs, its UTF-8 BOM, 71,839 CRLF
  and 242 LF-only newlines. Existing working-tree text changes are preserved.
- All 65,135 dialogue-context fingerprints and the dialogue-context indexes
  validate. The exact-English index validates against the current CSV.
- CSV preservation, translation regression, context-index and duplicate-index
  tests passed: 31 tests. `git -c core.whitespace=cr-at-eol diff --check`
  passed. No package was built and no in-game check was performed.
