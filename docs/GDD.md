# Feebus Carderinius: Game Design Document

Version 0.1, November 2026. Living document; decisions marked **Locked** need a conversation before changing.

## 1. Pitch

A 2D action platformer for Android, in dark gothic pixel art. Feebus, a bird with a bearded human head and a collector's itch, explores four elemental worlds gathering lost game cartridges, CDs and controllers while fighting walking syringes, drakes and salamanders. Zodiac shrines grant him powers that open new paths, and old levels hide secrets that only later powers can reach.

## 2. Pillars

1. **Feels good under a thumb.** Every mechanic must be playable on a touchscreen without frustration. If it needs pixel precision, it gets cut or made forgiving.
2. **Every collectible does something.** Signs change how you play, cartridges unlock playable microgames, CDs fill the Nest's jukebox, controllers make Feebus tougher.
3. **Come back with new powers.** Levels are designed with locked corners the player can see but not yet reach.

## 3. Structure (Locked: hybrid)

- **Level-based**, chosen from a world map. Levels run 3 to 6 minutes.
- **Zodiac powers are permanent unlocks.** One power button uses the active power; the swap button cycles through every power found, in zodiac-table order, and keys 1 to 4 pick one directly. Each change flashes a strip of the found glyphs under the portrait, the active one framed in gold and named. (Owner-approved change from the original two-slot loadout swapped at the Nest: with several powers, that rule meant a trip back to the hub whenever a secret needed one not equipped. If the list grows past about eight, add a hold-swap wheel rather than a loadout.)
- Earlier levels contain sign-gated secrets (cracked walls for Aries, weak floors for Taurus, hook points for Scorpio, etc.). Revisiting with the right loadout is the main replay loop.
- **The Nest** is the hub: a cartridge console for microgames, a CD jukebox, a controller rack, and the loadout altar. Built so far: a candle-lit tower loft with Feebus's straw nest (start point), the console (a CRT TV on a crate), a shelf that fills with found cartridges, and a door per world, each under a hanging banner with that world's emblem (flame on crimson for the Burning Nave, a drop over waves on deep blue for the Drowned Crypt, crossed drumsticks over stage lights on purple for the Concert Stage). A new world's door gets a new banner in `nest.py`. Every level has a door back to the Nest at its start.
- **Chained exits:** the levels form a route in element order: the Burning Nave's far-end door leads into the Root Catacombs, the Catacombs' into the Bell Spires, the Spires' into the Drowned Crypt, the Crypt's into the Concert Stage, and the Stage's finale ends in the Nest. Each level's Nest door is barred and padlocked ("LOCKED", a rattle and a toast saying where the way in is) until Feebus has reached that level through the chain; the next Nest visit announces "SHORTCUT OPEN". The Nave's door is always open. Saves from before the chain count a level as reached if anything was collected there. Saves from the three-level chain keep the Crypt and Stage open.
- **Interacting** uses no extra button. Standing at a door or the console shows a prompt bubble, and the drumstick button turns into a context button ("PLAY", "ENTER") with a pulsing ring. Keys and pads use the attack button the same way.

## 4. Character

**Feebus**: a small olive-brown songbird with a large bearded human head (grey-streaked hair, full beard), after the owner's concept art. The head is about 40% of his height so the face reads on a phone. Personality: earnest, slightly obsessive collector, deadpan about the grim world around him.

Likeness: at sprite scale (head ~16 px) a photo-derived face stops being recognisable, so the sprite head is hand-drawn caricature (hair shape, beard, brow). The likeness lives in the HUD portrait (36 px) and in dialogue/cutscene portraits (96 px+).

Base moveset (no signs needed):

| Move | Detail |
|---|---|
| Run | 140 px/s, quick accel |
| Jump | Variable height (release early to cut) |
| Flutter | One mid-air jump. Birds can fly, so this is capped on purpose |
| Glide | Hold jump while falling: slow descent |
| Drumstick | Quick close-range swing in front (0.2 s cooldown): 1 damage, stuns the enemy for 0.3 s so swings chain, knocks embers out of the air. Each hit pops a cartoon "POW!" burst over the impact and gives a small camera shake. Replaced the head-butt (owner direction) |
| Lasso | A cowboy throw: the loop spins over Feebus's head for 0.12 s (wing raised), then the rope arcs out from behind him to an open hoop, which pulls shut as it reels back. Reaches about three body lengths, stopped by walls. Lassoes the nearest enemy or ember (1 damage) and reels in any collectible it passes. Slower than the drumstick (0.55 s cooldown): reach for safety, the head-butt for speed |
| Stomp | Land on an enemy to hurt it; bounces and refreshes the flutter |

Forgiveness: 0.12s coyote time, 0.15s jump buffer.

## 5. Zodiac powers

Four worlds, one element each, three signs per world. The world's own signs are found inside it; cross-world signs open secrets in earlier worlds.

| World | Sign | Power | Use |
|---|---|---|---|
| Fire: Ember Peaks | Aries | Ram Dash | Burst forward, smash cracked walls |
| | Leo | Roar | Stun nearby enemies |
| | Sagittarius | Arrow Shot | Ranged hit, distant switches |
| Earth: Rootwood | Taurus | Ground Pound | Break weak floors |
| | Virgo | Reveal | Show hidden platforms briefly |
| | Capricorn | Wall Climb | Climb rough walls |
| Air: Cirrus City | Gemini | Twin Decoy | Clone draws enemy aggro |
| | Libra | Scale Swap | Swap places with marked objects |
| | Aquarius | Frost Pour | Water freezes into a platform |
| Water: Brine Reef | Cancer | Shell Guard | Block a hit, reflect shots |
| | Scorpio | Stinger Hook | Grapple to hook points |
| | Pisces | Deep Dive | Free swimming |

**Built so far** (shrine in brackets):
- **Aries, Ram Dash** (Burning Nave): burst forward, invulnerable, smash cracked walls. Cooldown 0.45 s.
- **Taurus, Ground Pound** (Root Catacombs, in the ossuary): in the air, slam straight down at 520 px/s, breaking cracked floor slabs on the way; the landing shockwave (96 px wide) hurts and stuns enemies for 1 s, with a boom and a camera shake. On the ground the shockwave goes off where he stands. Landing on an enemy still counts as a stomp. Cooldown 0.6 s. Gates **sealed vaults**: two brick pillars under a cracked slab lid (64x52, built by `DataLevel.vaults`), with a controller inside, in the Nave (at the start) and the Catacombs (after the shrine). Ram Dash cannot open them.
- **Aquarius, Frost Pour** (Bell Spires, third tower): throw icy water ahead in an arc. On a water surface it freezes into an ice slab (48 px) that holds for 4.5 s, flickers and cracks in its last second, then shatters; slabs chain across open water. On an enemy it freezes it solid for 2 s: stunned, icy blue and harmless to touch (a stomp still works). Cooldown 0.6 s. Gates a controller on a lone ledge far out over the Drowned Crypt's water left of the start, past gliding range.
- **Cancer, Shell Guard** (Drowned Crypt, second island): a ring of coral shell plates for 1.2 s that blocks the next hit (then is spent, with a clack) and bounces fireballs back faster, now hurting enemies. It soaks a plane blast on the Concert Stage. Cooldown 2.5 s. No gate: a safety power.

**Birth sign:** chosen at first launch; grants a small passive (e.g. +1 heart, faster cooldown) tied to that sign.
**Season bonus:** the real-world zodiac season boosts that sign's power (30% more: Aries a longer dash, Taurus a wider shockwave, Aquarius longer-lasting ice, Cancer a longer shell). Computed from device date, no network.

## 6. Health and enemies (Locked: hearts + checkpoints)

- Feebus has **3 hit points**, shown as feathers and a health bar. A hit costs one, knocks him back, and gives 1s of invulnerability. Ram Dash is invulnerable.
- **Checkpoint perches** set the respawn point and refill hearts. Falling in a pit costs one heart and returns to the last perch. At zero hearts he respawns at the perch with full hearts; defeated enemies stay defeated.
- Every enemy telegraphs before it attacks, because touch players react slower.

| Enemy | World | Behaviour | HP |
|---|---|---|---|
| Syringe Stalker | Fire | A syringe of crimson fluid on six steel legs, needle first. Patrols, turns at walls and ledges | 1 |
| Drake Whelp | Fire | Perched small dragon; faces Feebus in range, throat and chest glow, spits a slow fireball | 2 |
| Ember Salamander | Fire | Patrols; when Feebus is ahead at the same height it rears up (0.45 s telegraph) then charges until a wall or ledge, then rests | 2 |
| Shattered Tumbler | Water | A broken water glass on shard legs. Slow patrol, turns at walls and ledges, bursts into shards and water when it breaks | 2 |
| Plague Mote | Water | A floating virus. Bobs and drifts around its home point, ignores gravity, drifts toward Feebus when he is near and returns home when he leaves. Guards the water crossings | 1 |
| Skull Roller | Earth | A mossy skull with glowing pupils, rolling fast along the ground. Turns at ledges; slamming into a wall dazes it for 0.8 s (stars), the moment to hit it | 1 |
| Root Snapper | Earth | A gnarled root-maw buried in the soil, only a twitching tip showing. When Feebus comes within about 60 px the soil rumbles (0.5 s telegraph), it bursts up and snaps for 1.3 s, then sinks. Harmless and unhittable while buried | 2 |
| Storm Crow | Air | Hangs on the wind over the towers. When Feebus passes beneath it caws (0.5 s telegraph, beak open), dives at where he stood, then flaps back to its perch | 1 |
| Bell Mimic | Air | A small verdigris bell with a scowl, hopping on its clapper. Crouches 0.4 s before each hop toward Feebus, lands with a clang | 2 |

Each world has its own enemy family: reptiles and syringes in the fire world, skulls and roots in the earth world, crows and bells in the air world, broken glassware and viruses in the water world.

**The Root Catacombs** (earth world, built): a dead forest over an ossuary under a swollen green moon. Sulphur-green fog, bare spiky crowns on a far ridge, gnarled trees with hanging moss, broken ossuary walls packed with skulls. Ground is root-veined soil with a moss lip; walls are stacked skulls. **Bone bridges** over the pits give way 0.45 s after Feebus lands (they shake first) and are rebuilt 3 s later, so the long crossing is taken at a run. Root Snappers guard the pit edges, Skull Rollers barrel along the ground. 8 CDs, the Root Runner cartridge on a slab beside the crumbling crossing, a controller behind a cracked skull wall past the exit (Ram Dash). Reached from the Burning Nave's exit.

**The Bell Spires** (air world, built): tower tops in a storm, joined by broken plank bridges. A slate-violet sky with racing cloud streaks and a pale sun, needle spires on a far crag, belfries with hanging bells and a snapped rope bridge, a crenellated parapet with weathervanes and pennants streaming downwind. Pale limestone with verdigris copper coping; plank bridges. **Wind gusts** sweep the crossings: calm, then 0.9 s of faint streaks and a rising whistle, then a 1.6 s gust that pushes Feebus at about 110 px/s (standing still he is blown along, running into it he barely moves, gliding he drifts). Each zone has its own direction and rhythm. Storm Crows hang over the towers, Bell Mimics hop along them. 8 CDs, the Bell Bounce cartridge on a slab over a bridge gap, a controller behind a cracked column past the exit. Reached from the Root Catacombs' exit; its exit leads into the Drowned Crypt.

**The Drowned Crypt** (first water level, built): a flooded graveyard under the moon, the Nave's ruins in a cold palette. Deep water fills every gap; falling in costs a feather and returns Feebus to the last perch. Two long crossings on stone slabs with Plague Motes floating over them, Shattered Tumblers on the ground, 8 CDs, and a controller behind a cracked wall past the exit, reachable only with the Aries Ram Dash, so it rewards coming back. Reached from the Bell Spires' exit; its Nest door opens once it has been reached.

**The Concert Stage** (built, owner direction): a night-time show in a constructivist style (after album covers the owner shared): a flat slate night with a pale light beam, a sun drawn as a disc of concentric cream lines, a skyline of tall muted bars (teal, ochre, cream, grey-green, one rust red), thin truss towers and a quiet audience of faceless figures, one in a rust-red sweater, with a fine paper grain over everything. Amp stacks behind the deck. No enemies: **prop planes dive onto the stage**. Each one is announced by a red target mark blinking on the ground for 0.9 s (faster as it nears) before the plane dives in diagonally, trailing smoke, and explodes; plane and blast cost a feather. Planes can't be destroyed, only dodged or sheltered from: they aim at the first surface from above, so a truss overhead takes the hit. Three zones, each faster than the last (1.7 s, 1.35 s, 1.05 s between planes), aimed a little ahead of where Feebus is running. Speaker stacks to hop, orchestra pits to clear, 8 CDs, a controller behind a cracked amp wall past the exit (Ram Dash).

**Finale:** a drum kit stands on a riser beside the exit door. Opening the door starts the show: spotlights swing onto Feebus, he dances, hops onto the stool and plays a short drum solo (three bars at 150 bpm: groove, snare roll, tom fill), lands a crash with confetti and a cheering crowd ("ENCORE!"), then the door takes him to the Nest. Feebus can't be hurt and input is ignored during it.

| Hazard | Level | Behaviour |
|---|---|---|
| Falling plane | Concert Stage | Target mark 0.9 s, diagonal dive 0.85 s, blast; 1 feather; dodge or take cover |
| Bone bridge | Root Catacombs | Shakes 0.45 s after Feebus lands, falls away, rebuilt after 3 s |
| Wind gust | Bell Spires | 0.9 s warning (streaks, whistle), 1.6 s push of about 110 px/s, direction per zone |

## 7. Collectibles

**Cartridges** (about 3 per world, 12 total). Each unlocks a 1 to 3 minute microgame at the Nest console, in a distinct retro style. Microgames must be one-thumb controls, since the platforming buttons are hidden. The steering games (Lava Blaster, Glass Half Full, Root Runner, Bell Bounce) show two gold-rimmed panels, one on each side of the screen, with chevrons: hold the left one to move left, the right one to move right, slide across to switch. A short press only nudges (speed ramps from 30% to full over 0.18 s) so small corrections are easy. The middle of the screen stays free for taps (start, launch). The console menu lists every cartridge; undiscovered ones show "???" and the world they are hidden in. First microgame, **Lava Blaster**: a 60-second shooter on a 4-shade green screen. Hold a side panel to steer, the ship fires on its own, a drop that lands or hits the ship costs one of 3 lives, best score saved. **Glass Half Full** (Drowned Crypt, on a lone slab over the water reached by gliding from the high CD trail): a cold blue LCD. Steer a glass under a cracked ceiling to catch clean drips; five fill it and it is drunk for a bonus that grows with each glass in a row; golden drops count five; a falling germ shatters the glass (a life and the streak). 60 s, 3 lives. **Backbeat** (Concert Stage, on a high truss inside the plane zone): a neon arcade rhythm game. The band plays without drums; notes fall down three lanes (kick, snare, cymbal) and are hit by tapping the left, middle or right third of the screen (left / jump / right on keys and pads). 60 ms PERFECT, 130 ms GOOD, combo multiplier up to x4; misses drain a crowd meter and an empty meter ends the show. One 48 s song, bonus from the crowd at the end. **Root Runner** (Root Catacombs): a peat-green LCD. A root tip grows down through the soil as it scrolls up; steer around stones and buried bones, drink water pockets (+25); depth scores too and the soil speeds up. A stone snaps the tip (a life, 1.2 s of grace). 3 lives, no clock. **Bell Bounce** (Bell Spires): a slate-and-brass LCD. Bounce a bronze clapper off a wooden beam to ring 21 bells hanging in three rows; where it lands on the beam sets the angle, and each bell rung before it returns to the beam scores more than the last. Gusts sweep the belfry every 9 s (streaks warn 1 s ahead) and push the clapper sideways. Clearing the bells starts a faster round. 3 clappers. All titles are invented parodies (e.g. "Lava Blaster"). No real game names, console shapes copied from real hardware, or logos.

**CDs** (common, 6 to 10 per level). Silver discs along the main path that reward exploring; every 10 unlock a soundtrack track or lore note on the Nest jukebox.

**Controllers** (rare, one hidden per level). Every 3 controllers add one feather (hit point), so thorough players get tougher.

## 8. Controls

| Touch | Gamepad | Keyboard |
|---|---|---|
| Left / Right (left thumb, slide between) | Left stick / D-pad | A D / arrows |
| Jump (largest button) | A | Space / Z |
| Drumstick | X | X |
| Lasso | RB | F |
| Power | B | C |
| Swap power (small) | Y / LB | V |
| Pick power 1 to 4 | | 1 to 4 |
| Show controls | Back | H / F1 |

**Jump reach.** A held jump plus a flutter tapped near the top rises about 92 to 97 px (was 78 to 83), so with the assist ledges up to about 105 px above the ground are reachable; letting go early shortens only the ground jump, never the flutter (a quick tap on touch gives the full flutter). A ledge assist lifts Feebus onto a ledge whose top is up to 12 px above his feet when he presses into its face in the air. Level design keeps required climbs under 90 px.

Touch hit areas are 25% larger than the drawn buttons. The movement pair is the largest (76 px medallions with big arrows): the thumb rests there all game. Their touch areas are tall rectangles (92 x 140 px) that meet in the middle, so a thumb that drifts between, above or below the medallions still steers, and sliding across switches direction.

**Hints follow the device.** The game tracks whether the player last used touch, keys or a pad. The on-screen buttons show only while touch is in use; keyboard and pad players get a key legend along the bottom of the screen instead (a key cap and a label per control: Move, Jump, Drumstick, Lasso, then Power and Swap once they exist). It shows for 8 s when a room loads and whenever the device changes, and the help key pins or hides it; when hidden a faint "H Controls" reminder stays. Door and console prompts carry the use key's cap ("X ENTER: BURNING NAVE"), the zodiac toast names the power key, and microgames say "PRESS SPACE TO START" and how to steer.

**Pause menu** (Nest and levels): Esc / P, the pad's Start, or a small pause medallion at the top right on touch. Pauses the game and offers Resume, Controls (not on phones), Return to the Nest (from a level, arriving at that world's door) and Title screen. Collected items are already saved, so leaving costs only the checkpoint. Microgames keep Esc / Start as "leave the cartridge".

The pause menu also holds **Music** and **Sound** volume sliders (0 to 100% in steps of 10; 0 mutes), saved to `user://settings.cfg` and applied to the Music and SFX buses at start.

**Level clear.** Using a level's far-end exit plays a short celebration before the next level loads (2.6 s): Feebus stops, raises his wing and twirls the Lasso in a wide loop over his head like a cowboy, "Rikse Lasso!" pops up in gold Jersey 15 with a ring of sparks and falling gold stars, the level's name and "CLEARED" underneath, to a whip crack and a galloping fanfare. The Concert Stage plays it after the drum solo, before returning to the Nest. Feebus can't be hurt and pause is unavailable while it plays.

**Rebinding.** The title screen has a Controls screen (not on phones) listing each action with its key and pad button. Choosing a key and pressing a new one rebinds it; taking a key another action uses swaps the two, so nothing is ever left unbound or doubled. Esc cancels. The arrow keys and IJKL stay as spare keys unless rebound to something else. Saved to `user://controls.cfg`; Reset keys restores the defaults. Pad buttons are fixed for now.

## Music

Original chiptune-style loops, composed as notes in `tools/music/compose.py` (no samples, no third-party music). Each area has its own mood:

| Track | Key, tempo | Feel |
|---|---|---|
| Title | C minor, 100 bpm | Organ chords, a heroic minor-key lead, slow beat |
| The Nest | A minor waltz, 92 bpm | Harpsichord arpeggios and a soft lead: home, candle-lit |

The five stages play 80s synth-pop, one style each (owner direction): drum machines with gated-reverb snares and claps, detuned saw basses, poly-synth pads, FM electric piano, synth brass and singing leads.

| Stage | Key, tempo | Feel |
|---|---|---|
| Burning Nave | D minor, 124 bpm | Synth-pop anthem: octave-jumping saw bass, pads, brass stabs, heroic lead |
| Root Catacombs | E minor, 132 bpm | Dark new wave: driving eighth-note bass, chorused plucked riff, rolling floor tom, cool lead |
| Bell Spires | A minor, 120 bpm | Italo-disco: four on the floor, offbeat octave bass, sixteenth-note arpeggiator, claps, FM bells |
| Drowned Crypt | A minor / C, 92 bpm | Half-time ballad: FM electric piano, huge gated snare on 3, glass-chime lead through a long echo, drips |
| Concert Stage | E major, 140 bpm | Arena pop-rock: guitar and synth brass on I-V-vi-IV, claps, tom fills, singalong lead |

Loops are 27 to 50 seconds and matched for loudness. The stage mixes keep most of their energy above 120 Hz so they still carry on phone speakers.

**Sound effects** are synthesized the same way (`tools/music/sfx.py`). Powers: Ground Pound a falling whoosh and a heavy boom; Frost Pour a glassy splash, three pings as the ice forms, tinkling shards as it breaks; Shell Guard a hollow rising whomp and a hard clack when it blocks. Jump is a short rising chirp and the mid-air flutter two soft wing flaps; the drumstick swishes, and cracks like a rim shot when it connects; stomps and lasso hits thunk. Pickups rise in importance: a two-note chime for a CD, a quick major arpeggio for a cartridge, a run and swell for a controller, a bell chord with sparkles for a zodiac sign. Frequent sounds get a little random pitch so they never repeat identically. Moving between scenes crossfades; rooms that share a track keep playing it. The earth and air worlds add a skull bonk, a soil rumble (Root Snapper's telegraph), dry bone cracks (bridges), a crow's caw, a bell clang (Bell Mimic landing) and a rising wind whistle before each gust. Lava Blaster, Glass Half Full, Root Runner and Bell Bounce have no music (the last two play bell dings and bone cracks); Backbeat plays its own drumless backing track (`backbeat` in compose.py) and the player's pads (drum_kick, drum_snare, drum_cymbal).

## Title screen

"Feebus Carderinius", subtitle "A tale of broken glasses and tons of retro games". Feebus stands on the left in a victory pose, a cartridge held high in his raised wing. Behind him stands a giant broken drinking glass, its rim bitten away and a star crack leaking water into a puddle, shards on the ground. Plague Motes drift across the scene at two depths. An abandoned drum kit lies on the right: a bass drum with a torn head, a knocked-over tom, a fallen cymbal, sticks on the ground. The backdrop is the Drowned Crypt's moonlit graveyard, scrolling slowly.

**Type** (owner direction, chosen for readability): Jersey by Sarah Cadigan-Fried (SIL Open Font License, `assets/fonts/`, licence shipped as `Jersey-OFL.txt`). The logo is Jersey 15 ("Feebus" at 4x, "Carderinius" at 3x) in gold with a dark outline and crimson shadow, the subtitle Jersey 10 at 2x. Every other piece of text (menus, buttons, HUD, toasts, key legend, microgames) is Jersey 10, set once as the default font by `UiFont.install()`. Text is drawn at whole multiples of its pixel grid (10, 20 px; 15, 30, 45 for Jersey 15) and rasterized at the screen's real resolution with light edge smoothing, so it stays even when a browser window scales the view by a fraction. "Rikse Lasso!" uses Jersey 15. Replaced Jacquard, a pixel blackletter that was hard to read below 24 px.

Buttons sit on the ground strip at the bottom: **Continue** and **New Game** when a save has progress (New Game asks before erasing), otherwise one **Start**. Touch, keys and pads all work; the Android back button quits.

## 9. Art direction (gothic pixel art, moving to "spooky-cute")

Reference: the owner's mockup (ruined cathedral, dead trees, crimson dusk, ornate gilded HUD).

**Spooky-cute (owner direction, in progress).** Same gothic settings, played brighter and bouncier. Each world gets a deliberate palette: a warm candy sky, cool hazy silhouettes behind (so warm characters and pickups stand out), bright ground. Colour comes per layer, never as a global tint (a global tint was tried and made Feebus blend into the backdrop). Motion carries the playfulness: Feebus squashes on landing and stretches on jumps with dust puffs, enemies wobble when hit and burst into confetti, pickups glow and twinkle, stomps and kills shake the camera a little, HUD counters hop when they rise. Done: the motion pass; Feebus in goldfinch gold with dark wings and a gold wing bar; the Burning Nave (magenta-to-tangerine sky, lilac cathedral, teal ruins and indigo graveyard with their sunset rims kept, coral cobbles on plum earth); the Root Catacombs (bright mint-teal backdrop with turquoise-glowing skull walls, lime moss on terracotta earth, bone-white bridges and skull walls); the Bell Spires (sky blue and lilac, rose masonry, honey planks); the Drowned Crypt and title screen (deep blue into aqua, periwinkle cathedral, turquoise stone on navy). The Concert Stage has its own constructivist look (below). Each recolor is a brightness gradient map per layer (`crypt_theme.remap`, with `accents` keeping bright saturated details), applied in the world's own sprite script or theme script. The notes below describe the original gothic palette and the HUD, which is unchanged.

- **Palette:** blood-red to bruised-purple skies, desaturated browns and stone, gold reserved for UI and collectibles so pickups pop.
- **Layers:** 3 to 4 parallax background layers (far cathedral, ruins, dead trees), a playfield of cobbled stone and earth, occasional foreground silhouettes.
- **Sprites:** Feebus about 40 px tall, enemies 24 to 64 px, bosses larger. 8 to 12 frame run cycles, readable silhouettes first.
- **HUD:** gilded portrait frame top-left, red health bar plus feathers as hit points, blue bar for zodiac power readiness, gilded collectible counter top-right.
- **Tone:** the collecting stays, played deadpan against the grim setting. Cartridges, CDs and controllers are rare bright objects in a ruined world, which makes them feel precious.
- **Gore:** sparks and dark red ichor, no dismemberment, to stay within a PEGI 12 / Teen rating.

Worlds re-themed to fit (elements unchanged):

| Element | World |
|---|---|
| Fire | The Burning Nave: a cathedral on fire, embers and molten bells |
| Earth | The Root Catacombs: dead forest above, ossuary below |
| Air | The Bell Spires: wind-swept towers and broken bridges |
| Water | The Drowned Crypt: flooded vaults and reliquaries |

The **Concert Stage** sits outside the four elements and breaks the palette on purpose: constructivist night, flat geometry and a muted palette (slate, teal, ochre, cream, one rust red) with a fine grain, so Feebus's gold and the red planes are the only warm accents. Inspired by the mood of album covers the owner shared; no layout, text or figure is copied from them.

Art pipeline: hand-made pixel art for Feebus and enemies (commission), with procedural placeholders in code until then. Backgrounds can start from licensed asset packs and be repainted.

## 10. Tech

- Engine: **Godot 4.3**, GDScript (typed), Mobile renderer.
- Viewport 640x360 minimum, `canvas_items` stretch with `expand` aspect: wider (20:9) or taller (4:3) screens see more of the world, never black bars. HUD and touch controls anchor to the screen corners inside the display safe area (notches, rounded corners). Sensor landscape.
- Save: JSON at `user://save.json` via the `GameState` autoload.
- Input actions defined in code (`InputSetup` autoload), so touch, pad and keyboard share one path.
- Art: pixel art, nearest filtering. Until art exists, everything is drawn with primitives in `_draw()`.

## 11. Vertical slice (milestone 1)

Nest hub, the Burning Nave with Aries, Leo, Sagittarius, three levels, one boss, one cartridge microgame, CDs and a hidden controller per level. Goal: prove the movement is fun on a phone before building more worlds.

## 12. Open questions

- Monetisation: paid upfront, free with demo, or none?
- Who draws the Feebus sprite sheet: a commissioned pixel artist (recommended) or an AI-assisted pass cleaned up by hand?
- Story beats: why are the cartridges, CDs and controllers scattered?
