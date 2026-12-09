# Development guide

Bloomville uses GDScript for Godot 4. The game starts in [main.tscn](../main.tscn), and the scripts build the screens and draw the artwork.

## Project layout

[Return to the game README](../README.md).

| Folder / file | What it does |
|---|---|
| **[`scripts/core/`](../scripts/core/)** | **The parts every screen uses** |
| [`core/main.gd`](../scripts/core/main.gd) | The root of the game. Owns the city, home, mall, mini-game runner and menus, and switches between them |
| [`core/game.gd`](../scripts/core/game.gd) | The `G` autoload stores the save, prices, items, places, and jobs |
| [`core/save_files.gd`](../scripts/core/save_files.gd), [`web/bloomville.html`](../web/bloomville.html) | Atomic save writes, browser mirror, backup format, and the Web loader with offline cache prep |
| [`core/sound.gd`](../scripts/core/sound.gd) | The `Snd` autoload synthesizes sound effects and music |
| **[`scripts/draw/`](../scripts/draw/)** | **Drawing** |
| [`draw/art.gd`](../scripts/draw/art.gd) | Shared drawing primitives, lettering, and small illustrations |
| [`draw/characters.gd`](../scripts/draw/characters.gd) | Character bodies, faces, clothes, and accessories |
| [`draw/pets.gd`](../scripts/draw/pets.gd) | Pet species, markings, and accessories |
| [`draw/furniture.gd`](../scripts/draw/furniture.gd) | Furniture and decorations for rooms and previews |
| [`draw/home_room_art.gd`](../scripts/draw/home_room_art.gd) | Playable room panels, party decorations, and backyard obstacles |
| [`draw/adventure_art.gd`](../scripts/draw/adventure_art.gd) | Outing scenes, vehicles, and project displays |
| [`draw/buildings.gd`](../scripts/draw/buildings.gd) | Buildings, signs, trees, and night-time window lights |
| [`draw/vehicles.gd`](../scripts/draw/vehicles.gd) | Side-view cars and race karts |
| [`draw/art_class_drawing.gd`](../scripts/draw/art_class_drawing.gd) | Tracing and dot-to-dot outlines, paint rendering, and the scrapbook page format |
| [`draw/actor.gd`](../scripts/draw/actor.gd) | A character, pet or car standing in the world |
| [`draw/canvas.gd`](../scripts/draw/canvas.gd), [`draw/preview.gd`](../scripts/draw/preview.gd) | Nodes that run drawing functions in the world and in menus |
| **[`scripts/world/`](../scripts/world/)** | **The places you walk around in** |
| [`world/city.gd`](../scripts/world/city.gd) | The street, day and night, townspeople, cars, gates, and ribbon cuttings |
| [`world/home.gd`](../scripts/world/home.gd) | Inside the home (and neighbors' homes), decorate mode |
| [`world/pet_fetch.gd`](../scripts/world/pet_fetch.gd) | Fetch round phases, ball path, and the pet's chase and return |
| [`world/pet_bowl.gd`](../scripts/world/pet_bowl.gd) | Food bowl art and fill interaction bounds |
| [`world/home_play.gd`](../scripts/world/home_play.gd) | Room, party, and obstacle course save data |
| [`world/town_play.gd`](../scripts/world/town_play.gd) | Bounded garden, studio, and neighbor story save data |
| [`world/discovery.gd`](../scripts/world/discovery.gd), [`world/adventure_data.gd`](../scripts/world/adventure_data.gd) | Discovery, scene snapshot, and outing save data |
| [`world/kitchen_props.gd`](../scripts/world/kitchen_props.gd) | Bounded kitchen state, moving food, and recipes |
| [`world/portable_prop.gd`](../scripts/world/portable_prop.gd) | Save validation, hit testing, and drawing for the portable teddy |
| [`world/kitchen_room.gd`](../scripts/world/kitchen_room.gd) | Kitchen drawing, hit testing, and tap, mouse, and touch interactions |
| [`world/mall.gd`](../scripts/world/mall.gd) | Inside the mall: shops, vending machines, arcade |
| **[`scripts/ui/`](../scripts/ui/)** | **Menus** |
| [`ui/ui.gd`](../scripts/ui/ui.gd) | HUD, modal panels, common buttons and labels, and the decoration tray |
| [`ui/menus.gd`](../scripts/ui/menus.gd) | Title, town map, help, goals, venue menus, and mini-game instructions and results |
| [`ui/shops.gd`](../scripts/ui/shops.gd) | Clothes shop, home store, pet shop, coin shop, and vending machines |
| [`ui/character_creator.gd`](../scripts/ui/character_creator.gd) | Character selection, creation, and editing |
| [`ui/character_tray.gd`](../scripts/ui/character_tray.gd) | Move saved characters between home and the street |
| [`ui/online_menus.gd`](../scripts/ui/online_menus.gd) | Friends, multiplayer invitations, and profiles |
| [`ui/library.gd`](../scripts/ui/library.gd) | Book shelf, book pages, and read-aloud controls |
| [`ui/art_class.gd`](../scripts/ui/art_class.gd) | Art class menus, saving pictures, and the scrapbook |
| [`ui/parent_settings.gd`](../scripts/ui/parent_settings.gd) | Grown-up gate, play mode, audio, motion, and online settings |
| [`ui/kitchen_menu.gd`](../scripts/ui/kitchen_menu.gd) | Kitchen panel, undo, and reset confirmation |
| [`ui/pet_grooming.gd`](../scripts/ui/pet_grooming.gd) | Home brushing and bathing panels with shared swipe controls |
| [`ui/pet_play.gd`](../scripts/ui/pet_play.gd) | Pet trick practice and outfit presets |
| [`ui/home_rooms.gd`](../scripts/ui/home_rooms.gd) | Room navigation, fort and party controls, toy shelf, and backyard course |
| [`ui/save_tools.gd`](../scripts/ui/save_tools.gd) | Grown-up backup, restore, and profile-copy screens |
| [`ui/town_panel.gd`](../scripts/ui/town_panel.gd) | Shared town interior panel, actions, and navigation footer |
| [`ui/town_shops.gd`](../scripts/ui/town_shops.gd) | Bakery, Grocery, and Salon |
| [`ui/town_outdoors.gd`](../scripts/ui/town_outdoors.gd) | Playground and Farm Garden |
| [`ui/town_studio.gd`](../scripts/ui/town_studio.gd) | Collage and looping instruments |
| [`ui/town_social.gd`](../scripts/ui/town_social.gd) | Daycare and neighbor errands |
| [`ui/discovery_play.gd`](../scripts/ui/discovery_play.gd), [`ui/adventures.gd`](../scripts/ui/adventures.gd) | Discovery book, weather and imagination, and the Town Map outings |
| [`ui/books.gd`](../scripts/ui/books.gd) | The library's twelve stories |
| **[`scripts/minigames/`](../scripts/minigames/)** | **Jobs, classes and arcade games** |
| [`minigames/mini.gd`](../scripts/minigames/mini.gd) | Runs the mini-game clock, updates the score bar, handles input, and pays out coins |
| [`minigames/games.gd`](../scripts/minigames/games.gd) | Single-player game factory, shared game class, and shuffle bag |
| [`minigames/games_school_numbers.gd`](../scripts/minigames/games_school_numbers.gd) | Counting dots, addition, and subtraction |
| [`minigames/games_school_letters.gd`](../scripts/minigames/games_school_letters.gd) | Missing letters, whole-word spelling, and their shared word list |
| [`minigames/games_school_shapes.gd`](../scripts/minigames/games_school_shapes.gd) | Shape recognition and patterns |
| [`minigames/games_school_teacher.gd`](../scripts/minigames/games_school_teacher.gd) | The teacher job with Easy, Medium, and Hard sums |
| [`minigames/games_school_tracing.gd`](../scripts/minigames/games_school_tracing.gd) | Easy lessons and stroke definitions for numbers, letters, and shapes |
| [`minigames/games_school.gd`](../scripts/minigames/games_school.gd) | Shared quiz board, scoring, and timing for arithmetic and missing letters |
| [`minigames/games_library.gd`](../scripts/minigames/games_library.gd) | The librarian's book pairs and What Comes Next games |
| [`minigames/games_dance.gd`](../scripts/minigames/games_dance.gd) | Dance Party and Dance Beat |
| [`minigames/games_race_track.gd`](../scripts/minigames/games_race_track.gd) | The town's three-lane kart race at the Race Track |
| [`minigames/games_town.gd`](../scripts/minigames/games_town.gd) | Ice cream stacking, harvesting vegetables, and beach fishing |
| [`minigames/games_jobs.gd`](../scripts/minigames/games_jobs.gd) | Bank teller coin counting, mail carrier stamp matching, and chef orders |
| [`minigames/games_jobs_emergency.gd`](../scripts/minigames/games_jobs_emergency.gd) | Police patrol, putting out fires, and the firefighter's ladder rescue |
| [`minigames/games_jobs_puzzles.gd`](../scripts/minigames/games_jobs_puzzles.gd) | Shared sorting for mail, food, and coins, plus odd-one-out puzzles for police, dentist, and farmer jobs |
| [`minigames/games_arcade.gd`](../scripts/minigames/games_arcade.gd) | Balloon Pop, Whack the Mole, and Billiards |
| [`minigames/games_arcade_sports.gd`](../scripts/minigames/games_arcade_sports.gd) | Bowling, Basketball, Soccer Kicks, Air Hockey, and Mini Racers. Multiplayer shares the lane, rink, and track from this file |
| [`minigames/games_park.gd`](../scripts/minigames/games_park.gd) | Scavenger Hunt, Red Light Green Light, Hide and Seek, Treat Catch, and Pet Hide and Seek |
| [`minigames/games_clinic.gd`](../scripts/minigames/games_clinic.gd) | The dentist and the doctor |
| [`minigames/games_art.gd`](../scripts/minigames/games_art.gd) | Art class activities for free painting, tracing, and dot-to-dot |
| [`minigames/games_architect.gd`](../scripts/minigames/games_architect.gd) | Bridge parts, construction, and traveller trials for the architect job |
| **[`scripts/online/`](../scripts/online/)** | **Playing together and profiles** |
| [`online/net.gd`](../scripts/online/net.gd) | The `Net` autoload handles join codes, player positions, and the relay server |
| [`online/party.gd`](../scripts/online/party.gd) | The `Party` autoload manages game invitations and passes moves between players |
| [`online/party_games.gd`](../scripts/online/party_games.gd) | Tic Tac Toe, Four in a Row, Rock Paper Scissors, Hide and Seek |
| [`online/party_shared.gd`](../scripts/online/party_shared.gd) | Host-owned shared projects, visits, and fixed emotes |
| [`online/party_sports.gd`](../scripts/online/party_sports.gd) | Bowling, Air Hockey, Penalty Kicks, Mini Racers for two or more |
| [`online/profile.gd`](../scripts/online/profile.gd) | The `Prof` autoload signs players in and sends saves to the server |
| [`online/profiles.gd`](../scripts/online/profiles.gd) | The server's side of profiles |
| [`online/webhost.gd`](../scripts/online/webhost.gd) | Serves the browser build and passes connections to the relay |
| **[`scripts/tests/`](../scripts/tests/)** | **Only loaded when a test switch is given** |
| [`tests/test_base.gd`](../scripts/tests/test_base.gd) | Shared test helpers for waiting, tapping buttons, printing checks, and creating a test save |
| [`tests/flow_test.gd`](../scripts/tests/flow_test.gd) | Plays through the whole game by itself (`--flow`) |
| [`tests/shots.gd`](../scripts/tests/shots.gd) | Saves a picture of one screen (`--shot=name`) |
| [`tests/online_test.gd`](../scripts/tests/online_test.gd) | Tests that need two copies of the game or a test server |
| [`tests/perf_test.gd`](../scripts/tests/perf_test.gd) | Measures how much work each frame takes (`--perf`) |
| [`export_web.bat`](../export_web.bat) | Builds the browser version into `build/web` |
| [`start_online_server.bat`](../start_online_server.bat) | Starts the online play server on this PC and the secure link to it |
| [`fonts/`](../fonts/) | Emoji font used by the browser version |

## How the game fits together

- `main.gd` creates one each of the city, home, mall, mini-game runner and UI, and `go("city")`, `go("home")` and so on shows one of them. They reach each other through `main` (for example `main.ui.place_menu(b)`).
- Game data lives in `G.save`, a plain dictionary. `G.save_game()` writes it, and `G.new_save()` lists the starting fields.
- Each feature script builds its screens by calling `ui.open("Title")` and adding controls to the returned container. `ui.gd` owns the shared panel, its scroll position, and the button and label helpers.
- A mini game is a small class in one of the `minigames/` files with `init`, `update`, `draw`, `down`, `move` and `up`. `mini.gd` calls those and handles the clock and the pay.
- `Games.make(id)` checks the game modules listed in `GAME_MODULES` and returns the first match.

## Adding a mini game

1. Write a class that `extends Games.Game` in the `minigames/` file it fits best. Set `title`, `how`, `pay` and `time` in `_init()`.
2. Add its id to that file's `make()`.
3. Add it to the appropriate menu through `PLACE_GAMES`, `JOBS`, `SCHOOL` or `ARCADE` in `core/game.gd`.
4. For anything picked from a list, use `Games.Bag.next("a_key", list.size())` so it does not repeat.
5. Add the id to the list of games in `tests/flow_test.gd`, and a few checks of its own if it has rules worth checking.

## GDScript style

- Tabs for indents, LF line ends, no spaces at the end of a line (`.editorconfig` sets this up in most editors).
- Use two blank lines between top-level functions or classes and one between methods inside a class. Use `# --- Section ---` for groups of related functions or classes.
- Use `##` to document a function or class and `#` to explain why a line of code is there.
- Constants are `UPPER_CASE`, everything else `snake_case`, classes `PascalCase`. Names starting with `_` are private to the file.
- Run `--flow` before committing. Look for `FLOW DONE` and check for any `FLOW FAIL` lines.
- Drawing is the slow part on tablets. Keep long, still pictures in pieces Godot can skip when they are off screen (see `CHUNK` in `city.gd`), and redraw moving things only when they change. `--perf` shows the cost.

## Testing from the command line

Run the Godot commands from the project root. Use the Godot console executable on Windows to see the output in your terminal.
The flow test uses a fixed frame rate so timing-sensitive checks run consistently.

```sh
godot --headless --fixed-fps 60 --path . -- --flow  # runs the automated play-through
godot --headless --fixed-fps 60 --path . -- --flow=features  # runs feature checks from device settings through outings
godot --headless --fixed-fps 60 --path . -- --flow=outings   # runs the discovery and adventure checks alone
godot --headless --fixed-fps 60 --path . -- --flow=saves     # runs backup, restore, and recovery checks
godot --path . -- --shot=city     # saves a picture of one screen into shots/
godot --path . -- --perf          # how long a frame takes in the street and a mini game (--perf=parts: which layer costs most)
godot --path . -- --mphost        # play-together test: start this one first...
godot --path . -- --mpjoin        # ...then this one in a second window while the first waits
godot --path . -- --partyhost=ttt # play-together game test: start this one first
godot --path . -- --partyjoin     # ...then this one (hide needs two of these). The copies play by themselves
godot --headless --path . -- --relay=24899   # online test: start a test server...
godot --path . -- --proftest                 # ...then the profile test...
godot --path . -- --saveconflicts            # ...or the two-writer profile conflict test
godot --path . -- --mphost=net               # ...or a host...
godot --path . -- --mpjoin=net               # ...then a friend
```

For the browser play-through, open [the local web build with flow testing enabled](http://localhost:24843/?flow). The results appear in the browser console.

Use the Web preset to export `index.html` and the accompanying PWA files. Serve the whole export at the same origin. To verify an offline release, load it online in a fresh browser profile, finish an activity, wait for Save tools to show offline readiness, and close every Chrome process using that profile. Stop the origin server, reopen the same link without networking, and check that the saved activity is present. Save again offline and repeat the restart.
