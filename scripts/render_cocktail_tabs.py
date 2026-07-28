#!/usr/bin/env python3
"""Render color-tab pages as fixed-width two-column recipe cards."""

from __future__ import annotations

import re
from pathlib import Path

ROOT = Path(__file__).resolve().parents[1]
PAGES = ROOT / "pages"

ORDER_AFTER_TITLE = (
    "**Glass:**",
    "**Rim:**",
    "**Garnish:**",
    "**Garnish**",
    "**Ingredients**",
    "**Build**",
    "**House Variation:**",
    "**Status:**",
    "**Bartender Notes**",
)

HEADER_RE = re.compile(
    r"^\*\*(Glass|Rim|Garnish|Status|House Variation):\*\*\s*(.*)$"
    r"|^\*\*(Ingredients|Build|Bartender Notes)\*\*\s*(.*)$"
    r"|^\*\*Garnish\*\*\s*(.*)$"
)


def parse_recipe(block: str) -> tuple[str, dict[str, list[str]]]:
    lines = block.strip().splitlines()
    if not lines or not lines[0].startswith("## "):
        raise ValueError(f"Bad recipe block: {block[:80]!r}")
    title = lines[0]
    sections: dict[str, list[str]] = {}
    current: str | None = None
    for line in lines[1:]:
        if not line.strip():
            if current is not None:
                sections[current].append(line)
            continue
        m = HEADER_RE.match(line.strip())
        if m:
            if m.group(1):
                name = m.group(1)
                current = f"**{name}:**"
                tail = m.group(2).strip()
            elif m.group(3):
                name = m.group(3)
                current = f"**{name}**"
                tail = m.group(4).strip()
            else:
                current = "**Garnish**"
                tail = m.group(5).strip()
            sections[current] = [tail] if tail else []
            continue
        if current is None:
            continue
        sections[current].append(line)
    return title, sections


def render_section(marker: str, lines: list[str]) -> str:
    content = [ln for ln in lines if ln.strip() != ""]
    if not content:
        return ""
    if marker == "**Rim:**" and len(content) == 1 and not content[0].startswith("-"):
        return f"**Rim:** {content[0].strip()}\n"
    if marker in ("**Garnish:**", "**Glass:**", "**Status:**", "**House Variation:**"):
        if len(content) == 1 and not content[0].startswith(("-", "1.")):
            return f"{marker} {content[0].strip()}\n"
    if marker == "**Garnish**" and content[0].startswith("-"):
        return "**Garnish**\n\n" + "\n".join(content) + "\n"
    body = "\n".join(content).strip()
    return f"{marker}\n\n{body}\n"


def render_recipe(block: str) -> str:
    title, sections = parse_recipe(block)
    parts = [title, ""]
    seen: set[str] = set()
    for marker in ORDER_AFTER_TITLE:
        if marker not in sections:
            continue
        text = render_section(marker, sections[marker])
        if text:
            parts.append(text.rstrip())
            parts.append("")
            seen.add(marker)
    for marker, lines in sections.items():
        if marker in seen:
            continue
        text = render_section(marker, lines)
        if text:
            parts.append(text.rstrip())
            parts.append("")
    return "\n".join(parts).rstrip()


def extract_tab(path: Path) -> tuple[str, list[str]]:
    text = path.read_text()
    if "```{=latex}\n\\end{multicols}" in text:
        end = text.index("```{=latex}\n\\end{multicols}")
    elif "\\recipecardend" in text:
        end = text.rindex("```{=latex}")
    else:
        raise ValueError(f"Unknown layout in {path}")
    body = text[:end]
    m = re.search(r"^# ([A-Z ]+ TAB)\s*", body, re.M)
    if not m:
        raise ValueError(f"No tab title in {path}")
    tab_title = f"# {m.group(1).strip()}"
    after_title = body[body.index(tab_title) + len(tab_title) :]
    start = after_title.find("\n## ")
    if start == -1:
        raise ValueError(f"No recipes in {path}")
    chunk = after_title[start + 1 :].strip()
    recipes = [p.strip() for p in re.split(r"(?=^## )", chunk, flags=re.M) if p.strip()]
    return tab_title, recipes


def render_tab_page(tab_title: str, recipes: list[str], dense: bool = False) -> str:
    if len(recipes) != 4:
        raise ValueError(f"Expected 4 recipes, got {len(recipes)}")
    rendered = [render_recipe(r) for r in recipes]
    if dense:
        prep = (
            "```{=latex}\n"
            "\\recipecardtabprep\n"
            "\\setlength{\\baselineskip}{11.75pt}\n"
            "\\setlist{itemsep=0pt,topsep=1pt,parsep=0pt}\n"
            "```\n\n"
        )
    else:
        prep = (
            "```{=latex}\n"
            "\\recipecardtabprep\n"
            "\\setlength{\\baselineskip}{12.75pt}\n"
            "```\n\n"
        )
    parts = [
        prep,
        tab_title,
        "\n\n",
        "```{=latex}\n\\noindent\\recipecardbegin\n```\n\n",
        rendered[0],
        "\n\n```{=latex}\n\\recipecardend\\recipecardgap\\recipecardbegin\n```\n\n",
        rendered[1],
        "\n\n```{=latex}\n\\recipecardend\n\\recipecardrowsep\\recipecardbegin\n```\n\n",
        rendered[2],
        "\n\n```{=latex}\n\\recipecardend\\recipecardgap\\recipecardbegin\n```\n\n",
        rendered[3],
        "\n\n```{=latex}\n\\recipecardend\n```\n",
    ]
    return "".join(parts)


DENSE_TABS = {"06-blue-tab.md", "08-red-tab.md"}


def main() -> None:
    for path in sorted(PAGES.glob("[0-9][0-9]-*-tab.md")):
        tab_title, recipes = extract_tab(path)
        dense = path.name in DENSE_TABS
        path.write_text(render_tab_page(tab_title, recipes, dense=dense))
        print("rendered", path.name)


if __name__ == "__main__":
    main()
