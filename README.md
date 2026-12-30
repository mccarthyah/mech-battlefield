# Ironfall • Kestrel Basin

Open project.godot with Godot 4.7.2, wait for the first import and press F5.
The battle scene builds the battlefield and actors at runtime. Press Enter or click to deploy.

![Kestrel Basin](preview.png)

Clear three waves of 5, 7 and 9 hostiles. Green radar contacts rush into melee.
Red contacts fire plasma. Dodge their shots or use cargo containers for cover.
Stay inside the amber perimeter. Each new wave repairs up to 60 hull points.

| Control | Action |
|---|---|
| WASD / Shift | Move relative to camera / sprint |
| Mouse / wheel | Turn and pitch / change chase distance |
| Hold right / left mouse | Aim / fire |
| 1 | Continuous laser |
| 2 | Rapid machine gun with spread |
| 3 | Straight rocket with splash damage |
| 4 | Arcing grenade with wider blast, up to 51 m |
| Esc | Pause or resume |
| R | Restart from pause, victory or defeat |

## Controller

Use a Godot-recognized gamepad. Prompts switch with your last input and use
Xbox button names. Disconnecting the active pad pauses combat.

| Xbox / PlayStation | Action |
|---|---|
| A / Cross | Deploy, resume or return to deployment after a battle |
| Left stick / hold L3 | Move / sprint |
| Right stick | Look and aim |
| LT / L2 | Hold for precision aim |
| RT / R2 | Hold to fire |
| LB and RB / L1 and R1 | Previous and next weapon |
| D-pad up and down | Zoom in and out |
| Start / Options | Deploy, pause or resume |
| Y / Triangle | Restart while paused |

## Touch (mobile web)

On a touchscreen the prompts switch to on-screen controls, shown
automatically the first time the screen is touched:

| Touch control | Action |
|---|---|
| Left stick (push to rim) | Move / sprint |
| RUN button | Sprint on/off |
| Drag right side | Look around |
| FIRE button (tap to toggle) | Auto-fire on/off — keeps firing so your thumb can drag-look; tap again to stop |
| AIM button (hold) | Precision aim |
| 1–4 buttons under the radar | Select weapon |
| + / − buttons | Zoom chase distance |
| II button | Pause, then tap RESUME or RESTART |

Play in landscape for the widest view. See `docs/MOBILE_WEB.md` for the
web export (GitHub Pages) notes.

## Development

The bundled [Character Forge API](addons/character_forge/README.md) comes from
Godot-3d-mech-generator/build/CharacterForge.zip. The game uses the runtime
directly. The studio app and editor plugin are optional. Change the Guardian
recipe in battle.gd's _ready() or the Hazard Red and Rift sentinel recipes in
next_wave(). The arena is generated in basin.gd with sand.gdshader. The HUD
and synthesized effects live in hud.gd and effects.gd.

Run these commands from the project root with Godot 4.7.2 on PATH.

```sh
godot --headless --import
godot --headless --script tests.gd
godot --headless --script test_gait.gd
godot --headless --script test_touch_controls.gd
```

Export the mobile-friendly Web build (preset `Web` in
`export_presets.cfg`, single-threaded so GitHub Pages needs no
COOP/COEP headers) with:

```sh
godot --headless --export-release "Web" build/web/index.html
```

Pushing to `main` runs `.github/workflows/pages.yml`, which re-runs the
tests, exports, and deploys `build/web` to GitHub Pages. Branch pushes
only build and upload a preview artifact.

The smoke test checks combat, camera yaw, pause, victory, restart and defeat.
It applies direct damage to advance the waves after exercising the weapons.

The gait test measures planted feet in world space across player speeds,
strafing, reverse movement and every wave's enemy rigs. The game uses local
Character Forge changes in mech.gd, mech_chassis.gd and alien.gd to expose
the leg solver and accept foot offsets. Preserve those changes when updating
the bundled addon.

