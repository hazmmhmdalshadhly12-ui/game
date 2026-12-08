# External Assets & Licenses — Edmund Gameplay Branch

> Commit range `cfff774..97e62f8` on `feature/edmund-gameplay`.

## 1. Character assets (in-repo originals — no external sources)

| Asset | Path | Origin / License |
|---|---|---|
| Edmund Vale body (FBX, 65-bone rig, 22,364 tris) | `02_Art/exports/fbx/tls_chr_001_edmund_vale_v001.fbx` (copied to `Godot_Project/assets/characters/edmund/`) | Built procedurally by this repo's own Blender pipeline (`02_Art/Characters/Edmund/build_scripts/`, Blender 5.0.1 headless). 100% generated geometry — no external mesh, no scan, no purchased model. |
| Edmund outfit, 7 pieces (FBX, skinned to same rig) | `02_Art/exports/fbx/tls_chr_030_edmund_outfit_v001.fbx` | Same pipeline (`edmund_outfit.py`). Original. |
| 4 procedural textures, 512 px | `02_Art/Characters/Edmund/textures/*.png` | Generated with numpy inside the build scripts (`edmund_materials.py`). No external texture packs. |
| FBX idle / walk captures | `02_Art/exports/fbx/tls_anm_001/002_v001.fbx` | Authored by the repo's own rig scripts (`edmund_rig.py`, `m34_skl_standalone.py`). Used in this branch as **reference rigs only** (see limitations — low-amplitude test anims). |

**License:** these are original works of this repository (see the project's
canon policy: "no external assets, no copied protected characters" per
`02_Art/Characters/Edmund/README.md`). No attribution obligations to third
parties arise from them.

## 2. Narrative data

All dialogue trees, evidence/link/insight JSON, and the NPC registry
(`05_Narrative/`, copied unmodified into `Godot_Project/data/dialogues/`)
are this repository's own canon data. The new file
`data/dialogues/insight_overlays.json` was authored for this branch and
references only existing canon nodes/ids.

## 3. Engine & tooling

| Component | Version | License |
|---|---|---|
| Godot Engine | 4.6-stable (`89cea1439`) — used for import + headless tests | MIT (© Godot Engine contributors, ex-Marcelo F, now the Godot Foundation) |
| ufbx FBX importer (bundled inside Godot's FBX import) | as shipped in 4.6 | MIT (© Samuel Ytterbrink / ufbx contributors) |
| HarfBuzz / ICU / FreeType (bundled text stack) | as shipped in 4.6 | respective MIT/ISC-compatible licenses (see Godot's COPYRIGHT.txt) |

## 4. Fonts & UI

The UI uses Godot's **built-in default font** (Noto Sans-derived, bundled
with the engine under SIL OFL 1.1 / Apache-compatible terms as packaged by
Godot). No external font files were added on this branch.

## 5. Sound

None added on this branch. The repo's existing WAVs (`04_Audio/`) were not
touched.

## 6. Summary

**No third-party assets were introduced.** Everything the branch adds is
either (a) this repository's own previously-committed art/data, or (b) new
GDScript/JSON authored on this branch, or (c) the MIT-licensed Godot
engine binary used to build/test.
