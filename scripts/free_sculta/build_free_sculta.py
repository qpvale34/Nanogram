# Free Sculta build & verification script
# Generates assets/models/free_{cube,wedge,cylinder,ring,star,brick,pyramid,hexagon,crystal,dome,column}.glb
import shutil
import subprocess
import sys
from pathlib import Path
import trimesh

ROOT = Path(__file__).resolve().parents[2]
SCULTA_DIR = Path(__file__).resolve().parent
OUT_DIR = ROOT / "assets" / "models"
SCULTA_CLI = shutil.which("sculta") or "C:/tools/node24/sculta.cmd"

SHAPES = [
    "cube", "wedge", "cylinder", "ring", "star", "brick", "pyramid",
    "hexagon", "crystal", "dome", "column",
]


def run_sculta(name: str) -> None:
    src = SCULTA_DIR / f"free_{name}.sculta"
    dst = OUT_DIR / f"free_{name}.glb"
    cmd = [SCULTA_CLI, "eval", "--out", str(dst), str(src)]
    res = subprocess.run(cmd, capture_output=True, text=True)
    if res.returncode != 0:
        print(f"[FAIL] {name}: {res.stderr or res.stdout}", file=sys.stderr)
        sys.exit(res.returncode)
    print(f"[OK] {name} -> {dst.relative_to(ROOT)}")


def inspect_glb(name: str) -> None:
    dst = OUT_DIR / f"free_{name}.glb"
    scene = trimesh.load(dst, force="scene")
    # Bake node transforms if any
    if isinstance(scene, trimesh.Scene):
        meshes = scene.dump(concatenate=False)
        mesh = trimesh.util.concatenate(meshes)
        # Also check raw geometry vs scene dump
        raw_geoms = list(scene.geometry.values())
        raw_bounds = raw_geoms[0].bounds if len(raw_geoms) == 1 else None
    else:
        mesh = scene
        raw_bounds = mesh.bounds

    b = mesh.bounds
    size = b[1] - b[0]
    center = (b[0] + b[1]) / 2.0
    tris = len(mesh.faces)
    verts = len(mesh.vertices)
    print(
        f"  {name:8s}: tris={tris:4d} verts={verts:4d} "
        f"min=({b[0][0]:+.3f},{b[0][1]:+.3f},{b[0][2]:+.3f}) "
        f"max=({b[1][0]:+.3f},{b[1][1]:+.3f},{b[1][2]:+.3f}) "
        f"size=({size[0]:.3f},{size[1]:.3f},{size[2]:.3f}) "
        f"center=({center[0]:+.3f},{center[1]:+.3f},{center[2]:+.3f})"
    )


def main() -> None:
    OUT_DIR.mkdir(parents=True, exist_ok=True)
    for name in SHAPES:
        run_sculta(name)
        inspect_glb(name)


if __name__ == "__main__":
    main()
