"""Check Rojo outputs against source files, including exclusion of test scripts."""
from pathlib import Path
import xml.etree.ElementTree as ET

workspace = Path(__file__).resolve().parent.parent
folders = {
    "shared": "ReplicatedStorage/ZombieMergeShared",
    "server": "ServerScriptService/ZombieMergeServer",
    "client": "StarterPlayer/StarterPlayerScripts/ZombieMergeClient",
}


def collect(node, prefix=""):
    scripts = {}
    for item in node.findall("Item"):
        name = item.find("Properties/string[@name='Name']").text
        target = f"{prefix}/{name}".lstrip("/")
        source = item.find("Properties/string[@name='Source']")
        if source is not None:
            scripts[target] = (item.attrib["class"], source.text)
        scripts.update(collect(item, target))
    return scripts


expected = {}
sources = list((workspace / "src").rglob("*.luau"))
sources.extend((workspace / "tests").glob("*.server.luau"))
for source in sources:
    parts = source.name.split(".")
    class_name = {"server": "Script", "client": "LocalScript"}.get(parts[-2], "ModuleScript")
    target = (
        f"ServerScriptService/Phase{parts[0].removeprefix('phase')}Verification"
        if source.parent.name == "tests"
        else f"{folders[source.parent.name]}/{parts[0]}"
    )
    expected[target] = (class_name, source.read_text(encoding="utf-8"))

for filename, include_tests in [("phase-7.rbxlx", False), ("phase-7-tests.rbxlx", True)]:
    actual = collect(ET.parse(workspace / "build" / filename).getroot())
    wanted = {key: value for key, value in expected.items()
              if include_tests or not key.startswith("ServerScriptService/Phase")}
    if actual != wanted:
        raise RuntimeError(f"{filename}: script paths, classes, or sources differ from workspace")
    print(f"{filename}: all {len(wanted)} script classes and sources match workspace")
