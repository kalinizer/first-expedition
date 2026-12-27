# AGENTS.md: rules for coding agents in this repository

## 1. Engine and checks
- Target: Godot 4.8 stable, Mobile renderer, typed GDScript.
- After every change, run both, in this order:
  ```
  godot --headless --path . --import
  godot --headless --path . --script res://tests/HeadlessSuite.gd
  ```
  Exit code 0 is required. The suite also fails on any engine error or warning.
- Skipping the import step after adding a `class_name` gives "Identifier not found" errors that are not real.

## 2. Operating rules
1. Inspect the actual repository before changing anything.
2. Never replace working systems because writing them from scratch is easier.
3. Never create placeholder implementations to satisfy tests.
4. Never modify acceptance tests to make an implementation pass.
5. Implement and verify one module at a time.
6. Report actual test output, and separate passed tests from unverified requirements.
7. Stop expansion when a vertical-slice requirement fails.
8. Never claim mobile performance from headless tests.

## 3. Scope: Prototype 0.1
- One settlement, eight beds, Floors 1 to 3, one boss, one Promotion trial, Synthesis, permadeath, Memorial Archive.
- Everything else sits behind `data/feature_gates.json`. Turning a gate on does not add content.

## 4. How the code is laid out
- `core/` is the whole game with no scene and no node. `GameSession` holds one account and every command. `core/GameState.gd` (autoload)
  wraps it: it saves after each command and feeds it real time.
- `ui/` and `render/` only read the session and call `GameState`. A rule in either folder is a bug.
- `EventBus` carries announcements outward. `core/` never calls a screen.
- `data/*.json` holds every cost, rate, name and line of event text. `data/names.json` holds the proper nouns.

## 5. Determinism
- All chance in `core/` comes from `DeterministicStream.derive(seed, TAG, index)`. Never call `randf()`, `randi()` or `hash()` in `core/`.
- A new kind of chance gets a new tag in `SeedManager.STREAMS`. Reusing a tag shifts every existing account.
- Anything that changes the outcome of a fight must be in `CombatSimulator.to_dict()`, `CombatUnit.FIELDS` or `HeroData.FIELDS`,
  or a reload will play out differently. `node7_save_time` checks this.

## 6. Shader trap
- `assets/sprites.png` stores palette numbers, not colours. Never mark that sampler `source_color`: the engine converts it from sRGB
  and every number then points at the wrong colour.
