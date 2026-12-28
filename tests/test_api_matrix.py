import runpy
import unittest
from unittest.mock import patch

matrix = runpy.run_path("scripts/api_matrix.py")


class Evidence(unittest.TestCase):
    def test_replays(self):
        sample = """-- 1.3.8-20261225 answered
x.a() => ?
x.b() => ?\x20
if false then x.c() end => (none)
type(x.d) => function
x.e('x.f()') => true
-- x.g() => true
"""
        with patch("glob.glob", return_value=["sample"]), patch.dict(
                matrix["replays"].__globals__, text=lambda _: sample):
            names = matrix["replays"]()
        self.assertEqual({n for n in names if n.startswith("x.")}, {"x.e"})

    def test_source_only(self):
        table = matrix["generate"]()[0]
        self.assertFalse(any(row[7] == "FULL-VERIFIED" for row in table.values()))
        for k, row in table.items():
            if k[0] in ("web", "js"):
                self.assertNotIn(row[7], ("TEST-PASS", "FULL-VERIFIED"), k)


if __name__ == "__main__":
    unittest.main()
