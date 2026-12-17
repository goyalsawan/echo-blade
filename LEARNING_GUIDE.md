# Echo Blade — Complete Learning & Reference Guide

This guide covers every concept, term, architecture pattern, and monetization/export detail used to build **Echo Blade** in **Godot 4 (GDScript)** for **Android** and **macOS**.

---

## 1. Project Structure

```
EchoSlash/
├── project.godot          # Engine config, viewport, input map, autoloads
├── export_presets.cfg     # Android .aab export configuration
├── icon.svg               # App icon
├── assets/
│   └── hit_flash.gdshader # GLSL-like 2D shader for white hit-flash
├── scenes/
│   ├── main.tscn          # Arena, Camera2D, Walls, Player, UI, containers
│   ├── player.tscn        # Player CharacterBody2D + SlashHitbox
│   ├── ghost.tscn         # Echo clone Node2D + SlashHitbox
│   ├── enemy.tscn         # Enemy CharacterBody2D + DamageArea
│   ├── ui.tscn            # HUD, Virtual Joystick, Slash button, Game Over
│   └── death_particles.tscn # One-shot CPUParticles2D burst
└── scripts/
    ├── main.gd            # 10s loop timer, wave spawner, screen shake
    ├── player.gd          # Movement, slash, frame recording, HP
    ├── ghost.gd           # Frame-by-frame playback of past loops
    ├── enemy.gd           # Chases player, takes damage, emits died
    ├── ui.gd              # Connects HUD & buttons
    ├── virtual_joystick.gd# Custom touch/mouse drag joystick
    ├── death_particles.gd # Auto-frees particle burst when finished
    ├── save_manager.gd    # Autoload: JSON save/load in user://save.json
    ├── sfx_manager.gd     # Autoload: Procedural audio via AudioStreamGenerator
    └── monetization_manager.gd # Autoload: AdMob + Google Play Billing
```

---

## 2. Core Godot 4 Concepts Used

### Autoloads (Singletons)
Registered in `project.godot` under `[autoload]`. An Autoload is loaded once when the game starts and stays alive across scene changes, accessible globally by name:
- `SaveManager` — handles persistent JSON data (`high_score`, `coins`, `ads_removed`).
- `SfxManager` — plays synthesized sound effects from anywhere.
- `MonetizationManager` — manages Rewarded Ads and In-App Purchases.

### Signals
Godot's event system for decoupled communication. Instead of nodes directly reaching into each other's internals, a node emits a signal and other nodes connect to it:
- `player.hp_changed(current_hp, max_hp)` → updates HUD and triggers screen shake.
- `player.died` → triggers Game Over in `main.gd`.
- `enemy.died(pos)` → increments score, awards coins, spawns particles at `pos`.
- `MonetizationManager.rewarded_ad_completed` → grants `+1 Extra Ghost` on next run.

### Physics Frames (`_physics_process(delta)`)
Runs at a fixed tick rate (default **60 Hz**, i.e., 60 times per second). Using `_physics_process` instead of `_process` ensures movement, collision, and **Ghost frame recording/playback** stay deterministic regardless of screen refresh rate.

### Collision Layers & Masks
- **Layer 1:** Player
- **Layer 2:** Enemies
- **Layer 4 (bit 3):** Arena Walls (`StaticBody2D`)
- `SlashHitbox` (`Area2D`) has `collision_layer = 0` and `collision_mask = 2` so it only detects Enemies.

---

## 3. The 10-Second Ghost Loop Mechanic

1. **Recording (`player.gd`):** Every physics frame, `player.gd` appends a Dictionary to `recorded_frames`:
   ```gdscript
   recorded_frames.append({
       "pos": global_position,
       "rot": rotation,
       "slashing": is_slashing
   })
   ```
   At 60 Hz, a 10-second loop records ~600 frames.
2. **Loop Reset (`main.gd`):** When `loop_time_left <= 0.0`:
   - `player.get_recorded_frames()` duplicates the array.
   - A new `Ghost` instance is spawned and given that array via `ghost.setup(recorded)`.
   - All existing ghosts call `reset_loop()` (`frame_idx = 0`) so the entire squad replays in sync.
   - The player is reset to `ARENA_CENTER` `(360, 640)`, `recorded_frames` is cleared, `wave` increments, and a new wave of `3 + wave * 2` enemies spawns.
3. **Playback (`ghost.gd`):** Each physics frame, the ghost reads `frames[frame_idx]`, updates its `global_position`, `rotation`, and `SlashHitbox.monitoring`. It tracks `_hit_this_slash` so each recorded slash hits an enemy once.

---

## 4. Game Feel & Procedural Assets (Zero External Files)

- **Hit-Flash Shader (`assets/hit_flash.gdshader`):** A `canvas_item` fragment shader with a `flash_amount` uniform (`0.0` to `1.0`) that mixes the polygon's color with pure white when the player takes damage, tweened back to `0.0` over `0.16s`.
- **Screen Shake (`main.gd`):** `Camera2D.offset` is randomized within `[-_shake_strength, +_shake_strength]` and decays smoothly every physics frame.
- **Death Particles (`death_particles.tscn`):** `CPUParticles2D` with `one_shot = true` and `explosiveness = 1.0`. Connects `finished.connect(queue_free)` to clean itself up.
- **Procedural SFX (`sfx_manager.gd`):** Uses `AudioStreamGenerator` and `AudioStreamGeneratorPlayback` to synthesize sine-wave frequency sweeps in real time (`22050 Hz`), avoiding the need for `.wav`/`.ogg` files.

---

## 5. Offline Persistence (`user://save.json`)

- `user://` is Godot's cross-platform writable user data directory:
  - **macOS:** `~/Library/Application Support/Godot/app_userdata/Echo Blade/save.json`
  - **Android:** Internal app storage (`/data/data/com.echoblade.game/files/save.json`)
- `SaveManager` reads and writes JSON using `FileAccess` and `JSON.stringify()` / `JSON.parse_string()`.

---

## 6. Mobile Monetization Terms & Flow

### AdMob & Rewarded Ads
- **Google AdMob:** Google's mobile advertising SDK for Android/iOS.
- **Rewarded Ad:** An opt-in, full-screen video ad (15–30s) that the player *chooses* to watch in exchange for an in-game reward (in Echo Blade: **+1 Extra Ghost** for the next run).
- **Test Ad Unit ID:** `ca-app-pub-3940256099942544/5224354917` is Google's official test Rewarded Ad ID.
- **Invalid Traffic / Self-Clicking Policy:** AdMob strictly forbids clicking or watching your own *live* production ads during development or testing. Doing so triggers invalid traffic flags and can result in ad serving suspension or a permanent account ban. Always use **Test Ad IDs** until final release.

### Google Play Billing & IAP
- **IAP (In-App Purchase):** Digital goods sold inside an app through Google Play.
- **SKU (Stock Keeping Unit):** The unique product ID configured in Google Play Console (e.g., `"remove_ads"`).
- **Non-Consumable IAP:** A 1-time purchase that permanently unlocks a feature (like **Remove Ads**). `SaveManager.ads_removed` persists this locally, and on Android `GodotGooglePlayBilling` handles the Play Store checkout.

---

## 7. Android `.aab` Export & Google Play Closed Testing

Configured in `export_presets.cfg`:
- **AAB (Android App Bundle, `export_format=1`):** The required upload format for Google Play Store (replaces legacy `.apk` for store distribution). Google Play uses the `.aab` to generate optimized APKs per user device.
- **Package Unique Name (`com.echoblade.game`):** Reverse-domain identifier that uniquely identifies your app on Google Play.
- **Architectures (`arm64-v8a`, `armeabi-v7a`):** 64-bit and 32-bit ARM CPUs used by Android phones.
- **SDK Versions:** `min_sdk="24"` (Android 7.0+) and `target_sdk="34"` (Android 14, required by Google Play).
- **Permissions:**
  - `INTERNET` & `ACCESS_NETWORK_STATE` (required for AdMob & Play Billing).
  - `com.android.vending.BILLING` (required for Google Play In-App Purchases).
