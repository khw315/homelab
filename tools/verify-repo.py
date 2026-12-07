#!/usr/bin/env python3
"""Validate YAML syntax, relative Markdown links, and shell script syntax."""

import re
import shutil
import subprocess
import sys
from pathlib import Path

ROOT = Path(__file__).resolve().parent.parent


def check_yaml(errors: list[str]) -> int:
    try:
        import yaml
    except ImportError:
        print("PyYAML not installed; skipping YAML syntax check.")
        return 0

    class HomelabLoader(yaml.SafeLoader):
        pass

    HomelabLoader.add_multi_constructor("!", lambda loader, suffix, node: node.value)

    yaml_files = [
        p for p in sorted(ROOT.rglob("*"))
        if p.is_file() and ".git" not in p.parts and p.suffix in (".yml", ".yaml")
    ]
    for yf in yaml_files:
        try:
            yaml.load(yf.read_text(encoding="utf-8"), Loader=HomelabLoader)
        except Exception as exc:
            errors.append(f"YAML syntax error in {yf.relative_to(ROOT).as_posix()}: {exc}")
    return len(yaml_files)


def check_markdown_links(errors: list[str]) -> tuple[int, int]:
    link_re = re.compile(r"\[[^\]]*\]\(([^)]+)\)")
    md_files = [p for p in sorted(ROOT.rglob("*.md")) if ".git" not in p.parts]
    checked = 0
    for mf in md_files:
        text = mf.read_text(encoding="utf-8")
        for match in link_re.finditer(text):
            target = match.group(1).strip()
            if target.startswith(("http://", "https://", "mailto:", "#")):
                continue
            target_path = target.split("#")[0]
            if not target_path:
                continue
            checked += 1
            if not (mf.parent / target_path).resolve().exists():
                errors.append(f"Broken link in {mf.relative_to(ROOT).as_posix()}: {target}")
    return len(md_files), checked


def check_shell_scripts(errors: list[str]) -> int:
    bash_bin = shutil.which("bash")
    sh_files = [p for p in sorted(ROOT.rglob("*.sh")) if ".git" not in p.parts]
    if not bash_bin:
        print("bash not found in PATH; skipping shell syntax check.")
        return 0
    for sf in sh_files:
        proc = subprocess.run([bash_bin, "-n", str(sf)], capture_output=True, text=True)
        if proc.returncode != 0:
            errors.append(f"Shell syntax error in {sf.relative_to(ROOT).as_posix()}: {proc.stderr.strip()}")
    return len(sh_files)


def main() -> int:
    errors: list[str] = []
    yaml_count = check_yaml(errors)
    md_count, link_count = check_markdown_links(errors)
    sh_count = check_shell_scripts(errors)

    print(
        f"Validated {yaml_count} YAML files, {sh_count} shell scripts, "
        f"and {link_count} relative links across {md_count} Markdown files."
    )
    if errors:
        for err in errors:
            print(f"ERROR: {err}", file=sys.stderr)
        return 1
    return 0


if __name__ == "__main__":
    raise SystemExit(main())
