"""Generate edit-mode Luau from the same source map that builds the game."""
import argparse
import json
from pathlib import Path
import subprocess

ROOT = Path(__file__).resolve().parents[1]
ENUMS = {"ScreenInsets", "ZIndexBehavior", "LightingStyle"}
quote = json.dumps


def properties(values):
    for key, value in values.items():
        encoded = f"Enum.{key}.{value}" if key in ENUMS else quote(value)
        yield f"{key}={encoded}"


def rows(node, spec, only, prefix=""):
    path = prefix + node["name"]
    fields = [f"path={quote(path)}", f"kind={quote(node['className'])}"]
    props = spec.get("$properties", {})
    if props:
        fields.append("properties={" + ",".join(properties(props)) + "}")
    if node["className"] in {"Script", "ModuleScript", "LocalScript"}:
        if only and node["filePaths"][0] not in only:
            return
        source = (ROOT / node["filePaths"][0]).read_text()
        assert source.startswith("--!strict\n"), path
        sep = "=="
        while f"]{sep}]" in source:
            sep += "="
        fields.append(f"source=[{sep}[{source}]{sep}]")
    yield "{" + ",".join(fields) + "},\n"
    for child in node.get("children", []):
        yield from rows(child, spec.get(child["name"], {}), only, path + "/")


def generate(verify=False, only=None):
    project = json.loads((ROOT / "default.project.json").read_text())["tree"]
    tree = json.loads(subprocess.check_output(["rojo", "sourcemap", "--include-non-scripts"], cwd=ROOT))
    template = (ROOT / "tools/Studio.luau").read_text() + "\nreturn run({\n"
    batch = template
    for service in tree["children"]:
        for row in rows(service, project[service["name"]], only):
            if len(batch) + len(row) > 52000 and batch != template:
                yield batch + "}," + quote(verify) + ",false)\n"
                batch = template
            batch += row
    yield batch + "}," + quote(verify) + ",true)\n"


if __name__ == "__main__":
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--verify", action="store_true", help="Check an existing place without editing")
    parser.add_argument("--out", type=Path, default=ROOT / "build/studio")
    parser.add_argument("--only", nargs="+", help="Limit a development sync to these source paths")
    args = parser.parse_args()
    dest = args.out / ("verify" if args.verify else "sync")
    dest.mkdir(parents=True, exist_ok=True)
    for old in dest.glob("batch-*.luau"):
        old.unlink()
    for number, code in enumerate(generate(args.verify, args.only), start=1):
        path = dest / f"batch-{number:02}.luau"
        path.write_text(code)
        print(path)
