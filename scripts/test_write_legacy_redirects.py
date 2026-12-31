#!/usr/bin/env python3
"""Tests for write_legacy_redirects.py. Each builds a small public/ folder."""

import subprocess
import sys
import tempfile
import unittest
from pathlib import Path

SCRIPT = Path(__file__).with_name("write_legacy_redirects.py")
CSV_STUB = "<!DOCTYPE html>csv stub"
CANONICAL = "<!DOCTYPE html>real page"


class WriteLegacyRedirects(unittest.TestCase):
    def setUp(self):
        temp = tempfile.TemporaryDirectory()
        self.addCleanup(temp.cleanup)
        self.public = Path(temp.name) / "public"
        self.csv = Path(temp.name) / "redirects.csv"
        self.csv.write_text("from,to\n/hacknights/1/,_meetups/1.md\n", encoding="utf-8")
        self.page("hacknights/1", CSV_STUB)
        self.page("people/lilly-tong", CANONICAL)
        self.page("people/andré-côté", CANONICAL)

    def page(self, path, html):
        folder = self.public / path
        folder.mkdir(parents=True, exist_ok=True)
        (folder / "index.html").write_text(html, encoding="utf-8")

    def read(self, path):
        return (self.public / path / "index.html").read_text(encoding="utf-8")

    def run_script(self, *rules, flags=()):
        lines = ["/hacknights/1/ /events/1/ 301", *rules]
        (self.public / "_redirects").write_text(
            "\n".join(lines) + "\n", encoding="utf-8"
        )
        return subprocess.run(
            [sys.executable, SCRIPT, *flags, self.public, self.csv],
            capture_output=True,
            check=False,
            text=True,
        )

    def ignores_case(self):
        return (self.public / "PEOPLE").exists()

    def test_writes_a_page_at_the_decoded_path(self):
        result = self.run_script(
            "/people/Lilly%20Tong/ /people/lilly-tong/ 301",
            "/people/Andr%C3%A9%20C%C3%B4t%C3%A9/ /people/andr%C3%A9-c%C3%B4t%C3%A9/ 301",
        )
        self.assertEqual(result.returncode, 0, result.stderr)
        html = self.read("people/Lilly Tong")
        self.assertIn(
            '<noscript><meta http-equiv="refresh" content="0; url=/people/lilly-tong/"></noscript>',
            html,
        )
        self.assertIn('<a href="/people/lilly-tong/">', html)
        self.assertIn(
            'location.replace("/people/lilly-tong/" + location.search + location.hash)',
            html,
        )
        self.assertIn(
            'href="/people/andr%C3%A9-c%C3%B4t%C3%A9/"', self.read("people/André Côté")
        )

    def test_leaves_existing_pages_alone(self):
        self.run_script("/people/Lilly%20Tong/ /people/lilly-tong/ 301")
        self.assertEqual(self.read("hacknights/1"), CSV_STUB)
        self.assertEqual(self.read("people/lilly-tong"), CANONICAL)

    def test_can_run_again(self):
        rule = "/people/Lilly%20Tong/ /people/lilly-tong/ 301"
        self.run_script(rule)
        self.assertEqual(self.run_script(rule).returncode, 0)

    def test_stops_before_writing_if_a_page_is_in_the_way(self):
        self.page("people/Taken Name", CANONICAL)
        result = self.run_script(
            "/people/Lilly%20Tong/ /people/lilly-tong/ 301",
            "/people/Taken%20Name/ /people/lilly-tong/ 301",
        )
        self.assertEqual(result.returncode, 1)
        self.assertIn("/people/Taken Name/", result.stderr)
        self.assertEqual(self.read("people/Taken Name"), CANONICAL)
        self.assertFalse((self.public / "people/Lilly Tong").exists())

    def test_rejects_unsafe_paths(self):
        for rule in (
            "/people/A%20B/ //evil.example/ 301",
            "/people/A%20B/ https://evil.example/ 301",
            '/people/A%20B/ /x"onclick="y/ 301',
            "/people/A%20B/ /people/../../ 301",
            "/people/%2E%2E/%2E%2E/out/ /people/lilly-tong/ 301",
        ):
            with self.subTest(rule):
                self.assertEqual(self.run_script(rule).returncode, 1)
        self.assertFalse((self.public.parent / "out").exists())

    def test_case_only_change(self):
        self.page("organizations/asl19", CANONICAL)
        rule = "/organizations/ASL19/ /organizations/asl19/ 301"
        result = self.run_script(rule)
        if self.ignores_case():  # default macOS disks
            self.assertEqual(result.returncode, 1)
            local = self.run_script(rule, flags=["--skip-case-clashes"])
            self.assertEqual(local.returncode, 0, local.stderr)
            self.assertIn("do not deploy", local.stderr)
        else:
            self.assertEqual(result.returncode, 0, result.stderr)
            self.assertIn("/organizations/asl19/", self.read("organizations/ASL19"))
        self.assertEqual(self.read("organizations/asl19"), CANONICAL)


if __name__ == "__main__":
    unittest.main()
