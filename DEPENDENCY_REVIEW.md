# Resource review
Consulted shared free-game-tools and resource catalog. Keep native Java and Canvas for this small existing game; Godot migration would add complexity and risk save compatibility. No new runtime dependencies or external assets adopted. Existing AGP and JUnit versions require CI verification; no paid services.

## Rig library
`godot/addons/sprite_rigs` comes from the owner's Slavs109/Sprite-studio at 4a0687e6b3ee357a633a57185fa81dded754381a (SOURCE_COMMIT). Plain GDScript and data, no plugin, no network, no third-party code; the artwork is the owner's paper-craft pack. Update it with `tools/rigs/to_game.sh PATH/godot` over there, never by hand here. The Modular Char adapter (MIT) of the demo is left out because the game does not need it.
