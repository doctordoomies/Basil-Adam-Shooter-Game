# Breakwater

An offline 5v5 first-person Search & Destroy game for the Basil-Adam-Shooter-Game project. You have four AI teammates and five opponents. One round, one life. The first team to four rounds wins.

![First-person view at Port Azure](docs/spawn.jpg)

## Play

### Fedora Linux

Download **Breakwater-Linux.tar.gz** and extract it. Open the **Breakwater** folder and run **Play.sh**. The launcher selects the native ARM64 build on Fedora Asahi Remix, or x86-64 on Intel and AMD machines. Both include the engine and game data. You can also launch from a terminal.

```sh
cd ~/Downloads
tar -xzf Breakwater-Linux.tar.gz
./Breakwater/Play.sh
```

Keep the launcher and the `bin` folder together when moving the game. To try native Wayland, run `./Breakwater/Play.sh --display-driver wayland` in the same directory.

### Windows and macOS

Run **Breakwater.exe** on 64-bit Windows, or extract **Breakwater-macOS.zip** and open **Breakwater.app** on an Apple silicon or Intel Mac. The game runs locally with a keyboard and mouse. It has no accounts, server, or online matchmaking.

The first buy phase waits for you. Press **B** to open the shop, then **Enter** to deploy. Moving also starts the round. Later buy phases last 25 seconds. You start with a Corsair rifle, a Cove sidearm, and 3,800 credits.

- Attackers can plant inside either marked circle. Stand still and hold **E** for three seconds. Guard the charge for 40 seconds.
- Defenders can win by running out the 100-second clock or by holding **E** near an armed charge for five seconds.
- Eliminate the other squad to win. Once a charge is armed, defenders still have to defuse it even if the attackers are all out.
- Carry the charge yourself, pass it to a nearby teammate with **G**, or walk over a dropped charge to recover it. The teams switch sides and reset their loadouts after round three.

| Control | Action |
| --- | --- |
| WASD, Shift, Ctrl, Space | Move, sprint, crouch, jump |
| Mouse, left button, right button | Look, shoot, aim down sights |
| 1, 2, scroll wheel, R | Primary, sidearm, swap, reload |
| B, Enter | Shop during buy phase, deploy |
| E, G | Hold to plant or defuse, pass the charge |
| Q, C, X | Smoke, radar pulse, med kit if purchased |
| Tab, M | Hold for scoreboard, toggle tactical map |
| Left button after death | Spectate the next living teammate |
| Esc, F11 | Close panel or pause, toggle fullscreen |

Press **Esc** to change sensitivity, volume, or graphics quality. Low lowers internal 3D resolution, disables multisampling and shortens shadow distance. Preferences are saved locally.

## Armory

![Buy phase with weapon stats and refunds](docs/store.jpg)

Left-click to buy or swap. Right-click an item bought this round to restore your previous equipment and recover the credits. Surviving preserves your guns and remaining shield points. An elimination earns 250 credits, a plant earns the attacking player 350, and round rewards are 3,100 for a win and 2,400 for a loss.

## Bot tuning

All nine bots use the same **55/100** setting in [brain.gd](src/brain.gd). This value controls reaction delay, memory, and accuracy. Distance, movement, crouching, cover and smoke also matter. Bots fire two to four shots per burst with deliberate pauses, deal 16 to 22 damage per hit, and reload. Several enemies can focus on one player.

## Build and test

Open [project.godot](project.godot) with the standard Godot 4.8 stable editor and press F5. All gameplay code is GDScript. Map geometry, operators, weapons, UI icons and sounds are generated locally. No add-ons or downloads are required while playing.

Install the matching Godot 4.8 export templates to produce the desktop builds. Run from the project root with Godot on your PATH.

```sh
godot --headless --import
godot --headless --script tests/rules.gd
godot --headless --script tests/simulate.gd
mkdir -p ../build
godot --headless --export-release "Windows Desktop" ../build/Breakwater.exe
godot --headless --export-release "macOS" ../build/Breakwater-macOS.zip
bash packaging/linux/build.sh ../build
```

The first suite checks game rules, navigation, purchases, combat and 100 seeded duels. The simulation plays out ten unattended rounds. For input tests and screenshots, use a graphical display and run `godot --fixed-fps 60 --resolution 1440x810 --script tests/screens.gd`. Screenshots go in the adjacent build directory. Add `-- --docs` to also refresh the two images above.

The Windows preset embeds the game pack in the executable. The Mac preset produces a universal, ad hoc signed app. These builds lack commercial publisher signing and Apple notarization, so an operating system may display a verification warning.

## Project layout

- [Match rules](src/match.gd) and [bot behavior](src/brain.gd) run independently of rendering.
- [Arena](src/arena.gd) provides the shared layout for pathfinding, collision, sight checks and the radar.
- [Port Azure](src/port.gd), [operators](src/operative.gd), and [first-person weapons](src/weapon.gd) use batched geometry.
- [Equipment](src/gear.gd), [HUD](src/hud.gd) and [sound](src/sound.gd) hold the balancing table and presentation.

Godot Engine, Barlow Condensed and DM Sans notices are in [THIRD_PARTY.txt](THIRD_PARTY.txt).
