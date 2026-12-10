"""Copy the generated Fluent themes of a dotnet/wpf checkout into the app as resource dictionaries.

themes.py <dotnet/wpf checkout> <main|fixed>

Leaves out the top-level styles that use internal types of WPF (Window and DocumentViewer): they cannot be compiled outside WPF, and
nothing here is about them.
"""
import re
import sys
from pathlib import Path

INTERNAL = re.compile(r"\b(ms|standard|ui|theme):")


def strip(text):
    out, block, dropped = [], [], set()
    lines = text.split("\n")
    start = next(i for i, l in enumerate(lines) if re.match(r"  <[A-Za-z!]", l))
    head = [l for l in lines[:start]]
    i = start
    while i < len(lines) and not lines[i].startswith("</ResourceDictionary>"):
        block = [lines[i]]
        tag = re.match(r"  <([\w:.]+)", lines[i])
        if tag and not lines[i].rstrip().endswith("/>") and f"</{tag[1]}>" not in lines[i]:
            while not lines[i].startswith(f"  </{tag[1]}>"):
                i += 1
                block.append(lines[i])
        i += 1
        body = "\n".join(block)
        key = re.search(r'x:Key="([^"]+)"', block[0])
        if INTERNAL.search(body) or any(f"StaticResource {k}}}" in body for k in dropped):
            if key:
                dropped.add(key[1])
            continue
        out.append(body)
    header = re.sub(r'\s+xmlns:(ms|standard|ui|theme)="[^"]*"', "", "\n".join(head))
    print("left out:", ", ".join(sorted(dropped)))
    return header + "\n" + "\n".join(out) + "\n</ResourceDictionary>\n"


def main(checkout, name):
    fluent = Path(checkout) / "src/Microsoft.DotNet.Wpf/src/Themes/PresentationFramework.Fluent"
    app = Path(__file__).resolve().parent.parent / "app/Theme"
    (app / name).mkdir(parents=True, exist_ok=True)
    for theme in ("Light", "Dark", "HC"):
        text = (fluent / f"Themes/Fluent.{theme}.xaml").read_text(encoding="utf-8-sig").replace("\r\n", "\n")
        (app / name / f"Fluent.{theme}.xaml").write_text(strip(text), encoding="utf-8")
    for source in fluent.glob("Controls/*.cs"):
        (app / source.name).write_text(source.read_text(encoding="utf-8-sig"), encoding="utf-8")


if __name__ == "__main__":
    main(*sys.argv[1:])
