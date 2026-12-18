"""Run motion and soft-body query probes with two local Godot builds."""
import argparse
import os
from pathlib import Path
import subprocess
import shutil
import sys
import tempfile


def probe(engine, name, wine=False, packer=None):
    with tempfile.TemporaryDirectory() as work:
        root = Path(work)
        profile = root / "profile"
        profile.mkdir()
        env = dict(os.environ, XDG_DATA_HOME=str(profile))
        if sys.platform == "win32":
            env.update(APPDATA=str(profile), LOCALAPPDATA=str(profile))
        elif sys.platform == "darwin":
            env["HOME"] = str(profile)
        (root / ".godot").mkdir()
        (root / ".godot/global_script_class_cache.cfg").write_text("list=[]\n")
        (root / "project.godot").write_text('config_version=5\n[application]\nconfig/name="BVH probes"\n[physics]\n3d/physics_engine="GodotPhysics3D"\n')
        (root / name).write_bytes(Path(__file__).with_name(name).read_bytes())
        if packer:
            # Release templates ignore --script. Register the probe as the project main loop.
            project = root / "project.godot"
            project.write_text(project.read_text().replace("[physics]", 'run/main_loop_type="BVHProbe"\n[physics]'))
            (root / name).write_text("class_name BVHProbe\n" + (root / name).read_text())
            (root / ".godot/global_script_class_cache.cfg").write_text(
                'list=[{"base":"SceneTree","class":"BVHProbe","icon":"","is_abstract":false,'
                '"is_tool":false,"language":"GDScript","path":"res://' + name + '"}]\n')
            shutil.copyfile(Path(__file__).with_name("pack_probe.gd"), root / "pack_probe.gd")
            subprocess.run([packer, "--headless", "--script", "res://pack_probe.gd", "--", name],
                           cwd=root, env=env, check=True, timeout=60)
            target = root / ("probe" + engine.suffix)
            shutil.copy(engine, target)
            engine = target
        result = subprocess.run(
            (["wine64"] if wine else []) + [engine, "--audio-driver", "Dummy", "--log-file", "probe.log", "--rendering-method", "gl_compatibility",
             "--disable-vsync", "--fixed-fps", "60", "--script", "res://" + name],
            cwd=root, env=env,
            stdout=subprocess.PIPE, stderr=subprocess.STDOUT, text=True, errors="replace", timeout=120)
        output = result.stdout
        log = root / "probe.log"
        if log.exists() and not any(line.startswith(("BVH ", "Cloth hits ")) for line in output.splitlines()):
            output += "\n" + log.read_text(encoding="utf-8", errors="replace")
        errors = [line for line in output.splitlines() if "ERROR:" in line]
        if wine:
            # Wine lacks the Windows dispatcher queue. Keep all other errors fatal.
            errors = [line for line in errors if line != "ERROR: CreateDispatcherQueueController failed with error 0x80004001."]
        lines = [line for line in output.splitlines() if line.startswith(("BVH ", "Cloth hits "))]
        if result.returncode or errors or len(lines) != (3 if name == "bvh_motion.gd" else 1):
            raise SystemExit(output)
        for line in output.splitlines():
            if line.startswith("Fleet us "):
                print(engine.name, line)
        return lines


if __name__ == "__main__":
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("baseline", type=Path)
    parser.add_argument("trial", type=Path)
    parser.add_argument("--wine", action="store_true", help="Run both Windows executables via wine64")
    parser.add_argument("--packer", help="Godot editor to pack probes beside disposable template copies")
    args = parser.parse_args()
    if args.wine and not os.environ.get("WINEPREFIX"):
        parser.error("Set WINEPREFIX to a disposable test prefix")
    for script in ("bvh_motion.gd", "bvh_cloth.gd", "bvh_fleet.gd"):
        previous = probe(args.baseline.resolve(), script, args.wine, args.packer)
        current = probe(args.trial.resolve(), script, args.wine, args.packer)
        if previous != current:
            raise SystemExit(f"{script} mismatch {previous} vs {current}")
        print(*current, sep="\n")
