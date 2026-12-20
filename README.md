# AnniesGame — "Bloomville"

A side-scrolling city life game for kids, made with Godot 4.7.

## How to play it

1. Open Godot, choose **Import**, and pick `project.godot` in this folder.
2. Press **F5** (or the Play button, top right).

Controls: tap/click anywhere to walk there, or hold the ◀ ▶ buttons (arrow keys also work).
Tap a building to walk to it and go in. Tap people to talk. Tap **Map** at the top to travel fast.

At home, open **Pet care** to groom your pet or play fetch. Tap the bowl to feed it. Walk up to the teddy and tap it to carry it between home and the street. The character button lets you move a saved character to either place.

Walk right to the **Hall** door or tap its arch. Follow the doorways from the play lounge to the kitchen and tap the fridge to cook. Keep going for bedrooms, a bathroom and the backyard. Use the stairs in larger houses, or tap **Lift** above the stairs in the Hilltop Estate. Tap **Decorate** to move furniture in a room. Each home keeps its own layout and kitchen.

Open the fridge or cupboard and turn the cookbook pages to see 13 recipes. Match the pictures, then tap or drag the food to the station shown. In the bathroom, tap the tub. Rub the muddy cheeks and hands, tap the shower to rinse, and tap the duck for another turn.

Open **Grown-up settings** from the title screen or Help to choose relaxed play, adjust music and sound effects, reduce motion, or turn off online access for the device.

Each district has its own daytime and nighttime theme. Walk into a shop, home room or activity to hear the music change. The backing fades out for Music Studio recording and piano practice. **Music** controls the backing, **Effects** controls jingles, and **Instruments** controls the keys you play.

Explore the new home rooms, neighborhood shops, playground, garden, discovery book, and outings. Friends in a code-based room can build a fort, decorate a cake, hunt for objects, or visit a home or birthday party together.

In **Grown-up settings → Save tools**, export or restore a backup, recover the previous progress, or choose between conflicting device and cloud copies.

## Play offline on phones, tablets, and computers

Use Bloomville’s HTTPS game link on Android, iPhone, iPad, Windows, Mac, Linux, or Chromebook. The browser needs WebGL 2 and WebAssembly. Open the game once while connected and leave it open for the first offline download. You can install it from the browser’s **Install** or **Add to Home Screen** menu where available, or reopen the same address in the same browser.

To check the download, close the game, turn off Wi-Fi and mobile data, then open Bloomville again. Solo play and saving on that device work offline. Signing into a profile on a new device, syncing progress, and playing with friends require a connection to the server. Keep using the same game address and browser. If an installed copy opens a new town, sign into your Bloomville profile while connected to bring over your progress. If the browser clears the downloaded files, open the game again while connected.

To build the offline web app on Windows, install Node.js and Godot’s matching Web export templates, then run `export_web.bat`. Serve the resulting `build/web` folder over HTTPS using the setup below. `localhost` also works for testing on the server PC.

## What's in the game

- Character creator with up to 6 characters: 14 hairstyles, 7 eyes, 7 mouths, cheek marks, 11 tops, 6 bottoms, 16 hats, 8 glasses and 9 extras (backpack, cape, wings, balloon...)
- Five districts. Start Downtown, then open Uptown (1,000 coins), Seaside (2,500), Greenwood (3,200) and Hilltop (4,600). The map shows how many coins you still need and takes you to the next ribbon cutting.
- Four neighbor houses you can visit (Mimi, Otto, Juno, Leo). Say hi once a day for a gift
- Tap an unlocked place on the Town Map to enter it. Choose **Walk here** first to arrive outside. Look for clues on the street, or use **Peek inside** in Relaxed play for a postcard tour of the next district.
- After creating a character, tap Snowball’s ball before choosing the tutorial or **Skip to town**. The map has shortcuts to the School, Mall and Bakery areas, plus the two most recent map destinations.
- Pick a frosting in the Bakery. Tap the piping bag and drag across the cake for cream. Choose a berry or star and tap the cake to place it. Use **Undo** to remove your last stroke or topping, then **Put in display** and **Take to Mimi**. Visit Mimi’s House and tap **Give cake**. Her thank-you note appears in the scrapbook.
- Make a picture at School, keep it and choose **Hang here** in the scrapbook at home. Each house has its own frame. Taking a picture out of the book clears any frames using that page.
- At Daycare, stack the purple bridge on blocks and tap the train. **Undo tidy** brings back the previous layout until you move a toy or leave.
- At the Arcade, drag the free gold token to a cabinet. At the Job Center, try a uniform by dragging it to your character. Tap any object to choose it without dragging.
- In the Library, take a book off the shelf and swipe left or right to turn the pages. In Music Class, try the keys before starting a song.
- At the mall snack machine, tap a snack or drag it to your character. Watch it fall into the pickup slot. A missed drop costs nothing. At the restaurant your character eats the meal before returning to the street.
- Visit Pet Adoption in the Mall. Each of the seven species has three care activities. Tap the object or drag it to the animal. You can leave without paying. Your first pet is free, and later pets cost coins only when you choose **Adopt**.
- **Effects** controls the waves at the beach, birds and nighttime crickets in the park, and the sounds of cooking. You can leave these on with **Music** off.
- During a solo job, tap an object to walk over or drag it where it belongs. Try matching the letter stamp to a mailbox, pulling vegetables into the basket, or serving ingredients on a plate. You can also sweep a net through fish, hold the hose on a flame, and swipe a ball to shoot.
- In Grocery, drag the cart or tap the floor to move it. Tap or drag food into the basket. Tap the cart to put the last item back. Weigh fruit and vegetables, scan the groceries, then tap the bag. This is pretend shopping and costs no coins.
- Try a playground swing, drag seeds down to a plot, tap plants to water them, or play the instruments in the Music Studio. Try swiping up for a high five in pet tricks.
- Tap a picture in the Clothes Shop to see the outfit in the mirror. Buying, wearing or removing an item changes the saved outfit.
- In Music Class, choose a song and tap **Practice** to copy up to four notes. Pick **Next 4 notes** to practice another phrase. Easy mode waits for the right key in the full song. Grown-ups can adjust instruments separately from music and sound effects.
- Tap the clipboard for Daily Goals, map suggestions and High Scores. Open **More** for help, scores and Friends when online play is enabled.
- Library (memory pairs, what comes next, and twelve short books to read), ice cream stand (stack the scoops), farm (pick ripe veggies) and beach (fishing)
- Seven kinds of pet (hamster, bunny, kitten, puppy, fox, panda, unicorn) with 10 accessories, spots, treats, and pet furniture for the home
- School asks how hard class should be, then offers Numbers, Letters and Shapes at that level:
  - Easy: learn and trace numbers 1-9, letters A-Z and six shapes with a finger. No clock
  - Medium: count the dots, find the missing letter, find the named shape
  - Hard: add and take away, spell the whole word, finish the pattern
- Art class at school, with no clock: paint freely (12 colours, 3 brushes, fill, undo), trace over a faint picture, or join numbered dots and colour in what appears (20 pictures). When a picture is finished the player chooses to keep it or not
- A scrapbook at home (the Scrapbook button) holds the kept pictures, 50 pages at most. When it is full, keeping a new one takes out the oldest; any page can be taken out by hand
- Words, pictures, tunes and puzzle pairs come from a shuffled bag. Diner orders change with each customer.
- The Job Center has six starter jobs. Career Hall, beside the Uptown gate in Downtown, has six more that unlock with Uptown and Seaside.
  - Architect has five bridge puzzles. Match marked materials, leave the boat lane clear and use pillars to carry the heaviest traveller. A failed bridge gets one repair attempt after the first round.
  - Teacher: check sums shown as dots and numbers, right or wrong (Easy, Medium or Hard)
  - Mail carriers match stamps by shape. After four deliveries the colours change and a fourth mailbox appears.
  - In Bloom Diner, tap an ingredient, walk to the highlighted prep station and add it to the plate. You can also drag the food to a station. Serve the finished order to the customer.
  - Librarian: find the book pairs, or work out what comes next in a row of colors, shapes or numbers
  - Bank tellers count change or play Coin Sorting. Slide the jar or tap a lane to catch the matching number. The target changes each wave.
  - Doctor: pick the right tool for each patient (thermometer, bandage, ice pack, stethoscope, medicine, ear light), or sort food into "good for you" and "just a treat"
  - Dentist: clean teeth with the brush (stains), water sprayer (food) and polisher (germs), or find the candy hiding among the teeth
  - Police officer: patrol, or spot the one picture that is different
  - Firefighter: put out fires, or tap numbers in order to climb the ladder to a kitten
  - Farmer: pick veggies, or find the animal in the wrong group
- The character changes into the job's uniform while a job is running, and back afterwards
- Race Track: steer a kart between three lanes, dodge cones, grab stars, beat three other racers
- A tiny caterpillar hides somewhere in town every in-game day, peeking out from a tree, a roof edge, a window sill or the foot of a lamp. A message says when a new one is out; tap it for 20 coins
- The park (no pet needed): a scavenger hunt (find the three things on the card), red light green light (hold to run, let go on red) and hide and seek (spot the friend who peeks out, then tap their hiding place). Players with a pet also get Treat Catch and Pet Hide and Seek there
- Play together: one player starts a game and gets a code, friends type the code to join, and everyone sees each other walking around town (see below)
- The Mall has exits at both ends, a clothes shop, Home Store, Pet Adoption, snack machines and an arcade with eight games.
  - Balloon Pop and Whack the Mole (tap the moles, not the bunny)
  - Bowling: tap to stop the sliding ball, tap again to roll where the arrow points. 5 turns of 2 balls
  - In Billiards, pocket balls 1 through 9 in order. Early numbers return to the table. **2 players here** lets you pass the device between shots. **Play together** invites a friend online. Player 1 takes solids and Player 2 stripes. Pocket your group before the black 8.
  - Basketball: tap when the arrow is in the green part of the power bar
  - Soccer Kicks: tap where to kick, past a keeper who runs from side to side
  - Air Hockey against a robot, and Mini Racers: a race seen from above, 3 laps against three other cars
  - Bowling, soccer, air hockey and racing can also be played with friends (see "Games to play together")
- Needs: the character gets hungry, sleepy and bored. Eat, sleep at home, and play to fix them. A happy character earns a 25% job bonus; a worn-out one walks slowly
- Night life: a dance floor that lights up after 8 PM with two mini games (copy the moves, or tap in time to falling notes at Easy, Medium or Hard), townsfolk who dance, and friendly ghosts floating behind the rooftops
- Five homes with separate addresses. Downtown has the Apartment, Cottage and Mansion. Find the Garden House in Greenwood and the Estate in Hilltop. Look for **For sale** on the map or a star if you already own the property.
- The game saves by itself
- Profiles: a name and a 4-digit secret number that keep a player's game on the family's server PC, so it can be opened from any device

## Play together

Tap **More**, then **Friends**. One player taps **Start a game** and reads out the code. The others enter it and tap **Join**.

- **Same Wi-Fi game** works with no setup. The code is the host's local address plus two secret letters, so a wrong code is turned away.
- **Online game** works over the internet through a small server you run yourself (below). It gives a 7-character code.
- **Browser players** open the game link in a supported browser. To play together, use an online code on the on-screen keypad.
- Up to 4 players. Friends are visible in the street and during shared activities and visits. Each player keeps their own coins and save.
- There is no chat. Players can only send four fixed emotes, and tapping a friend waves at them. Friends do see each other's character name.

### Games to play together

Once a friend has joined, choose a game under **More > Friends**. Grocery, Bloom Diner, Farming and Fishing also have a **Play together** shortcut at the activity. One player taps a game, the friends get a "wants to play" prompt, and the game starts for everyone who taps **Play!**

- Two to four players can share a job. Everyone can walk, and teammates can pass ingredients or produce to each other. These rounds leave your personal inventory and coins alone.
  - **Grocery** has one cart. Drag it to move, load the six items, then tap the scale, scanner and bag in order.
  - **Bloom Diner** has three orders. Match the ingredients to the pictures and carry them to the plate.
  - **Farming** has six plots. Tap to water, then pick ripe crops and carry them to the basket.
  - **Fishing** has a 12-star goal. Sweep the water or tap a fish. Gold fish earn three stars and jellyfish cost two.
- In **Decorate a cake**, **Build a fort**, **Shared scavenger hunt**, **Home visit** and **Birthday visit**, up to four friends can walk and work together. Tap the floor to walk. Drag an item to the project, or tap to pick it up and then tap the project or a friend with free hands. Tap the original spot to put an item back. You can collect supplies while a friend sets up the cake or candles. Choose **Done together** after all three steps. Visits leave each player's coins and furniture as they were.
- In **Tic Tac Toe** and **Four in a Row**, take turns tapping the board or dragging a piece into place.
- **Rock Paper Scissors**: two players, first to win 2 rounds.
- **Hide and Seek**: 2 to 4 players, in a house. One player is picked to seek. The hiders have 15 seconds to tap a spot and turn into a piece of furniture (tap again to change which). The seeker then has 60 seconds to tap the furniture that is really a friend; tapping real furniture costs 5 seconds. Every few seconds a hider's furniture gives a small shake that gives it away.
- **Bowling**: 2 to 4 players take turns, 3 turns of 2 balls each. Most pins wins.
- **Air Hockey**: two players, one pad each. First to 5 goals, or the most after 90 seconds.
- **Penalty Kicks**: two players take turns to kick and to keep goal. Both secretly pick left, middle or right; the same side is a save. 6 kicks.
- **Mini Racers**: 2 to 4 cars on one track. First to finish 3 laps wins.
- Competitive games give everyone a few coins and the winner gets more. If a player closes the game or leaves, it ends for the others.
- The player who started the game is the referee: their copy keeps the board and checks every move.

### Running the online server on your PC

The server is this same game started without a window. On port 24843 it serves the browser version, connects players and saves profile progress. Player positions and emotes are temporary.

1. Double-click `export_web.bat` once (and again whenever the game changes). It builds the browser version into `build/web`. It needs Godot's export templates.
2. Double-click `start_online_server.bat` and leave its window open. A second, minimized window is the game server itself. (If Godot is not in your Downloads folder, edit the path inside both files.)
3. The window shows the secure link to your PC. With Tailscale installed and signed in, it is a fixed link ending in `.ts.net` (see "A link that stays the same"). Without Tailscale it falls back to a Cloudflare quick tunnel (`server/cloudflared.exe`, a free download from github.com/cloudflare/cloudflared) and shows a link ending in `trycloudflare.com` that is new on every start.
4. **iPads and tablets:** open the link in Safari and tap Play. Tap **More > Friends**, then **Start an online game** and share the code, or type a friend's code on the keypad and tap **Join**. Nothing else needs setting up.
5. **The desktop game:** tap **More > Friends** and type an address into **Grown-ups: online server**, then **Save**. On the server PC use `127.0.0.1`; anywhere else paste the link. A blue **Online game** button appears.

Good to know:

- First-time downloads, online games, and profile sync need the minimized game server window open and the PC awake. The Tailscale link itself stays on in the background, even after a restart.
- The link does not show your home's IP address. Anyone who has the link can open the game, but they still need a code to join a game.
- Without a profile, each iPad keeps its save inside Safari, tied to the link: a new link starts a new game. With a profile (below) the game comes back on any link or device.
- Safari downloads about 10 MB on a first visit when the export includes Brotli compression. The browser reuses cached files on later visits. The full emoji font loads only when a custom name needs it.
- No router changes are needed. At home, devices on your Wi-Fi can also use `http://<this PC's local address>:24843` in a browser if Windows Firewall allows Godot.
- The server limits itself to 64 players and 32 rooms, drops anyone who sends too many messages, and closes the connection after 5 wrong codes.
- The Cloudflare fallback's account-less tunnels have no uptime guarantee and fall under Cloudflare's online terms of use.
- Before releasing the game to the public, online play for children still needs a proper child-safety and privacy review (COPPA / app store family policies), and a hosted server instead of a home PC.

### Profiles

When the online server is set up, the title screen shows a **My profile** button.

- A profile is a name (letters only, up to 12) and a 4-digit secret number, both typed on an on-screen keypad.
- **I'm new** makes a profile that starts with the game as it is on that device. **I have a profile** opens one from any device or link.
- While a profile is open, the game is saved on the server PC about every 15 seconds, in `server/profiles` (one small file per profile). Back that folder up to keep the kids' games; delete a file to remove a profile. The folder is not in git.
- The device remembers the profile. To switch players, open the character menu, choose **Title screen**, then choose **Switch**. The game syncs any pending progress before opening a fresh local game.
- The secret number is stored scrambled. Five wrong tries lock a profile for five minutes. There is room for 50 profiles.
- Before switching devices, check for **Synced** in **Grown-up settings → Save tools**. If both devices have made changes, sync pauses. A grown-up can compare the copies and choose which one to keep. Bloomville keeps the other copy for recovery.
- A forgotten secret number cannot be looked up. A grown-up can delete the profile's file so the name can be made again (the game in it is lost).

#### Look up a saved profile

On the server PC, open [Bloomville profile lookup](http://127.0.0.1:24844/) for an alphabetical list of saved profiles and their last save times. Enter any part of a name to filter the list. The lookup runs on a separate port bound to this PC. If it is closed, run `node scripts/tools/profile_admin.mjs` from the project folder.

### A link that stays the same

`start_online_server.bat` uses **Tailscale Funnel** when Tailscale is installed. It is free and needs no domain name.

1. Install Tailscale on the server PC (tailscale.com/download) and sign in. Signing in makes the free account.
2. Run `start_online_server.bat`. The first time, Tailscale asks you to approve Funnel for your account: run `tailscale funnel --bg 24843` in a terminal, open the link it prints, and approve.
3. From then on the bat shows the same link every time, like `https://your-pc.your-tailnet.ts.net`. The link includes the PC's name; rename the machine in Tailscale's admin page if you want a different one.

- The Funnel setting is remembered by Tailscale and stays on after a restart. To turn the link off: `tailscale funnel --https=443 off`.
- The link is public: anyone who has it can open the game. Players still need a code to join a game and a secret number to open a profile.
- Other ways to get a fixed link: a Cloudflare named tunnel (needs a domain name you own, about $10 a year) or ngrok (a free fixed address, but visitors see a warning page first).

The game itself needs no change for any of these: in a browser it talks to whatever address the page came from.

## Private iPad beta

The **iPad TestFlight** export preset is for the family beta. It uses the
existing profile server, so a save uploaded from Safari can be opened on the
native app's title screen. Solo play can start offline. Transferring a profile
or joining friends requires the server PC to be awake and reachable.

### Bring over your Safari game

1. Open [Bloomville in Safari](https://luna.tail010fe3.ts.net/) in the tab or
   Safari profile where you normally play. Check that your character and
   progress are there.
2. If you already play with a Bloomville profile, keep its name and secret
   number. If you have a local game, go to the title screen and choose
   **My profile → I’m new**. Wait for Bloomville to show **Playing as** with
   your profile name.
3. When the TestFlight build is installed, open **My profile → I have a profile**
   and enter the same name and secret number. Verify your character, coins,
   pets, home and scrapbook before making further changes.
4. Close the app and open it again. Then launch it once with Wi-Fi off to
   confirm the transferred town also opens from the iPad's local save.

### Sign and distribute the beta

1. On a Mac, install Godot 4.7.2 with its matching export templates and
   [Xcode 26 or newer with the iOS 26 SDK](https://developer.apple.com/support/upcoming-requirements/).
   Sign into Xcode with the Apple Developer Program team that owns the app.
2. Register a unique bundle ID for Bloomville and create its iOS app record in
   App Store Connect with that same ID. In Godot, open **Project → Export →
   iPad TestFlight** and fill in **App Store Team ID** and **Bundle Identifier**.
3. Export `Bloomville.xcodeproj` into an empty folder. Open it in Xcode, select
   the signing team, enable automatic signing for the app target, then use
   **Product → Archive** and upload through Organizer to App Store Connect.
   Increment the build number for each later upload.
4. Add the build to an invite-only TestFlight group and invite the iPad user
   by email. Apple reviews the first build sent to external testers. Test
   character naming with the iPad keyboard, sound after returning to the app,
   and opening the transferred save before inviting anyone else.
   [Apple TestFlight](https://developer.apple.com/testflight/)

## Not finished yet

- Coins come from playing the game. There are no ads or purchases.
- **Art and music are made from code.** Background music plays live. The short jingles are rendered in advance so the first tap can start playback immediately.

## Code guide

Gameplay uses GDScript for Godot 4. There is one scene (`main.tscn`) and all the pictures are drawn in code. The jingle scores live in `scripts/tools/render_jingles.py`. To change them, use Python with NumPy and SciPy, run `python scripts/tools/render_jingles.py` and let Godot import the WAV files in `assets/jingles/`. The game uses the checked-in sounds without Python. Use `--check` to compare the scores and WAVs.

### Where things are

| Folder / file | What it does |
|---|---|
| **`scripts/core/`** | **The parts every screen uses** |
| `core/main.gd` | The root of the game. Owns the city, home, mall, mini-game runner and menus, and switches between them |
| `core/game.gd` | Autoload `G`: the saved game, prices, item lists, the list of places and jobs |
| `core/sound.gd` | Autoload `Snd` plays the songs, instruments and jingles and controls the mix |
| `core/ambience.gd` | Fades between outdoor and kitchen sounds. Run `python scripts/tools/render_effects.py --check` with NumPy and SciPy to verify the original effects in `assets/effects/`. |
| `core/music.gd`, `core/area_themes.gd` | Location choices and scores. Each bar holds eight steps. In the short themes, dots are rests and numbers are scale degrees |
| `core/score_player.gd` | Plays the arrangement, trades phrases between instruments and crossfades locations. Regenerate `assets/music/` with `python scripts/tools/render_instruments.py` and reimport in Godot. Add `--check` to verify the files |
| **`scripts/draw/`** | **Drawing** |
| `draw/art.gd` | All the drawings (people, pets, furniture, buildings) and the small drawing helpers |
| `draw/actor.gd` | A character, pet or car standing in the world |
| `draw/canvas.gd`, `draw/preview.gd` | Blank nodes that draw whatever function they are given (in the world, and in menus) |
| **`scripts/world/`** | **The places you walk around in** |
| `world/city.gd` | The street: day and night, townspeople, cars, gates and the ribbon cutting |
| `world/home.gd` | Inside the home (and neighbors' homes), decorate mode |
| `world/mall.gd` | Inside the mall: shops, vending machines, arcade |
| **`scripts/ui/`** | **Menus** |
| `ui/ui.gd` | Every button, menu and shop, the map, the character creator, the books and the scrapbook |
| `ui/books.gd` | The library's twelve stories |
| **`scripts/minigames/`** | **Jobs, classes and arcade games** |
| `minigames/mini.gd` | Runs one mini game: clock, score bar, input, paying out coins |
| `minigames/games.gd` | The base class `Game`, the shuffle `Bag`, `make(id)`, and the school, town-job and pet games |
| `minigames/games_jobs.gd` | Second tasks for jobs: teacher, dance beat, what comes next, sorting, odd one out, ladder |
| `minigames/games_arcade.gd` | The arcade's sports games and the park games |
| `minigames/games_clinic.gd` | The dentist and the doctor |
| `minigames/games_art.gd` | Art class (paint, trace, dot to dot, how a kept picture is stored) and the architect |
| **`scripts/online/`** | **Playing together and profiles** |
| `online/net.gd` | Autoload `Net`: join codes, sending positions between players, the relay server |
| `online/party.gd` | Autoload `Party`: inviting friends to a game and passing moves between players |
| `online/party_games.gd` | Tic Tac Toe, Four in a Row, Rock Paper Scissors, Hide and Seek |
| `online/party_sports.gd` | Bowling, Air Hockey, Penalty Kicks, Mini Racers for two or more |
| `online/profile.gd` | Autoload `Prof`: the player's side of profiles (signing in, sending the saved game) |
| `online/profiles.gd` | The server's side of profiles |
| `online/webhost.gd` | The server's front door: serves the browser version and passes connections to the relay |
| **`scripts/tests/`** | **Only loaded when a test switch is given** |
| `tests/test_base.gd` | What the tests share: waiting, tapping buttons, printing checks, a made-up save |
| `tests/flow_test.gd` | Plays through the whole game by itself (`--flow`) |
| `tests/shots.gd` | Saves a picture of one screen (`--shot=name`) |
| `tests/online_test.gd` | Tests that need two copies of the game or a test server |
| `tests/perf_test.gd` | Measures how much work each frame takes (`--perf`) |
| `export_web.bat` | Builds the browser version into `build/web` |
| `start_online_server.bat` | Starts the online play server on this PC and the secure link to it |
| `fonts/` | Emoji font used by the browser version |

### How it fits together

- `main.gd` creates one each of the city, home, mall, mini-game runner and UI, and `go("city")`, `go("home")` and so on shows one of them. They reach each other through `main` (for example `main.ui.place_menu(b)`).
- Game data lives in `G.save`, a plain dictionary. `G.save_game()` writes it; `G.new_save()` shows every field a new game starts with.
- A menu is a function in `ui.gd` that calls `open("Title")` and adds buttons to what it gets back.
- A mini game is a small class in one of the `minigames/` files with `init`, `update`, `draw`, `down`, `move` and `up`. `mini.gd` calls those and handles the clock and the pay.

### Adding a mini game

1. Write a class that `extends Games.Game` in the `minigames/` file it fits best. Set `title`, `how`, `pay` and `time` in `_init()`.
2. Add its id to that file's `make()`.
3. Put it on a menu: add it to `PLACE_GAMES`, `JOBS`, `SCHOOL` or `ARCADE` in `core/game.gd`.
4. For anything picked from a list, use `Games.Bag.next("a_key", list.size())` so it does not repeat.
5. Add the id to the list of games in `tests/flow_test.gd`, and a few checks of its own if it has rules worth checking.

### Style

- Tabs for indents, LF line ends, no spaces at the end of a line (`.editorconfig` sets this up in most editors).
- Two blank lines before a top-level function, class or `# ----- section` heading; one between functions inside a class.
- `##` above a function or class says what it is for; `#` comments explain a line. Comments say why, in plain words.
- Constants are `UPPER_CASE`, everything else `snake_case`, classes `PascalCase`. Names starting with `_` are private to the file.
- Before a release, install Python with FontTools and run `python scripts/tools/check_release.py --godot /path/to/godot` with the Godot console executable. It checks the startup font and runs gameplay, piano, saves, welcome, feature and outing tests with disposable data. Regenerate missing symbols with `python fonts/subset_emoji.py` and reimport the font before exporting.
- Add `--profiles` to check profile syncing, conflicts and transfer between fresh clients. The runner starts a temporary loopback server and disposes of its profiles afterward.
- With Node 18+, Playwright WebKit and Google Chrome available, run `python scripts/tools/check_release.py --godot /path/to/godot --web build/staged --previous build/web` before publishing. Supply two different prepared exports. This includes the profile checks, desktop WebKit interactions, and a Chrome update from the previous build with a disposable save, a blocked write and an offline reload. Record the source commit and package hash printed by the runner. Run from a clean source checkout used to build the export.
- For just the WebKit checks, run `node scripts/tools/check_web.cjs build/staged`. Review the PNGs in `build/web-review` for layout, icons and clipping. WebKit captures block service workers. Use the [iPad checks and navigation trial](docs/tablet-checks.md) for device testing.
- For a street comparison, use `godot --path . -- --perf=street` or open `/?perf=street` on a prepared export served from localhost. This runs a sample save. It holds the camera at Mimi's House, the Bakery and the Library at night with traffic hidden, then restores the actors for a four-second walk. Compare the `PERF` lines at the same viewport size and renderer. Record the median of at least three runs per build. Use the regular `--perf` mode for the broader scene comparison.
- Buildings and window lights are prepared together as the camera approaches. Keep the visible front in one drawing command when possible (see `Facade` in `art.gd`). Check signs, locked buildings, window lights and house upgrades if you change the shared masks or camera margin.

## Testing from the command line

```
godot --path . -- --flow          # plays through the whole game automatically and prints a report
godot --path . -- --shot=city     # saves a picture of one screen into shots/
godot --path . -- --perf          # how long a frame takes in the street and a mini game (--perf=parts: which layer costs most)
godot --path . -- --mphost        # play-together test: start this one first...
godot --path . -- --mpjoin        # ...then this one in a second window while the first waits
python scripts/tools/check_party.py --godot godot # All multiplayer games with isolated clients and a local relay
godot --path . -- --partyhost=ttt # play-together game test (ttt, c4, rps, hide, bowl, hockey, goal or kart): start this one first...
godot --path . -- --partyjoin     # ...then this one (hide needs two of these). The copies play by themselves
http://localhost:24843/?flow                 # the same play-through inside the browser version (results in the browser console)
godot --headless --path . -- --relay=24899   # online test: start a test server...
godot --path . -- --proftest                 # ...then the profile test...
godot --path . -- --mphost=net               # ...or a host...
godot --path . -- --mpjoin=net               # ...then a friend
```
