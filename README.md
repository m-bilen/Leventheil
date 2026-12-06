
https://github.com/user-attachments/assets/55de6048-1424-4048-8578-1070ea4bf27e
# Leventheil
A top-down 3D arena combat demo built in Godot 4, where **your weapon is also your weight**.

Thorns orbit your character. They make you strong, armored and slow. Every time you use them they are spent, and you get lighter and faster. To get them back you switch to your light Vine form and earn them by fighting.

**[Play it on itch.io](https://mbilen.itch.io/leventheil)** — web and Windows builds. A full run takes about 6–10 minutes.

## How it plays

- **Two forms (Q):** *Thorns* is heavy and armored: your dash spins the thorn ring through enemies, and jumping throws a thorn at the cursor. *Vines* is light and fast: Space lashes a vine that pulls enemies to you. Switching has a short lock, so it is a decision, not a reflex.
- **Weight:** thorn count sets your weight. Weight scales attack speed, dash speed and movement speed.
- **Traps:** thorns you throw plant themselves in the ground. Switch to Vines and they sprout into traps that root enemies. Rooted enemies take double damage.
- **Parry:** dash into a golem's open maw to parry it. Golems can only be killed by parries, but striking their sides or back harvests thorns.
- **Waves:** a short training run, three combat waves, and Zimbrok, a parry-only boss that gets faster and meaner with every parry. Dying restarts the current wave.

## Controls

| Action | Input |
| --- | --- |
| Move | WASD |
| Run | Shift |
| Strike | Left mouse |
| Dash / parry | Right mouse (toward the cursor when standing still) |
| Jump and throw / vine lash | Space |
| Switch form | Q |
| Pause | Esc |

## Architecture

- **Signal-driven skills:** skills are child nodes of the player that listen to its signals (`dash_started`, `jump_pressed`, `stance_toggled`...). The player script does not know any skill exists, so new skills are added without touching it.
- **Duck-typed hooks:** the player asks its children whether anything absorbs damage, enables parry or replaces the jump (`absorb_damage`, `enables_parry`, `replaces_jump`). Skills opt in by implementing the method.
- **Event bus:** an `Events` autoload carries game-wide signals (deaths, camera requests, HUD updates, waves, audio cues). No node reaches into another by path.
- **Audio autoload:** sounds react to events instead of being called from gameplay code. Music lives in the autoload, so it plays across scene reloads and ducks on death.
- **Enemy base class:** `EnemyBase` owns health, hit flash, death, root and pull states. The golem and the boss share one script; the boss is configured entirely through exported escalation values in its scene.
- **Single death path:** every kill goes through `die()`, so rewards and wave counting can never double-fire.
- **Web performance:** on the web build, shaft lights are replaced with shader light pools and sounds are played as plain samples, keeping the single-threaded build near 50 fps.

## Running the project

Built with **Godot 4.6**, Compatibility renderer.

The Mixamo animation files are not included in this repository for licensing reasons, so the project will not run as-is from a clone. They are expected under `romero/`.

## How this was made

I designed the game and wrote it over three months, with Claude (Anthropic) as a pair programmer: I made the design calls and typed the code myself, and Claude proposed implementations, wrote the shaders with me and helped debug. Sound effects come from the packs credited below plus my own foley recordings (player hurt, golem growl); Claude helped trim and edit them. The music is an existing track rearranged into a loop. The HUD icons and the game icon are hand-drawn by me in Inkscape.

## Credits

**Code and design:** Mehmet Bilen

**Character and animations:** [Mixamo](https://www.mixamo.com) (Adobe)

**Textures:** bark_brown_02 and forest_ground_06 from [Poly Haven](https://polyhaven.com), CC0

**Font:** IM FELL English by Igino Marini, SIL Open Font License

**Music:** "walk sand drone guitar synth soundscape cinematic" by szegvari ([Freesound](https://freesound.org)), CC0 — rearranged and looped; also used for the boss entrance

**Sound effects:**
- impactwood07, impactwood10, impactwood12, impactwood14, crack01 — Independent.nu, *35 Wooden Cracks/Hits/Destructions* ([OpenGameArt](https://opengameart.org/content/35-wooden-crackshitsdestructions)), CC0 — trimmed, layered
- sword.5 — [StarNinjas](https://opengameart.org/users/starninjas), *20 Sword Sound Effects* ([OpenGameArt](https://opengameart.org/content/20-sword-sound-effects-attacks-and-clashes)), CC0 — layered with impactwood12 for the parry
- swish-9 — artisticdude, *Swishes Sound Pack* ([OpenGameArt](https://opengameart.org/content/swishes-sound-pack)), CC0 — trimmed
- Rapid_sword_whoosh_w_scrape_sound — Artninja ([Freesound](https://freesound.org/s/726494/)), CC BY 4.0 — trimmed
- Player hurt and golem growl — own foley recordings

## After the demo

- A posture meter for the boss, so damage slowly builds toward a stagger alongside parries
- Story and lore for the forest and its mushrooms
- Custom character, enemy and environment art
