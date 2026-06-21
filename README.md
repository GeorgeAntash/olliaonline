# Ollia Online

A small 3D multiplayer RPG prototype set in the original fantasy world of
**Ollia**, built in **Godot 4** (Forward+, GDScript). Think World of Warcraft,
scaled way down: a shared overworld, instanced dungeons, a WoW-style orbit
camera, character creation, and interaction with NPCs, mobs, and items — for
the author and a handful of friends.

> **Status: Phase 0 — Scaffold + camera + handshake.**
> A runnable vertical slice: a dedicated server, native clients, a
> `CharacterBody3D` player with the WoW-style `SpringArm3D` orbit camera (orbit,
> zoom, auto-collision pull-in), camera-relative WASD movement, and other
> players visible and moving in real time. Build is grown phase by phase.

---

## Requirements

- **Godot 4.3** or newer (4.x stable), Forward+ renderer.
  Download from <https://godotengine.org/download>.
- For the real dedicated server you'll eventually use a **headless export
  template**, but for development you can run the server straight from the
  editor (see below).

## Project layout

```
project.godot              Project settings, autoloads, input map
icon.svg                   App icon
autoloads/
  game_config.gd           Parses launch mode (server/client) + net settings
  network_manager.gd       ENet transport, peer lifecycle, signals
scenes/
  bootstrap/main.tscn      Entry point; picks server vs client, loads the world
  player/player.tscn       CharacterBody3D avatar + WoW camera rig + sync
  player/camera_rig.gd     SpringArm3D orbit camera (orbit/zoom/collision)
  world/overworld_test.tscn  Phase 0 grey-box test map
  world/world_root.gd      Server-side player spawning for a map
  ui/hud.tscn              Minimal connection/controls overlay (client)
docs/
  ARCHITECTURE.md          How the pieces fit together
```

The networking model is **dedicated-server-authoritative**: a headless server
process is the source of truth and clients connect to it. There is no
listen-server in the real build.

---

## Running the Phase 0 slice

You need **one server** and **one or more clients**. The launch mode is chosen
by a command-line flag (see `autoloads/game_config.gd`).

### Option A — two windows from the editor (quickest)

1. Open the project in Godot once so it imports assets.
2. **Server:** Open `Project > Project Settings... > General`? No — use the
   command-line args. In the editor go to **Debug > Customize Run Instances...**
   (Godot 4.x), enable **Multiple Instances**, and set per-instance arguments:
   - Instance 1 (server): `--server`
   - Instance 2 (client): `--client`
   - (Add a third with `--client` for a second client.)
3. Press **Play**. The server window shows the empty grey-box world; each client
   window spawns an avatar you can drive. Move one client and watch it move in
   the other.

> If your Godot version lacks the per-instance argument field, use Option B.

### Option B — separate processes from the command line

From the project folder (the one containing `project.godot`):

```bash
# Terminal 1 — dedicated server (windowed; add --headless for no window)
godot --path . -- --server

# Terminal 2 — client A
godot --path . -- --client --address=127.0.0.1

# Terminal 3 — client B
godot --path . -- --client --address=127.0.0.1
```

The `--` separates Godot's own arguments from the game's. Useful game flags:

| Flag                  | Meaning                                  | Default       |
| --------------------- | ---------------------------------------- | ------------- |
| `--server`            | Run as the authoritative server          | —             |
| `--client`            | Run as a client                          | (default)     |
| `--address=HOST`      | Server address a client connects to      | `127.0.0.1`   |
| `--port=NNNN`         | Listen / connect port                    | `24565`       |
| `--headless`          | (Godot flag) no window — for the server  | —             |

### Truly headless dedicated server (later / on a VPS)

Run the headless binary or the editor with `--headless`:

```bash
godot --headless --path . -- --server --port=24565
```

A headless run is auto-detected as **server mode** even without `--server`.
Friends connect with native client exports pointed at your machine's address.

---

## Controls (WoW-style)

| Input               | Action                                                       |
| ------------------- | ------------------------------------------------------------ |
| **W A S D**         | Move, relative to where the camera faces                     |
| **Right-mouse drag**| Orbit the camera **and** steer the character to match        |
| **Left-mouse drag** | Orbit the camera only (character keeps its facing)           |
| **Mouse wheel**     | Zoom between close over-shoulder and pulled-back, clamped     |
| **Space**           | Jump                                                         |

The camera auto-pulls-in when scenery would block it (the `SpringArm3D`),
just like WoW. The grey boxes in the test map are there to feel that.

---

## What works in Phase 0 / what's next

**Working now:** project scaffold, server/client launch modes, ENet handshake,
the WoW camera + controller, and multiple players visible and moving on a shared
map via `MultiplayerSpawner` + `MultiplayerSynchronizer`.

**Phase 0 simplification:** movement is currently client-driven (the owning
client moves its avatar and replicates the transform). **Phase 2** replaces this
with server-authoritative movement plus client prediction & reconciliation. The
input/motion code in `player.gd` is isolated so that swap stays contained.

See `docs/ARCHITECTURE.md` for the design, and the project brief for the full
phased plan. Authoring docs (`docs/CONTENT_AUTHORING.md`) begin in Phase 1.
