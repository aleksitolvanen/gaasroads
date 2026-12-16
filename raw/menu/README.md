# Menu backgrounds

Source of the menu's background in `Backdrop/`, which is B, and of three more the game no
longer uses: A, C and D (not shipped: `raw/` has a `.gdignore`).
Each background is a sky (2560 x 1440), the Kestrel ship (1024 wide, transparent), its
engine light (added on top) and, for A and B, a small gas-flow picture.

- `make_a.py` .. `make_d.py`: build one background's layers. A and B: amber and ice black holes
  (`bh.py`, `flow.py`); C: a dead planet's night side (`planet.py`); D: a ribcage in fog (`bones.py`, run in Blender).
  Pass `hi` for the full-size layers.
- `scene.py`: shared helpers: cache, ship render (`ship.py`, Blender Cycles, mesh in `kestrel.json`, dumped from
  `ShipDesigns.build`), preview composite. `grade.py`: tone curve and bloom.
- Needs numpy, scipy, Pillow, moderngl and a Python with `bpy`.
  `MENU_WORK` (default `raw/menu/work`) is the output and cache folder; `BLENDER_PYTHON` names the interpreter with `bpy`.
- Finished layers go to `Backdrop/b_sky.png`, `_ship.png`, `_flame.png`, `_flow.png`
  (sky from `bg.png`, ship from `ship.png`, flame from `flame.png`). Import: lossy 0.85, mipmaps on.
- Placement numbers (ship position and size, focus) are in `Scripts/menu_backdrop.gd`, `SCENE`.

These scripts were last run in the lab where the backgrounds were made; they have not been re-run since the move.
