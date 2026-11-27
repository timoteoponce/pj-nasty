# PJ-Nasty

A wobbly 2.5D stick-man party brawler for kids (ages 3–15). Floppy big-headed stick-men **slap**,
**barf**, **fart** and **scream** ("BRO!", "FAH!", "DUDE!", "BARF!"...) at each other in lit 3D levels. Last one standing wins a crown,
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
| `./build.sh check` | Headless smoke test: audio, every level, full rounds, a player joining |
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
| Barf 🤮 | `E` | `.` | `Y` / Triangle |
| Fart 💨 (also a rocket boost!) | `S` | `↓` | `B` / Circle |
| Scream 📢 | `Q` | `/` | `L1` / `R1` / triggers |
| Drop through a platform | `S` + `W` | `↓` + `↑` | D-pad down + `A` |

Up to 6 players (2 on the keyboard, the rest on gamepads). Leave a controller alone for 2 minutes
and a bot takes that character back. `F11` toggles fullscreen, `F5` skips the level, `Esc` twice quits.

## How it plays

* **Body colour is health**: green → yellow → orange → red. 12 hits and you're out (you become a
  little ghost). The top bar also shows everyone's health, crowns and players.
* **Holes, goo, lava and water** are an instant out. Spikes, spinners, boxing gloves, crushers, zappers,
  cannons and things falling from the sky hurt you. Trampolines, fans, bumpers, ice, conveyor belts and
  moving platforms just make things wild.
* **Falling prizes** (on parachutes) power up a move for 10 seconds: Giant Slap, Mega Barf, Super Fart,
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
