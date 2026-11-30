import csv
from pathlib import Path
import unittest


DEFAULT_CSV = (
    Path(__file__).resolve().parents[1]
    / "work/zh_cn/locatexts_zh_cn.koalocatext_default.csv"
)
EXPECTED_35608 = (
    "나는 W. 에문다스(W. Emundas)야. '진기한 물품점"
    "(Oddities and Curios, by W. Emundas)' 주인이지. "
    "에메어(Emaire) 마을에 산 지도 거의 1년 됐어. 여긴 지긋지긋해. "
    "알파르(Alfar) 이야기는 꺼내지도 마."
)


def read_translation(row_id):
    with DEFAULT_CSV.open(encoding="utf-8-sig", newline="") as stream:
        rows = [
            row
            for row in csv.DictReader(stream, delimiter=";")
            if row["ID_Linha"] == str(row_id)
        ]
    if len(rows) != 1:
        raise AssertionError(
            f"Expected one default row for {row_id}, found {len(rows)}"
        )
    return rows[0]["Texto"]


class TranslationRegressionTests(unittest.TestCase):
    def test_35608_does_not_repeat_the_name_in_the_translated_shop_label(self):
        text = read_translation(35608)

        self.assertEqual(text, EXPECTED_35608)
        self.assertEqual(text.count("W. 에문다스"), 1)
        self.assertIn(
            "'진기한 물품점(Oddities and Curios, by W. Emundas)' 주인이지.",
            text,
        )

    def test_dialogue_register_review_preserves_contextual_endings(self):
        expected_texts = {
            12245: "모두 오시오, 모두 모여라! 경기가 곧 시작된다!",
            13096: (
                "초기 버전이라 불안정했고 잠재적인 위험도 많았어. "
                "우리의 공통된 적인 투아사(Tuatha)에 맞서 "
                "알파르(Alfar)가 사용할 무기를 개발하는 게 내 바람이야."
            ),
            17456: (
                "새로 나타난 광기 어린 페이(Fae) 무리가 "
                "겨울 궁정(Court of Winter)을 장악했어. "
                "여름 궁정(Summer Court)과 겨울 궁정만 존재할 수 있어. "
                "균형을 원한다 해도 제3의 질서는 있을 수 없어."
            ),
            17502: (
                "니스카루(Niskaru)는 주인의 선봉대로 1년 전에 나타났어. "
                "혼돈의 왕이 무시무시하게 모습을 드러낸 건 얼마 전이야."
            ),
            28118: (
                "여기서 우리와 시간을 허비하지 마. 우리가 최근 사건을 "
                "조사하는 동안 도서관에 가 줘."
            ),
            30207: (
                "의식의 마법은 지원자가 자기 잠재력과 마주하게 해. "
                "그래서 사람마다 겪는 경험이 달라."
            ),
            32238: (
                "비사라네(Bisarane)가 계속 시간을 끌고 모욕을 일삼는 걸 "
                "더는 참을 수 없어. 가문을 전쟁으로 이끌어야 해. "
                "그가 하지 않는다면 다른 누군가가 해야 해."
            ),
            32574: (
                "그는 여름 궁정(Summer Court)의 순수함과 정의를 모두 "
                "상징해. 생명의 활력 그 자체야. 겨울 궁정(Winter Court)은 "
                "늘 퇴락한 방식으로 그 생명력을 흐리려 했지."
            ),
            33307: (
                "사막의 우화가 생각나. 자랑스럽고 사나운 독수리에게 "
                "태양보다 높이 나는 새는 없고, 태양은 모든 걸 지켜본다는 "
                "말을 들려줬어."
            ),
            38523: (
                "이 요새는 포지파이어 요새(Forgefire Keep)의 폐허 위에 "
                "세워졌어. 그 요새는 위대한 바라니(Varani) 전쟁 사원인 "
                "해머 록(Hammer Rock)에 남아 있던 마지막 몇 개의 돌로 "
                "지은 거야."
            ),
            50321: (
                "미스로스(Mithros)에 가야 해. 진실을 알아내야 해. "
                "죽음보다 끔찍한 운명에서 우리 모두를 구해야 해."
            ),
            54735: (
                "의식의 마법은 지원자가 자기 잠재력과 마주하게 해. "
                "그래서 사람마다 겪는 경험이 달라."
            ),
            63155: "여기선 널 반기지 않아.",
            64438: (
                "제법 방해되는구나, 더스트링(Dustling). "
                "사그렐(Sagrell)이 죽었어. '전승(The Telling)'에서 "
                "이런 비극은 드물어. 정말 드문 일이야."
            ),
        }

        for row_id, expected in expected_texts.items():
            with self.subTest(row_id=row_id):
                self.assertEqual(read_translation(row_id), expected)

    def test_explicit_element_triads_use_consistent_element_names(self):
        expected_phrases = {
            3797: "불과 번개, 얼음",
            4336: "번개와 불, 얼음",
            34908: "번개와 불, 얼음",
            42280: "불, 얼음, 번개",
            42825: "불, 얼음, 번개의 원소",
            51469: "불, 얼음, 번개의 세 원소",
            51550: "불, 번개, 얼음의 신비 원소",
            55176: "불과 얼음과 번개가",
            59011: "불과 관계있고 세데아스(Sedeas)가 얼음과 관계있듯",
        }
        for row_id, expected_phrase in expected_phrases.items():
            with self.subTest(row_id=row_id):
                text = read_translation(row_id)
                self.assertIn(expected_phrase, text)
                self.assertNotIn("서리", text)
                self.assertNotIn("화염", text)

    def test_combat_damage_type_names_remain_distinct(self):
        text = read_translation(64998)

        self.assertIn("화염(Fire)", text)
        self.assertIn("냉기(Ice)", text)
        self.assertIn("번개(Lightning)", text)


if __name__ == "__main__":
    unittest.main()
