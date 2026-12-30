<p align="center"><img src="assets/banner.png" alt="Nosee mods" width="100%"></p>

<h1 align="center">Nosee Flash to Pass</h1>

<p align="center"><b>Flash your headlights. Traffic reacts.</b><br>
A GTA VI mod that gives the fast lane some manners.</p>

<p align="center">
<img alt="Version 6.10" src="https://img.shields.io/badge/version-6.10-e286d2?style=for-the-badge">
<img alt="GTA VI 1.0.2.1" src="https://img.shields.io/badge/GTA_VI-1.0.2.1-9058c0?style=for-the-badge">
<img alt="VISE 0.6.2" src="https://img.shields.io/badge/VISE-0.6.2-6a3d9a?style=for-the-badge">
<img alt="ViceHook 0.28.1" src="https://img.shields.io/badge/ViceHook-0.28.1-6a3d9a?style=for-the-badge">
<img alt="Single player" src="https://img.shields.io/badge/single_player-only-32194c?style=for-the-badge">
</p>

<p align="center">
<a href="../../releases/latest"><b>Download</b></a> ·
<a href="#features">Features</a> ·
<a href="#installation">Installation</a> ·
<a href="#settings">Settings</a> ·
<a href="#faq">FAQ</a>
</p>

---

**Available for both VISE and ViceHook.** Each has its own zip in [Releases](../../releases/latest).

Stuck behind a slow car in the left lane? Press **B**, or **D-pad down** on a controller. Your headlights flash, the driver ahead notices, finds a gap on the right and lets you by. Not everyone is that polite.

[![Watch the video on YouTube](assets/video.jpg)](https://youtu.be/2olDespTWtw)

## Features

### Cars make way
- The car ahead moves over **to the right**, with a smooth lane change. It does not stop and it keeps its route.
- Right lane taken? It speeds up, passes the car beside it and takes the first gap.
- The faster you drive, the farther ahead you are noticed: up to 260 m. Above 72 km/h many drivers move over without a flash.
- On a single-lane road cars drift a little to the side.
- A driver who made room for you does not honk at you afterwards.

### Police have their own answer
- Some give two short bursts of the siren and move over. Others put lights and siren on to show you who they are.
- An officer who comes up fast behind you flashes, honks and turns the siren on.
- While you are wanted, or an officer is on a call, the mod leaves the police alone.

### Drivers have character
- Half of the sports and super car drivers floor it when you flash. If the road ahead is blocked, or you keep up, they give way.
- A few are stubborn or angry and try to outrun you first.
- Someone faster behind you flashes, then honks, then says something. Make room and they pass.
- Drivers stuck behind a slow car flash and honk at each other too.
- A car that cannot move over still answers with its lights or horn.

### People react as well
- Pedestrians on the road ahead step aside.
- Keep flashing at the same person and they answer with the game's own voice lines. What they say depends on your car.

## Screenshots

![Slow car ahead, flash, it moves over](assets/cars-make-way.jpg)

| | |
|---|---|
| ![They flash you too](assets/behind-you.jpg) | ![Drive faster, get noticed earlier](assets/at-speed.jpg) |
| ![Mission cars stay in their lane](assets/not-everyone.jpg) | ![Police, sports cars, pedestrians](assets/also.jpg) |

## Requirements

Install **one** of these two loaders:

| | Version | |
|---|---|---|
| GTA VI | **1.0.2.1** | The plugin uses memory addresses of this version. On any other version it does not work. |
| [VISE](https://github.com/letilav0/VISE) | **0.6.2** | Take the zip that ends in `-VISE`. |
| [ViceHook](https://github.com/0x000NULL/vicehook) | **0.28.1** or newer | Take the zip that ends in `-ViceHook`. |

## Installation

Take the zip for the loader you use from [Releases](../../releases/latest). Do not install both versions at the same time.

### With VISE

1. Install VISE.
2. Close the game.
3. Copy the `scripts` and `plugins` folders of the `-VISE` zip into the folder where VISE is installed.
4. Start the game, get into a car and press **B** (controller: D-pad down).

```text
your VISE folder
├─ plugins
│  └─ nosee_flash_to_pass.asi
└─ scripts
   ├─ nosee_flash_to_pass.luau
   └─ nosee_flash_to_pass
      └─ click.wav
```

### With ViceHook

1. Install ViceHook.
2. Close the game.
3. Open the `mods` folder where `ViceHook.dll` is. `ViceLuau.asi` must be there too. If it is not, copy it from the `bin` folder of the ViceHook zip.
4. Copy `nosee_flash_to_pass.asi` and the `scripts` folder of the `-ViceHook` zip into that `mods` folder.
5. Start the game, get into a car and press **B** (controller: D-pad down).

```text
mods
├─ nosee_flash_to_pass.asi
└─ scripts
   ├─ nosee_flash_to_pass.luau
   └─ nosee_flash_to_pass
      └─ click.wav
```

With ViceHook, mouse buttons cannot be used as keys.

**Uninstall:** close the game and delete these files.

## Settings

The mod works right away. To set it up in detail, install **[Nosee Mod Menu](https://github.com/NoseeMods/nosee-mod-menu)** ([download](https://github.com/NoseeMods/nosee-mod-menu/releases/latest)) and press **Delete** in the game. It has 37 settings for this mod:

| Page | What you can set |
|---|---|
| Flash to Pass | On or off, any key or controller button you like, reset to defaults |
| Making way | With or without a flash, from which speed, how far ahead, how many cars, how fast they change lanes |
| Drivers | Sports cars, stubborn and angry drivers, how long they race, whether drivers flash at each other |
| Behind you | Who flashes at you, how patient they are, horn and shouting |
| Police | Whether they answer, how often they show lights and siren |
| People | Stepping aside, talking back, the chance of a fight |
| Lights and sound | Number and length of the blinks, click sound |

Every part has its own switch, so you can turn off what you do not want: cars making way, racing drivers, drivers behind you, the police or the people on foot.

### Controllers

Xbox and PlayStation controllers work without any setup: plug it in and play. The mod reads them itself (DualSense and DualShock 4 by cable or Bluetooth too), so it does not depend on the launcher or the mod loader seeing the controller. On PlayStation the names are A = Cross, B = Circle, X = Square, Y = Triangle, LB / RB = L1 / R1, LT / RT = L2 / R2, LS / RS = L3 / R3.

### Change the keys without the menu

Open `scripts\nosee_flash_to_pass.luau` (on ViceHook it is in the `mods` folder) in Notepad, find **YOUR KEYS** at the top, change the text between the quotes, save and restart the game:

```lua
local KEY = "B"
local CONTROLLER = "DPAD_DOWN"
```

Two buttons together work too, for example `"LB+DPAD_DOWN"`. All names are listed right above those lines. The button also keeps its normal job in the game; D-pad down only shows the HUD for a moment.

## FAQ

**Does it touch my save?**
No. It does not read or write save files.

**Does it cost performance?**
In our test drives the script took about 0.05 to 0.2 ms per frame.

**A car did not move over. Why?**
It had no gap on the right, it was standing still, or it belongs to a mission. Mission cars are never moved.

**Cars flash back but never change lanes.**
Check that `nosee_flash_to_pass.asi` is in `plugins` (ViceHook: in `mods`) and that your game is version 1.0.2.1.

**Found a bug?**
Open an [issue](../../issues) with your game version, your VISE or ViceHook version and the `[flash_to_pass]` lines from `vise.log` or `ViceHook.log`.

## For developers

The plugin's source is [`source/nosee_flash_to_pass.cpp`](source/nosee_flash_to_pass.cpp). Build it with Visual Studio 2022 (x64) and the headers of the VISE SDK:

```bat
cl /std:c++20 /O2 /EHa /MT /LD /I<vise-sdk> nosee_flash_to_pass.cpp /Fe:nosee_flash_to_pass.asi /link user32.lib kernel32.lib
```

---

<p align="center"><sub>A fan-made mod. Not affiliated with or endorsed by Rockstar Games or Take-Two Interactive. You need your own copy of the game.<br>No game files are included.</sub></p>
