# Ironfall — mobile web export

Assessment and build notes for publishing Ironfall • Kestrel Basin as a
touch-friendly web game on GitHub Pages.

## Assessment (starting point)

| Area | State before | Action |
|---|---|---|
| Renderer | GL Compatibility already set — the only renderer Godot 4 web exports support | Kept; MSAA 3D stays at 2x |
| Version | `project.godot` targets **Godot 4.7.2** | Pinned editor + templates to 4.7.2-stable everywhere |
| Export preset | None | Added `Web` preset writing to `build/web/index.html` |
| Threads | Default Godot web builds need `SharedArrayBuffer` (COOP/COEP response headers) | `variant/thread_support=false` — GitHub Pages cannot set those headers, so the single-threaded build is required there |
| Input | Keyboard/mouse capture + gamepad only; mouse capture hides the cursor and does not work for touch | Added `touch_controls.gd`; touch never captures the mouse |
| Touch/mouse emulation | Defaults would turn every touch into a mouse click + motion, double-driving the camera and buttons | `emulate_touch_from_mouse=false`, `emulate_mouse_from_touch=false`; touch controls consume `InputEventScreenTouch/Drag` directly |
| HUD layout | Fixed plates bottom-left/bottom-right collide with thumbs | In touch mode the hull plate moves up and the weapon readout moves under the radar with the 1–4 buttons |
| Icon | No app icon (web export splash/favicon fell back to the engine default) | Added `icon.svg`, wired as `config/icon`, exported with the build |
| Shaders/audio | Spatial shaders are plain WebGL2-safe GLSL; effects are synthesized `AudioStreamWAV`, no external files | Unchanged, verified by the headless tests and the export |

## Touch controls

Shown automatically when a touchscreen is present or on the first touch:

- **Left stick** — move relative to the camera; push to the rim (or tap
  **RUN**) to sprint.
- **Drag anywhere on the right side** — look around, mirroring mouse look.
- **FIRE** (tap to toggle) — auto-fire: tap once and the mech keeps firing
  at weapon cooldown until tapped again (or paused / battle over), freeing
  the thumb to drag-look while shooting. Dragging with the finger that
  tapped FIRE also steers while it stays down.
- **AIM** (hold) — precision aim (tight zoom + slower look).
- **1–4 buttons** under the radar — select weapon; the bar under them is
  the cooldown readout.
- **+ / −** — chase-camera distance. **II** — pause; the pause menu then
  offers **RESUME** and **RESTART** buttons.
- Menu screens (**ready / paused / won / lost**) get big **DEPLOY** /
  **RESUME** / **REDEPLOY** buttons; in portrait phones a “rotate device”
  hint appears.

Desktop keyboard/mouse and gamepad schemes are unchanged.

Implementation note: touch is handled in `TouchControls._input`, not
`_gui_input`. Playtesting the first build showed right-side look drags
never arriving on mobile browsers — GUI delivery of
`InputEventScreenTouch`/`InputEventScreenDrag` to a Control is unreliable
on the web export with mouse emulation off, while `_input` always receives
them. Claimed touches are marked handled so the HUD path never
double-acts. `test_touch_controls.gd` covers this by driving deploy and
look-drag through `Input.parse_input_event` (the real pipeline), not just
direct method calls.

## Building the web export locally

Needs Godot 4.7.2 and the 4.7.2 export templates
(`Godot_v4.7.2-stable_export_templates.tpz`, install the Web templates via
Editor → *Manage Export Templates*, or unzip the tpz and copy
`templates/web_debug.zip`, `templates/web_release.zip` and
`templates/version.txt` into
`~/.local/share/godot/export_templates/4.7.2.stable/`).

```sh
godot --headless --import
godot --headless --script tests.gd
godot --headless --script test_gait.gd
godot --headless --script test_touch_controls.gd
godot --headless --export-release "Web" build/web/index.html
```

Serve `build/web/` over HTTP (WebAssembly cannot load from `file://`),
e.g. `python3 -m http.server --directory build/web 8000`, then open
`http://localhost:8000` in a mobile browser. Landscape works best.

## Publishing to GitHub Pages

1. Merge the web-export work to `main`.
2. In the repository **Settings → Pages**, set *Source* to **GitHub Actions**
   (one-time; the workflow cannot enable this itself).
3. The push to `main` (or *Run workflow* on `main`) runs
   `.github/workflows/pages.yml`: it downloads the pinned Godot 4.7.2
   editor + templates (SHA-256 verified), runs all three headless tests,
   exports the `Web` preset, and deploys `build/web` with
   `actions/deploy-pages`. The published URL appears in the workflow run
   summary and in the repo’s *Environments → github-pages*.
4. The deploy job also runs on the `arena/faf8c312-mech-battlefield`
   branch (and on manual *Run workflow* dispatches), so this export can be
   published straight from the branch before it merges; other branch
   pushes only build, test, and upload an `ironfall-web` preview artifact.

Notes:

- The single-threaded build trades some load/parse speed for *no*
  cross-origin-isolation headers, which is the right call for Pages.
- Sound: browsers only start audio after a user gesture; synthesized
  effects are first played after the DEPLOY tap, so they unlock naturally.
- iOS Safari needs WebGL2 (iOS 15+); the game already uses the
  GL Compatibility renderer.
- `build/` is git-ignored — Pages always serves a fresh CI export, never a
  committed build.

## Backup copies

The exact 4.7.2 editor/template hashes used by CI are pinned at the top of
`.github/workflows/pages.yml`. A convenience copy of the Web export
templates and a built `build/web` bundle are kept in Google Drive
(search Drive for “Ironfall”) — CI remains the source of truth, Drive is a
manual backup for machines that cannot reach the Godot downloads CDN.
