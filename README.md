# PJ-Nasty

A wobbly 2.5D stick-man party brawler for kids (ages 3–15). Floppy big-headed stick-men **slap**,
**burp**, **fart** and **scream** ("BRO!", "FAH!", "DUDE!", "BURP!"...) at each other in lit 3D levels. Last one standing wins a crown,
then it's straight on to the next level, forever.

There are no menus. The game starts already playing, with six computer-controlled characters fighting.
**Press any button** on a keyboard side or a USB gamepad and you take over one of them. Your character gets a
coloured `P1`/`P2`… badge and a control card above its head.

## Run it

```sh
mise install && ./build.sh run
```

Linux x86_64. Needs [mise](https://mise.jdx.dev). It installs Godot 4.7.2 (pinned in `mise.toml`).

| Command | What it does |
|---|---|
| `./build.sh run` | Play (fullscreen). `./build.sh run -- --windowed --scenario 7` starts windowed on level 7 |
| `./build.sh check` | Headless smoke test: audio, every level, full rounds, physics (nobody stuck, falling through floors or passing through platforms), a player joining |
| `./build.sh install` | Export a standalone binary and install it into `~/.local` (app menu + `pj-nasty` command) |
| `./build.sh uninstall` | Remove the user install |
| `./build.sh pads` | List connected gamepads |
| `./build.sh export` | Just build `build/pj-nasty.x86_64` |

## Controls

| | Keyboard (left side) | Keyboard (right side) | USB gamepad |
|---|---|---|---|
| Move | `A` `D` | `←` `→` | Left stick / D-pad |
| Jump (double jump in the air) | `W` / `Space` | `↑` | `A` / Cross |
| Slap 👋 | `F` | `,` or `M` | `X` / Square |
| Burp 🫧 | `E` | `.` | `Y` / Triangle |
| Fart 💨 (also a rocket boost!) | `S` | `↓` | `B` / Circle |
| Scream 📢 | `Q` | `/` | `L1` / `R1` / triggers |

Up to 6 players (2 on the keyboard, the rest on gamepads). Leave a controller alone for 2 minutes
and a bot takes that character back. `F11` toggles fullscreen, `F5` skips the level, `Esc` twice quits.

## Silly stuff each button does

* **Slap 👋**: a white cartoon glove smacks them and leaves a red handprint on their face. Their head
  spins around. Three quick slaps in a row make a spinning **SUPER SLAP**.
* **Burp 🫧**: a big rattly "BUUURP!" that blows candy-coloured soap bubbles. Anyone hit gets
  **bubbled**: trapped in a bubble, floating up helplessly until it pops.
* **Fart 💨**: a green and purple stink cloud with buzzing flies. It blasts people away and makes them
  **dizzy**: stars circle their head and they zig-zag around. In the air it works as a rocket boost.
* **Scream 📢**: the word flies out in rainbow letters with rainbow shockwave rings. It knocks
  people back and **blows their hat off**.
* **Jump on someone's head** for a bouncy STOMP. Characters bump into each other instead of
  walking through, and crushers are solid blocks you can ride.
* **Platforms are solid** from every side: you can't jump up through them. Jump at them from the
  side (double jump helps) or you'll **BONK** your head on the underside.
* **Jump twice** for a somersault. Turning around at full speed makes a squeaky skid. Sprinting makes
  the arms windmill. Stand still for a few seconds and your stick-man starts dancing.

## How it plays

* **Every character has its own strong colour** (blue, orange, purple, pink, red, teal). It fades to
  dull grey as they get hurt and flashes when they're nearly out. A green → red bar over each head
  shows health too. 12 hits and you're out (you become a little ghost).
* **Holes, goo, lava and water** are an instant out. Spikes, spinners, boxing gloves, crushers, zappers,
  cannons and things falling from the sky hurt you. Trampolines, fans, bumpers, ice, conveyor belts and
  moving platforms just make things wild.
* **Falling prizes** (on parachutes) power up a move for 10 seconds: Giant Slap, Big Burp, Super Fart,
  Loud Mouth. A heart heals you. A ring around the icon above your head drains to show time left.
* An announcer calls out *Ready? Fight! Finished! Winner! Schooled!* (you're "schooled" when someone
  knocks you out). After 55 seconds it's *Hurry up!* and stuff rains down.
* 33 levels across 16 themes (meadow, swamp, bathroom, candy, snow, volcano, moon, kitchen, pirate ship,
  toy room, factory, clouds, haunted, desert, underwater, playground). Some have low gravity, wind,
  water drag, slippery ice or bouncy jelly floors. After a full tour the order is shuffled.

Everything is built and synthesized in code: no models, images or sound files. The voices come from a tiny formant
synthesizer, so they need no text-to-speech software.

**How it's put together:** the rules run on an invisible 2D plane: movement, hits, bots and hazards,
covered by `./build.sh check`. A 3D layer mirrors that plane with lighting, shadows and cartoon outlines.
It draws springy stick-men that ragdoll when knocked out, 3D hazards and themed scenery. You only move
left/right and jump, so it stays easy for little kids.

## Code map

* `src/main.gd`: round flow (intro → fight → finish → winner → next level), joining, camera shake and hit-stop
* `src/arena/scenarios.gd`: **all levels and themes** (add a level by appending to `all()`)
* `src/arena/arena.gd`: builds a level's gameplay plane and helps the bots
* `src/arena/platform.gd`, `src/arena/hazard.gd`: platform and hazard rules
* `src/fighter/fighter.gd`: movement, attacks and health; `bot.gd` is the CPU brain
* `src/view/`: the 3D look: `stage3d.gd` (lights, camera, platforms), `stickman.gd` (characters and ragdolls),
  `backdrop.gd` (themed scenery), `hazard_view.gd`, `thing_view.gd`, `fx3d.gd` (particles and comic words)
* `src/autoload/sfx.gd`: sound effects, voice and music synthesis; `controls.gd` handles keyboard and gamepads
