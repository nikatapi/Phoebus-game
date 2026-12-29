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
- [x] Enemy sprites: Ash Serpent, Drake Whelp, Ember Salamander (new charger enemy), fireball
- [x] Collectibles redesigned: cartridges, CDs, controllers (sprites + save + HUD)
- [x] Tiled platforms: earth, cobbled lip, stone slab, brick wall, cracked wall
- [x] Backdrop silhouettes rooted on per-layer ground (no floating trees)
- [x] Backdrop repainted as pixel art: dithered dusk sky, cathedral, brick ruins, graveyard (tools/sprites/backdrop.py), scrolled in screen space
- [x] Touch buttons: gilded medallions with action icons and labels; power shows zodiac glyph, power name and cooldown ring; swap hidden until 2 signs
- [x] Adapts to any aspect ratio: expand stretch, safe-area anchored HUD and buttons, backdrop tiles to any width; CI screenshots at 16:9, 20:9, 4:3
- [x] CI captures in-game screenshots (xvfb) as the `screenshots` artifact
- [x] Fix: pickups now detect the player (layer mask); pop + label feedback, toast for cartridges, controllers and zodiac signs
- [x] Fix: head-butt hitbox reaches the ground, so serpents and salamanders can be hit
- [x] Controllers grant +1 feather per 3
- [x] CI gameplay self-test: head-butt kills each enemy type, every collectible kind is picked up
- [ ] CD jukebox at the Nest
- [x] Peck attack, hearts, damage + knockback, checkpoints, pits cost a heart
- [x] Two enemy types: Ember Slug (walker), Kiln Crab (shooter); stomp, peck, dash all hurt
- [ ] Leo Roar, Sagittarius Arrow
- [ ] TileMapLayer levels replacing greybox data
- [ ] Ember Peaks: 3 levels + boss
- [x] Nest hub: tower loft room (pixel art), straw nest start point, cartridge shelf, door to the Burning Nave and back. Game now boots into the Nest
- [x] Interaction: attack button becomes a context button (PLAY, ENTER) at interactables, with a prompt bubble
- [x] Cartridge console + menu (owned cartridges playable, others show where they are hidden)
- [x] First microgame "Lava Blaster": 60 s, drag to steer, autofire, 3 lives, best score saved
- [x] Drowned Crypt level: moonlit palette (crypt_theme.py), deep water hazard, Shattered Tumbler and Plague Mote enemies, Nest door, Ram Dash backtrack controller
- [x] World banners above the Nest doors
- [x] Title screen: Feebus posing with a cartridge, giant broken glass leaking water, drifting Plague Motes, abandoned drum kit, Jacquard logo and subtitle; Continue / New Game (with confirm) or Start
- [x] Music: original loops for the title, Nest (waltz), Burning Nave and Drowned Crypt, crossfaded by the Music autoload
- [x] Concert Stage level: arena backdrop, truss and speaker tiles, diving planes with target marks (cover under trusses), rock track, Nest door and banner, dance + drum-solo finale at the exit
- [x] Cartridges 2 and 3: Glass Half Full (Drowned Crypt; catch drips, dodge germs) and Backbeat (Concert Stage; three-lane drum rhythm game with its own backing track); two-tier Nest shelf for five cartridges
- [x] Lasso: ranged rope attack on its own button; reels in collectibles
- [x] Syringe Stalker replaces the Ash Serpent in the Burning Nave
- [x] Sound effects: jump, flutter, head-butt (whoosh / thunk on hit, also on stomps), one pickup sound per collectible kind
- [ ] More sound effects: Feebus hurt, enemy attacks, doors, menus, Ram Dash; microgame music
- [x] Controls: key and pad hints that follow the device in use (key legend, prompt key caps, microgame text), on-screen buttons only during touch play, rebindable keys on the title's Controls screen
- [x] Pause menu in the Nest and levels: Resume, Controls, Return to the Nest, Title screen; touch pause button
- [x] Music and Sound volume sliders in the pause menu (saved)
- [x] Level-clear celebration at every level exit: Lasso twirled overhead, "Rikse Lasso!", fanfare
- [x] Bigger movement buttons with tall, touching touch areas
- [x] Spooky-cute pass, part 1: motion (squash and stretch, dust, confetti, twinkling pickups, screen shake, bouncing counters) and the Nave recolor (`tools/sprites/nave_theme.py`)
- [ ] Spooky-cute pass, part 2: brighter Feebus plumage, recolor the other worlds, friendlier HUD (owner to review part 1 on a phone first)
- [x] Microgame touch steering: hold-to-steer side panels instead of drag
- [x] Easier double jump: higher jump and flutter, a tapped flutter keeps its full height, ledge assist
- [x] Stage music remade as 80s synth-pop, one style per stage
- [ ] Volume on the title screen too; pad rebinding
- [x] Chained level exits: Nave → Catacombs → Spires → Crypt → Stage → Nest, Nest doors locked until reached
- [x] Root Catacombs (earth): new backdrop, tiles, crumbling bone bridges, Skull Roller and Root Snapper, music, Root Runner cartridge, Nest door and banner
- [x] Bell Spires (air): new backdrop, tiles, wind gusts over broken bridges, Storm Crow and Bell Mimic, music, Bell Bounce cartridge, Nest door and banner; Nest widened for five doors
- [ ] Earth and air zodiac signs (Taurus, Virgo, Capricorn; Gemini, Libra, Aquarius) placed in their worlds
- [ ] One cross-level key item (found in one level, opens a secret in another)
- [ ] Nest: loadout altar, CD jukebox, controller rack
- [ ] Birth sign picker at first launch
- [ ] Android export, test on a real phone, tune touch controls
- [x] Web build: single-threaded export, Chrome smoke test in CI, GitHub Pages from `main`
- [ ] Web: check Backbeat sync in browsers (sample playback); add a fixed offset if needed

## M2+: Worlds two to four, story, audio, polish, store release
