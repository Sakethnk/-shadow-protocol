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
| walk (hold, silent) | Ctrl | Left stick click (L3) |
| aim (hold) | U, Right mouse button | LT |
| fire | I, Left mouse button | RT |
| aim direction | Mouse, or W/S and Up/Down to tilt when aiming with U (aim_raise/aim_lower) | Right stick (aim_left/right/up/down) |
| reload | R | — (empty clip auto-reloads on fire) |
| weapon_1 / 2 / 3 | 1 / 2 / 3 | — |
| weapon_prev / weapon_next | — | D-pad left / D-pad right |
