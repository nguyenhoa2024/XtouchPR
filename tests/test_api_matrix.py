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
        calls = {tuple(a[:3]): a[3:] for a in matrix["rows"]("pc-calls.tsv", 9)}
        for k, row in table.items():
            if k[0] in ("web", "js") and row[7] == "TEST-PASS":      # only a recorded call that answered; for JavaScript in a test that holds answers of the original
                self.assertGreater(int(calls[k][0]), 0, k)
                if k[0] == "js":
                    self.assertTrue(any("observed" in x and x[0] != "~" for x in calls[k][4].split("; ")), k)

    def test_recorded_javascript(self):
        want, calls = {("js", "", "a.b"): "function"}, matrix["collections"].defaultdict(lambda: [0, 0, 0, matrix["collections"].Counter(), matrix["collections"].Counter()])
        lines = ["h1\ta.b\treturned\tcase.js:1:2\t", "h1\ta.b\tthrew\tcase.js:1:9\tbad", "h1\ta.c\treturned\tcase.js:1:2\t", "h2\ta.b\treturned\t\t", "h1\ta.b\treturned\tduplex basic.js:1:1\t"]
        with patch("glob.glob", return_value=["js-1.txt"]), patch.dict(matrix["collect_js"].__globals__, text=lambda p: "\n".join(lines) if p == "js-1.txt" else "x\nT('case', 1)"):
            matrix["collect_js"]("", {"h1": "tests/compat/observed_x.lua"}, want, calls)
        self.assertEqual(list(calls), [("js", "", "a.b")])
        self.assertEqual(calls["js", "", "a.b"][:3], [1, 0, 1])
        self.assertEqual(dict(calls["js", "", "a.b"][3]), {"tests/compat/observed_x.lua:2": 1})


    def test_deliberate_difference_is_no_proof(self):
        want, calls = {("js", "", n): "function" for n in ("a.same", "a.other", "a.around")}, matrix["collections"].defaultdict(lambda: [0, 0, 0, matrix["collections"].Counter(), matrix["collections"].Counter()])
        lines = ["h1\ta.same\treturned\trefjs-equal-url-3.js:1:2\t", "h1\ta.other\treturned\trefjs-differs-url-4.js:1:2\t", "h1\ta.around\treturned\tlua-traceback:///x:1:2\t"]
        with patch("glob.glob", return_value=["js-1.txt"]), patch.dict(matrix["collect_js"].__globals__, text=lambda p: "\n".join(lines) if p == "js-1.txt" else ""):
            matrix["collect_js"]("", {"h1": "tests/compat/observed_refjs.lua"}, want, calls)
        self.assertEqual({k[2]: list(c[3]) for k, c in calls.items()}, {"a.same": ["tests/compat/observed_refjs.lua"], "a.other": ["~tests/compat/observed_refjs.lua"]})


if __name__ == "__main__":
    unittest.main()
