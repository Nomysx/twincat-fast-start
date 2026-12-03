"""Map every page of the TwinCAT Vision manual on Infosys.

The Infosys menu only shows part of the manual. Many pages (system
requirements, licensing, camera configuration details and more) are only
reachable through links inside other pages. This script follows those links
and writes a single index of all guide pages, grouped under the page that
first links to them.

API pages (functions, function blocks, types, interfaces) are left out here
because extract_reference.py covers them.

Usage:
    python map_manual.py                      # writes ../../vision/manual-map.md
    python map_manual.py --dump some/dir      # also saves plain text per page for offline reading
"""

import argparse
import json
import re
import sys
from collections import deque
from pathlib import Path

from extract_reference import BASE, HERE, clean, fetch, manual_version

ROOTS = [
    ("Foreword", "19074919519958128395.html"),
    ("Overview", "5495341451.html"),
    ("Installation", "4331584779.html"),
    ("First steps", "4360672267.html"),
    ("Development environment", "5495348235.html"),
    ("API reference", "4331667979.html"),
    ("TwinCAT HMI packages", "8095367947.html"),
    ("Samples and tools", "4333986955.html"),
    ("Appendix", "4334177803.html"),
]

API_TITLE = re.compile(r"^(F_VN|FB_VN|I?TcVn|ITc|ETcVn|ITcIo|Interface I|METHOD|PROPERTY)\w*")
DEFAULT_OUT = HERE.parent.parent / "vision" / "manual-map.md"


API_ROOTS = {
    "14666927499.html",  # API reference > PLC
    "14666928651.html",  # API reference > C++
}


def api_pages():
    """All page names that belong to the API, taken from the reference
    extractor's output so both scripts agree on what counts as API."""
    path = HERE.parent.parent / "vision" / "reference" / "api.json"
    found = set(API_ROOTS)
    if not path.exists():
        return found

    def walk(node):
        if isinstance(node, dict):
            for key, value in node.items():
                if key == "url" and isinstance(value, str) and value.startswith(BASE):
                    found.add(value[len(BASE):])
                else:
                    walk(value)
        elif isinstance(node, list):
            for value in node:
                walk(value)

    walk(json.loads(path.read_text(encoding="utf-8")))
    return found


def title_of(article):
    h1 = article.find("h1")
    return clean(h1.get_text()) if h1 else "(untitled)"


def links_of(article):
    out = []
    for a in article.find_all("a", href=True):
        href = a["href"].split("#")[0]
        if re.fullmatch(r"\d+\.html", href):
            out.append(href)
    return out


def main():
    parser = argparse.ArgumentParser(description=__doc__.splitlines()[0])
    parser.add_argument("--out", type=Path, default=DEFAULT_OUT)
    parser.add_argument("--dump", type=Path, default=None, help="write plain text of each page here")
    args = parser.parse_args()

    skip = api_pages()
    pages = {}       # href -> {"title", "parent", "root"}
    queue = deque()
    for root_title, href in ROOTS:
        pages[href] = {"title": root_title, "parent": None, "root": root_title}
        queue.append(href)

    while queue:
        href = queue.popleft()
        try:
            art = fetch(href)
        except Exception as err:  # broken links happen in large manuals
            print(f"skip {href}: {err}", file=sys.stderr)
            continue
        info = pages[href]
        info["title"] = title_of(art)
        if args.dump:
            args.dump.mkdir(parents=True, exist_ok=True)
            for tag in art.select("header, script"):
                tag.decompose()
            (args.dump / href.replace(".html", ".txt")).write_text(
                f"{info['title']}\n{BASE + href}\n\n{clean(art.get_text(' '))}\n", encoding="utf-8")
        # Do not expand API pages or the API reference subtree; the
        # reference extractor handles those.
        if API_TITLE.match(info["title"]) and info["root"] != "Samples and tools":
            continue
        if info["root"] == "API reference" and info["parent"] is not None:
            continue
        for link in links_of(art):
            if link not in pages and link not in skip:
                pages[link] = {"title": "", "parent": href, "root": info["root"]}
                queue.append(link)
        if len(pages) % 100 == 0:
            print(f"{len(pages)} pages found", file=sys.stderr)

    guide_pages = {h: p for h, p in pages.items()
                   if p["title"] and not API_TITLE.match(p["title"]) and h not in skip}

    children = {}
    for href, info in guide_pages.items():
        parent = info["parent"] if info["parent"] in guide_pages else None
        children.setdefault(parent, []).append(href)

    lines = [
        "# TwinCAT Vision manual map",
        "",
        f"Every guide page of the TF7xxx manual (version {manual_version()}) found by following links, "
        "including pages that do not appear in the Infosys menu. Pages are listed under the page that "
        "first links to them. Generated by `tools/vision/map_manual.py`.",
        "",
        "API pages are not listed here. See the [API reference](reference/README.md) instead.",
        "",
    ]

    def walk(href, depth):
        info = guide_pages[href]
        if depth == 0:
            lines.extend([f"## [{info['title']}]({BASE + href})", ""])
        else:
            lines.append(f"{'  ' * (depth - 1)}- [{info['title']}]({BASE + href})")
        for child in sorted(children.get(href, []), key=lambda h: guide_pages[h]["title"].lower()):
            walk(child, depth + 1)
        if depth == 0:
            lines.append("")

    for _, root in ROOTS:
        if root in guide_pages:
            walk(root, 0)

    args.out.write_text("\n".join(lines), encoding="utf-8", newline="\n")
    print(f"\n{len(guide_pages)} guide pages written to {args.out}", file=sys.stderr)


if __name__ == "__main__":
    main()
