# Bloomville implementation progress

Work began on `codex/game-file-organization` at `7f19d16`. This branch already had the reorganized drawing and mini-game scripts. It did not contain the brief's newer tiny-door, town-sticker, or living-room interaction code. No new versions of those features were added.

## P0 — Relaxed play and grown-up settings

- Relaxed play pauses need decay and job need costs, keeps normal walking speed in the city, home, and mall, and keeps the happy job bonus available. The town clock and optional challenge timers still run.
- Grown-up settings are available from the title screen and the town help menu. The arithmetic gate accepts taps as well as keyboard input. Music and effects have separate toggles and share the existing master mute.
- Reduced motion quiets the title pan, town effects, and transitions. The browser also reads its reduced-motion preference at startup. Motion and online access are device settings, so loading a profile cannot replace them.
- Turning online access off closes active connections and keeps the current local save. It clears the remembered sign-in. Opening an existing cloud profile later loads its server copy through the usual profile flow.
- Older saves default to Challenge and retain their existing master mute, progress, and unknown root fields. The regression fixture is in `scripts/tests/fixtures/pre_settings_save.gd`.

## P1 — Home kitchen

- The Kitchen button at the player's own home opens a free worktop with a fridge, cupboard, counter, plate, blender, oven, and a spot to share food with the character.
- Tap a prop and a destination, or drag the prop. The three recipes make smoothies, sandwiches, and cake. Unmatched ingredients stay on the worktop, and sharing a lemon gives the character a silly face.
- Props save locally in bounded slots, travel with the player's save, and stay inside their kitchen in gameplay. Undo covers the latest move and can also restore a confirmed reset during the same visit.

## P2 — Character tray, portable teddy, and pet activities

- The character button opens a tray at the player's home and on the street. Each card shows the character's saved location and lets the player move them to Home or Street and take control.
- Play resumes the selected character at their saved location. Walking home or back outside also updates the tray. The existing character editor is available from the tray.
- Locations are saved separately from character appearance. Older saves start on the street, and deleting a character keeps the remaining locations paired with the right people.
- Players can pick up the teddy at home, carry it outside, and put it down. It stays with its carrier when players switch characters, and either a carrier or a resting spot survives save and reload. Deleting the carrier returns it to its last resting spot so it can still be picked up.
- At the player's home, **Groom pet** opens brushing and bathing for the active pet. Three strokes finish brushing. Bathing goes through wetting, soaping, rinsing, and drying. Both activities support swipes or buttons and save independent grooming days and a happiness boost. Existing pets can use them immediately.
- **Fetch** lets players throw a ball across their home and watch the active pet bring it back. The save records finished rounds and happiness for that pet. Older saves can play fetch as soon as they load.
- At home, **Fill bowl** serves food for free. The active pet comes over, eats, and gains happiness. A bowl that is still full and a finished meal both survive saving and reloading.

## Verification

| Check | Result |
|---|---|
| Baseline `godot --headless --fixed-fps 60 --path . -- --flow` | 243 passed |
| Updated `godot --headless --fixed-fps 60 --path . -- --flow` | 336 passed, including 93 focused feature checks |
| Focused `godot --headless --fixed-fps 60 --path . -- --flow=features` | 93 passed, including older saved pets, interrupted fetch and feeding, and reloading completed activities |
| Isolated local relay `--relay=24899` and `--proftest` | 12 profile checks passed |
| Isolated local relay `--relay=25599`, `--partyhost=ttt,net`, and `--partyjoin=net` with `--server=127.0.0.1:25599` | 12 two-player checks passed across host and guest |
| Windows compatibility renderer `--shot=home`, `--shot=kitchen`, `--shot=settings` | Captured before and after home views, the new settings, and landscape and portrait kitchen views. Rechecked the revised home action row at 960 × 540. |
| Windows compatibility renderer `--shot=character_tray` | Checked the tray layout and Home and Street buttons at 960 × 540. |
| Windows compatibility renderer `--shot=pet_brushing`, `--shot=pet_bath` | Checked the grooming panels and controls at 960 × 540. |
| Windows compatibility renderer `--shot=pet_fetch` | Checked the fetch prompt, ball, and cancel button at 960 × 540. |
| Windows compatibility renderer `--shot=pet_bowl` | Checked the bowl and Fill bowl button in the home at 960 × 540. |
| Windows compatibility renderer `--perf` at 960 × 540 | Average frame time before → after was 15.02 → 13.47 ms on the title, 61.31 → 59.32 ms standing in town, 100.06 → 93.21 ms walking, 97.19 → 93.17 ms at night, and 7.77 → 8.12 ms in a mini-game. This is one desktop comparison. |

Godot can emit an audio cleanup warning on shutdown. The tests above completed. Native iPad testing requires a device.

### Web build and offline reload

- `godot --headless --path . --export-release Web <local-output>/index.html` built with Godot 4.7.2's matching Web templates. The build ran on a loopback server with an isolated Chrome profile.
- The focused `/?flow=features` browser suite passed all 87 checks, including fetch with an existing pet and reloading its save within the same session. Godot logged IndexedDB sync warnings during the run.
- Separate Chrome restart checks verified that a completed fetch round, a filled food bowl, and a finished meal survived closing Chrome and reopening the same isolated profile. The older saved pets kept their earlier activities and the new happiness boosts.
- The full Web play-through reached 158 passing checks before the browser run timed out. The complete Windows headless play-through passed.
- Reloading with networking disabled returned `ERR_INTERNET_DISCONNECTED`. The branch's Web preset has no PWA service worker enabled, so offline reload is still pending. The build was tested locally.
