# Yiyu Investigation (异域调查录)

English · [简体中文](README.md)

Yiyu Investigation is a top-down 2D mystery exploration game for PC, built with Godot. Explore a mountain pass, observe how anomalies respond to light and equipment, and use what you learn to find routes and decide how to handle what you discover.

## Play from source

Use **Godot 4.7.2**. Import [project.godot](project.godot) in the Godot Project Manager, open the project, and press **F5**. On macOS, you can also double-click [启动小样.command](启动小样.command) after installing Godot.

The current source is the **v0.60.0 mountain-pass playtest candidate**. It starts in the inventory room and takes you through the monitoring point, workshop, and old courtyard. The slice introduces phase locking, puzzles tied to light and darkness, and the first anomalous artifact. The GitHub repository contains the source and game assets. Local macOS builds are stored under `exports/` when generated. See the [development status](docs/DEV_STATUS.md) for the candidate's verification results and known limits.

## Controls

| Input | Action |
| --- | --- |
| WASD | Move |
| F | Toggle the flashlight |
| E | Interact with the nearby target |
| Tab | Open the investigation log |
| M | Open the regional map |
| H | Open the handbook |
| Esc | Go back or pause |
| F11 | Toggle fullscreen |

The game autosaves after key actions. Choose Continue from the startup menu to resume. Starting over requires confirmation and replaces the current save.

## Development

Run the automated checks from the project directory with Godot 4.7.2 and Python 3 available.

```sh
python3 tests/run_checks.py
```

- [Development status](docs/DEV_STATUS.md) covers playable builds and recent changes.
- [Test report](docs/TEST_REPORT.md) records test results.
- [Redesign master plan](docs/26_REDESIGN_MASTER_PLAN.md) describes the current design direction.
- [License notices](LICENSES.txt) list engine and third-party notices.
