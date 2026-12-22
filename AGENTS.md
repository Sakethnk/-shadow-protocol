# Shadow Protocol
2D side-scrolling spy action game in Godot 4.8. Hero: Agent Hunt (male).
Villain: SOVEREIGN, a rogue AI that sees through cameras and drones.
Gameplay: close combat, stealth, gadgets, code puzzles and diplomacy choices.

## Rules
- GDScript only, with static typing.
- One script per scene; keep scripts short. Exceptions: state machines, where the state machine and each state get their own script inside the scene; and small reusable components (e.g. Hitbox, Hurtbox in scripts/combat/), which keep their own script wherever they are used.
- Use signals between nodes, not long get_node paths.
- Player and enemies use state machines, one script per state.
- Folders: scenes/, scripts/, assets/, data/
- Collision layers: 1 world, 2 player, 3 enemies, 4 player hitbox, 5 enemy hitbox, 6 interactables.
- Put tunable numbers in @export variables.
- After each change, tell me exactly what to test in Godot.
- Never delete files without asking me first.

## Input actions (defined in project.godot)
| Action | Keyboard | Gamepad (Xbox layout) |
|---|---|---|
| move_left | A | Left stick left |
| move_right | D | Left stick right |
| jump | Space | A |
| crouch | S | Left stick down, D-pad down |
| light_attack | J | X |
| heavy_attack | K | Y |
| block | L | LB |
| dodge | Shift | B |
| interact | E | D-pad up |
| gadget | Q | RB |
| pause | Esc | Start |
| explain ("Explain in my language") | H | Back / View |
| walk (hold, silent) | Ctrl | Left stick click (L3) |
| aim (hold) | U, Right mouse button | LT |
| fire | I, Left mouse button | RT |
| aim direction | Mouse, or W/S and Up/Down to tilt when aiming with U (aim_raise/aim_lower) | Right stick (aim_left/right/up/down) |
| reload | R | — (empty clip auto-reloads on fire) |
| weapon_1 / 2 / 3 | 1 / 2 / 3 | — |
| weapon_prev / weapon_next | — | D-pad left / D-pad right |

## Systems (all text lives in data/, edit JSON — no code needed)
Autoloads: GameFeel, NoiseBus, SovereignAI, MissionStats (time, detections, takedowns), GameState (flags, trust, intel, codex, skill points, gadget charges), Localization (languages, fonts), DialogueManager, SaveSystem (user://save.json, also settings: language, help_language, difficulty), MissionFlow (current mission, objectives). The game starts at the main menu (scenes/ui/main_menu.tscn). UI strings: data/ui_text.json.
Write all text in English in JSON/scenes; translations live in data/translations/*.csv (see "Adding a language").

**New dialogue** — add `data/dialogue/<name>.json`:
- `"style"`: `"earpiece"` (radio box, game keeps running) or `"conversation"` (pauses, can have choices).
- `"lines"`: list of `{ "speaker", "text" }`. Optional per line: `"id"` (jump target), `"goto"` (`"<id>"` or `"end"`), `"set_flags"` `{ "flag": true }`, `"trust"` `{ "Name": 10 }`, `"choices"` (2-4 of `{ "text", "goto", "set_flags", "trust" }`, conversation only).
- Optional `"explain_en"`, `"explain_te"`, `"explain_hi"`... (whole file, or per line): simple help shown by "Explain in my language" in the help language.
- Speaker colours/glitch: data/dialogue/speakers.json. Trigger it with a DialogueTrigger (scenes/props/dialogue_trigger.tscn, set `dialogue_file`, `one_shot`) or a Note (scenes/props/note.tscn).

**New puzzle** — add `data/puzzles/<name>.json`, place scenes/props/puzzle_station.tscn and set `puzzle_file`; connect its `solved` signal to a door's `unlock()`.
- Common: `"type"` (`cipher` | `keypad` | `forgery`), `"title"`, `"prompt"`, `"hints"` (3 strings Patch reads, each more helpful than the last), optional `"unlocks_codex"` (codex id), `"explain_<code>"` (help text with an example), `"tutorial"` (tutorial id; default: the cipher kind or the type).
- cipher: `"cipher": "caesar"` + `"shift"` + `"show_wheel"`, or `"vigenere"` + `"key"`, or `"substitution"` + `"key"` (26 letters: the secret letter for A, B, C...) + optional `"requires_intel"` (intel id of the key sheet; letters show "?" until it is picked up); `"answer"` is the plain text (the encrypted text is generated).
- keypad: `"code"` (e.g. `"2719"`). forgery: `"document"`, `"fields"`: list of `{ "label", "value", "wrong", "reason" }` with exactly 2 `"wrong": true`.

**New codex or intel entry** — add to data/codex.json:
- `"codex"` list: `{ "id", "title", "text", "quiz": [ { "question", "options": [4 strings], "answer": <index 0-3> } ] }`. Unlock it from a puzzle (`"unlocks_codex"`) or an IntelPickup (`codex_id`).
- `"intel"` list: `{ "id", "title", "text" }`. Place scenes/props/intel_pickup.tscn and set `intel_id`.

**New tutorial** — add `data/tutorials/<id>.json` (`<id>` = `caesar`, `vigenere`, `keypad`, `forgery` or a puzzle's `"tutorial"`): `"order"`, `"title"`, `"steps"`. Step `"kind"`: `text`; `shift` (`"secret"` + `"shift"` or `"key"`, animated); `fill` (`"clues"` + `"code"`); `substitute` (`"secret"` + `"alphabet"`, animated key sheet); `check` (`"fields"` as in forgery); `practice` (`"answer"`, `"hint"`, optional `"secret"`/`"clues"` to show); `pick` (`"fields"`, `"hint"`). Shown the first time a puzzle type is met; replay from Codex > Tutorials.

**New mission** — add `data/missions/<id>.json`: `"id"`, `"order"` (menu position), `"number"`, `"name"`, `"city"`, `"time"`, `"summary"`, `"goal"`, `"scene"`, `"flag_prefix"` (flags cleared on a fresh start), `"par_time"` (seconds, for the rating), `"unlocked_by_default"`, `"start_gadgets"` `{ "noise_coin": 5 }`, `"intel"` (ids counted on the rating screen), `"objectives"`: list of `{ "id", "text" }` in order. It appears in the main menu automatically.
- In the level: the level script calls `MissionFlow.start(id, fresh)` and `MissionFlow.advance_to("<objective id>")`; or place scenes/props/objective_trigger.tscn (set `objective_id`, `size`). The HUD arrow points at a Marker2D with scripts/components/objective_target.gd (`objective_id`).
- End: scenes/props/mission_exit.tscn (`mission_id`, `rating_scene` = scenes/ui/mission_rating.tscn, `return_scene`, `complete_on_touch`; or call `complete()` from code) shows the rating (S/A/B/C), then the debrief quiz.
- Start screen: scenes/ui/mission_start.tscn. Pause menu has "Main menu".

**Level pieces** (scenes/props/ unless noted):
- grapple_point.tscn: put the hook at the ledge's top corner; `anchor_offset` = where Hunt lands (negative x if the ledge is to the left). Hunt grapples with E (interact) on the ground or in the air.
- ghost_room.tscn: `room_id`, `size`, `exit_side`, `skill_points`; cross it unseen to earn the points.
- dock_light.tscn: flickering lamp; `get_tree().call_group("dock_lights", "set_alarm", true)` turns them red.
- scripts/components/generated_sound.gd on an AudioStreamPlayer: `kind` WAVES/RAIN/SIREN placeholder sound, or plays `sound_file` once that file exists.
- Noise coin gadget: Q throws it (charges in GameState.gadget_charges); guards and cameras with `hearing_radius` > 0 turn toward the noise.
- Enemies: scenes/enemies/brute.tscn (100 HP, no takedown, ignores light stagger via `stagger_threshold`, `back_damage_multiplier` 2). Boss: scenes/levels/parts/crane_arena.tscn holds Viktor Kade (scenes/enemies/boss_kade.tscn, states in scripts/enemies/boss_states/) and his boss bar; phase thresholds, damage multipliers and attack timings are @export values.

## Adding a language (no code changes)
1. Add a column to every CSV in data/translations/: the header is the language code (`ar`, `ta`, `bn`...); fill each row with the translation of column A (the English text, which is also the key). Fill the `_language_name` row with the language's own name. Empty cells fall back to English.
2. Put a font that covers the script in assets/fonts/ (.ttf/.otf, e.g. Noto Sans Arabic). Every font there is a fallback automatically.
3. Optional: add `"explain_<code>"` to puzzle and dialogue JSON files.
Right-to-left languages (Arabic, Hebrew, Urdu...) mirror menus automatically; cipher letters, the wheel and the keypad stay left-to-right. If you change English text in a JSON file or scene, change column A of the CSV row too, or that line falls back to English. Save CSVs as UTF-8 ("CSV UTF-8" in Excel).
