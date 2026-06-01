# Toybox Rally

Toybox Rally is a Godot 4 arcade kart-racing prototype with a toybox visual theme, racer selection, garage customization, AI opponents, item pickups, and touch-friendly controls.

## Features

- Arcade kart racing with auto-acceleration
- Garage flow for selecting racers and karts
- Multiple track themes and difficulty settings
- AI karts, boost pads, coins, and item usage
- Touch controls for mobile-friendly play
- Procedural placeholder art and generated audio for rapid prototyping
- Android export preset included for device testing

## Requirements

- Godot `4.6` or newer
- Jolt Physics support enabled in Godot 4

## Install

1. Clone this repository:

```sh
git clone https://github.com/Usama-Afzal-SQA/Toybox-Rally.git
cd Toybox-Rally
```

2. Open the project in Godot:

- Launch Godot
- Choose `Import`
- Select the `project.godot` file in this folder

## Run

Run the project from the Godot editor, or from the command line:

```sh
godot --path .
```

If you want to jump directly into the race scene:

```sh
godot --path . --scene res://scenes/race/race_scene.tscn
```

## Controls

- Auto-accelerate is enabled by default
- Touch steering: swipe left or right on the race screen
- Steer left/right: `A` / `D` or `Left` / `Right`
- Brake: `S` or `Down`
- Drift: `Space` or `Shift`
- Use item: `E` or `Enter`
- Pause: `Esc` or `P`
- Debug reset: `R`
- Debug boost: `B`

## Project Structure

- `project.godot` — Godot project entry
- `scenes/` — menu, splash, race, garage, track, UI, vehicle, and item scenes
- `scripts/` — gameplay, race logic, AI, UI, resources, and core systems
- `resources/` — racer, kart, track, item, and tuning data
- `assets/` — generated visuals, characters, decals, and other art assets

## Build Notes

- Main scene: `res://scenes/splash/splash_screen.tscn`
- Renderer: Godot Mobile renderer
- Physics engine: Jolt Physics
- Race options: 3 track themes and 3 difficulty levels
- Android export preset: `Android Debug` in `export_presets.cfg`

If Android export does not work immediately, install the matching Godot export templates first.
