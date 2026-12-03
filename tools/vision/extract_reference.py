"""Build a structured TwinCAT 3 Vision PLC API reference from the Beckhoff
Information System (Infosys).

The script walks the PLC part of the TF7xxx manual and collects, for every
function, function block and data type: its name, group, signature, required
license and a link back to the original page. It writes Markdown files for
reading and one JSON file for tools.

Only names, signatures and licenses are extracted. Descriptions stay on
Infosys, every entry links to its page.

Usage:
    python extract_reference.py                 # writes to ../../vision/reference
    python extract_reference.py --out some/dir
    python extract_reference.py --no-cache      # refetch every page
"""

import argparse
import json
import re
import sys
import time
from concurrent.futures import ThreadPoolExecutor
from pathlib import Path

import requests
from bs4 import BeautifulSoup

try:
    # Use the Windows / macOS certificate store. Infosys does not always
    # validate against the certificate bundle shipped with Python.
    import truststore
    truststore.inject_into_ssl()
except ImportError:
    pass

BASE = "https://infosys.beckhoff.com/content/1033/tf7xxx_tc3_vision/"
ROOT_FUNCTIONS = "16926090123.html"
ROOT_FUNCTION_BLOCKS = "16934286347.html"
ROOT_ENUMS = "16923697675.html"
ROOT_STRUCTS = "16924016395.html"
ROOT_INTERFACES = "16924132107.html"

HERE = Path(__file__).resolve().parent
DEFAULT_OUT = HERE.parent.parent / "vision" / "reference"
CACHE_DIR = HERE / ".cache"

session = requests.Session()
session.headers["User-Agent"] = "twincat-fast-start reference extractor"
use_cache = True


# ---------------------------------------------------------------- fetching

def fetch(page):
    """Return the parsed <article> of an Infosys page."""
    page = page.split("#")[0]
    cached = CACHE_DIR / page
    if use_cache and cached.exists():
        html = cached.read_text(encoding="utf-8")
    else:
        for attempt in range(4):
            try:
                resp = session.get(BASE + page, timeout=30)
                resp.raise_for_status()
                resp.encoding = "utf-8"
                html = resp.text
                break
            except requests.RequestException:
                if attempt == 3:
                    raise
                time.sleep(2 * (attempt + 1))
        CACHE_DIR.mkdir(parents=True, exist_ok=True)
        cached.write_text(html, encoding="utf-8")
        time.sleep(0.05)
    soup = BeautifulSoup(html, "html.parser")
    return soup.find("article") or soup


def url(page):
    return BASE + page.split("#")[0]


def clean(text):
    return re.sub(r"\s+", " ", text.replace("\xa0", " ")).strip()


DEFINITION = re.compile(
    r"^\s*(\{attribute[^}]*\}\s*)*(FUNCTION_BLOCK|FUNCTION|METHOD|PROPERTY|TYPE|INTERFACE)\b"
    r"|^\s*[A-Za-z_][\w\s\*]*\b(Tc\w+|[A-Z]\w*)\s*\([^;]*\)\s*$",
    re.S,
)


def code_blocks(article):
    """Definition listings on the page, with <br> turned into newlines.
    Usage examples from the manual are skipped; the samples cover usage."""
    blocks = []
    for code in article.select("pre code"):
        for br in code.find_all("br"):
            br.replace_with("\n")
        text = code.get_text().replace("\xa0", " ").rstrip()
        if text and DEFINITION.match(text):
            blocks.append(text)
    return blocks


def section_text(article, heading):
    """Text of the first paragraph after an h2 with the given title."""
    for h2 in article.find_all("h2"):
        if clean(h2.get_text()).lower() == heading.lower():
            p = h2.find_next_sibling(["p", "div", "ul"])
            return clean(p.get_text(" ")) if p else ""
    return ""


def child_links(article):
    """Links listed under 'Further Information' (methods or typed variants)."""
    out = []
    for box in article.select(".linklist-container"):
        for a in box.select("ul a[href]"):
            out.append((clean(a.get_text()), a["href"]))
    return out


def grouped_links(article):
    """Links in the page body, grouped by the bold label above each list."""
    groups = []
    current = ""
    for el in article.find_all(["p", "ul"]):
        if el.name == "p" and el.find("strong") and clean(el.get_text()) == clean(el.find("strong").get_text()):
            current = clean(el.get_text())
        elif el.name == "ul" and "list" in (el.get("class") or []):
            links = [(clean(a.get_text()), a["href"]) for a in el.find_all("a", href=True)]
            links = [(t, h) for t, h in links if re.match(r"^\d+\.html", h)]
            if links:
                groups.append((current, links))
    return groups


# ---------------------------------------------------------------- items

def read_item(name, page, follow_children=True):
    art = fetch(page)
    item = {
        "name": name,
        "url": url(page),
        "signatures": code_blocks(art),
        "license": section_text(art, "Required License"),
    }
    children = child_links(art)
    if children and follow_children:
        typed = all(n.startswith(name + "_") for n, _ in children)
        if not typed:
            # A function block page: children are its methods and properties.
            item["members"] = [read_item(n, h, follow_children=False) for n, h in children]
        else:
            # A generic function: children are typed variants. Read the first
            # one to show the shape and list the rest by name.
            first = read_item(children[0][0], children[0][1], follow_children=False)
            item["signatures"] = first["signatures"]
            item["license"] = item["license"] or first["license"]
            item["variants"] = [{"name": n, "url": url(h)} for n, h in children]
    if follow_children and "members" not in item:
        # Function blocks list their methods and properties in a table.
        rows = member_table(art, "Methods") + member_table(art, "Properties")
        if rows:
            item["members"] = [read_item(n, h, follow_children=False) for n, h, _ in rows]
    return item


API_NAME = re.compile(r"^(F_VN_|FB_VN_|F_VNx?_)")
SKIP_PAGES = {"License Overview"}


def base_name(name):
    """F_VN_LocateEdgeExp2 and 'LocateEdge' both map to 'locateedge'."""
    name = re.sub(r"^(F_VN_|FB_VN_)", "", name)
    name = re.sub(r"\(Exp\)$|Exp\d*$", "", name)
    return name.lower()


def read_category(title, page, depth=0):
    """A category page lists all its members under 'Further Information' and
    shows them grouped by topic in the body. Use the first for completeness
    and the second for grouping."""
    art = fetch(page)
    category = {"name": title, "url": url(page), "groups": [], "subcategories": []}

    group_of, group_order = {}, []
    for group, links in grouped_links(art):
        group_order.append(group)
        for text, _ in links:
            group_of.setdefault(base_name(text), group)

    members, subpages = [], []
    for text, href in child_links(art):
        if API_NAME.match(text):
            members.append((text, href))
        elif depth == 0 and text not in SKIP_PAGES:
            subpages.append((text, href))

    with ThreadPoolExecutor(max_workers=6) as pool:
        items = list(pool.map(lambda e: read_item(*e), members))

    grouped = {}
    for item in items:
        grouped.setdefault(group_of.get(base_name(item["name"]), "Other"), []).append(item)
    for group in group_order + ["Other"]:
        if group in grouped:
            category["groups"].append({"name": group, "items": grouped.pop(group)})

    for text, href in subpages:
        category["subcategories"].append(read_category(text, href, depth + 1))
    print(f"  {title}: {count(category)} items", file=sys.stderr)
    return category


def read_categories(root):
    art = fetch(root)
    return [read_category(text, href) for text, href in child_links(art) if text not in SKIP_PAGES]


TYPED_INTERFACE = re.compile(r"^ITcVn(Random)?Access_")


def member_table(art, heading):
    """Rows of the Methods or Properties table: (name, href, origin)."""
    for h2 in art.find_all("h2"):
        if clean(h2.get_text()) == heading:
            table = h2.find_next("table")
            rows = []
            for tr in table.find_all("tr")[1:]:
                cells = tr.find_all("td")
                link = cells[0].find("a", href=True) if cells else None
                if link:
                    origin = clean(cells[1].get_text()) if len(cells) > 2 else ""
                    rows.append((clean(link.get_text()), link["href"], origin))
            return rows
    return []


def read_interface(name, page):
    art = fetch(page)
    item = {"name": name, "url": url(page), "signatures": code_blocks(art), "members": [], "inherited": []}
    if TYPED_INTERFACE.match(name):
        return item
    for heading in ("Methods", "Properties"):
        for member, href, origin in member_table(art, heading):
            if origin and origin != name:
                item["inherited"].append(f"{member} ({origin})")
            else:
                sub = read_item(member, href, follow_children=False)
                sub["kind"] = heading[:-1].lower() if heading == "Methods" else "property"
                item["members"].append(sub)
    return item


def read_interfaces(page, path=()):
    """Interfaces are nested in topic pages several levels deep."""
    out = []
    for text, href in child_links(fetch(page)):
        if text.startswith("Interface "):
            text = text[len("Interface "):]
        if re.match(r"^I[A-Z]", text):
            out.append(dict(read_interface(text, href), group=" / ".join(path) or "General"))
            out += read_interfaces(href, path + (text,))
        else:
            out += read_interfaces(href, path + (text,))
    return out


def read_flat_list(root):
    """Data type and interface overview pages list their entries directly."""
    art = fetch(root)
    links = []
    for _, group in grouped_links(art):
        links.extend(group)
    links.extend(child_links(art))
    seen, unique = set(), []
    for text, href in links:
        if href.split("#")[0] not in seen:
            seen.add(href.split("#")[0])
            unique.append((text, href))
    with ThreadPoolExecutor(max_workers=6) as pool:
        return list(pool.map(lambda e: read_item(e[0], e[1], follow_children=False), unique))


def manual_version():
    art = fetch("index.html")
    m = re.search(r"Version\s+([\d.]+)", art.get_text(" "))
    return m.group(1) if m else "unknown"


# ---------------------------------------------------------------- markdown

def slug(text):
    return re.sub(r"[^a-z0-9]+", "-", text.lower()).strip("-")


SAMPLES_DIR = HERE.parent.parent / "vision" / "samples"
SAMPLE_USAGE = {}


def index_samples():
    """Map every API name to the converted samples that call it."""
    if not SAMPLES_DIR.exists():
        return
    for st in sorted(SAMPLES_DIR.rglob("*.st")):
        rel = st.relative_to(SAMPLES_DIR).as_posix()
        sample = st.parent.name
        for name in set(re.findall(r"\b(F_VN_\w+|FB_VN_\w+|ETcVn\w+|TcVn\w+|ITcVn\w+)", st.read_text(encoding="utf-8"))):
            uses = SAMPLE_USAGE.setdefault(name, [])
            if all(u[0] != sample for u in uses):
                uses.append((sample, rel))


def md_item(item, level=3, samples_rel="../../samples/"):
    lines = [f"{'#' * level} {item['name']}", ""]
    meta = [f"[Infosys]({item['url']})"]
    if item.get("license"):
        meta.append(f"License: {item['license']}")
    uses = SAMPLE_USAGE.get(item["name"], [])
    if uses:
        item["used_in_samples"] = ["vision/samples/" + r for _, r in uses]
        shown = ", ".join(f"[{s}]({samples_rel}{r})" for s, r in uses[:6])
        more = f" and {len(uses) - 6} more" if len(uses) > 6 else ""
        meta.append(f"Used in samples: {shown}{more}")
    lines += [" | ".join(meta), ""]
    for sig in item["signatures"]:
        lines += ["```iecst", sig, "```", ""]
    if item.get("variants"):
        names = ", ".join(f"[`{v['name']}`]({v['url']})" for v in item["variants"])
        lines += [f"Typed variants ({len(item['variants'])}), the signature above is the first one: {names}", ""]
    if item.get("inherited"):
        lines += ["Inherited: " + ", ".join(f"`{m}`" for m in item["inherited"]), ""]
    for member in item.get("members", []):
        lines += md_item(member, level + 1, samples_rel)
    return lines


def header(title, version, source):
    return [
        f"# {title}",
        "",
        f"Generated by `tools/vision/extract_reference.py` from the TF7xxx manual, version {version}. "
        f"Source: [{source}]({source}). Names and signatures are Beckhoff's. "
        "Follow the Infosys link on each entry for the full description and parameter notes.",
        "",
    ]


def write_category(cat, out_dir, version):
    lines = header(cat["name"], version, cat["url"])
    toc = []
    def body(c, level):
        part = []
        for group in c["groups"]:
            if group["name"]:
                part += [f"{'#' * level} {group['name']}", ""]
            for item in group["items"]:
                part += md_item(item, level + 1)
        for sub in c["subcategories"]:
            part += [f"{'#' * level} {sub['name']}", "", f"[Infosys]({sub['url']})", ""]
            part += body(sub, level + 1)
        return part
    for group in cat["groups"]:
        toc.append(f"- **{group['name'] or 'Functions'}**: " + ", ".join(f"`{i['name']}`" for i in group["items"]))
    for sub in cat["subcategories"]:
        for group in sub["groups"]:
            toc.append(f"- **{sub['name']} / {group['name'] or 'Functions'}**: " + ", ".join(f"`{i['name']}`" for i in group["items"]))
    lines += ["## Contents", ""] + toc + [""] + body(cat, 2)
    path = out_dir / f"{slug(cat['name'])}.md"
    path.write_text("\n".join(lines), encoding="utf-8", newline="\n")
    return path


def write_flat(title, items, path, version, source):
    lines = header(title, version, source)
    for item in sorted(items, key=lambda i: i["name"].lower()):
        lines += md_item(item, 2, "../samples/")
    path.write_text("\n".join(lines), encoding="utf-8", newline="\n")


def write_interfaces(interfaces, path, version):
    lines = header("Interfaces", version, url(ROOT_INTERFACES))
    lines += [
        "Typed container access interfaces (`ITcVnAccess_<Type>`, `ITcVnRandomAccess_<Type>`) are "
        "listed by name only. They all follow the same pattern as their untyped parent.",
        "",
    ]
    groups = {}
    for item in interfaces:
        groups.setdefault(item["group"], []).append(item)
    for group, items in groups.items():
        lines += [f"## {group}", ""]
        typed = [i for i in items if TYPED_INTERFACE.match(i["name"])]
        for item in items:
            if item not in typed:
                lines += md_item(item, 3, "../samples/")
        if typed:
            lines += ["Typed variants: " + ", ".join(f"[`{i['name']}`]({i['url']})" for i in typed), ""]
    path.write_text("\n".join(lines), encoding="utf-8", newline="\n")


def count(cat):
    return sum(len(g["items"]) for g in cat["groups"]) + sum(count(s) for s in cat["subcategories"])


# ---------------------------------------------------------------- main

def main():
    global use_cache
    parser = argparse.ArgumentParser(description="Extract the TwinCAT Vision PLC API reference from Infosys")
    parser.add_argument("--out", type=Path, default=DEFAULT_OUT)
    parser.add_argument("--no-cache", action="store_true")
    args = parser.parse_args()
    use_cache = not args.no_cache

    out = args.out
    (out / "functions").mkdir(parents=True, exist_ok=True)
    index_samples()
    version = manual_version()
    print(f"TF7xxx manual version {version}", file=sys.stderr)

    print("Functions", file=sys.stderr)
    functions = read_categories(ROOT_FUNCTIONS)
    print("Function blocks", file=sys.stderr)
    function_blocks = read_categories(ROOT_FUNCTION_BLOCKS)
    print("Data types and interfaces", file=sys.stderr)
    enums = read_flat_list(ROOT_ENUMS)
    structs = read_flat_list(ROOT_STRUCTS)
    interfaces = read_interfaces(ROOT_INTERFACES)

    data = {
        "source": BASE + "index.html",
        "manual_version": version,
        "functions": functions,
        "function_blocks": function_blocks,
        "enums": enums,
        "structs": structs,
        "interfaces": interfaces,
    }

    index = header("TwinCAT 3 Vision PLC API reference", version, BASE + "index.html")
    index += ["## Functions", "", "| Group | Functions | File |", "| --- | --- | --- |"]
    for cat in functions:
        p = write_category(cat, out / "functions", version)
        index.append(f"| {cat['name']} | {count(cat)} | [{p.name}](functions/{p.name}) |")
    index += ["", "## Function blocks", "", "| Group | Function blocks | File |", "| --- | --- | --- |"]
    fb_dir = out / "function-blocks"
    fb_dir.mkdir(exist_ok=True)
    for cat in function_blocks:
        p = write_category(cat, fb_dir, version)
        index.append(f"| {cat['name']} | {count(cat)} | [{p.name}](function-blocks/{p.name}) |")
    write_flat("Enums", enums, out / "enums.md", version, url(ROOT_ENUMS))
    write_flat("Structs", structs, out / "structs.md", version, url(ROOT_STRUCTS))
    write_interfaces(interfaces, out / "interfaces.md", version)
    index += [
        "",
        "## Data types and interfaces",
        "",
        f"- [Enums](enums.md) ({len(enums)})",
        f"- [Structs](structs.md) ({len(structs)})",
        f"- [Interfaces](interfaces.md) ({len(interfaces)})",
        "",
        "## Machine readable",
        "",
        "Everything above is also in [api.json](api.json).",
        "",
    ]
    (out / "README.md").write_text("\n".join(index), encoding="utf-8", newline="\n")
    # Written last so it includes the sample cross references added above.
    (out / "api.json").write_text(json.dumps(data, indent=1, ensure_ascii=False), encoding="utf-8", newline="\n")
    print(f"Written to {out}", file=sys.stderr)


if __name__ == "__main__":
    main()
