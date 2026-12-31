#!/usr/bin/env python3
"""Write a static redirect page at each old Jekyll URL Hugo can't create.

Usage: python3 scripts/write_legacy_redirects.py [--skip-case-clashes]
                                                 [public-dir] [redirects-csv]

Run after hugo. Hugo cleans up page paths, so it can't put a page at
/people/Lilly Tong/. The URLs come from the _redirects file Hugo writes, less
the assets/redirects.csv rows, which already have pages. Everything is checked
before anything is written, and an existing page is never replaced.

macOS disks usually ignore case, so /organizations/ASL19/ and
/organizations/asl19/ are one folder there. That stops the script unless
--skip-case-clashes is given; such a build is only fit for local use.
"""

import csv
import functools
import os
import re
import sys
from pathlib import Path
from urllib.parse import unquote

ROOT = Path(__file__).resolve().parent.parent
MARKER = "<!-- written by scripts/write_legacy_redirects.py -->"
# Percent-encoded site paths. No quotes, <, & or //, so safe in HTML and JS.
SAFE_TARGET = re.compile(r"/(?:[A-Za-z0-9._~%+@-]+/)+")

# The query and fragment are only kept with JavaScript. The refresh is in
# <noscript> so that it can't override the script.
PAGE = """<!DOCTYPE html>
%(marker)s
<html lang="en">
<head>
  <meta charset="utf-8">
  <meta name="viewport" content="width=device-width, initial-scale=1">
  <meta name="color-scheme" content="light dark">
  <title>This page has moved</title>
  <link rel="canonical" href="%(to)s">
  <meta name="robots" content="noindex">
  <script>location.replace("%(to)s" + location.search + location.hash)</script>
  <noscript><meta http-equiv="refresh" content="0; url=%(to)s"></noscript>
</head>
<body>
  <main>
    <h1>This page has moved</h1>
    <p><a href="%(to)s">Continue to the new page</a></p>
  </main>
</body>
</html>
"""


@functools.cache
def listing(directory):
    return set(os.listdir(directory)) if directory.is_dir() else set()


def exists_exactly(public, parts):
    """Whether the path exists with this exact spelling, even on macOS."""
    directory = public
    for part in parts:
        if part not in listing(directory):
            return False
        directory = directory / part
    return True


def main(args):
    skip_clashes = "--skip-case-clashes" in args
    args = [a for a in args if a != "--skip-case-clashes"]
    public = Path(args[0]) if args else ROOT / "public"
    source = Path(args[1]) if len(args) > 1 else ROOT / "assets" / "redirects.csv"

    with open(source, newline="", encoding="utf-8") as f:
        from_csv = {row["from"] for row in csv.DictReader(f)}
    pages, clashes, errors = [], [], []
    for line in (public / "_redirects").read_text(encoding="utf-8").splitlines():
        if not line.strip():
            continue
        old, to, _status = line.split()
        old = unquote(old)
        if old in from_csv:
            continue
        folder = old.strip("/").split("/")
        if {"", ".", ".."} & set(folder):
            errors.append(f"{old}: unsafe path")
            continue
        if not SAFE_TARGET.fullmatch(to) or {".", ".."} & set(unquote(to).split("/")):
            errors.append(f"{old}: unsafe target {to}")
            continue
        file = public.joinpath(*folder, "index.html")
        if exists_exactly(public, [*folder, "index.html"]):
            if MARKER not in file.read_text(encoding="utf-8"):
                errors.append(f"{old}: a page already exists there")
                continue
        elif file.exists():
            clashes.append(old)
            continue
        pages.append((file, PAGE % {"marker": MARKER, "to": to}))

    if clashes and not skip_clashes:
        errors.append(
            f"{len(clashes)} URLs differ from a real page only by case, which this "
            f"disk ignores: {', '.join(clashes[:5])}, …"
        )
    if errors:
        print(
            "Legacy redirects: nothing written.", *errors, sep="\n  ", file=sys.stderr
        )
        return 1
    for file, html in pages:
        file.parent.mkdir(parents=True, exist_ok=True)
        file.write_text(html, encoding="utf-8")
    print(f"Legacy redirects: {len(pages)} pages written")
    if clashes:
        print(
            f"Legacy redirects: skipped {len(clashes)} URLs that differ from a real page only by "
            "case, which this disk ignores. Local use only: do not deploy this build.",
            file=sys.stderr,
        )
    return 0


if __name__ == "__main__":
    sys.exit(main(sys.argv[1:]))
