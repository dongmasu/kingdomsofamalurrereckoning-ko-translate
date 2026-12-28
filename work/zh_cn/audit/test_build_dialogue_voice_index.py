import csv
import io
import struct
import unittest

if __package__:
    from . import build_dialogue_voice_index as index
else:
    import build_dialogue_voice_index as index


class VoiceTests(unittest.TestCase):
    def test_condition(self):
        block = bytes.fromhex("06000409c5540800")
        self.assertEqual(index.leading_object(block), 545989)
        self.assertIsNone(index.leading_object(block[:-1]))
        self.assertIsNone(index.leading_object(bytes.fromhex("06001109c5540800")))
        self.assertEqual(index.candidate("voicetype_alfarmale_wise"), ("", "voice_only"))

    def test_mismatched_voice(self):
        data = bytearray(280)
        struct.pack_into("<III", data, 52, 96, 1, len(data))
        struct.pack_into("<II", data, 200, 208, 1)
        struct.pack_into("<II", data, 228, 272, 1)
        struct.pack_into("<I", data, 276, 1)
        with self.assertRaisesRegex(ValueError, "Voice mismatch"):
            list(index.responses(data))

    @unittest.skipUnless(index.context.ASSET_DIR.is_dir(), "requires extracted assets")
    def test_corpus(self):
        data = index.generate()
        self.assertEqual(data, index.OUTPUT.read_bytes())
        rows = csv.DictReader(io.StringIO(data.decode()), delimiter="\t")
        expected = {"8617": "faitirscath", "28044": "faitirscath",
                    "31473": "firstscath", "55987": "firstscath"}
        found = {}
        shared = set()
        for row in rows:
            if row["id"] in expected:
                found[row["id"]] = row["object_symbol"]
            if row["id"] and int(row["id_npc_count"]) > 1:
                shared.add(row["id"])
        self.assertEqual(found, {i: "npc_poe_ljo_" + s for i, s in expected.items()})
        self.assertEqual(shared, {"23302", "32635", "42675"})
