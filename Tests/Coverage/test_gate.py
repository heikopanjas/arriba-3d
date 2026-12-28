import copy
import unittest

from gate import METRICS, validate


class GateTests(unittest.TestCase):
    def setUp(self):
        self.files = {"App": ["App.swift"], "Core": ["Core.swift"]}
        self.audit = {"App": {"App.swift": 0}, "Core": {"Core.swift": 2}}
        self.report = {}
        for target in self.files:
            entry = {"revision": "new", "files": self.files[target], "compiled": self.files[target]}
            for metric in METRICS:
                count = 0 if metric == "branches" and target == "App" else 2
                entry[metric] = {"covered": count, "count": count}
            self.report[target] = entry

    def check(self, data):
        return validate(self.files, data, self.audit, "new")

    def test_complete_and_branch_free(self):
        self.assertEqual(self.check(self.report), [])

    def test_each_gate_independently(self):
        for metric in METRICS:
            with self.subTest(metric=metric):
                data = copy.deepcopy(self.report)
                data["Core"][metric]["covered"] -= 1
                self.assertTrue(self.check(data))

    def test_rounded_to_one_hundred(self):
        self.report["Core"]["lines"] = {"covered": 99999, "count": 100000}
        self.assertTrue(self.check(self.report))

    def test_missing_app(self):
        del self.report["App"]
        self.assertTrue(self.check(self.report))

    def test_absent_branches(self):
        self.report["Core"]["branches"] = {"covered": 0, "count": 0}
        self.assertTrue(self.check(self.report))
        del self.report["Core"]["branches"]
        self.assertTrue(self.check(self.report))

    def test_missing_file(self):
        self.report["App"]["files"] = []
        self.assertTrue(self.check(self.report))

    def test_declaration_still_requires_compilation_and_audit(self):
        self.files["Core"] = ["Core.swift", "Interface.swift"]
        report = self.report["Core"]
        report["declarations"] = ["Interface.swift"]
        self.audit["Core"]["Interface.swift"] = 0
        self.assertTrue(self.check(self.report))
        report["compiled"] = self.files["Core"]
        self.assertEqual(self.check(self.report), [])
        self.audit["Core"]["Interface.swift"] = 1
        self.audit["Core"]["Core.swift"] = 1
        self.assertTrue(self.check(self.report))

    def test_old_profile(self):
        self.report["Core"]["revision"] = "previous"
        self.assertTrue(self.check(self.report))

    def test_missing_scan(self):
        self.audit["App"] = {}
        self.assertTrue(self.check(self.report))
