# D-22002: Aster Spelling Consistency

Date: 2026-12-08

## Decision

Use `애스터` for the exact English name `Aster`, including family,
inheritance, map, key, amulet, and compound-name references. This is an
orthographic consistency decision only; it does not assert that every Aster
compound has the same referent or ownership. The decision supersedes the
earlier retain-current-spelling disposition for `base:502` in D-21687.

`Astor` and `Asterin` are outside this exact-name scope. Preserve existing
English-parenthetical coverage rather than introducing a new rule about when
English names must be shown.

## Cross-Language Scope

The English-ID inventory found 48 exact `Aster` rows: 11 in `base` and 37 in
`default`. Japanese and Chinese source text was checked for every aligned ID.
The Korean spelling was changed in 23 cells: 3 `base` rows and 20 `default`
rows. The remaining 25 rows already used `애스터`.

The targeted rows were selected from English `Aster` word boundaries, not
from Korean text. This avoids conflating the distinct English name `Astor`.
The edit manifest records the English, Japanese, Chinese, old Korean, and new
Korean text for each changed ID.

## Updated References

- The proper-name occurrence index's Korean snapshots were refreshed for the
  20 changed `default` IDs that had indexed occurrences; dispositions and
  evidence were preserved.
- Dialogue-context source fingerprints were refreshed only for those 20
  changed `default` IDs.
- The exact-English repeated-source index was regenerated from the active
  four-language tables.

## Validation

The audit runner checks the full 48-ID English scope, expected edit counts,
aligned Japanese/Chinese rows, byte-preserving CSV edits, changed occurrence
snapshots, and changed ledger fingerprints. The dedicated regression test
checks the selected examples and confirms that `Astor Colliane` stays outside
the Aster source scope.
