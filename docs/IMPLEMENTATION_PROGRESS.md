# Bloomville implementation progress

See the [Bloomville roadmap](ROADMAP.md) for planned phases and their first playable updates.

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
- Roadmap Run 1 adds a separate water bowl and makes the existing Pet bed interactive. The active pet can drink for a small happiness boost or settle into the bed while the room dims. The save keeps the water bowl and each pet's bedtime state.

## Roadmap Phases 1 and 2 — Pet practice and home play

- Pets practice sit, spin, and high five through the home grooming menu. Learned tricks, one favorite trick, and up to three accessory and spots presets save for each pet.
- **Rooms** opens the living room, bedroom, bathroom, and backyard. Players can change room colors, lights, and decorations, use curtains, toss cushions, or ring a chime. The selected room and settings save as they play.
- The living room supports a cushion and blanket fort, a birthday table with candles, and invited characters from the player's roster. The backyard has three slots for hoops, tunnels, and ramps, and saves completed courses for the active pet.
- The toy shelf introduces a picnic basket, toy train, and backpack. These toys can be carried between home and town, handed to another character at home, and saved with their carrier or resting spot.

## Roadmap Phase 3 — Places to go around town

- Five Downtown front doors and map entries open the Bakery, Grocery, Salon, Art and Music Studio, and Daycare. The Bakery lets players frost, decorate, display, and box cakes. The Grocery has aisles, a cart, and checkout steps for weighing produce, scanning, and bagging.
- Players can try hairstyles and colors, wash and dry hair in the Salon, and restore or keep the look. At the studio, players stamp their collage and record and loop up to twelve instrument taps. Daycare lets saved characters try snacks, stories, dress-up, and naps.
- The Park has swings, a slide, a sandbox, and bubbles. The Farm Garden has three plots for flowers, carrots, and tomatoes. Crops grow through watering and keep their progress between visits. The existing Park games and Farm jobs still use the same menus.
- Mimi, Otto, Juno, and Leo each have an errand available from **Story** during a visit. The game saves the item you found and whether you returned it.

## Roadmap Phase 4 — Discovery and imagination

- Three tiny doors and three stickers appear near town landmarks. Discovered Bloomies can be offered three kinds of food and three habitat choices. The scrapbook links to the Discovery book and an album of up to twelve snapshots of your pretend scenes.
- Weather play adds rain, snow, puddles, a snow creature, and fireflies. The town's visual daylight setting leaves the in-game clock and daily goals alone. Imagination mode lets players try scene props, character outfits, and lighting and save the result.

## Roadmap Phase 5 — Vehicles and adventures

- The Town Map opens seven outings. The car wash lets players wash, paint, and drive a car, and the train station has buildable track, junctions, travel, and a delivery. The remaining outings have a dinosaur display, a campsite, moon rocks, a shell reef, and a robot workshop with a portal to the Moonberry room.
- Outing projects and collections survive reloading. Players can return to the street or home from every outing.

## Roadmap Phase 6 — Playing together

- The existing code-based rooms offer cake decorating, fort building, a scavenger hunt, and home and birthday visits. Both players see the host's shared project and existing fixed emotes. Visits show a read-only view of the host's furniture and colors. The shared objects live in the session, separately from each player's home and coins.

## Roadmap Run 9 — Offline play and saves

- The Web export warms the game package and page in its service-worker cache. Save tools reports when offline startup is ready and offers an update reload when Godot has a newer build waiting.
- Local save files are replaced only after a complete write. The browser also keeps a synchronous copy to cover the delay before its virtual filesystem flushes to IndexedDB.
- Grown-ups can save and restore a checked backup file and undo a restore via the previous progress copy. Cloud writes compare revisions so a stale device cannot silently overwrite a newer server save. Choosing a copy preserves the other one for local recovery.

## Verification

| Check | Result |
|---|---|
| Baseline `godot --headless --fixed-fps 60 --path . -- --flow` | 243 passed |
| Updated `godot --headless --fixed-fps 60 --path . -- --flow` | 389 passed, including 146 focused feature checks |
| Focused `godot --headless --fixed-fps 60 --path . -- --flow=saves` | 7 passed, including invalid backups, confirmation, restore, and recovery |
| Isolated relay with `--proftest` and `--saveconflicts` | 18 checks passed across the existing profile workflow, both conflict choices, and signing back in after offline changes |
| Isolated relay with a host and guest for each of the five shared activities | 66 passed, including agreement on the project and emotes, preservation of each home and coin balance, and closing a visit when the friend left |
| Isolated local relay `--relay=24899` and `--proftest` | 12 profile checks passed |
| Isolated local relay `--relay=25599`, `--partyhost=ttt,net`, and `--partyjoin=net` with `--server=127.0.0.1:25599` | 12 two-player checks passed across host and guest |
| Windows compatibility renderer `--shot=home`, `--shot=kitchen`, `--shot=settings` | Captured before and after home views, the new settings, and landscape and portrait kitchen views. Rechecked the revised home action row at 960 × 540. |
| Windows compatibility renderer `--shot=character_tray` | Checked the tray layout and Home and Street buttons at 960 × 540. |
| Windows compatibility renderer `--shot=pet_brushing`, `--shot=pet_bath` | Checked the grooming panels and controls at 960 × 540. |
| Windows compatibility renderer `--shot=pet_fetch` | Checked the fetch prompt, ball, and cancel button at 960 × 540. |
| Windows compatibility renderer `--shot=pet_bowl` | Checked the bowl and Fill bowl button in the home at 960 × 540. |
| Windows compatibility renderer `--shot=pet_bedtime` | Checked the dimmed room, sleeping pet, and wake button at 960 × 540. |
| Windows compatibility renderer `--shot=pet_tricks`, `--shot=home_backyard` | Checked trick controls, room navigation, and the backyard course layout at 960 × 540. |
| Windows compatibility renderer `--shot=town_bakery` and other `town_*` panels | Captured the new town interiors, playground, and garden at 1024 × 768. |
| Windows compatibility renderer `--shot=discovery_scene`, `--shot=adventure_train` | Checked the Imagination controls and train track at 960 × 540. |
| Windows compatibility renderer `--perf` at 960 × 540 | Average frame time before → after was 15.02 → 13.47 ms on the title, 61.31 → 59.32 ms standing in town, 100.06 → 93.21 ms walking, 97.19 → 93.17 ms at night, and 7.77 → 8.12 ms in a mini-game. This is one desktop comparison. |

Godot can emit an audio cleanup warning on shutdown. The tests above completed. Native iPad testing requires a device.

### Web build and offline reload

- `godot --headless --path . --export-release Web <local-output>/index.html` built with Godot 4.7.2's matching Web templates. The build ran on a loopback server with an isolated Chrome profile.
- At 1024 × 768 with touch emulation, all 20 Phase 3 checks passed, including a direct touchscreen event on the collage board. The wider suite recorded a kitchen reopen failure and a missing close button afterward. Godot also logged IndexedDB sync warnings.
- At 960 × 540, all 132 focused Chrome checks passed, including the kitchen reopen check. A filesystem warning and a JavaScript exception appeared after `FLOW DONE`.
- The separate `/?flow=outings` Chrome suite passed all seven discovery and outing checks.
- Separate Chrome restart checks verified that a completed fetch round, a filled food bowl, and a finished meal survived closing Chrome and reopening the same isolated profile. The older saved pets kept their earlier activities and the new happiness boosts.
- The full Web play-through reached 158 passing checks before the browser run timed out. The complete Windows headless play-through passed.
- The current Web build started twice in a fresh Chrome process with networking disabled and the origin server stopped. Chrome served the page, WebAssembly, and game package from the worker cache. An existing saved pet kept its completed fetch round and happiness boost, and another round played offline survived the second restart.
- In the second offline session, Chrome also downloaded a backup, opened it through the browser file picker, restored it, and kept the progress that was replaced as its recovery copy.
