#!/usr/bin/env python3
"""Validate YAML syntax, Docker Compose structure, relative Markdown links, and shell script syntax."""

import re
import shutil
import subprocess
import sys
import xml.etree.ElementTree as ET
from pathlib import Path

ROOT = Path(__file__).resolve().parent.parent


def check_yaml_and_compose(errors: list[str]) -> tuple[int, int]:
    try:
        import yaml
    except ImportError:
        print("PyYAML not installed; skipping YAML and Compose structural checks.")
        return 0, 0

    class HomelabLoader(yaml.SafeLoader):
        pass

    HomelabLoader.add_multi_constructor("!", lambda loader, suffix, node: node.value)

    yaml_files = [
        p for p in sorted(ROOT.rglob("*"))
        if p.is_file() and ".git" not in p.parts and p.suffix in (".yml", ".yaml")
    ]
    compose_count = 0
    for yf in yaml_files:
        rel = yf.relative_to(ROOT).as_posix()
        try:
            raw_yaml = yf.read_text(encoding="utf-8")
            if yf.name in ("compose.yaml", "compose.yml", "docker-compose.yml", "docker-compose.yaml"):
                data = yaml.load(raw_yaml, Loader=HomelabLoader)
            else:
                docs = list(yaml.load_all(raw_yaml, Loader=HomelabLoader))
                data = docs[0] if docs else None
        except Exception as exc:
            errors.append(f"YAML syntax error in {rel}: {exc}")
            continue

        # Structural checks for Docker Compose manifests
        if yf.name in ("compose.yaml", "compose.yml", "docker-compose.yml", "docker-compose.yaml"):
            compose_count += 1
            if not isinstance(data, dict) or not isinstance(data.get("services"), dict) or not data["services"]:
                errors.append(f"Compose structure error in {rel}: missing non-empty 'services' mapping")
                continue
            for svc_name, svc_cfg in data["services"].items():
                if not isinstance(svc_cfg, dict):
                    errors.append(f"Compose structure error in {rel}: service '{svc_name}' is not a mapping")
                    continue
                if "image" not in svc_cfg and "build" not in svc_cfg and "extends" not in svc_cfg:
                    errors.append(f"Compose structure error in {rel}: service '{svc_name}' missing 'image' or 'build'")

    return len(yaml_files), compose_count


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


def check_svg_xml(errors: list[str]) -> int:
    svg_files = [p for p in sorted(ROOT.rglob("*.svg")) if ".git" not in p.parts]
    for sf in svg_files:
        try:
            ET.fromstring(sf.read_text(encoding="utf-8"))
        except Exception as exc:
            errors.append(f"SVG XML error in {sf.relative_to(ROOT).as_posix()}: {exc}")
    return len(svg_files)


def main() -> int:
    errors: list[str] = []
    yaml_count, compose_count = check_yaml_and_compose(errors)
    svg_count = check_svg_xml(errors)
    md_count, link_count = check_markdown_links(errors)
    sh_count = check_shell_scripts(errors)

    print(
        f"Validated {yaml_count} YAML files ({compose_count} Compose manifests), "
        f"{svg_count} SVG files, {sh_count} shell scripts, "
        f"and {link_count} relative links across {md_count} Markdown files."
    )
    if errors:
        for err in errors:
            print(f"ERROR: {err}", file=sys.stderr)
        return 1
    return 0


if __name__ == "__main__":
    raise SystemExit(main())
