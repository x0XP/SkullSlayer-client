# Skull Slayer client source

This repository contains the Godot project source extracted from the supplied
Skull Slayer client archive. It is an editable client project, not a recovery of
the original server source.

## Project

- Engine: Godot 4.7
- Main scene: `main.tscn`
- Project file: `project.godot`

The client connects to the host in `server.txt` when that file is present in a
desktop build. Gameplay state, accounts, inventory, rewards, and movement
validation remain server-authoritative.

## Local build

Open the folder in Godot 4.7 and use the Windows Desktop export preset. Keep
the exported PCK and the `packs` directory beside the executable.

