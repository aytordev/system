"""Check the installed skill collection against the original pinned source."""

import json
from pathlib import Path
import re
import sys
import unittest
from urllib.parse import unquote, urlsplit

from markdown_it import MarkdownIt


SOURCE = Path(sys.argv.pop(1))
OUT = Path(sys.argv.pop(1))
NAMES = json.loads(sys.argv.pop(1))
UPSTREAM = SOURCE / "plugin/skills"
SHARE = Path("share/functional-design-skills")
PAYLOAD = OUT / SHARE
INDEX = Path("functional-design/SKILL.md")
SETUP = Path("functional-design/references/project-setup.md")
REVIEW = Path("functional-design/references/working-alone.md")
ADAPTED = {INDEX, SETUP, REVIEW}
MARKDOWN = MarkdownIt()


def markdown(path):
    text = path.read_text(encoding="utf-8")
    if path.name == "SKILL.md":
        _, _, text = text.split("---\n", 2)
    return MARKDOWN.parse(text)


def links(tokens):
    for token in tokens:
        for child in token.children or ():
            if child.type == "link_open":
                yield child.attrGet("href")
            elif child.type == "image":
                yield child.attrGet("src")


def anchors(tokens):
    seen = set()
    for opening, inline in zip(tokens, tokens[1:]):
        if opening.type != "heading_open":
            continue
        text = "".join(token.content for token in inline.children or ())
        slug = re.sub(r"[^\w\s-]", "", text.lower().strip()).replace(" ", "-")
        anchor = slug
        suffix = 1
        while anchor in seen:
            anchor = f"{slug}-{suffix}"
            suffix += 1
        seen.add(anchor)
    return seen


class PayloadTests(unittest.TestCase):
    def test_exact_package_layout_and_manifest(self):
        expected = {SHARE.parent, SHARE, SHARE / "LICENSE"}
        expected.update(SHARE / p.relative_to(UPSTREAM) for p in UPSTREAM.rglob("*"))
        installed = {p.relative_to(OUT) for p in OUT.rglob("*")}
        self.assertSetEqual(installed, expected)
        self.assertEqual(NAMES, sorted(p.name for p in UPSTREAM.iterdir()))
        for path in installed:
            with self.subTest(path=path):
                target = OUT / path
                self.assertFalse(target.is_symlink())
                if path not in {SHARE.parent, SHARE, SHARE / "LICENSE"}:
                    self.assertEqual(target.is_dir(), (UPSTREAM / path.relative_to(SHARE)).is_dir())

    def test_license_frontmatter_and_unadapted_content_are_preserved(self):
        self.assertEqual((PAYLOAD / "LICENSE").read_bytes(), (SOURCE / "LICENSE").read_bytes())
        for original in UPSTREAM.rglob("*.md"):
            relative = original.relative_to(UPSTREAM)
            with self.subTest(path=relative):
                installed = PAYLOAD / relative
                if relative not in ADAPTED:
                    self.assertEqual(installed.read_bytes(), original.read_bytes())
                if original.name == "SKILL.md":
                    frontmatter = installed.read_text(encoding="utf-8").split("---\n", 2)[1]
                    self.assertIn(f"name: {relative.parent.name}\n", frontmatter)
                    self.assertEqual(frontmatter, original.read_text(encoding="utf-8").split("---\n", 2)[1])

    def test_consumer_adoption_and_review_are_host_neutral(self):
        for relative in (INDEX, SETUP, REVIEW):
            with self.subTest(path=relative):
                text = (PAYLOAD / relative).read_text(encoding="utf-8")
                self.assertNotRegex(text, r"(?i)CLAUDE\.md|\bClaude Code\b|\.claude/|\bsubagent\b")
                if relative != REVIEW:
                    self.assertIn("`AGENTS.md`", text)
        setup = (PAYLOAD / SETUP).read_text(encoding="utf-8")
        self.assertIn("with the project owner's approval", setup)
        self.assertIn("does not create or update", setup)

    def test_existing_links_are_preserved_and_local_targets_resolve(self):
        docs = {p: markdown(p) for p in PAYLOAD.rglob("*.md")}
        local_count = 0
        for doc, tokens in docs.items():
            relative = doc.relative_to(PAYLOAD)
            if relative in ADAPTED:
                self.assertEqual(list(links(tokens)), list(links(markdown(UPSTREAM / relative))))
            for href in links(tokens):
                url = urlsplit(href)
                if url.scheme or url.netloc:
                    continue
                local_count += 1
                with self.subTest(path=relative, href=href):
                    target = (doc.parent / unquote(url.path)).resolve() if url.path else doc
                    self.assertTrue(target.is_relative_to(PAYLOAD), f"target escapes the collection: {target}")
                    self.assertTrue(target.is_file(), f"missing target: {target}")
                    if url.fragment:
                        self.assertIn(unquote(url.fragment), anchors(docs[target]))
        self.assertGreater(local_count, 0)
        print(f"Checked {local_count} local Markdown links across {len(docs)} files", flush=True)


if __name__ == "__main__":
    unittest.main(verbosity=2)
