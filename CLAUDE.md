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
Autoloads: GameFeel, NoiseBus, SovereignAI, MissionStats, GameState (flags, trust, intel, codex, skill points), Localization (languages, fonts), DialogueManager, SaveSystem (user://save.json, also settings: language, help_language, difficulty). UI strings: data/ui_text.json.
Write all text in English in JSON/scenes; translations live in data/translations/*.csv (see "Adding a language").

**New dialogue** — add `data/dialogue/<name>.json`:
- `"style"`: `"earpiece"` (radio box, game keeps running) or `"conversation"` (pauses, can have choices).
- `"lines"`: list of `{ "speaker", "text" }`. Optional per line: `"id"` (jump target), `"goto"` (`"<id>"` or `"end"`), `"set_flags"` `{ "flag": true }`, `"trust"` `{ "Name": 10 }`, `"choices"` (2-4 of `{ "text", "goto", "set_flags", "trust" }`, conversation only).
- Optional `"explain_en"`, `"explain_te"`, `"explain_hi"`... (whole file, or per line): simple help shown by "Explain in my language" in the help language.
- Speaker colours/glitch: data/dialogue/speakers.json. Trigger it with a DialogueTrigger (scenes/props/dialogue_trigger.tscn, set `dialogue_file`, `one_shot`) or a Note (scenes/props/note.tscn).

**New puzzle** — add `data/puzzles/<name>.json`, place scenes/props/puzzle_station.tscn and set `puzzle_file`; connect its `solved` signal to a door's `unlock()`.
- Common: `"type"` (`cipher` | `keypad` | `forgery`), `"title"`, `"prompt"`, `"hints"` (3 strings Patch reads, each more helpful than the last), optional `"unlocks_codex"` (codex id), `"explain_<code>"` (help text with an example), `"tutorial"` (tutorial id; default: the cipher kind or the type).
- cipher: `"cipher": "caesar"` + `"shift"` + `"show_wheel"`, or `"vigenere"` + `"key"`; `"answer"` is the plain text (the encrypted text is generated).
- keypad: `"code"` (e.g. `"2719"`). forgery: `"document"`, `"fields"`: list of `{ "label", "value", "wrong", "reason" }` with exactly 2 `"wrong": true`.

**New codex or intel entry** — add to data/codex.json:
- `"codex"` list: `{ "id", "title", "text", "quiz": [ { "question", "options": [4 strings], "answer": <index 0-3> } ] }`. Unlock it from a puzzle (`"unlocks_codex"`) or an IntelPickup (`codex_id`).
- `"intel"` list: `{ "id", "title", "text" }`. Place scenes/props/intel_pickup.tscn and set `intel_id`.

**New tutorial** — add `data/tutorials/<id>.json` (`<id>` = `caesar`, `vigenere`, `keypad`, `forgery` or a puzzle's `"tutorial"`): `"order"`, `"title"`, `"steps"`. Step `"kind"`: `text`; `shift` (`"secret"` + `"shift"` or `"key"`, animated); `fill` (`"clues"` + `"code"`); `check` (`"fields"` as in forgery); `practice` (`"answer"`, `"hint"`, optional `"secret"`/`"clues"` to show); `pick` (`"fields"`, `"hint"`). Shown the first time a puzzle type is met; replay from Codex > Tutorials.

## Adding a language (no code changes)
1. Add a column to every CSV in data/translations/: the header is the language code (`ar`, `ta`, `bn`...); fill each row with the translation of column A (the English text, which is also the key). Fill the `_language_name` row with the language's own name. Empty cells fall back to English.
2. Put a font that covers the script in assets/fonts/ (.ttf/.otf, e.g. Noto Sans Arabic). Every font there is a fallback automatically.
3. Optional: add `"explain_<code>"` to puzzle and dialogue JSON files.
Right-to-left languages (Arabic, Hebrew, Urdu...) mirror menus automatically; cipher letters, the wheel and the keypad stay left-to-right. If you change English text in a JSON file or scene, change column A of the CSV row too, or that line falls back to English. Save CSVs as UTF-8 ("CSV UTF-8" in Excel).
