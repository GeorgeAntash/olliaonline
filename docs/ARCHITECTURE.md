# Ollia Online — Architecture

How the pieces fit together. Kept current each phase. This document describes
**Phase 0** (scaffold + camera + handshake) and notes where later phases will
extend each system.

## Guiding principles

1. **Server authoritative, always.** The dedicated server is the source of
   truth. Clients render and (from Phase 2) predict; the server decides.
2. **Data + editor over code.** New races, classes, items, NPCs, mobs, and maps
   are data edits or editor placements — never engine-code edits. (Lands from
   Phase 1 onward.)
3. **Keep the author's creative surface clean.** Reusable component scenes
   expose their configuration via `@export` vars in the Inspector.
4. **Small, readable, typed GDScript.** Static typing, clear node structure.

## Process model

There are two kinds of process, chosen at launch by `GameConfig` from the
command line (`--server` / `--client`) or auto-detected for a headless export:

```
        ENet / Godot high-level multiplayer
  ┌────────────┐        ┌──────────────────────┐
  │  Client A  │◄──────►│  Dedicated Server     │◄──────► Client B
  │ (native)   │  RPC / │  (headless, peer 1)   │
  └────────────┘  sync  │  authoritative world  │
                        └──────────────────────┘
```

- The **server** owns the world scene and spawns an avatar per connected client.
- **Clients** connect, receive replicated avatars, and drive their own.
- No listen-server in the real build. A windowed `--server` is only a dev
  convenience.

## Boot flow

```
main.tscn (Main)
  └─ reads GameConfig.mode
       SERVER → load world scene → NetworkManager.create_server(port)
       CLIENT → load world scene + HUD → NetworkManager.create_client(addr,port)
```

Both server and clients load the **same** world scene so the
`MultiplayerSpawner` node paths line up on every machine. The client loads the
world *before* connecting, so the spawner's target (`Players`) already exists
when the server replicates avatars into it.

## Autoloads

| Autoload         | Responsibility                                                  |
| ---------------- | --------------------------------------------------------------- |
| `GameConfig`     | Parse launch mode + net settings once; everyone reads from it.  |
| `NetworkManager` | Create the ENet peer (server/client), own peer lifecycle, and re-broadcast multiplayer signals as clean named signals (`peer_joined`, `client_connected`, …). |

`NetworkManager` deliberately knows nothing about gameplay. Spawning lives on
the world scene so that map logic stays with the map.

## Player & camera

`scenes/player/player.tscn` node tree:

```
Player (CharacterBody3D)          player.gd — movement
├── CollisionShape3D              capsule
├── ModelPivot (Node3D)          rotates to face travel/camera (visual only)
│   ├── Body (MeshInstance3D)     grey-box capsule
│   └── FaceMarker (MeshInstance3D)  shows facing direction
├── CameraRig (Node3D)           camera_rig.gd — yaw pivot (mouse-driven)
│   └── PitchPivot (Node3D)       pitch
│       └── SpringArm3D           auto pull-in when geometry clips
│           └── Camera3D
└── MultiplayerSynchronizer      replicates position + ModelPivot rotation
```

Key decisions:

- The **body never rotates**; only `ModelPivot` (the visuals) turns. That lets
  the `CameraRig` be an ordinary child that inherits position but keeps its own
  mouse-driven yaw — no fighting between camera and character facing.
- **WoW camera feel:** right-mouse drag orbits *and* steers the character; left
  drag orbits only; the wheel zooms a clamped `SpringArm3D.spring_length`; the
  spring arm auto-pulls-in on collision (mask = world layer 1).
- Movement is **camera-relative**: WASD is projected onto the ground using the
  camera rig's yaw.

### Authority & replication (Phase 0)

- The server names each avatar after its owning peer id (`"2"`, `"3"`, …).
- Every machine calls `set_multiplayer_authority(name.to_int())` in
  `_enter_tree`, recursively covering the `MultiplayerSynchronizer`.
- The owning client runs input, gravity, and motion locally and the synchronizer
  replicates its transform. Remote avatars don't run `_physics_process`; they
  just receive state. Only the authority's `Camera3D` is `current`.

> **Phase 2 change:** movement becomes server-authoritative. Clients will send
> input to the server, the server simulates and is the position authority, and
> clients predict + reconcile. The input-gathering and motion in `player.gd` are
> isolated so this swap doesn't ripple outward.

## World & spawning

`scenes/world/world_root.gd` runs only meaningful logic on the server: it
listens to `NetworkManager.peer_joined` / `peer_left`, instantiates / frees a
`Player` under `Players`, and assigns the spawn position from the map's
`SpawnPoints`. The `MultiplayerSpawner` (with `player.tscn` in its spawnable
list) replicates those instances — including to late-joining clients.

A map scene that wants this behaviour just needs: a `Players` container, a
`SpawnPoints` node of `Marker3D`s, and a `MultiplayerSpawner` pointing at
`Players`. From Phase 1 the test map is replaced by authored maps (Penrith, the
dungeon) that follow the same contract.

## Where later phases plug in

| Phase | Adds                                                                     |
| ----- | ------------------------------------------------------------------------ |
| 1     | Character creation UI, data-driven races/classes, race-driven spawn map, persistence, `docs/CONTENT_AUTHORING.md`. |
| 2     | Server-authoritative movement, prediction + reconciliation, baked navmesh.|
| 3     | Reusable component scenes (NPC, Portal, Pickup, Interactable), inventory. |
| 4     | `NavigationAgent3D` mob AI, minimal combat, items, loot, equip/use stubs. |
| 5     | Server-side dungeon scene instancing isolated per party.                 |
