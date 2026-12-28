# Roadmap

## M0: Foundations (this commit)
- [x] Design doc
- [x] Godot project, input actions, save system
- [x] Player movement: run, variable jump, coyote, buffer, flutter, glide
- [x] Aries Ram Dash + cracked walls
- [x] Collectibles (cartridge, Bobblebird, zodiac shrine) with persistence
- [x] Touch controls and HUD
- [x] CI: scripts load and test level runs headless; debug APK builds on every push

## M1: Vertical slice
- [x] Gothic placeholder pass: parallax ruins backdrop, stone palette, bearded-head Feebus, gilded HUD (portrait, health/power bars, feathers)
- [x] HUD portrait (36 px, from owner-approved photo)
- [x] Feebus sprite sheet v1, generated from text pixel grids (tools/sprites/feebus.py): idle, run, jump, fall, glide, attack, hurt
- [ ] Enemy and tile sprites with the same toolkit
- [x] Peck attack, hearts, damage + knockback, checkpoints, pits cost a heart
- [x] Two enemy types: Ember Slug (walker), Kiln Crab (shooter); stomp, peck, dash all hurt
- [ ] Leo Roar, Sagittarius Arrow
- [ ] TileMapLayer levels replacing greybox data
- [ ] Ember Peaks: 3 levels + boss
- [ ] Nest hub: shelves, loadout altar, console
- [ ] First microgame ("Lava Blaster")
- [ ] Birth sign picker at first launch
- [ ] Android export, test on a real phone, tune touch controls

## M2+: Worlds two to four, story, audio, polish, store release
