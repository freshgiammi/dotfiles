#!/usr/bin/env python3
"""Tests for the ledger command: run with python3 -m unittest test_ledger.py."""

import concurrent.futures
import datetime
import json
import shutil
import subprocess
import sys
import tempfile
import unittest
from pathlib import Path

SCRIPT = Path(__file__).resolve().with_name("ledger")
REPO = "acme/app"


class LedgerTests(unittest.TestCase):
    def setUp(self):
        self.tmp = Path(tempfile.mkdtemp(prefix="ledger-test-"))
        self.addCleanup(shutil.rmtree, str(self.tmp))
        self.vault = self.tmp / "vault"
        self.config = self.tmp / "config.json"
        self.config.write_text(
            json.dumps({"vault": str(self.vault), "folder": "Agents"}), encoding="utf-8"
        )
        self.ledger = self.vault / "Agents" / "Projects" / "acme" / "app" / "ledger.md"
        self.archive_dir = self.ledger.parent / "ledger-archive"

    def run_ledger(self, *args):
        cmd = [sys.executable, str(SCRIPT), "--config", str(self.config), "--repo", REPO]
        cmd.extend(args)
        return subprocess.run(
            cmd,
            cwd=str(self.tmp),
            stdout=subprocess.PIPE,
            stderr=subprocess.PIPE,
            encoding="utf-8",
            timeout=30,
        )

    def init_ledger(self, after="A10 D20 F30 Q40"):
        parts = after.split()
        result = self.run_ledger("init", "--after", *parts)
        self.assertEqual(result.returncode, 0, result.stderr)

    def archive_text(self):
        month = datetime.date.today().strftime("%Y-%m")
        path = self.archive_dir / ("%s.md" % month)
        return path.read_text(encoding="utf-8") if path.exists() else ""

    def test_concurrent_adds_get_distinct_ids_and_file_parses(self):
        self.init_ledger("A10 D20 F30 Q40")
        base = [sys.executable, str(SCRIPT), "--config", str(self.config), "--repo", REPO]

        def add_one(index):
            return subprocess.run(
                base + ["add", "ask", "concurrent ask %d" % index],
                cwd=str(self.tmp),
                stdout=subprocess.PIPE,
                stderr=subprocess.PIPE,
                encoding="utf-8",
                timeout=30,
            )

        with concurrent.futures.ThreadPoolExecutor(max_workers=20) as pool:
            results = list(pool.map(add_one, range(20)))
        for result in results:
            self.assertEqual(result.returncode, 0, result.stderr)
            self.assertEqual(result.stderr, "")
        ids = [result.stdout.strip() for result in results]
        self.assertEqual(len(set(ids)), 20)
        self.assertEqual(set(ids), {"A%d" % number for number in range(11, 31)})

        text = self.ledger.read_text(encoding="utf-8")
        for wanted in ids:
            self.assertIn("- **%s** · " % wanted, text)
        check = self.run_ledger("check")
        self.assertEqual(check.returncode, 0, check.stderr)
        self.assertEqual(check.stdout.strip(), "ok")

    def test_text_cap_and_wrong_status_refused(self):
        self.init_ledger("A10 D20 F30 Q40")
        added = self.run_ledger("add", "ask", "short ask")
        self.assertEqual(added.returncode, 0, added.stderr)
        self.assertEqual(added.stdout.strip(), "A11")

        too_long = "x" * 201
        refused = self.run_ledger("add", "fact", too_long)
        self.assertNotEqual(refused.returncode, 0)
        self.assertIn("201", refused.stderr)
        self.assertIn("200", refused.stderr)
        self.assertNotIn("F31", self.ledger.read_text(encoding="utf-8"))

        multiline = self.run_ledger("add", "fact", "line one\nline two")
        self.assertNotEqual(multiline.returncode, 0)
        self.assertIn("one line", multiline.stderr)

        boundary = self.run_ledger("add", "fact", "x" * 200)
        self.assertEqual(boundary.returncode, 0, boundary.stderr)
        self.assertEqual(boundary.stdout.strip(), "F31")

        wrong_status = self.run_ledger("status", "A11", "active")
        self.assertNotEqual(wrong_status.returncode, 0)
        self.assertIn("does not fit", wrong_status.stderr)
        text = self.ledger.read_text(encoding="utf-8")
        self.assertIn("- **A11** · ", text)
        self.assertIn("· open. short ask", text)

        good_status = self.run_ledger("status", "A11", "standing")
        self.assertEqual(good_status.returncode, 0, good_status.stderr)
        self.assertIn("· standing. short ask", self.ledger.read_text(encoding="utf-8"))
        check = self.run_ledger("check")
        self.assertEqual(check.returncode, 0, check.stderr)

    def test_close_moves_to_archive_and_id_never_returns(self):
        self.init_ledger("A10 D20 F30 Q40")
        question = self.run_ledger("add", "question", "Keep the archive in the vault?")
        self.assertEqual(question.stdout.strip(), "Q41")
        decision = self.run_ledger("add", "decision", "Keep the archive beside the ledger.")
        self.assertEqual(decision.stdout.strip(), "D21")

        closed = self.run_ledger("close", "Q41", "--by", "D21")
        self.assertEqual(closed.returncode, 0, closed.stderr)
        self.assertEqual(closed.stdout, "")
        live_text = self.ledger.read_text(encoding="utf-8")
        self.assertNotIn("Q41", live_text)
        archive_text = self.archive_text()
        self.assertIn("- **Q41** · ", archive_text)
        self.assertIn("· answered by D21. Keep the archive in the vault?", archive_text)

        next_question = self.run_ledger("add", "question", "Second question?")
        self.assertEqual(next_question.returncode, 0, next_question.stderr)
        self.assertEqual(next_question.stdout.strip(), "Q42")

        dropped_ask = self.run_ledger("add", "ask", "Drop this ask")
        self.assertEqual(dropped_ask.stdout.strip(), "A11")
        settled = self.run_ledger("add", "question", "Settled by the ask?")
        self.assertEqual(settled.stdout.strip(), "Q43")
        self.assertEqual(self.run_ledger("close", "Q43", "--by", "A11").returncode, 0)
        closed_ask = self.run_ledger("close", "A11")
        self.assertEqual(closed_ask.returncode, 0, closed_ask.stderr)
        self.assertNotIn("Drop this ask", self.archive_text())
        self.assertNotIn("Drop this ask", self.ledger.read_text(encoding="utf-8"))
        next_ask = self.run_ledger("add", "ask", "Next ask")
        self.assertEqual(next_ask.stdout.strip(), "A12")

        next_decision = self.run_ledger("add", "decision", "Replacement decision")
        self.assertEqual(next_decision.stdout.strip(), "D22")
        reversed_decision = self.run_ledger("close", "D21", "--by", "D22")
        self.assertEqual(reversed_decision.returncode, 0, reversed_decision.stderr)
        self.assertIn("· reversed by D22.", self.archive_text())
        self.assertNotIn("D21", self.ledger.read_text(encoding="utf-8"))
        after_reverse = self.run_ledger("add", "decision", "Decision after reverse")
        self.assertEqual(after_reverse.stdout.strip(), "D23")

        missing_by = self.run_ledger("close", "Q42")
        self.assertNotEqual(missing_by.returncode, 0)
        self.assertIn("--by", missing_by.stderr)

        check = self.run_ledger("check")
        self.assertEqual(check.returncode, 0, check.stderr)
        shown = self.run_ledger("show", "D22")
        self.assertEqual(shown.returncode, 0, shown.stderr)
        self.assertIn("**D22**", shown.stdout)

    def test_check_flags_hand_edited_grammar_break(self):
        self.init_ledger("A10 D20 F30 Q40")
        added = self.run_ledger("add", "ask", "clean entry")
        self.assertEqual(added.returncode, 0, added.stderr)
        self.assertEqual(self.run_ledger("check").returncode, 0)

        text = self.ledger.read_text(encoding="utf-8")
        broken = text.replace("· open. clean entry", "· open clean entry")
        self.assertNotEqual(text, broken)
        self.ledger.write_text(broken, encoding="utf-8")

        check = self.run_ledger("check")
        self.assertNotEqual(check.returncode, 0)
        self.assertIn("does not match the entry grammar", check.stderr)
        self.assertIn("ledger.md:", check.stderr)


if __name__ == "__main__":
    unittest.main()
