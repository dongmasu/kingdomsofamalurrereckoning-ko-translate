#!/usr/bin/env python3
"""Add source English labels to the reviewed Sprite translation occurrences."""

import argparse
import csv
import hashlib
import re
import shutil
import sys
import tempfile
from pathlib import Path

ROOT = Path(__file__).resolve().parents[3]
sys.path.insert(0, str(ROOT))
AUDIT = ROOT / "work/zh_cn/audit"
LEDGER = AUDIT / "dialogue-context-review-ledger.tsv"
OCCURRENCES = ROOT / "work/zh_cn/translation-reference/glossary/proper-name-occurrences.tsv"
MANIFEST = AUDIT / "sprite-english-pairing-edits-20261209.tsv"
REPORT = AUDIT / "sprite-english-pairing-20261209.md"
BACKUP = Path("/private/tmp/ko-translate-backups/20261209/before-sprite-english-pairing")

from tools.replace_text_preserve_eol import BOM, _encode_field, parse_csv_bytes


DEFAULT_IDS = (
    410, 4417, 4847, 5977, 9915, 10921, 13663, 15496, 17629, 17988,
    20157, 20859, 21187, 22007, 22307, 23916, 23974, 24050, 24488,
    24853, 25095, 25208, 33522, 33728, 35493, 36453, 37199, 39070,
    39632, 39781, 39797, 42745, 45273, 47102, 48713, 48830, 50475,
    52958, 53794, 56054, 56109, 56565, 57849, 58430, 59501, 61874,
    62069, 62132, 62308, 63028,
)

SOURCE_COUNTS = {
    410: 2, 13663: 2, 17988: 2, 20859: 2, 25208: 5, 33728: 1,
    47102: 2, 57849: 2, 62308: 2,
}

SPECIAL_LABELS = {
    ("default", "4417", ""): ("스프라이트 얼음 탄약", "Sprite Ice Ammo"),
    ("default", "5977", ""): ("스프라이트", "Sprite"),
    ("default", "9915", ""): ("스프라이트 원시 챔피언", "Sprite Primal Champion"),
    ("default", "20157", ""): ("스프라이트 둥지 찾기", "Find the sprite nest"),
    ("default", "21187", ""): ("스프라이트", "Sprite"),
    ("default", "22007", ""): ("스프라이트 처치하기", "Defeat the Sprites"),
    ("default", "23974", ""): ("스프라이트 조우", "Sprite Encounter"),
    ("default", "24050", ""): ("스프라이트 모두 처치하기", "Kill all the sprites"),
    ("default", "37199", ""): ("스프라이트 비활성화", "Disable Sprite"),
    ("default", "39781", ""): ("스프라이트", "Sprites"),
    ("default", "39797", ""): ("스프라이트", "Sprite"),
    ("default", "42745", ""): ("스프라이트 모두 처치하기", "Kill all the sprites"),
    ("default", "50922", ""): ("스프라이트 처치하기", "Defeat the Sprites"),
    ("default", "56054", ""): ("스프라이트의 샘 찾기", "Find the Sprite's Well"),
    ("default", "56109", ""): ("스프라이트 둥지 찾기", "Find the sprite nest"),
    ("default", "56565", ""): ("스프라이트 대격돌", "Sprite Showdown"),
    ("default", "58430", ""): ("트리거 스프라이트 2", "Trigger Sprites 2"),
    ("default", "61874", ""): ("스프라이트 1 발동", "Trigger Sprites 1"),
    ("base", "3437", "11"): ("스프라이트에게 가는 문", "Door to Sprites"),
    ("base", "3929", "11"): ("스프라이트 날개", "Sprite Wing"),
}

OCCURRENCE_LABELS = {
    410: ("Sprites", "Sprites"),
    4847: ("Sprites",),
    10921: ("Sprites",),
    13663: ("Sprite", "Sprite"),
    15496: ("Sprites",),
    17629: ("Sprites",),
    17988: ("Sprites", "Sprite Champions"),
    20859: ("Sprite", "Sprites"),
    22307: ("Sprite",),
    23916: ("Sprites",),
    24488: ("Sprites",),
    24853: ("Sprite",),
    25095: ("Sprite",),
    25208: ("Sprites", "Sprites", "Sprites", "Sprites", "Sprites"),
    33522: ("Sprites",),
    33728: ("Sprites", "Sprites"),
    35493: ("Sprites",),
    36453: ("Sprite",),
    39070: ("Sprites",),
    39632: ("Sprite",),
    45273: ("Sprites",),
    47102: ("Sprite", "Sprites", "Primal Sprite"),
    48713: ("Sprites",),
    48830: ("Sprites",),
    50475: ("Sprites",),
    52958: ("Sprites",),
    53794: ("Sprites",),
    57849: ("Sprites", "Sprites"),
    59501: ("Sprite",),
    62069: ("Sprites",),
    62132: ("Sprite",),
    62308: ("Sprites", "Primal Sprites"),
    63028: ("Sprites",),
}

MANIFEST_HEADERS = ("resource", "ID_Linha", "Tipo_Variante", "english_source", "old", "new")


def read_csv(path):
    with path.open(encoding="utf-8-sig", newline="") as stream:
        reader = csv.DictReader(stream, delimiter=";")
        return reader.fieldnames, list(reader)


def keyed_rows(path, resource):
    headers, rows = read_csv(path)
    keyed = {}
    for row in rows:
        key = (row["ID_Linha"], row.get("Tipo_Variante", "") if resource in ("base", "affix") else "")
        if key in keyed:
            raise ValueError(f"{path}: duplicate key {key}")
        keyed[key] = row["Texto"]
    return headers, keyed


def render_occurrences(text, labels, row_id):
    matches = list(re.finditer(r"스프라이트(?!포일)", text))
    if len(matches) != len(labels):
        raise ValueError(
            f"default:{row_id}: expected {len(labels)} Sprite spans, found {len(matches)}"
        )
    result = text
    for match, label in reversed(list(zip(matches, labels))):
        tail = text[match.end():]
        if tail.startswith(f"({label})"):
            continue
        if tail.startswith("("):
            raise ValueError(f"default:{row_id}: unexpected existing Sprite label")
        result = result[:match.end()] + f"({label})" + result[match.end():]
    return result


def byte_records(data, delimiter):
    records, fields = [], []
    start = len(BOM) if data.startswith(BOM) else 0
    field_start = start
    quoted = False
    index = start
    while index < len(data):
        byte = data[index]
        if byte == 34:
            if quoted and index + 1 < len(data) and data[index + 1] == 34:
                index += 1
            else:
                quoted = not quoted
        elif byte == delimiter and not quoted:
            fields.append((field_start, index))
            field_start = index + 1
        elif byte == 10 and not quoted:
            end = index - 1 if index and data[index - 1] == 13 else index
            fields.append((field_start, end))
            records.append(fields)
            fields = []
            field_start = index + 1
        index += 1
    if quoted:
        raise ValueError("unterminated quoted TSV field")
    if field_start < len(data) or fields:
        fields.append((field_start, len(data)))
        records.append(fields)
    return records


def decode_span(data, span):
    value = data[span[0]:span[1]].decode("utf-8")
    if value.startswith('"'):
        if not value.endswith('"'):
            raise ValueError("malformed quoted TSV field")
        return value[1:-1].replace('""', '"')
    return value


def encode_tsv(value):
    return ('"' + value.replace('"', '""') + '"').encode("utf-8")


def patch_spans(data, patches):
    updated = data
    for start, end, replacement in sorted(patches, reverse=True):
        updated = updated[:start] + replacement + updated[end:]
    return updated


def tabular_patch(data, required_headers, should_patch):
    records = byte_records(data, 9)
    headers = [decode_span(data, span) for span in records[0]]
    if not set(required_headers).issubset(headers):
        raise ValueError(f"unexpected TSV headers: {headers}")
    columns = {name: headers.index(name) for name in required_headers}
    patches = []
    matched = []
    for record in records[1:]:
        values = [decode_span(data, span) for span in record]
        replacement = should_patch(values, columns)
        if replacement:
            index, value = replacement
            start, end = record[index]
            patches.append((start, end, encode_tsv(value)))
            matched.append(values)
    return patch_spans(data, patches), matched


def make_plan():
    expected_ids = {("default", str(row_id), "") for row_id in DEFAULT_IDS}
    expected_ids.update(SPECIAL_LABELS)
    source_tables = {}
    for locale, folder in (("en", "en_us"), ("ja", "ja_jp"), ("zh", "zh_cn"), ("ko", "zh_cn")):
        source_tables[locale] = {}
        for resource in ("default", "base"):
            if locale == "ko":
                path = ROOT / "work/zh_cn" / f"locatexts_zh_cn.koalocatext_{resource}.csv"
            else:
                path = ROOT / "src/csv" / folder / f"locatexts_{folder}.koalocatext_{resource}.csv"
            _, rows = keyed_rows(path, resource)
            source_tables[locale][resource] = rows

    edits = []
    for key in sorted(expected_ids, key=lambda item: (item[0], int(item[1]), item[2])):
        resource, row_id, variant = key
        english = source_tables["en"][resource].get((row_id, variant))
        old = source_tables["ko"][resource].get((row_id, variant))
        if english is None or old is None:
            raise ValueError(f"missing aligned source/target row {key}")
        count = len(re.findall(r"\bSprites?\b", english, re.IGNORECASE))
        expected_count = SOURCE_COUNTS.get(int(row_id), 1)
        if count != expected_count:
            raise ValueError(f"{resource}:{row_id}: expected {expected_count} English Sprite mentions, found {count}")
        if key in SPECIAL_LABELS:
            expected_old, english_label = SPECIAL_LABELS[key]
            if old != expected_old or english.strip() != english_label:
                raise ValueError(f"{resource}:{row_id}:{variant}: source/target label changed")
            new = f"{old}({english_label})"
        else:
            labels = OCCURRENCE_LABELS.get(int(row_id))
            if labels is None:
                raise ValueError(f"no reviewed occurrence labels for {key}")
            new = render_occurrences(old, labels, row_id)
        if old == new:
            raise ValueError(f"no-op edit for {key}")
        edits.append({
            "resource": resource, "ID_Linha": row_id, "Tipo_Variante": variant,
            "english_source": english, "old": old, "new": new,
        })
    if len(edits) != 53:
        raise ValueError(f"expected 53 reviewed cells, found {len(edits)}")
    return edits, source_tables


def prepare_csv(path, resource, edits):
    before = path.read_bytes()
    records = parse_csv_bytes(before)
    headers = [field.value for field in records[0]]
    id_col = headers.index("ID_Linha")
    text_col = headers.index("Texto")
    variant_col = headers.index("Tipo_Variante") if "Tipo_Variante" in headers else None
    targets = {
        (edit["ID_Linha"], edit["Tipo_Variante"]): edit
        for edit in edits if edit["resource"] == resource
    }
    patches, actual = [], {}
    for record in records[1:]:
        row_id = record[id_col].value
        variant = record[variant_col].value if variant_col is not None else ""
        key = (row_id, variant)
        if key not in targets:
            continue
        edit = targets[key]
        if record[text_col].value != edit["old"]:
            raise ValueError(f"{resource}:{key}: stale expected Korean text")
        field = record[text_col]
        patches.append((field.start, field.end, _encode_field(edit["new"], field.quoted)))
        actual[key] = edit["new"]
    if set(actual) != set(targets):
        raise ValueError(f"{resource}: target coverage differs")
    updated = patch_spans(before, patches)
    after_records = parse_csv_bytes(updated)
    if len(records) != len(after_records):
        raise ValueError(f"{resource}: record count changed")
    target_map = {
        (edit["ID_Linha"], edit["Tipo_Variante"]): edit
        for edit in edits if edit["resource"] == resource
    }
    for before_row, after_row in zip(records, after_records):
        if len(before_row) != len(after_row):
            raise ValueError(f"{resource}: field count changed")
    for before_row, after_row in zip(records[1:], after_records[1:]):
        key = (before_row[id_col].value,
               before_row[variant_col].value if variant_col is not None else "")
        target = target_map.get(key)
        for column, (before_field, after_field) in enumerate(zip(before_row, after_row)):
            expected = target["new"] if target and column == text_col else before_field.value
            if after_field.value != expected:
                raise ValueError(f"{resource}:{key}: unexpected field change")
    if before.startswith(BOM) != updated.startswith(BOM):
        raise ValueError(f"{resource}: BOM changed")
    if re.findall(rb"\r\n|\r|\n", before) != re.findall(rb"\r\n|\r|\n", updated):
        raise ValueError(f"{resource}: line-ending sequence changed")
    return before, updated


def prepare_ledger(source_tables, edits):
    ids = {edit["ID_Linha"] for edit in edits if edit["resource"] == "default"}
    target_by_id = {
        edit["ID_Linha"]: edit["new"] for edit in edits if edit["resource"] == "default"
    }
    new_hashes = {}
    for row_id in ids:
        pieces = [
            *(source_tables[locale]["default"][(row_id, "")] for locale in ("en", "ja", "zh")),
            target_by_id[row_id],
        ]
        new_hashes[row_id] = hashlib.sha256("\0".join(pieces).encode("utf-8")).hexdigest()

    data = LEDGER.read_bytes()
    def change(values, columns):
        if values[columns["resource"]] != "default" or values[columns["id"]] not in ids:
            return None
        row_id = values[columns["id"]]
        return columns["source_fingerprint"], new_hashes[row_id]
    updated, matched = tabular_patch(data, ("resource", "id", "source_fingerprint"), change)
    ledger_ids = [row[1] for row in matched]
    if sorted(ledger_ids, key=int) != sorted(ids, key=int):
        raise ValueError("review-ledger coverage differs from the 51 edited default IDs")
    return data, updated, new_hashes


def prepare_occurrences(edits):
    ids = {edit["ID_Linha"] for edit in edits if edit["resource"] == "default"}
    target_by_id = {
        edit["ID_Linha"]: edit["new"] for edit in edits if edit["resource"] == "default"
    }
    data = OCCURRENCES.read_bytes()
    def change(values, columns):
        if values[columns["resource"]] != "default" or values[columns["ID_Linha"]] not in ids:
            return None
        row_id = values[columns["ID_Linha"]]
        return columns["korean_current"], target_by_id[row_id]
    updated, matched = tabular_patch(
        data, ("resource", "ID_Linha", "korean_current"), change
    )
    if len(matched) != 59:
        raise ValueError(f"expected 59 linked occurrence snapshots, found {len(matched)}")
    return data, updated


def atomic_backup_write(path, before, after):
    if before == after:
        return
    BACKUP.mkdir(parents=True, exist_ok=True)
    backup = BACKUP / path.name
    if backup.exists():
        if backup.read_bytes() != before:
            raise ValueError(f"backup already exists with different bytes: {backup}")
    else:
        shutil.copyfile(path, backup)
    if path.read_bytes() != before:
        raise ValueError(f"active file changed before write: {path}")
    with tempfile.NamedTemporaryFile(dir=path.parent, delete=False) as stream:
        temporary = Path(stream.name)
        stream.write(after)
        stream.flush()
    shutil.copymode(path, temporary)
    temporary.replace(path)
    if path.read_bytes() != after:
        raise ValueError(f"write verification failed: {path}")


def write_audit(edits, hashes):
    with MANIFEST.open("w", encoding="utf-8", newline="") as stream:
        writer = csv.DictWriter(stream, fieldnames=MANIFEST_HEADERS, delimiter="\t",
                                lineterminator="\r\n", quoting=csv.QUOTE_ALL)
        writer.writeheader()
        writer.writerows(edits)
    lines = [
        "# Sprite English Pairing",
        "",
        "Date: 2026-12-09",
        "",
        "Added English source labels to all 51 reviewed `default` rows containing",
        "`Sprite`/`Sprites` without a matching annotation, plus two `base` UI",
        "variants. Repeated occurrences within a row were paired individually.",
        "`Spritefoil` and the separately translated `Skull Sprite` were excluded.",
        "",
        "## Scope",
        "",
        f"- Changed cells: {len(edits)} (default: 51; base: 2).",
        "- All default review-ledger fingerprints refreshed for the changed Korean text.",
        "- 59 linked proper-name occurrence snapshots refreshed; other index fields retained.",
        "- Full English labels used for standalone UI and compound labels.",
        "",
        "## Verification",
        "",
        "- Exact English-source IDs and Sprite mention counts checked against `en_us`.",
        "- CSV row keys/order, BOM, field counts, and exact line-ending sequences preserved.",
        "- Review ledger coverage: 51 of 51 affected default IDs.",
        "- Duplicate English index regenerated separately from the current four-language inputs.",
        "",
        "## Updated Fingerprints",
        "",
    ]
    lines.extend(f"- `default:{row_id}`: `{value}`" for row_id, value in sorted(hashes.items(), key=lambda p: int(p[0])))
    REPORT.write_text("\n".join(lines) + "\n", encoding="utf-8")


def apply():
    edits, source_tables = make_plan()
    csv_changes = {}
    for resource in ("default", "base"):
        path = ROOT / "work/zh_cn" / f"locatexts_zh_cn.koalocatext_{resource}.csv"
        before, after = prepare_csv(path, resource, edits)
        csv_changes[path] = (before, after)

    ledger_before, ledger_after, hashes = prepare_ledger(source_tables, edits)
    occurrence_before, occurrence_after = prepare_occurrences(edits)
    other_changes = {LEDGER: (ledger_before, ledger_after), OCCURRENCES: (occurrence_before, occurrence_after)}

    for path, (before, after) in {**csv_changes, **other_changes}.items():
        atomic_backup_write(path, before, after)
    write_audit(edits, hashes)
    print(f"Applied {len(edits)} exact-ID annotations: default=51, base=2.")
    print("Updated 51 review fingerprints and 59 proper-name occurrence snapshots.")
    print(f"Backups: {BACKUP}")
    print(f"Manifest: {MANIFEST}")
    print(f"Report: {REPORT}")


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    mode = parser.add_mutually_exclusive_group()
    mode.add_argument("--apply", action="store_true")
    mode.add_argument("--check", action="store_true")
    args = parser.parse_args()
    if not args.apply:
        edits, source_tables = make_plan()
        for resource in ("default", "base"):
            path = ROOT / "work/zh_cn" / f"locatexts_zh_cn.koalocatext_{resource}.csv"
            prepare_csv(path, resource, edits)
        prepare_ledger(source_tables, edits)
        prepare_occurrences(edits)
        print("PREFLIGHT PASS: 53 exact-ID rows; 51 ledger fingerprints; 59 occurrence snapshots.")
        print("Run with --apply to make the scoped edits.")
        return
    apply()


if __name__ == "__main__":
    try:
        main()
    except (OSError, ValueError, KeyError, IndexError) as error:
        print(f"ERROR: {error}", file=sys.stderr)
        raise SystemExit(1)
