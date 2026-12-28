"""Replace Korean glyph images in the shipped zh_cn template, without repacking."""
import argparse
import hashlib
import json
import struct
import tempfile
from pathlib import Path

import numpy as np
from fontTools.ttLib import TTFont, TTLibError
from PIL import Image, ImageDraw, ImageFont
from scipy.ndimage import distance_transform_edt

ROOT = Path(__file__).resolve().parents[1]
SOURCE = ROOT / "src/font"
FONT = "notosanscjksc_regular.font"
ATLAS = "notosanscjksc_regularnotosanscjksc_regular_p{:02}_00.ntx"
TEMPLATE_SHA = "a873edb99a1565d4aa2d6ac171f978ccd0965bca6f9d9f0025a2579bb71e26ba"
SCALE = 4


def digest(data):
    return hashlib.sha256(data).hexdigest()


def pixels(data, index):
    w, h = struct.unpack_from("<HH", data, len(data) - 24)
    if (data[:4] != b"FORK" or data[-48:-44] != b"TXTR"
            or (w, h) != (512, 256 if index == 27 else 512)
            or len(data) != 104 + w*h
            or struct.unpack_from(">III", data, 16) != (44, w*h, w*h)):
        raise ValueError(f"Invalid NTX page {index}")
    return np.frombuffer(data, np.uint8, w*h, 44).reshape(h, w)


def template():
    data = (SOURCE / FONT).read_bytes()
    if digest(data) != TEMPLATE_SHA:
        raise ValueError("Unsupported .font layout: expected Korean zh_cn template")
    mapping = {}
    for high, block in enumerate(struct.unpack_from("<256H", data, 0xB294)):
        if block != 0xffff:
            for low, gid in enumerate(struct.unpack_from("<256H", data, 0x94 + block*512)):
                if gid != 0xffff:
                    mapping[chr(high*256 + low)] = gid
    korean = {gid: c for c, gid in mapping.items() if "가" <= c <= "힣"}
    aliases = {c: korean[g] for c, g in mapping.items() if g in korean and c != korean[g]}
    csv_dir = ROOT / "work/zh_cn"
    used = set()
    for part in ("default", "affix", "base"):
        used.update((csv_dir / f"locatexts_zh_cn.koalocatext_{part}.csv").read_text("utf-8-sig"))
    conflicts = used.intersection(aliases)
    missing = {c for c in used if "가" <= c <= "힣" and c not in mapping}
    if conflicts or missing:
        raise ValueError(f"Shared characters in CSV: {sorted(conflicts)}; missing: {sorted(missing)}")

    pages = [(SOURCE / ATLAS.format(i)).read_bytes() for i in range(28)]
    occupied = [np.zeros_like(pixels(b, i), dtype=bool) for i, b in enumerate(pages)]
    slots = {}
    # Reserve every non-target rectangle first, including unreferenced records.
    for gid in sorted(range(3827), key=lambda g: g in korean):
        x, right, y, bottom, page = struct.unpack_from("<4H2xB", data, 0xB574 + 18*gid + 4)
        if page == 255 and gid not in korean:
            continue
        box = (slice(y, bottom), slice(x, right))
        area = occupied[page][box]
        if gid in korean:
            if not area.size or area.shape != (bottom-y, right-x) or area.any():
                raise ValueError(f"Overlapping or invalid glyph: {korean[gid]}")
            slots[korean[gid]] = (page, box)
        area[:] = True
    return data, pages, slots, aliases


def raster(face, char, shape, baseline, spread):
    height, width = shape
    canvas = Image.new("L", (width*SCALE, height*SCALE))
    point = (canvas.width//2, canvas.height//2 + baseline)
    draw = ImageDraw.Draw(canvas)
    left, top, right, bottom = draw.textbbox(point, char, font=face, anchor="ms")
    if min(left, top, canvas.width-right, canvas.height-bottom) < SCALE:
        raise ValueError(f"{char}: glyph exceeds slot; reduce --size")
    draw.text(point, char, font=face, fill=255, anchor="ms")
    if spread:
        inside = np.asarray(canvas) >= 128
        distance = distance_transform_edt(inside) - distance_transform_edt(~inside)
        distance -= np.sign(distance)*0.5
        values = np.clip(128 + distance*(128 / (spread*SCALE)), 0, 255)
        canvas = Image.fromarray(values.astype(np.uint8))
    result = np.asarray(canvas.resize((width, height), Image.Resampling.BOX))
    if result.max() < 128:
        raise ValueError(f"Empty rendering for {char}")
    return result


def convert(ttf, output, *, index=0, size=26, spread=8.0):
    output = output.resolve()
    if output.exists() or any(p in output.parents for p in (ROOT/"src", ROOT/"references")):
        raise ValueError("Choose a new output directory outside src/ and references/")
    if not 8 <= size <= 36 or not 0 <= spread <= 16 or index < 0:
        raise ValueError("Expected size 8..36, spread 0..16 and a nonnegative face index")
    data, originals, slots, aliases = template()
    with TTFont(ttf, fontNumber=index) as font:
        cmap = font.getBestCmap() or {}
        missing = [c for c in slots if not font.getGlyphID(cmap.get(ord(c), ".notdef"))]
        if missing:
            raise ValueError(f"Missing {len(missing)} Hangul syllables: {''.join(missing)}")
    face = ImageFont.truetype(str(ttf), size*SCALE, index=index, layout_engine=ImageFont.Layout.BASIC)
    bounds = [face.getbbox(c, anchor="ms") for c in slots]
    baseline = -round((min(b[1] for b in bounds) + max(b[3] for b in bounds))/2)
    pages = [bytearray(b) for b in originals]
    arrays = [pixels(b, i) for i, b in enumerate(pages)]
    allowed = [np.zeros_like(a, dtype=bool) for a in arrays]
    samples = list(dict.fromkeys("가한글힐땅빛꿈왕" + next(c for c, (i, _) in slots.items() if i == 27)))
    preview = Image.new("L", (len(samples)*48, 4*48))
    for char, (i, box) in slots.items():
        target = arrays[i][box]
        new = raster(face, char, target.shape, baseline, spread)
        if char in samples:
            for row, tile in enumerate((target, new, target >= 128, new >= 128)):
                preview.paste(Image.fromarray(tile), (samples.index(char)*48, row*48))
        target[:] = new
        allowed[i][box] = True

    output.parent.mkdir(parents=True, exist_ok=True)
    with tempfile.TemporaryDirectory(dir=output.parent) as tmp:
        stage = Path(tmp) / "stage"
        files = stage / "font"
        files.mkdir(parents=True)
        (files / FONT).write_bytes(data)
        if (files / FONT).read_bytes() != data:
            raise ValueError("Font metadata changed")
        hashes = {FONT: digest(data)}
        for i, buf in enumerate(pages):
            name = ATLAS.format(i)
            path = files / name
            path.write_bytes(buf)
            saved = path.read_bytes()
            original = originals[i]
            changed = pixels(saved, i) != pixels(original, i)
            if (saved != buf or saved[:44] != original[:44] or saved[-60:] != original[-60:]
                    or np.any(changed & ~allowed[i])):
                raise ValueError(f"Unexpected changes: {name}")
            hashes[name] = digest(saved)
        preview.resize((preview.width*3, preview.height*3), Image.Resampling.NEAREST).save(stage/"preview.png")
        report = dict(input_sha256=digest(ttf.read_bytes()), face=face.getname(), index=index,
                      size=size, spread=spread, baseline_shift=baseline/SCALE, glyphs=len(slots),
                      preview=samples, aliases=aliases, sha256=hashes)
        (stage/"report.json").write_text(json.dumps(report, ensure_ascii=False, indent=2), encoding="utf-8")
        stage.rename(output)
    return report


if __name__ == "__main__":
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("ttf", type=Path)
    parser.add_argument("output", type=Path, help="new directory for font/, preview.png and report.json")
    parser.add_argument("--index", type=int, default=0, help="TTC face number (default 0)")
    parser.add_argument("--size", type=int, default=26, help="pixels per em (default 26)")
    parser.add_argument("--spread", type=float, default=8, help="SDF radius in pixels; 0 for grayscale")
    try:
        result = convert(**vars(parser.parse_args()))
    except (ValueError, OSError, TTLibError, struct.error) as exc:
        parser.error(str(exc))
    print(f"{result['face']}: {result['glyphs']} glyphs, {len(result['sha256'])} files")
