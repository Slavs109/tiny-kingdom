# Tiny Kingdom, the Godot game

A landscape kingdom, life and adventure game. Open `project.godot` in Godot 4.5.1. The older Java game in `app/` is untouched and still builds.

- `bash tools/engine.sh` fetches the pinned engine. `G=/path/to/godot bash tools/check.sh` runs every test.
- `campaign.gd` ties the systems together. `town`, `court`, `realms`, `heroes`, `battle`, `combat`, `director`, `quests` and `voices` hold the rules and draw nothing. `theatre.gd` draws the world, `book.gd` the menus, `archive.gd` the saves.
- `tests/capture.gd` and `tests/tour.gd` take pictures of every screen.
- What is finished and what is not: `docs/ROADMAP.md`.
