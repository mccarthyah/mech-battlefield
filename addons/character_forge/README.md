# Character Forge for Godot 4.7

Create characters, mechs, creatures and aliens in the same game. The editor
menu, GDScript API and headless command share one recipe format.

## Install

Extract **CharacterForge.zip** into the folder containing your game's
`project.godot`. Keep the path `res://addons/character_forge/`. Let Godot
finish importing the mech and textures. Enable **Character Forge** in
**Project Settings → Plugins** for the **Project → Tools → Character Forge**
menu. The runtime API and CLI also work with the menu disabled.

Open `res://addons/character_forge/lineup.tscn` and press **F6** for the
four examples from `roster.json`. The editor menu saves one actor scene at
a time. Drag a saved scene into a level. Its collider and recipe are saved
in the scene. Its visual rig is generated on entering the running scene tree.

Keep the addon installed alongside saved scenes. Include the creature
textures when exporting a game with a selected-resources filter. If using
the demo in an exported game, include `roster.json` in the export as well.

## For agents

Run from the game project root with Godot on PATH. Import once on a fresh
checkout. Read the catalog before choosing presets, options and ranges.

```sh
godot --headless --import
godot --headless --script res://addons/character_forge/generate.gd -- --catalog
godot --headless --script res://addons/character_forge/generate.gd -- res://addons/character_forge/roster.json --check
godot --headless --script res://addons/character_forge/generate.gd -- res://addons/character_forge/roster.json res://actors
```

Copy the example to your own JSON file for a new roster. Input can be one
object or a nonempty array. The CLI validates every entry and checks for
duplicate IDs and file conflicts before saving. It creates one
`<id>.tscn` per entry. Read the last JSON output line and check the exit
code. Failures go to stderr with exit code 1. Use a new output folder
or append `--force` to intentionally replace existing scenes. Disk errors
can leave partial output.

```json
[
  {"id":"Scout","kind":"character","role":"player","preset":"Recon"},
  {"id":"Freighter","kind":"mech","role":"ally","preset":"Brute","form":"vehicle"},
  {"id":"Guide","kind":"creature","role":"npc","preset":"Crystal dragon"},
  {"id":"Guard","kind":"alien","role":"enemy","seed":12,"overrides":{"form":"Bipedal","crest":"Scythes"}}
]
```

* `id` is an ASCII identifier up to 64 characters. `kind` is required.
  The role defaults to `npc`. Roles set a group called `forge_<role>`.
* Omit both `preset` and `seed` for the generator's default. Otherwise
  supply a case-sensitive preset name or a seed from 0 to 4294967295.
  The same seed and overrides reproduce a look with this generator version.
  Use the **Natural**, **Recon** or **Siege** character presets for
  semi-realistic proportions. A seeded human can also specify
  `"overrides":{"body_style":"natural"}`.
* `overrides` applies after generation. Use an exact catalog choice or its
  zero-based index. Numeric ranges are inclusive. Colour fields take six
  hex digits without a hash. Aliens take an array of four colours in hide,
  carapace, bone and luminous tissue order. Creature `attachments` accepts
  up to 12 objects with a numeric kind index, angle (−180 to 180), along
  (−0.8 to 0.8), size (0.3 to 2), tilt (−90 to 90) and boolean mirror.
* Top-level `form` selects a mech's initial pose. The alien body plan is
  `overrides.form`. Top-level `radius` and `height` are dimensions of a
  floor-aligned collision capsule in metres. Tune these for each design,
  especially wide or flying characters. Model proportions go in `overrides`.
* `health` and `speed` are positive numbers, defaulting to 100 and 4.
  The five enemy soldier presets below have their own defaults.
  Your game supplies input, AI, navigation, damage timing and movement.
  Role and animation selection do not give an actor autonomous behavior.

## Enemy soldiers

Use a character preset with the enemy role to get health and movement speed
defaults. The numbers are starting values for balancing encounters. Per-actor
`health` and `speed` fields take priority. Equipping armour through
`overrides.armor` changes visuals only. Selecting one of these presets for
a player, ally or NPC keeps the usual 100 HP and 4 speed.

| Preset | HP | Speed | Identifying equipment |
| --- | ---: | ---: | --- |
| Runner | 60 | 6.2 | Teal harness, goggles and running shoes |
| Trooper | 100 | 4.5 | Sand vest, magazine belt and filter mask |
| Breacher | 155 | 3.6 | Orange blast shield, warning stripes and tanks |
| Warden | 235 | 3.0 | Layered shoulders, twin vanes and violet core |
| Titan | 360 | 2.3 | Red heavy plates, single optic and reactor |

Generate the five scenes with this command. The catalog also exposes the
defaults at `kinds.character.enemy_defaults`.

```sh
godot --headless --script res://addons/character_forge/generate.gd -- res://addons/character_forge/soldiers.json res://actors/soldiers
```

## GDScript

```gdscript
extends Node3D
const Forge = preload("res://addons/character_forge/api.gd")

func _ready() -> void:
    var spec := {"id":"Stalker", "kind":"alien", "role":"enemy",
        "preset":"Night stalker", "health":150, "speed":5.0}
    var reason := Forge.validate(spec)
    if not reason.is_empty():
        push_error(reason)
        return
    var actor := Forge.spawn(self, spec, Vector3(3, 0, 1))
    actor.defeated.connect(actor.queue_free)
    actor.play("move")
```

* `Forge.catalog()` and `Forge.validate(spec)` are usable without a scene.
  Validation returns an empty string on success or the first problem.
* `Forge.create(spec)` returns a detached CharacterBody3D.
  `Forge.spawn(parent, spec, local_position)` also adds it to the parent.
  Both return null on invalid input. Spawn on the main thread. Procedural
  rebuilds can be expensive, so load a large roster between stages or pool
  frequently reused actors.
* `Forge.save_scene(spec, "res://actors/Scout.tscn")` returns a Godot Error.
  Create the folder first. The optional third argument permits overwrite.
* Once ready, read `actor.model`, `actor.appearance`, `actor.role`,
  `actor.health` and `actor.speed`. Use `actor.velocity` and
  `actor.move_and_slide()` in the game's physics controller.
* `actor.play("idle")`, `actor.play("move")` and `actor.play("attack")`
  select generator-specific actions. Trigger on state changes. Use
  `actor.clips()` to discover exact native names. `play` returns false for
  an unsupported clip. Mechs expose `set_form("vehicle")`, `set_form("mech")`
  and `set_form("spaceship")`. To animate the sequence use
  `play("Vehicle to Mech to Spaceship")`. Playing a regular mech action
  resumes the walking rig. Steering, flight and collider switching belong
  to the game's controller.
* `actor.take_damage(amount)` emits `health_changed(current)` and emits
  `defeated` once at zero health. The game controls what happens next.

## Directional sprites for all four generators

In the studio choose **Export 2D sprites**. Aliens have this option under
**Files**. Use **Shooter** for idle, move and attack. Select 8, 16 or 32
directions and a camera preset or custom elevation from 0° to 90°. The camera
is orthographic. For a first pass try 128 px, 12 fps and 35° with colour only.

### Batch workflow for agents

Run these commands after import. The first checks every item without drawing.
The second needs a real graphics driver. It creates one ZIP per actor ID.
Choose a new directory for each run. Existing archives are protected.

```sh
godot --headless --script res://addons/character_forge/generate.gd -- res://addons/character_forge/roster.json --check --sprites res://addons/character_forge/sprites.json
godot --script res://addons/character_forge/generate.gd -- res://addons/character_forge/roster.json res://bakes --sprites res://addons/character_forge/sprites.json
```

The same actor recipe works with the live API and the sprite baker. A script
can await a single job and connect its progress signal. Set `job.cancelled`
to stop and discard a partial ZIP. Reuse the node only after completion.

```gdscript
const Forge = preload("res://addons/character_forge/api.gd")

func bake_guard() -> Error:
    var job := Forge.SpriteBaker.new()
    add_child(job)
    var actor := {"id":"Guard","kind":"character","role":"enemy","preset":"Warden"}
    var options := {"pixels":128,"pitch":41,"directions":32,"fps":12,
        "actions":["move","attack"],"passes":["upper","lower","normal"]}
    var error := await job.bake_recipe(actor,"user://Guard.zip",options)
    job.queue_free()
    return error
```

* `pixels` accepts 16–512, `pitch` accepts 0–90 whole degrees,
  `directions` accepts 8, 16 or 32 and `fps` accepts 12, 16, 24 or 30.
* `actions` accepts the common names or native clip names. An unarmed mech
  attacks with Punch. Humans use jab. For the transformation sequence use
  the mech form and the native Vehicle to Mech to Spaceship clip.
* `passes` defaults to an empty array. Colour is always included. Each extra
  pass adds a full set of sheets. A single 4096² RGBA sheet uses 64 MiB before
  mipmaps. Check the page count before requesting all clips at 32 angles.
* `upper` and `lower` isolate visible geometry for humans, mechs, bipedal
  aliens and insectoids. Use whole bodies for creatures, serpents and quadrupeds.
  Draw the legs first. Offset the torso by lower waist minus upper waist.
  This approximates layer order. Capes, shields and crossed limbs can overlap
  incorrectly at some angles. Full-body colour retains the original depth test.
* `normal` provides view-space geometric normals and `lit_frames.tres` with
  CanvasTextures. Assign it to an AnimatedSprite2D and add a PointLight2D.
  The colour render already includes studio illumination. `emission` isolates
  enabled standard-material emission colours. Custom shader effects and fine
  texture details are omitted from the auxiliary passes.
* `damaged` adds a matching colour set with darkened rough materials and
  orange warning lights. It removes selected exterior mech panels and human
  thigh plates. Switch frames at a health threshold in your game.
* `shadow` is an opaque black ground projection. Set opacity in-game.
  Very low views use a 10° minimum for the shadow. `mask` groups warm, cool
  and neutral materials into red, green and blue. `depth` encodes near as white
  and far as black with the root at 0.5.

### ZIP and playback contract

Extract to an empty folder in a Godot project. The generated kind scene
contains an AnimatedSprite2D. The optional `body.tscn` wraps it in a floating
CharacterBody2D with a circular ground collider. Adjust its radius for
wide actors. Extra layers have their own `<layer>_frames.tres`.

`animations.json` version 2 records the actor kind, projection, pitch,
`pixels_per_unit`, `collision` in metres, `anchor` in pixels from the top left,
and an `actions` map from common names to animation stems. The `recipe` field
holds the validated input on API and CLI jobs. Studio jobs use the current
edited appearance and leave this field empty. Read `directions` in order
from south towards east. Each animation stores its original name in the
dictionary key. `sockets[clip][direction][frame]` holds two pixel pairs for
the named attachment and waist. Subtract `anchor` for an origin-relative
offset. Attachments use the human right hand, mech muzzle or wrist, alien
cranium or creature head. The latter two are suggested equipment origins.

For direct ZIP playback, load `sprite_set.gd` once per design and call
`open(path, ["upper","lower"])`. Then call
`sample("move", facing, seconds, "upper", 32)` or use 16 for the lower body.
The requested count must divide the baked count. The result contains texture,
region, origin, socket and waist. See `arena.gd` for drawing and `atlas.gd`
for page selection. Importing the PNGs and resources also works without Forge.

## Arena comparison

Open `res://addons/character_forge/arena.tscn` and press F6. Keep `roster.json`
available in exported builds. The first run bakes two movement sets in
`user://forge_arena_v2_*.zip`. Change the cache name after editing the demo
recipes. Use WASD, mouse aim, left click to fire, wheel zoom, Tab to switch
renderer, R to restart, 1–5 for crowds and B to benchmark. Touch controls use
left drag to move and right drag to fire. Tap the left or right half of the
top bar for renderer or benchmark.

The demo shares a seeded planar simulation, pursuit, hitscan, health and
respawning. It uses the Pilot and Hunter sample recipes. The player has
16-direction legs and a 32-direction torso in 2D. The crowd shares eight
directions. The 3D player uses a live rig. The 3D swarm uses a lower-detail
alien mesh, one sampled pose per animation frame and MultiMesh instancing.
Both crowds share an animation clock. The weapon is drawn as a simple overlay.
This is a rendering and combat prototype with no obstacles or navigation.

```sh
godot --rendering-method gl_compatibility --disable-vsync --resolution 1152x720 res://addons/character_forge/arena.tscn -- --benchmark
```

Each case restarts with the same seed and scripted inputs, warms up for
12 frames and measures 120 frames at one simulation step per render.
The test covers 50, 100, 250, 500 and 1,000 active enemies. Some can be
outside the viewport. Read the JSON path printed on completion. This excludes
initial baking and loading. Test on the target hardware before setting budgets.
