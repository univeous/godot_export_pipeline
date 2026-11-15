#!/usr/bin/env python3
"""The engine classes that exist only where 3D is built in, read from a Godot source checkout: every class
scene/register_scene_types.cpp registers inside `#ifndef _3D_DISABLED` — the 3D nodes, and the resources beside them
that are no Node3D (the primitive meshes, the 3D materials, Curve3D, the shapes, Skin, World3D, …). A build profile
that keeps one of these and still says disable_3d compiles an engine without it.

    python3 tools/only_with_3d.py <godot source dir>        the list, as PipelineDefaults.ONLY_WITH_3D writes it
    python3 tools/only_with_3d.py <godot source dir> --check addons/export_pipeline/pipeline_defaults.gd
                                                             exit 1 where the constant there is not this list
"""
import re
import sys


def names(src: str) -> list[str]:
    stack: list[str] = []
    out: set[str] = set()
    for line in open(src + "/scene/register_scene_types.cpp", encoding="utf-8"):
        s = line.strip()
        if s.startswith("#if"):
            stack.append(s.split("//")[0].strip())
        elif s.startswith("#else") and stack:
            stack[-1] = "ELSE " + stack[-1]
        elif s.startswith("#endif") and stack:
            stack.pop()
        else:
            m = re.search(r"GDREGISTER_(?:VIRTUAL_|ABSTRACT_|INTERNAL_|RUNTIME_)?CLASS\((\w+)\)", s)
            if m and "#ifndef _3D_DISABLED" in stack:
                out.add(m.group(1))
    return sorted(out)


def written(found: list[str]) -> str:
    lines, row = [], "\t"
    for n in found:
        piece = '"%s", ' % n
        if len(row) + len(piece) > 100:
            lines.append(row.rstrip())
            row = "\t"
        row += piece
    lines.append(row.rstrip())
    return "const ONLY_WITH_3D := [\n" + "\n".join(lines) + "\n]"


if __name__ == "__main__":
    if len(sys.argv) < 2:
        raise SystemExit(__doc__)
    text = written(names(sys.argv[1]))
    if len(sys.argv) > 3 and sys.argv[2] == "--check":
        if text not in open(sys.argv[3], encoding="utf-8").read():
            raise SystemExit("FAILED: %s's ONLY_WITH_3D is not this source's list" % sys.argv[3])
        print("ONLY_WITH_3D is this source's list")
    else:
        print(text)
