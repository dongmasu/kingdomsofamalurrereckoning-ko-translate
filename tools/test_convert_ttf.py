import tempfile
import unittest
from pathlib import Path

try:
    from fontTools.fontBuilder import FontBuilder
    from fontTools.pens.ttGlyphPen import TTGlyphPen
    if __package__:
        from . import convert_ttf as converter
    else:
        import convert_ttf as converter
except ModuleNotFoundError as exc:
    if exc.name not in {"fontTools", "numpy", "scipy", "PIL"}:
        raise
    raise unittest.SkipTest("Install tools/requirements-font.txt") from exc


def fixture(path, characters):
    font = FontBuilder(1000, isTTF=True)
    font.setupGlyphOrder([".notdef", "square"])
    font.setupCharacterMap({ord(c): "square" for c in characters})
    pen = TTGlyphPen(None)
    pen.moveTo((200, 0))
    for p in ((200, 600), (800, 600), (800, 0)):
        pen.lineTo(p)
    pen.closePath()
    font.setupGlyf({".notdef": TTGlyphPen(None).glyph(), "square": pen.glyph()})
    font.setupHorizontalMetrics({".notdef": (1000, 0), "square": (1000, 200)})
    font.setupHorizontalHeader(ascent=800, descent=-200)
    font.setupNameTable({"familyName": "Fixture", "styleName": "Regular"})
    font.setupOS2()
    font.setupPost()
    font.save(path)


class ConversionTests(unittest.TestCase):
    def setUp(self):
        temp = tempfile.TemporaryDirectory()
        self.addCleanup(temp.cleanup)
        self.ttf = Path(temp.name)/"input.ttf"
        self.out = Path(temp.name)/"output"

    def test_template(self):
        _, pages, slots, aliases = converter.template()
        self.assertEqual(len(slots), 2350)
        self.assertEqual(len(aliases), 1270)
        self.assertEqual(slots["한"], (7, (slice(39, 79), slice(284, 324))))
        self.assertEqual(converter.pixels(pages[27], 27).shape, (256, 512))
        with self.assertRaises(ValueError):
            converter.pixels(pages[27], 0)

    def test_conversion(self):
        data, pages, slots, _ = converter.template()
        fixture(self.ttf, slots)
        report = converter.convert(self.ttf, self.out, spread=0)
        files = self.out/"font"
        self.assertEqual(len(list(files.iterdir())), 29)
        self.assertEqual((files/converter.FONT).read_bytes(), data)
        self.assertEqual(report["glyphs"], 2350)
        self.assertTrue((self.out/"preview.png").exists())
        self.assertTrue((self.out/"report.json").exists())
        for i, old in enumerate(pages):
            new = (files/converter.ATLAS.format(i)).read_bytes()
            self.assertEqual(old[:44]+old[-60:], new[:44]+new[-60:])
            self.assertNotEqual(old, new)
        with self.assertRaises(ValueError):
            converter.convert(self.ttf, self.out)

    def test_missing(self):
        fixture(self.ttf, "가")
        with self.assertRaisesRegex(ValueError, "Missing 2349"):
            converter.convert(self.ttf, self.out)
        self.assertFalse(self.out.exists())

    def test_sdf(self):
        fixture(self.ttf, "한")
        face = converter.ImageFont.truetype(str(self.ttf), 104)
        image = converter.raster(face, "한", (40, 40), 30, 8)
        self.assertGreater(image[20, 20], 128)
        self.assertLess(image[0, 0], 128)
        with self.assertRaises(ValueError):
            converter.raster(face, "한", (10, 10), 30, 8)
