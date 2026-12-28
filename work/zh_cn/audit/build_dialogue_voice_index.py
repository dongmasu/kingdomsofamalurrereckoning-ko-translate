"""Extract quest response occurrences, not player prompts or inferred NPC names."""
import argparse
import csv
import io
import struct
from collections import Counter, defaultdict

if __package__:
    from . import build_dialogue_context_index as context
else:
    import build_dialogue_context_index as context


OUTPUT = context.REFERENCE_CLASSIFICATION / "dialogue-voice-index.tsv"
HEADER = ("id", "asset", "node", "line", "offset", "prompt_id", "topic_id",
          "voice_id", "voice_type", "voice_record_id", "speaker_candidate",
          "evidence", "id_voice_count", "object_id", "object_symbol",
          "id_npc_count", "npc_voice_count", "raw_key")


def leading_object(block):
    if len(block) < 2 or int.from_bytes(block[:2], "little") != len(block) - 2:
        return None
    # Only a leading object operand. Do not scan arbitrary script bytes for IDs.
    expr = block[2:].lstrip(b"\x04\x05")
    if len(expr) >= 5 and expr[0] == 9:
        return struct.unpack_from("<I", expr, 1)[0]
    return None


def entries(data, start, count, size, limit):
    end = start + count * size
    if count and (start < 96 or end > limit or limit > len(data)):
        raise ValueError(f"Invalid array at {start:#x}: {count} x {size}")
    return range(start, end, size)


def responses(data):
    start, count, end = struct.unpack_from("<III", data, 0x34)
    for node, pos in enumerate(entries(data, start, count, 112, end)):
        prompt, topic, voice = struct.unpack_from("<8sI12xI", data, pos)
        ptr, size = struct.unpack_from("<II", data, pos + 96)
        if ptr + size > end:
            raise ValueError(f"Invalid condition at {pos:#x}")
        obj = leading_object(data[ptr:ptr + size])
        lines, length = struct.unpack_from("<II", data, pos + 104)
        for line, offset in enumerate(entries(data, lines, length, 64, end)):
            key, ref, n = struct.unpack_from("<8s12xII", data, offset)
            if n != 1 or ref < offset + 64 or ref + 8 > end:
                raise ValueError(f"Invalid voice reference at {offset:#x}")
            record, line_voice = struct.unpack_from("<II", data, ref)
            if line_voice != voice:
                raise ValueError(f"Voice mismatch at {offset:#x}")
            yield key, node, line, offset, prompt, topic, voice, record, obj


def candidate(name):
    prefix, sep, suffix = name.partition("voicetype_unique_")
    if sep and suffix and prefix in ("", "dlc1_", "dlc2_"):
        return suffix, "unique_voice_label"
    return "", "voice_only" if name else "unregistered"


def generate():
    keys = {key: i for i, key in enumerate(context.read_default_keys())}
    voices = context.read_symbol_table(context.ASSET_DIR / "symbol_table_voicetype.bin")
    objects = context.read_symbol_table(context.ASSET_DIR / "symbol_table_globalobjectref.bin")
    assets = sorted(context.ASSET_DIR.glob("*.quest_bxml"))
    context.validate_quest_asset_registry(
        [(asset.name, asset) for asset in assets], context.read_quest_registry()
    )
    rows = []
    by_id = defaultdict(set)
    npcs = defaultdict(set)
    npc_voices = defaultdict(set)
    for asset in assets:
        for key, node, line, offset, prompt, topic, voice, record, obj in responses(asset.read_bytes()):
            idx = keys.get(key, "")
            name = voices.get(voice, "")
            symbol = objects.get(obj, "")
            label, evidence = candidate(name)
            if "npc" in symbol.split("_"):
                label, evidence = symbol, "npc_condition"
                npc_voices[symbol].add(voice)
                if idx != "":
                    npcs[idx].add(symbol)
            rows.append((idx, asset.name, node, line, offset, keys.get(prompt, ""),
                         topic, voice, name, record, label, evidence, obj, symbol, key.hex()))
            if idx != "":
                by_id[idx].add(voice)
    out = io.StringIO()
    writer = csv.writer(out, delimiter="\t", lineterminator="\n")
    writer.writerow(HEADER)
    for row in rows:
        idx, symbol = row[0], row[13]
        writer.writerow((*row[:12], len(by_id[idx]) if idx != "" else "",
                         row[12], symbol, len(npcs[idx]) if idx != "" else "",
                         len(npc_voices[symbol]) if symbol in npc_voices else "", row[14]))
    print(len(rows), "responses;", len(by_id), "IDs;", Counter(r[11] for r in rows))
    return out.getvalue().encode()


if __name__ == "__main__":
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--check", action="store_true")
    args = parser.parse_args()
    result = generate()
    if args.check:
        if result != OUTPUT.read_bytes():
            raise SystemExit("Stale dialogue voice index")
    else:
        OUTPUT.write_bytes(result)
