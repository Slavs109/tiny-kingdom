# Resource review
Consulted the shared free-game-tools list and resource catalog. The game stays on native Java and the Android canvas: every requirement was met without an engine, and a Godot migration would add size and put saves at risk. No runtime dependency was added.

Build-time only: Blender 5.3 as the `bpy` package (GPL, output unaffected), OpenCV, NumPy, Pillow, fontTools, FFmpeg. Adopted assets: two OFL fonts and the CC BY 3.0 FluidR3 GM samples. See ASSETS.md.
