# Cockpit picture sources

`../../cockpit.png` (1920 x 1080 RGBA) is `ivory_final.png` copied as is.
`steel_final.png` is the darker alternative. Nothing in `raw/` ships (see
`raw/.gdignore`).

Both are 3D renders made with Blender 4.x (Cycles) and Python with Pillow and
NumPy.

1. Optional: `python3 source/screens.py` redraws the display textures in
   `source/tex/` (they are already included).
2. Render a style, `ivory` or `steel`, at 1920 pixels wide with 200 samples:

       blender -b --factory-startup --python source/cockpit.py -- ivory ivory_hd.png 1920 200 ivory.blend

3. Finish it (grade and window cut-out; the last number is the strength,
   0.8 for ivory and 0.9 for steel):

       python3 source/post.py ivory_hd.png ivory_final.png 0.8

4. Copy the result to `cockpit.png` in the project root. Keep
   `cockpit.png.import` as it is. The window opening is transparent.

The speed needle is drawn by the game (`Scripts/cockpit_needle.gd`), not in the
picture.
