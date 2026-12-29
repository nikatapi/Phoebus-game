# Feebus Carderinius

Android 2D action platformer in Godot 4.3. This is a Claude-driven project: the owner sets direction, Claude writes the code and docs. Read `docs/GDD.md` before design work and update `docs/ROADMAP.md` when finishing a task.

## Layout
- `scripts/autoload/` `InputSetup` (all input actions, defined in code) and `GameState` (progress + save).
- `scripts/data/zodiac.gd` sign table and season-from-date logic.
- `scripts/player/player.gd` movement and powers. Powers dispatch in `_use_power()` by sign id.
- `scripts/levels/data_level.gd` builds levels from exported arrays (platforms, pickups, enemies, checkpoints, doors). A new level extends it and sets its arrays and theme (tile/backdrop folders, water) in `_init()`, as `drowned_crypt.gd` does. `scripts/ui/title_screen.gd` (`scenes/title.tscn`) is the main scene; it leads to `scripts/levels/nest.gd`, the hub. Move between scenes only with `GameState.go_to(path, door_tag)`; the target scene places Feebus at the door with that tag.
- `scripts/objects/interactable.gd` base for anything used with the attack button (doors, console); subclass and override `interact()`. `scripts/data/cartridges.gd` lists cartridges and their microgame scenes (`scripts/microgames/`: Lava Blaster, Glass Half Full, Backbeat; each is a self-contained 160x144 screen drawn in `_draw()`, steering or lanes from touch, keys and pads).
- `scripts/objects/` collectibles and interactables. Anything a power affects exposes a method (e.g. `smash()`).
- `scripts/enemies/` `Enemy` base (contact, stomp, hurt, stun) with `Walker` (Syringe Stalker), `Shooter` (Drake Whelp), `Charger` (Ember Salamander), `Projectile` (fireball), `GlassWalker` (Shattered Tumbler), `Floater` (Plague Mote) and `FallingPlane` (Concert Stage hazard, dropped by `scripts/levels/plane_zone.gd`; dodge-only). Each world has its own enemy family: the Burning Nave has dragons, lizards and walking syringes, the Drowned Crypt has broken water glasses and viruses, the Concert Stage has diving planes instead of enemies. `scripts/objects/finale_door.gd` is the stage's exit: it runs the dance and drum-solo finale (player `cutscene` / `anim_override`).
- `scripts/util/sheets.gd` builds AnimatedSprite2D from the generated sheets. `scripts/util/screen.gd` gives the visible and safe rects: never hard-code 640x360 for UI positions, anchor to a corner of `Screen.safe_rect()`.
- `tools/sprites/` pixel art as text grids (`pixelkit.py` + one script per character). Scripts: `feebus.py`, `enemies.py`, `items.py`, `tiles.py`, `backdrop.py` (640x360 screen-space layers), `ui.py` (touch medallions + icons; a new zodiac glyph goes in its ICONS as `<sign_id>`), `nest.py` (hub room and props, world-space), `title.py` (title logo, giant glass, drum kit; the logo is rendered from the Jacquard font in `assets/fonts/`, OFL, kept for large text only since it is illegible below 24 px), `stage.py` (the Concert Stage: backdrop layers under `backdrop/stage/`, tiles under `tiles/stage/`, the falling plane and the drum kit under `assets/stage/`), `crypt_theme.py` (gradient-maps the backdrop and tiles into the Drowned Crypt's moonlit palette under `crypt/` subfolders; rerun after changing backdrop.py or tiles.py). Edit, run `python3 tools/sprites/<name>.py <preview.png>`, inspect the preview, commit the generated PNGs (`assets/sprites/`, `assets/tiles/`) with the script. Cell sizes and animation rows must match the `Sheets.sprite(...)` calls in GDScript.
- `tools/music/compose.py` writes the music as notes and renders seamless OGG loops to `assets/music/` (numpy + ffmpeg/libvorbis); every part must fill the whole loop (asserted). `scripts/autoload/music.gd` (`Music`) crossfades between them: each scene calls `Music.play("<track>")` in `_ready()`, a level sets its `music` var in `_init()`. `tools/music/sfx.py` synthesizes sound effects to `assets/sfx/*.wav`; play them with `Sfx.play("<name>")` (`scripts/autoload/sfx.gd`, add new names to its `NAMES`).
- `scripts/ui/` HUD and touch controls. Touch buttons fire normal input actions; gameplay never reads touch directly.

## Physics layers
1 world, 2 player, 3 enemies (value 4), 4 enemy projectiles (value 8). Player and enemies do not block each other; contact is via the enemy's Area2D hurtbox. Every Area2D that reacts to the player must set `collision_mask = 2` explicitly (the default, 1, is the world).

## Conventions
- Call duck-typed hooks with `obj.call("hurt", ...)` so typed code compiles.
- Typed GDScript, tabs, `snake_case`. Tuning constants at the top of the script.
- Art direction is gothic pixel art (GDD section 9). Until real assets exist, placeholder art is drawn in `_draw()` in that palette. Real art goes under `assets/`.
- Never commit images derived from a real person's photo without the owner's explicit OK; the repo is public. The owner approved their own face for `assets/ui/portrait.png` and future Feebus portraits.
- Never use real game names, Funko branding, or other third-party IP. Collectibles are game cartridges, CDs and controllers: generic designs, no real hardware shapes or logos.
- New mechanics must be playable with the touch layout in GDD section 8.

## Verification
The cloud sandbox cannot run the Godot binary. Instead, `.github/workflows/android.yml` runs on every push: it imports the project, boots the main scene headless for 300 frames, fails on any script error, runs the gameplay self-test (`++ --selftest` in `dev_tools.gd`: head-butt kills each enemy type, each collectible kind is picked up; add a check there when you add an enemy, pickup or interaction), captures in-game screenshots under xvfb (`screenshots` artifact, via `scripts/autoload/dev_tools.gd`), then exports a debug APK as the `feebus-debug-apk` artifact. Look at the screenshots after visual changes. After pushing, check the run with `gh api repos/nikatapi/Phoebus-game/actions/runs?head_sha=<sha>` and read failed job logs.
