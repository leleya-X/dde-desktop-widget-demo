#!/usr/bin/env python3
"""校验 dde-shell 插件包是否符合标准目录与 metadata 约定。"""
import json
import sys
from pathlib import Path

REQUIRED_KEYS = ("Version", "Id", "Url", "ContainmentType")


def validate(pkg_dir: Path) -> list:
    errors = []
    meta_file = pkg_dir / "metadata.json"
    if not meta_file.is_file():
        return [f"missing {meta_file}"]
    try:
        plugin = json.loads(meta_file.read_text(encoding="utf-8")).get("Plugin", {})
    except (OSError, ValueError) as exc:
        return [f"invalid metadata.json: {exc}"]
    for key in REQUIRED_KEYS:
        if not plugin.get(key):
            errors.append(f"metadata.json Plugin missing '{key}'")
    if plugin.get("Id") and plugin["Id"] != pkg_dir.name:
        errors.append(f"Id '{plugin['Id']}' != directory name '{pkg_dir.name}'")
    if plugin.get("Url") and not (pkg_dir / plugin["Url"]).is_file():
        errors.append(f"Url file not found: {plugin['Url']}")
    for key in ("MinWidth", "MinHeight"):
        value = plugin.get(key)
        if value is not None and (not isinstance(value, int) or isinstance(value, bool) or value <= 0):
            errors.append(f"metadata.json Plugin.{key} must be a positive integer")
    preview = plugin.get("Preview")
    if preview is not None:
        if not isinstance(preview, str) or not preview:
            errors.append("metadata.json Plugin.Preview must be a non-empty path")
        elif not (pkg_dir / preview).is_file():
            errors.append(f"Preview file not found: {preview}")
    for qml in pkg_dir.glob("*.qml"):
        if "org.deepin.ds" not in qml.read_text(encoding="utf-8", errors="ignore"):
            errors.append(f"{qml.name}: missing 'import org.deepin.ds 1.0'")
    if (pkg_dir / "applets.json").exists():
        errors.append("unexpected generated applets.json in plugin package")
    settings_file = pkg_dir / "settings.json"
    if settings_file.is_file():
        try:
            groups = json.loads(settings_file.read_text(encoding="utf-8")).get("groups")
        except (OSError, ValueError) as exc:
            errors.append(f"invalid settings.json: {exc}")
        else:
            if not isinstance(groups, list) or not groups:
                errors.append("settings.json must contain a non-empty 'groups' array")
    return errors


def main():
    if len(sys.argv) > 1:
        targets = [Path(sys.argv[1])]
    else:
        repo = Path(__file__).resolve().parent.parent
        targets = [path.parent for path in sorted(repo.glob("*/metadata.json"))]
        if not targets:
            print("INVALID: no plugin directories found", file=sys.stderr)
            sys.exit(1)

    failed = False
    for target in targets:
        errors = validate(target)
        if errors:
            failed = True
            for error in errors:
                print(f"INVALID: {target}: {error}", file=sys.stderr)
        else:
            print(f"valid plugin package: {target}")
    if failed:
        sys.exit(1)


if __name__ == "__main__":
    main()
