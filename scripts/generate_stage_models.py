#!/usr/bin/env python3
"""Build stage 2–5 GLBs from Dart and stage 6–11 GLBs + Dart masks from pixel art."""

from __future__ import annotations

import re
import json
import sys
from pathlib import Path

import numpy as np
import trimesh
from trimesh.visual.material import PBRMaterial

ROOT = Path(__file__).resolve().parent.parent
PUZZLE_DART = ROOT / "lib" / "models" / "nonogram_puzzle.dart"
MODELS_DIR = ROOT / "assets" / "models"
HEART_GLB = MODELS_DIR / "heart_trophy.glb"
CROWN_GLB = MODELS_DIR / "crown_trophy.glb"
CRYSTAL_GLB = MODELS_DIR / "crystal_trophy.glb"

TARGET_IDS = [
    "sailboat",
    "tree",
    "house",
    "lighthouse",
    "rocket",
    "butterfly",
    "robot",
    "castle",
    "phoenix",
    "owl",
    "locomotive",
    "dragon",
]

ORE_TO_MAT_NAME = {
    "ruby": "ruby_gloss",
    "gold": "crown_gold",
    "emerald": "emerald_gloss",
    "sapphire": "sapphire_gem",
    "obsidian": "obsidian",
    "amethyst": "amethyst_metal",
    "amber": "amber_metal",
    "turquoise": "turquoise_metal",
    "pearl": "pearl_metal",
    "rose": "rose_metal",
}


def parse_puzzles(dart_path: Path) -> dict[str, list[list[str | None]]]:
    text = dart_path.read_text(encoding="utf-8")
    puzzles: dict[str, list[list[str | None]]] = {}

    for pid in TARGET_IDS:
        m = re.search(rf"id:\s*'{pid}'.*?layers:\s*<List<List<OreType\?>>>\[(.*?)\],\s*\),", text, re.S)
        if not m:
            raise ValueError(f"Could not find puzzle '{pid}' in {dart_path}")
        layers_block = m.group(1)
        row_matches = re.findall(r"<OreType\?>\[(.*?)\]", layers_block, re.S)
        grid: list[list[str | None]] = []
        for row_str in row_matches:
            cells: list[str | None] = []
            for tok in row_str.split(","):
                tok = tok.strip()
                if not tok:
                    continue
                if tok == "null":
                    cells.append(None)
                elif tok.startswith("OreType."):
                    cells.append(tok.split(".", 1)[1])
                else:
                    raise ValueError(f"Unexpected token '{tok}' in {pid}")
            grid.append(cells)
        puzzles[pid] = grid
    return puzzles


def extract_unit_bevel_block() -> trimesh.Trimesh:
    scene = trimesh.load(HEART_GLB)
    heart_mesh = scene.geometry["heart"]
    # Authored bevel cells have unwelded vertices, so split() returns faces.
    centroids = heart_mesh.triangles_center
    pitch = 0.22
    centers = np.column_stack((
        np.round(centroids[:, 0] / pitch) * pitch,
        np.round((centroids[:, 1] - 0.65) / pitch) * pitch + 0.65,
    ))
    unique, counts = np.unique(centers, axis=0, return_counts=True)
    cell_center = unique[int(np.argmax(counts))]
    face_ids = np.flatnonzero(np.all(np.isclose(centers, cell_center, atol=1e-5), axis=1))
    if len(face_ids) != 44:
        raise RuntimeError(f"Expected 44 bevel triangles, found {len(face_ids)}")
    block = heart_mesh.submesh([face_ids], append=True, repair=False)
    block.apply_translation([-cell_center[0], -cell_center[1], -block.bounds[:, 2].mean()])
    if not np.allclose(block.extents, [0.20, 0.20, 0.20], atol=0.01):
        raise RuntimeError(f"Unexpected unit block extents: {block.extents}")
    return block


def load_reference_materials() -> dict[str, PBRMaterial]:
    heart_s = trimesh.load(HEART_GLB)
    crown_s = trimesh.load(CROWN_GLB)
    crystal_s = trimesh.load(CRYSTAL_GLB)

    def clone_mat(mat: PBRMaterial, name: str) -> PBRMaterial:
        return PBRMaterial(
            name=name,
            baseColorFactor=np.array(mat.baseColorFactor, dtype=np.uint8),
            metallicFactor=float(mat.metallicFactor),
            roughnessFactor=float(mat.roughnessFactor),
        )

    return {
        "ruby_gloss": PBRMaterial(
            name="ruby_gloss",
            baseColorFactor=np.array([0xEF, 0x44, 0x44, 0xFF], dtype=np.uint8),
            metallicFactor=0.92,
            roughnessFactor=0.22,
        ),
        "crown_gold": PBRMaterial(
            name="crown_gold",
            baseColorFactor=np.array([0xFA, 0xCC, 0x15, 0xFF], dtype=np.uint8),
            metallicFactor=0.92,
            roughnessFactor=0.22,
        ),
        "emerald_gloss": PBRMaterial(
            name="emerald_gloss",
            baseColorFactor=np.array([0x84, 0xCC, 0x16, 0xFF], dtype=np.uint8),
            metallicFactor=0.92,
            roughnessFactor=0.22,
        ),
        "sapphire_gem": PBRMaterial(
            name="sapphire_gem",
            baseColorFactor=np.array([0x25, 0x63, 0xEB, 0xFF], dtype=np.uint8),
            metallicFactor=0.92,
            roughnessFactor=0.22,
        ),
        "obsidian": PBRMaterial(
            name="obsidian",
            baseColorFactor=np.array([0x18, 0x18, 0x1B, 0xFF], dtype=np.uint8),
            metallicFactor=0.92,
            roughnessFactor=0.22,
        ),
        "amethyst_metal": PBRMaterial(
            name="amethyst_metal",
            baseColorFactor=np.array([0x8B, 0x5C, 0xF6, 0xFF], dtype=np.uint8),
            metallicFactor=0.92,
            roughnessFactor=0.22,
        ),
        "amber_metal": PBRMaterial(
            name="amber_metal",
            baseColorFactor=np.array([0xF9, 0x73, 0x16, 0xFF], dtype=np.uint8),
            metallicFactor=0.92,
            roughnessFactor=0.22,
        ),
        "turquoise_metal": PBRMaterial(
            name="turquoise_metal",
            baseColorFactor=np.array([0x06, 0xB6, 0xD4, 0xFF], dtype=np.uint8),
            metallicFactor=0.92,
            roughnessFactor=0.22,
        ),
        "pearl_metal": PBRMaterial(
            name="pearl_metal",
            baseColorFactor=np.array([0xF8, 0xFA, 0xFC, 0xFF], dtype=np.uint8),
            metallicFactor=0.92,
            roughnessFactor=0.22,
        ),
        "rose_metal": PBRMaterial(
            name="rose_metal",
            baseColorFactor=np.array([0xEC, 0x48, 0x99, 0xFF], dtype=np.uint8),
            metallicFactor=0.92,
            roughnessFactor=0.22,
        ),
        "slate_matte": clone_mat(heart_s.geometry["pedestal"].visual.material, "slate_matte"),
        "gold_trim": clone_mat(heart_s.geometry["plinth"].visual.material, "gold_trim"),
    }


def build_trophy_glb(
    pid: str,
    grid: list[list[str | None]],
    unit_block: trimesh.Trimesh,
    materials: dict[str, PBRMaterial],
) -> Path:
    n = len(grid)
    heart_s = trimesh.load(HEART_GLB)

    scene = trimesh.Scene()

    # Scale pedestal and plinth in X and Z to fit bigger grids (5x5 -> n x n)
    xz_scale = n / 5.0
    for base_name, mat_name in [("pedestal", "slate_matte"), ("plinth", "gold_trim")]:
        geom = heart_s.geometry[base_name].copy()
        geom.apply_scale([xz_scale, 1.0, xz_scale])
        geom.visual = trimesh.visual.TextureVisuals(material=materials[mat_name])
        scene.add_geometry(geom, node_name=base_name, geom_name=base_name)

    # Group occupied cells by ore type
    by_ore: dict[str, list[trimesh.Trimesh]] = {}
    for y_idx, row in enumerate(grid):
        if len(row) != n:
            raise ValueError(f"{pid}: row {y_idx} has length {len(row)}, expected {n}")
        for col_idx, ore in enumerate(row):
            if ore is None:
                continue
            x = (col_idx - (n - 1) / 2.0) * 0.22
            y = 0.65 + y_idx * 0.22
            z = 0.0
            cell_mesh = unit_block.copy()
            cell_mesh.apply_translation([x, y, z])
            by_ore.setdefault(ore, []).append(cell_mesh)

    for ore, meshes in by_ore.items():
        mat_name = ORE_TO_MAT_NAME[ore]
        combined = trimesh.util.concatenate(meshes)
        combined.visual = trimesh.visual.TextureVisuals(material=materials[mat_name])
        geom_name = f"{pid}_{ore}"
        scene.add_geometry(combined, node_name=geom_name, geom_name=geom_name)

    out_path = MODELS_DIR / f"{pid}_trophy.glb"
    out_path.write_bytes(scene.export(file_type="glb"))
    return out_path


def validate_glb(pid: str, grid: list[list[str | None]], glb_path: Path) -> None:
    if not glb_path.exists():
        raise AssertionError(f"Missing GLB: {glb_path}")
    scene = trimesh.load(glb_path)
    n = len(grid)

    expected_centers: dict[str, list[tuple[float, float, float]]] = {}
    for y_idx, row in enumerate(grid):
        for col_idx, ore in enumerate(row):
            if ore is None:
                continue
            mat_name = ORE_TO_MAT_NAME[ore]
            x = (col_idx - (n - 1) / 2.0) * 0.22
            y = 0.65 + y_idx * 0.22
            expected_centers.setdefault(mat_name, []).append((x, y, 0.0))

    total_expected = sum(len(v) for v in expected_centers.values())
    total_found = 0

    for mat_name, exp_pts in expected_centers.items():
        geom_key = None
        for k, g in scene.geometry.items():
            if getattr(g.visual.material, "name", None) == mat_name:
                geom_key = k
                break
        if geom_key is None:
            raise AssertionError(f"{pid}: missing geometry for material {mat_name}")
        mesh = scene.geometry[geom_key]
        if len(mesh.faces) != len(exp_pts) * 44:
            raise AssertionError(f"{pid} ({mat_name}): expected {len(exp_pts)*44} faces, found {len(mesh.faces)}")
        centroids = mesh.triangles_center
        pitch = 0.22
        centers = np.column_stack((
            np.round(centroids[:, 0] / pitch) * pitch,
            np.round((centroids[:, 1] - 0.65) / pitch) * pitch + 0.65,
        ))
        found, counts = np.unique(centers, axis=0, return_counts=True)
        if len(found) != len(exp_pts) or not np.all(counts == 44):
            raise AssertionError(f"{pid} ({mat_name}): invalid cell face counts {counts}")
        for exp in exp_pts:
            if not any(np.allclose(exp[:2], fc, atol=1e-3) for fc in found):
                raise AssertionError(f"{pid} ({mat_name}): missing cell center {exp}")
        total_found += len(exp_pts)

    if total_found != total_expected:
        raise AssertionError(f"{pid}: total cells {total_found} != expected {total_expected}")
    print(f"OK {glb_path.name}: {n}x{n}, {total_found} cells validated")


def pixel_models():
    palette = dict(zip("RGEBKPATWS", ORE_TO_MAT_NAME))
    grids = {}
    source = ["// Generated by scripts/generate_stage_models.py. Edit scripts/nano_*.json.",
              "part of 'nonogram_puzzle.dart';", "",
              "const _pixelArt = ["]
    for filename in ("nano_6_8.json", "nano_9_11.json"):
        for item in json.loads((ROOT / "scripts" / filename).read_text(encoding="utf8")):
            pid, rows = item["id"], item["rows"]
            if pid in grids or pid in TARGET_IDS or not re.fullmatch("[a-z_]+", pid):
                raise ValueError(pid)
            if any(len(row) != len(rows) or not row.strip(".") for row in rows):
                raise ValueError(f"{pid}: invalid or empty row")
            grids[pid] = [[palette[c] if c != "." else None for c in row] for row in reversed(rows)]
            source.extend(["  (", f"    id: '{pid}',", f"    title: '{item['tr']}',", "    rows: ["])
            source.extend(f"      '{row}'," for row in rows)
            source.extend(["    ],", "  ),"])
    if len(grids) != 18:
        raise ValueError("Expected 18 models")
    source.append("];")
    PUZZLE_DART.with_name("pixel_models.dart").write_text("\n".join(source) + "\n", encoding="utf8")
    return grids


def main() -> None:
    puzzles = {} if "--pixels-only" in sys.argv else parse_puzzles(PUZZLE_DART)
    puzzles.update(pixel_models())
    unit_block = extract_unit_bevel_block()
    materials = load_reference_materials()

    for pid, grid in puzzles.items():
        glb_path = build_trophy_glb(pid, grid, unit_block, materials)
        validate_glb(pid, grid, glb_path)


if __name__ == "__main__":
    main()
