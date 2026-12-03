"""Convert the official TwinCAT Vision samples into plain Structured Text.

Beckhoff publishes the TF7xxx sample projects on GitHub under the BSD Zero
Clause license: https://github.com/Beckhoff/TF7xxx_Samples

The PLC code in those projects is stored as TwinCAT XML (.TcPOU, .TcDUT,
.TcGVL), which is hard to read on GitHub and hard to search. This script reads
every PLC object from the repository and writes it out as a .st file, one
folder per sample, plus an index.

Usage:
    python extract_samples.py                    # writes to ../../vision/samples
    python extract_samples.py --out some/dir
    python extract_samples.py --ref <commit>     # pin a specific commit
"""

import argparse
import re
import sys
import xml.etree.ElementTree as ET
from concurrent.futures import ThreadPoolExecutor
from pathlib import Path

import requests

try:
    import truststore
    truststore.inject_into_ssl()
except ImportError:
    pass

REPO = "Beckhoff/TF7xxx_Samples"
HERE = Path(__file__).resolve().parent
DEFAULT_OUT = HERE.parent.parent / "vision" / "samples"
PLC_EXTENSIONS = (".TcPOU", ".TcDUT", ".TcGVL", ".TcIO")
MARK_IMPL = "// ---- Implementation ----"

session = requests.Session()
session.headers["User-Agent"] = "twincat-fast-start sample extractor"


def get(url, **kw):
    resp = session.get(url, timeout=30, **kw)
    resp.raise_for_status()
    return resp


def resolve_ref(ref):
    if ref:
        return ref
    return get(f"https://api.github.com/repos/{REPO}/commits/HEAD").json()["sha"]


def list_files(sha):
    tree = get(f"https://api.github.com/repos/{REPO}/git/trees/{sha}?recursive=1").json()
    return [t["path"] for t in tree["tree"] if t["type"] == "blob"]


def raw(sha, path):
    resp = get(f"https://raw.githubusercontent.com/{REPO}/{sha}/{path}")
    resp.encoding = "utf-8-sig"
    return resp.text


# ---------------------------------------------------------------- XML to ST

def text_of(node, tag):
    child = node.find(tag)
    return (child.text or "").strip("\r\n") if child is not None else ""


def implementation(node):
    impl = node.find("Implementation")
    if impl is None:
        return None
    st = impl.find("ST")
    if st is not None:
        return (st.text or "").strip("\r\n")
    kinds = ", ".join(child.tag for child in impl)
    return f"// Implementation is not Structured Text ({kinds}). Open the original project to view it."


def render_block(title, node):
    parts = []
    if title:
        parts.append(f"// ---- {title} ----")
    decl = text_of(node, "Declaration")
    if decl:
        parts.append(decl)
    body = implementation(node)
    if body is not None:
        parts += ["", MARK_IMPL, "", body]
    return "\n".join(parts).rstrip()


def to_st(xml_text):
    root = ET.fromstring(xml_text)
    obj = next(iter(root))
    sections = [render_block("", obj)]
    for child in obj:
        name = child.get("Name", "")
        if child.tag == "Method":
            sections.append(render_block(f"Method {name}", child))
        elif child.tag == "Action":
            sections.append(render_block(f"Action {name}", child))
        elif child.tag == "Transition":
            sections.append(render_block(f"Transition {name}", child))
        elif child.tag == "Property":
            sections.append(render_block(f"Property {name}", child))
            for accessor in ("Get", "Set"):
                acc = child.find(accessor)
                if acc is not None:
                    sections.append(render_block(f"Property {name}.{accessor}", acc))
    return obj.get("Name", "Unnamed"), "\n\n\n".join(s for s in sections if s.strip()) + "\n"


# ---------------------------------------------------------------- layout

def sample_of(path):
    """Map a repo path to (category, sample) using the TF7xxx_<Name> folder."""
    parts = path.split("/")
    for i, part in enumerate(parts):
        if part.startswith("TF7xxx_"):
            category = "/".join(parts[1:i]) or "Misc"
            return category, part[len("TF7xxx_"):].strip("_")
    return None, None


DISCLAIMER = re.compile(r"//\s*Disclaimer\b.*?//\s*={10,}[^\n]*\n", re.S)


def strip_disclaimer(st_text):
    """Every sample starts with the same long legal header. Drop it so the
    code is readable; the license and notice live in samples/LICENSE."""
    return DISCLAIMER.sub("", st_text, count=1)


def sample_title(st_text):
    """Samples use a few header styles: 'Sample: X', 'SAMPLE - X'."""
    m = re.search(r"//\s*Sample\s*[:\-]\s*(.+)", st_text, re.I)
    if not m:
        return ""
    title = m.group(1).strip()
    if title.isupper():
        title = title.title().replace(" / ", "/")
    return title


def main():
    parser = argparse.ArgumentParser(description="Convert TF7xxx GitHub samples to plain Structured Text")
    parser.add_argument("--out", type=Path, default=DEFAULT_OUT)
    parser.add_argument("--ref", default=None, help="commit or branch to read (default: latest)")
    args = parser.parse_args()

    sha = resolve_ref(args.ref)
    files = [p for p in list_files(sha) if p.startswith("PLC/") and p.endswith(PLC_EXTENSIONS)]
    print(f"{REPO} @ {sha[:10]}: {len(files)} PLC objects", file=sys.stderr)

    with ThreadPoolExecutor(max_workers=8) as pool:
        contents = dict(zip(files, pool.map(lambda p: raw(sha, p), files)))

    samples = {}
    for path, xml_text in sorted(contents.items()):
        category, sample = sample_of(path)
        if not sample:
            continue
        name, st = to_st(xml_text)
        st = strip_disclaimer(st)
        folder = args.out / category / sample
        folder.mkdir(parents=True, exist_ok=True)
        (folder / f"{name}.st").write_text(st, encoding="utf-8", newline="\n")
        entry = samples.setdefault((category, sample), {"files": [], "src": path.rsplit("/", 2)[0], "title": ""})
        entry["files"].append(name)
        if name == "MAIN":
            entry["title"] = sample_title(st)

    lines = [
        "# TwinCAT Vision samples as plain Structured Text",
        "",
        f"Converted by `tools/vision/extract_samples.py` from [{REPO}](https://github.com/{REPO}) "
        f"at commit `{sha[:10]}`. The original projects are published by Beckhoff Automation under "
        "the BSD Zero Clause license, see [LICENSE](LICENSE).",
        "",
        "Each folder holds the PLC objects of one sample. In POUs, everything above the "
        f"`{MARK_IMPL}` line belongs in the declaration pane and everything below it in the "
        "implementation pane. Methods, properties and actions follow, each with its own header.",
        "",
        "To run a sample you still need the original project from GitHub and the sample images "
        "(see the repository README). These files are for reading, searching and copying code.",
        "",
        "The standard Beckhoff disclaimer at the top of each MAIN has been removed for readability. "
        "The code is provided as is, without warranty, as stated in the license.",
        "",
    ]
    current = None
    for (category, sample), entry in sorted(samples.items()):
        if category != current:
            current = category
            if lines[-1] != "":
                lines.append("")
            lines += [f"## {category.replace('/', ' / ')}", "", "| Sample | Title | Files | Original |", "| --- | --- | --- | --- |"]
        rel = f"{category}/{sample}"
        files_md = ", ".join(f"[{f}]({rel}/{f}.st)" for f in sorted(entry["files"], key=lambda f: (f != "MAIN", f)))
        title = entry["title"] or re.sub(r"(?<=[a-z])(?=[A-Z])|_", " ", sample)
        lines.append(f"| {sample} | {title} | {files_md} | [GitHub](https://github.com/{REPO}/tree/{sha}/{entry['src']}) |")
    lines.append("")
    (args.out / "README.md").write_text("\n".join(lines), encoding="utf-8", newline="\n")

    license_text = raw(sha, "LICENSE")
    (args.out / "LICENSE").write_text(license_text, encoding="utf-8", newline="\n")
    print(f"{len(samples)} samples written to {args.out}", file=sys.stderr)


if __name__ == "__main__":
    main()
