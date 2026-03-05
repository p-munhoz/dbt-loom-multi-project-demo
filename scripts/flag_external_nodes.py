#!/usr/bin/env python3
"""Generate a post-docs report of external nodes in a dbt manifest."""

from __future__ import annotations

import argparse
import json
from collections import Counter
from pathlib import Path


def parse_args() -> argparse.Namespace:
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument(
        "--manifest",
        default="target/manifest.json",
        help="Path to manifest.json (default: target/manifest.json)",
    )
    parser.add_argument(
        "--output-json",
        default="target/external_nodes_report.json",
        help="Path for generated JSON report",
    )
    parser.add_argument(
        "--output-md",
        default="target/external_nodes_report.md",
        help="Path for generated Markdown report",
    )
    parser.add_argument(
        "--fail-on-external",
        action="store_true",
        help="Exit with non-zero status when external nodes are detected",
    )
    return parser.parse_args()


def load_manifest(path: Path) -> dict:
    if not path.exists():
        raise FileNotFoundError(f"Manifest not found: {path}")
    return json.loads(path.read_text())


def find_external_nodes(manifest: dict) -> tuple[str, list[dict]]:
    project_name = manifest.get("metadata", {}).get("project_name", "")
    nodes = manifest.get("nodes", {})

    external_nodes: list[dict] = []
    for unique_id, node in nodes.items():
        package_name = node.get("package_name")
        if not package_name or package_name == project_name:
            continue

        external_nodes.append(
            {
                "unique_id": unique_id,
                "resource_type": node.get("resource_type"),
                "name": node.get("name"),
                "package_name": package_name,
                "original_file_path": node.get("original_file_path", ""),
            }
        )

    external_nodes.sort(key=lambda n: (n["package_name"], n["resource_type"] or "", n["name"] or ""))
    return project_name, external_nodes


def write_json(path: Path, payload: dict) -> None:
    path.parent.mkdir(parents=True, exist_ok=True)
    path.write_text(json.dumps(payload, indent=2) + "\n")


def write_markdown(path: Path, project_name: str, nodes: list[dict]) -> None:
    path.parent.mkdir(parents=True, exist_ok=True)

    by_type = Counter(node.get("resource_type") or "unknown" for node in nodes)
    by_package = Counter(node.get("package_name") or "unknown" for node in nodes)

    lines = [
        f"# External Nodes Report: {project_name}",
        "",
        f"Total external nodes: **{len(nodes)}**",
        "",
        "## By Resource Type",
        "",
    ]

    if by_type:
        for kind, count in sorted(by_type.items()):
            lines.append(f"- `{kind}`: {count}")
    else:
        lines.append("- None")

    lines += ["", "## By Package", ""]
    if by_package:
        for package, count in sorted(by_package.items()):
            lines.append(f"- `{package}`: {count}")
    else:
        lines.append("- None")

    lines += ["", "## Nodes", ""]

    if nodes:
        lines.append("| Package | Type | Name | Unique ID |")
        lines.append("| --- | --- | --- | --- |")
        for node in nodes:
            lines.append(
                f"| `{node['package_name']}` | `{node['resource_type']}` | `{node['name']}` | `{node['unique_id']}` |"
            )
    else:
        lines.append("No external nodes found.")

    lines.append("")
    path.write_text("\n".join(lines))


def main() -> int:
    args = parse_args()
    manifest_path = Path(args.manifest)
    output_json = Path(args.output_json)
    output_md = Path(args.output_md)

    manifest = load_manifest(manifest_path)
    project_name, external_nodes = find_external_nodes(manifest)

    payload = {
        "project_name": project_name,
        "external_node_count": len(external_nodes),
        "external_nodes": external_nodes,
    }

    write_json(output_json, payload)
    write_markdown(output_md, project_name, external_nodes)

    print(
        f"[{project_name}] external nodes: {len(external_nodes)} "
        f"(json: {output_json}, md: {output_md})"
    )

    if args.fail_on_external and external_nodes:
        print("External nodes detected and --fail-on-external was set.")
        return 2

    return 0


if __name__ == "__main__":
    raise SystemExit(main())
