# Bloomville roadmap

Bloomville is a cozy town where players can make up stories with their characters, pets, and props. Keep existing jobs, arcade games, and challenges available. New pretend-play activities should be playable at the player's pace, with free basic supplies and clear tap controls.

The phases below are in suggested build order. Each phase can ship in smaller updates, and separate activities can move ahead when their dependencies are ready. See [implementation progress](IMPLEMENTATION_PROGRESS.md) for work already delivered.

## Run groups

Work on one themed group per run. Each group can be built and tested in smaller steps. Finish the group's playable features and checks before moving on. The feature tables below describe the first playable version of each item. Accessibility and save checks apply to every run.

**Phases 1 through 3 are complete.** Runs 1 through 4 are complete. Daycare and neighbor stories from Run 5 are playable. Phase 4 starts with tiny doors, hidden stickers, and scrapbook upgrades.

| Run | Group | Features to build together | Build order within the run |
|---|---|---|---|
| 1 | Everyday pet care | Water bowl and pet bedtime | Completed. |
| 2 | Pets and home rooms | Pet tricks, pet dress-up at home, more home rooms, interactive furniture, and the backyard pet obstacle course | Completed. |
| 3 | Props, parties, and outdoor play | More portable props, pillow forts and pretend parties, playable playground, and garden at the farm | Completed. |
| 4 | Town shops and studios | Bakery, grocery store, salon, and art and music studio | Completed. |
| 5 | Town stories and collections | Daycare, neighbor stories, tiny doors and hidden stickers, scrapbook upgrades, and Bloomies | Daycare and neighbor stories are playable. Add discoveries and their scrapbook pages before introducing Bloomies. |
| 6 | Imagination and outdoor adventures | Weather and time controls, Imagination mode, dinosaur dig, camping, and robots and magical portals | Build the weather and time controls first, then use the scene and prop controls for the outings and fantasy room. |
| 7 | Vehicles and exploration | Car wash and garage, train station, space adventure, and underwater adventure | Build ground travel first, then reuse vehicle controls for the rocket and submarine. |
| 8 | Playing together | Co-op play and family visits | Test shared objects in one co-op activity, then add home visits using the existing room codes. |
| 9 | Offline play and saves | Offline startup, save backup and restore, and profile conflict handling | Verify offline startup with a local save, then add recovery controls and test conflicts between devices. |

## Phase 1 — Everyday pet care

Build on the food bowl, pet movement, and grooming screens already in the game. Keep the active pet's progress separate from the rest of the roster.

| Feature | First playable version |
|---|---|
| Water bowl | Fill a second bowl and watch the active pet walk over for a drink. Save a filled bowl and the completed drink. |
| Pet bedtime | Tap a pet bed to settle the pet in, dim the lights, and tap again to wake them. |
| Pet tricks | Teach sit, spin, and high five with taps or simple gestures. Save learned tricks and a favorite for each pet. |
| Pet dress-up at home | Add a dress-up station that uses the existing accessories. Let players save and switch between favorite pet outfits. |

**Phase check.** Load an older pet save, switch pets, and reopen the game. Check that care and outfits stay with the correct pet and that existing brushing, bathing, fetch, and feeding still work.

## Phase 2 — A home to play in

Start with one new room and one new carryable item. Use the existing home decorating and character tray as the basis for room changes and visits between saved characters.

| Feature | First playable version |
|---|---|
| More home rooms | Open a bedroom from the living room, then add a bathroom and backyard. Give each room its own furniture, lights, and decorations. |
| Interactive furniture | Open curtains, flip a lamp switch, ring a wind chime, and toss sofa cushions. |
| More portable props | Start with a picnic basket, then add a toy train and backpack. Let players carry them between home and town, hand them to a different character, or put them down. |
| Pillow forts and pretend parties | Build a fort from cushions and blankets, set a table, invite saved characters, and blow out birthday candles. |
| Pet obstacle course | Place a hoop, tunnel, and ramp in the backyard, then watch the active pet try the course. |

**Phase check.** Move between rooms and switch characters while carrying a prop. Save, reopen, and check that props, decorations, and character locations stay where the player left them.

## Phase 3 — Places to go around town

Start with the bakery to reuse the kitchen's ingredient and station interactions. Use the bakery's entrance, exit, and touch controls as a pattern for the grocery store and other interiors. Keep existing park games and job menus reachable from their current locations.

| Feature | First playable version |
|---|---|
| Bakery | Frost a cake, add toppings, put it in a display case, and box it for a pretend customer. |
| Grocery store | Push a cart, pick items from shelves, weigh produce, scan purchases, and bag them at the checkout. |
| Playable playground | Tap to swing, go down the slide, dig in a sandbox, and blow bubbles between park games. |
| Salon | Try hairstyles and colors, wash and dry hair, and restore the character's saved look with one tap. |
| Art and music studio | Make a collage with stamps, then play a drum or xylophone and loop a short sequence of taps. |
| Daycare | Bring saved characters for pretend snack time, stories, dress-up, and naps. |
| Garden at the farm | Plant, water, and harvest flowers or vegetables. Plants keep their progress while the player is away. |
| Neighbor stories | Start with one errand, such as bringing Mimi flowers or helping Otto find his hat. Give Juno and Leo their own short stories next. |

**Phase check.** Enter and exit each new interior from the map or street as appropriate, confirm the surrounding activities still open, and test the new interactions by touch at tablet size.

## Phase 4 — Discovery and imagination

Bring tiny doors and stickers into this branch before building a larger collection around them. Use the existing scrapbook as the place to find collections and memories. Add weather and time controls before offering them in Imagination mode.

| Feature | First playable version |
|---|---|
| Tiny doors and hidden stickers | Hide a few doors and stickers in places players already visit. Give players gentle clues and a page to see what they found. |
| Bloomies | Discover an original magical critter behind a tiny door, learn its favorite food, build it a simple habitat, and see its entry in a collection book linked from the scrapbook. |
| Weather and time controls | Choose the time of day and switch between clear skies, rain, and snow. Add puddle jumping, snow creatures, and dusk fireflies as small activities. |
| Scrapbook upgrades | Add sticker pages and local snapshots taken inside the game, with room for pets, outings, and discoveries. Keep storage bounded as the collection grows. |
| Imagination mode | Set up a pretend scene with saved characters, outfits, props, weather, and lighting, then play in or take a snapshot of it. |

**Phase check.** Verify that discoveries and scrapbook pages survive reloading, and that changing time for a pretend scene preserves the existing town clock and daily rewards.

## Phase 5 — Vehicles and adventures

Build each destination as a short outing with a clear way home. Start with the garage and train station, then use what works from town interiors and discovery scenes for the larger adventures.

| Feature | First playable version |
|---|---|
| Car wash and garage | Soap, rinse, and decorate a car, then select it to drive around town. |
| Train station | Lay a small loop of track, switch a junction, ride between districts, and deliver a package. |
| Dinosaur dig | Brush sand off bones and assemble a skeleton for a museum display. |
| Camping | Set up a tent, make pretend campfire snacks, and find constellations. |
| Space adventure | Decorate a rocket, hop around the moon, and collect colorful rocks. |
| Underwater adventure | Ride in a little submarine, find shells, and arrange a reef scene. |
| Robots and magical portals | Assemble a friendly robot from swappable parts. Start portal travel with one miniature fantasy room. |

**Phase check.** Confirm players can leave and return to each outing, and that vehicles, collected items, and finished displays stay saved.

## Phase 6 — Playing together

Start with two players in one activity that already works locally. Build shared-object rules there, then use those rules for visits and more activities.

| Feature | First playable version |
|---|---|
| Co-op play | Decorate a cake together, then extend the same controls to building a fort or solving a scavenger hunt. |
| Family visits | Use the existing room codes and fixed emotes to invite friends to a home or a birthday party. |

**Phase check.** Verify that players see the same objects, that leaving or reconnecting closes or restores the activity cleanly, and that each player's individual save stays intact.

## Work alongside every phase

- **Touch and accessibility.** Give new activities large tap targets and a tap alternative to dragging. Check portrait and landscape layouts, reduced motion, and quiet-play settings. Explore optional spoken labels for early readers.
- **Offline and saves.** Verify saving and reopening in desktop and browser builds. Add offline startup for the browser version, grown-up controls for save backup and restore, and a way to resolve conflicting progress from two devices. Check older saves whenever the save format grows.
- **Art, audio, and performance.** Add original art and sounds with each playable update. Check performance and touch feedback on desktop, browser, and tablets as the town grows.
