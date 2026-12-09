# AnniesGame — "Bloomville"

A side-scrolling city life game for kids, made with Godot 4.7.

[How to play](#how-to-play-it) · [Multiplayer](#play-together) · [Online server setup](#running-the-online-server-on-your-pc) · [Development guide](docs/development.md) · [Roadmap](docs/ROADMAP.md)

## How to play it

1. Open Godot, choose **Import**, and pick `project.godot` in this folder.
2. Press **F5** (or the Play button, top right).

Controls: tap/click anywhere to walk there, or hold the ◀ ▶ buttons (arrow keys also work).
Tap a building to walk to it and go in. Tap people to talk. Tap **Map** at the top to travel fast.

Open **Grown-up settings** from the title screen or the town's **?** menu. **Relaxed play** pauses hunger, tiredness, and boredom, with steady walking speed and the happy job bonus. **Challenge** keeps the original needs system. Optional mini-games keep their own rules in either mode.

The settings also have separate music and sound effects controls, a reduced-motion option, and a device-wide switch for multiplayer and online profiles. Switching online access off keeps the current save on the device and closes any active online session. Reopening an existing cloud profile loads its server copy.

Open **Grown-up settings → Save tools** to download or save a Bloomville backup file, restore a backup, or recover the copy that was on the device before a restore. Backups include game progress. Device settings and the profile PIN stay on the device.

For **offline browser play**, first open Bloomville online over HTTPS or on localhost. Let the game load and wait for Save tools to report that you can reopen the link offline. Use the same address and browser profile when you go offline. Single-player progress saves on the device as you play.

At your own home, tap **Kitchen** to cook for free. Open the fridge or cupboard and drag food to a station, or tap an ingredient and then tap its destination. Try milk and strawberry in the blender, bread and cheese on the plate, or batter in the oven. Share food with your character, undo a move, or reset the worktop. The kitchen saves as you play.

Tap **👤** at home or on the street to open the **Character tray**. Choose **Home** or **Street** on a character's card to move them there and play as them. The game remembers where each character was, so you can pick up at home or on the street next time. Use **Edit characters** to create or change a character.

Find the teddy at home. Walk close and tap it to pick it up, then head out to the street. Tap it again to put it down, or press **E** to pick it up or put it down. The teddy stays with the character holding it when you switch characters, and the game saves where you leave it.

At your own home, tap **Groom pet** above the pet walking with you, or press **B**. Choose **Fur care** to brush or **Bath time** to wet, soap, rinse, and dry your pet. Swipe across its fur or use the buttons. Both activities are free, give the pet a happiness boost, and save the result.

Choose **Fetch** next to **Groom pet**, then tap the floor to throw the ball. On a keyboard, press **F** to start and **F** again to throw. Your pet runs after the ball and brings it back. Completed rounds give your pet a happiness boost and save automatically.

Tap **Fill bowl** or the food bowl itself at home. Your active pet comes over to eat and gains happiness. Filling the bowl is free, and the game saves both a filled bowl and the result of a finished meal.

Tap **Fill water** or the blue bowl to give your pet a drink. Place a **Pet bed** through **Decorate**, then tap the bed or **Pet bedtime** to settle your pet in and dim the room. Tap **Wake pet** or the bed again to wake them. Both the water bowl and bedtime state save automatically.

Open **Groom pet**, then choose **Tricks** to practice sit, spin, or high five. Three tries teach a trick, and you can choose one as the pet's favorite. Choose **Dress-up** to try owned accessories and spots and save up to three favorite outfits per pet.

Tap **Rooms** by the home entrance, or press **R**. Visit the bedroom, bathroom, and backyard, change room lights and decorations, and try the curtains, cushion toss, and wind chime. In the living room, **Fort and party** lets you build a fort, invite saved characters, and set a birthday table. In the backyard, pick obstacles in the three slots, then choose **Run course** to watch your pet try them.

Use the living room's **Toy shelf** to put out a picnic basket, toy train, or backpack. Pick them up and put them down with the same controls as the teddy. To hand one over, carry it to the shelf and choose a character who is at home with free hands.

Find the **Bakery**, **Grocery**, **Salon**, **Art and Music Studio**, and **Daycare** on the Downtown map. Decorate a cake, check out a cart of groceries, try a reversible hairstyle, stamp a collage and record a short music loop, or play through snack time, stories, dress-up, and naps with saved characters.

Choose **Playground** at the Park for swings, the slide, the sandbox, and bubbles. Open **Farm Garden** at the Farm to grow flowers, carrots, and tomatoes. Plants wait for you to water them. Tap **Story** while visiting Mimi, Otto, Juno, or Leo to help with an errand. The garden, collage, saved music loop, and neighbor story progress save automatically.

Open the **Discovery book** from your home scrapbook. Look for stickers near the Library, Studio, and Farm, and open tiny doors near the Park, Bakery, and Beach to meet Bloomies. Offer them food and try building their favorite habitat. **Weather play** changes the town's sky without moving its clock. In **Imagination mode**, place saved characters, try a pretend outfit, change the weather and props, and save up to twelve in-game snapshots.

Open **Outings** from the Town Map for the car wash, train station, dinosaur dig, campsite, moon trip, submarine trip, and robot workshop. The Race Track also links to the car wash and train station. Each outing has a way back to the street or home, and completed projects and collected items are saved.

## What's in the game

- Character creator with up to 6 characters: 14 hairstyles, 7 eyes, 7 mouths, cheek marks, 11 tops, 6 bottoms, 16 hats, 8 glasses and 9 extras (backpack, cape, wings, balloon...)
- Three districts: Downtown, then Uptown (1000 coins) and Seaside (2500 coins), which you open at their gates. Opening one is a ribbon cutting: the player walks up with big scissors, townspeople gather, and a tap snips the ribbon to confetti, balloons and cheering
- Four neighbor houses you can visit (Mimi, Otto, Juno, Leo). Say hi once a day for a gift
- A town map drawn as a real map: a winding road with every place as a little building, a pin for where you are, and locked parts of town greyed out. Tap a place to go there. Walking off the left end of the street opens it too
- Daily goals (the star button) that pay bonus coins, and a how-to-play screen (the ? button)
- Library (memory pairs, what comes next, and twelve short books to read), ice cream stand (stack the scoops), farm (pick ripe veggies) and beach (fishing)
- Seven kinds of pet (hamster, bunny, kitten, puppy, fox, panda, unicorn) with 10 accessories, spots, treats, and pet furniture for the home
- School asks how hard class should be, then offers Numbers, Letters and Shapes at that level:
  - Easy: learn and trace numbers 1-9, letters A-Z and six shapes with a finger. No clock
  - Medium: count the dots, find the missing letter, find the named shape
  - Hard: add and take away, spell the whole word, finish the pattern
- Art class at school, with no clock: paint freely (12 colours, 3 brushes, fill, undo), trace over a faint picture, or join numbered dots and colour in what appears (20 pictures). When a picture is finished the player chooses to keep it or not
- A scrapbook at home (the Scrapbook button) holds the kept pictures, 50 pages at most. When it is full, keeping a new one takes out the oldest; any page can be taken out by hand
- Nothing repeats needlessly: words, pictures, dishes, tunes and puzzle pairs are dealt from a shuffled bag, so each comes up once before any comes back, and tracing lessons, race rivals and billiard racks are mixed up every time
- Job Center listing every job. Most jobs have two tasks to choose from:
  - Architect: build a bridge from wood, stone, steel and pillars with a limited number of parts, then watch three travellers (from a walker up to an elephant) try to cross it
  - Teacher: check sums shown as dots and numbers, right or wrong (Easy, Medium or Hard)
  - Mail carrier: find the stamp hidden under the tiles, or sort letters into the mailbox of the same colour
  - Chef: make each dish from its ingredients; the counter always has everything the dish needs
  - Librarian: find the book pairs, or work out what comes next in a row of colors, shapes or numbers
  - Bank teller: count out the money a customer needs, or sort coins into jars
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
- The Mall: clothes shop, home store, pet shop, vending machines for food, and an arcade with eight games:
  - Balloon Pop and Whack the Mole (tap the moles, not the bunny)
  - Bowling: tap to stop the sliding ball, tap again to roll where the arrow points. 5 turns of 2 balls
  - Billiards: drag to aim the white ball, let go to shoot the coloured balls into the holes
  - Basketball: tap when the arrow is in the green part of the power bar
  - Soccer Kicks: tap where to kick, past a keeper who runs from side to side
  - Air Hockey against a robot, and Mini Racers: a race seen from above, 3 laps against three other cars
  - Bowling, soccer, air hockey and racing can also be played with friends (see "Games to play together")
- Needs: the character gets hungry, sleepy and bored. Eat, sleep at home, and play to fix them. A happy character earns a 25% job bonus; a worn-out one walks slowly
- Night life: a dance floor that lights up after 8 PM with two mini games (copy the moves, or tap in time to falling notes at Easy, Medium or Hard), townsfolk who dance, and friendly ghosts floating behind the rooftops
- Three kinds of home and a decorate mode
- Pets (hamster, bunny, kitten, puppy) you can name, recolor and dress
- The game saves by itself
- Profiles: a name and a 4-digit secret number that keep a player's game on the family's server PC, so it can be opened from any device

## Play together

Tap the 👫 button. One player taps **Start a game** and reads out the code; the others type it in and tap **Join**.

- **Same Wi-Fi game** works with no setup. The code is the host's local address plus two secret letters, so a wrong code is turned away.
- **Online game** works over the internet through a small server you run yourself (below). It gives a 7-letter code.
- **iPads and other tablets** play the browser version: they open a link in Safari. In the browser only online games are offered, and codes are typed on an on-screen keypad.
- Up to 4 players. Friends are visible in the street and appear together during shared activities and visits. Each player keeps their own coins and save.
- There is no chat. Players can only send four fixed emotes, and tapping a friend waves at them. Friends do see each other's character name.

### Games to play together

These only appear on the 👫 screen once a friend has joined. One player taps a game, the friends get a "wants to play" prompt, and the game starts for everyone who taps **Play!**

- **Tic Tac Toe** and **Four in a Row**: two players take turns.
- **Rock Paper Scissors**: two players, first to win 2 rounds.
- **Hide and Seek**: 2 to 4 players, in a house. One player is picked to seek. The hiders have 15 seconds to tap a spot and turn into a piece of furniture (tap again to change which). The seeker then has 60 seconds to tap the furniture that is really a friend; tapping real furniture costs 5 seconds. Every few seconds a hider's furniture gives a small shake that gives it away.
- **Bowling**: 2 to 4 players take turns, 3 turns of 2 balls each. Most pins wins.
- **Air Hockey**: two players, one pad each. First to 5 goals, or the most after 90 seconds.
- **Penalty Kicks**: two players take turns to kick and to keep goal. Both secretly pick left, middle or right; the same side is a save. 6 kicks.
- **Mini Racers**: 2 to 4 cars on one track. First to finish 3 laps wins.
- **Decorate a cake**, **Build a fort**, and **Shared scavenger hunt** let everyone work on the same project. **Home visit** and **Birthday visit** show the host's home colors and furnishings, with objects and fixed emotes that everyone can use.
- Competitive games award coins. Shared projects and visits are untimed and leave both players' saved homes and coins as they were. If a player leaves, the activity closes for the others.
- The player who started the game is the referee: their copy keeps the board and checks every move.

### Running the online server on your PC

The server is this same game started without a window. It does two jobs on port 24843: it hands the browser version of the game to anyone who opens its link, and it passes positions, looks and emotes between the players in a room. It saves nothing and does not log addresses.

1. Double-click `export_web.bat` once (and again whenever the game changes). It builds the browser version into `build/web`. It needs Godot's export templates.
2. Double-click `start_online_server.bat` and leave its window open. A second, minimized window is the game server itself. (If Godot is not in your Downloads folder, edit the path inside both files.)
3. The window shows the secure link to your PC. With Tailscale installed and signed in, it is a fixed link ending in `.ts.net` (see "A link that stays the same"). Without Tailscale it falls back to a Cloudflare quick tunnel (`server/cloudflared.exe`, a free download from github.com/cloudflare/cloudflared) and shows a link ending in `trycloudflare.com` that is new on every start.
4. **iPads and tablets:** open the link in Safari and tap Play. Tap 👫, then **Start an online game** and share the code, or type a friend's code on the keypad and tap **Join**. Nothing else needs setting up.
5. **The desktop game:** tap 👫 and type an address into **Grown-ups: online server**, then **Save**. On the server PC use `127.0.0.1`; anywhere else paste the link. A blue **Online game** button appears.

Good to know:

- The first Web load, online multiplayer, and profile sync need the minimized game server window open and the PC awake. Cached single-player can reopen offline at the same address. The Tailscale link itself stays on in the background, even after a restart.
- The link does not show your home's IP address. Anyone who has the link can open the game, but they still need a code to join a game.
- Without a profile, each iPad keeps its save inside Safari, tied to the link: a new link starts a new game. With a profile (below) the game comes back on any link or device.
- The first load downloads the Web build. Save tools reports when the browser has cached the files for offline startup and offers a reload when an update is ready.
- No router changes are needed. At home, devices on your Wi-Fi can also use `http://<this PC's local address>:24843` in a browser if Windows Firewall allows Godot.
- The server limits itself to 64 players and 32 rooms, drops anyone who sends too many messages, and closes the connection after 5 wrong codes.
- The Cloudflare fallback's account-less tunnels have no uptime guarantee and fall under Cloudflare's online terms of use.
- Before releasing the game to the public, online play for children still needs a proper child-safety and privacy review (COPPA / app store family policies), and a hosted server instead of a home PC.

### Profiles

When the online server is set up, the title screen shows a **My profile** button.

- A profile is a name (letters only, up to 12) and a 4-digit secret number, both typed on an on-screen keypad.
- **I'm new** makes a profile that starts with the game as it is on that device. **I have a profile** opens one from any device or link.
- While a profile is open, the game is saved on the server PC about every 15 seconds, in `server/profiles` (one small file per profile). Back that folder up to keep the kids' games; delete a file to remove a profile. The folder is not in git.
- The device remembers the profile, so next time the player is signed in already. **Switch** closes it and leaves a fresh game for the next player.
- The secret number is stored scrambled. Five wrong tries lock a profile for five minutes. There is room for 50 profiles.
- If two devices have different progress for the same profile, syncing pauses. A grown-up can open **Save tools → Compare device and cloud copies** to choose which progress to keep. The other copy is available under **Restore previous progress**.
- Re-export the Web game and restart the host with the matching Bloomville build when updating profile sync. Existing profile names, secret numbers, and server saves still work.
- A forgotten secret number cannot be looked up. A grown-up can delete the profile's file so the name can be made again (the game in it is lost).

### A link that stays the same

`start_online_server.bat` uses **Tailscale Funnel** when Tailscale is installed. It is free and needs no domain name.

1. Install Tailscale on the server PC (tailscale.com/download) and sign in. Signing in makes the free account.
2. Run `start_online_server.bat`. The first time, Tailscale asks you to approve Funnel for your account: run `tailscale funnel --bg 24843` in a terminal, open the link it prints, and approve.
3. From then on the bat shows the same link every time, like `https://your-pc.your-tailnet.ts.net`. The link includes the PC's name; rename the machine in Tailscale's admin page if you want a different one.

- The Funnel setting is remembered by Tailscale and stays on after a restart. To turn the link off: `tailscale funnel --https=443 off`.
- The link is public: anyone who has it can open the game. Players still need a code to join a game and a secret number to open a profile.
- Other ways to get a fixed link: a Cloudflare named tunnel (needs a domain name you own, about $10 a year) or ngrok (a free fixed address, but visitors see a warning page first).

The game itself needs no change for any of these: in a browser it talks to whatever address the page came from.

## Not finished yet

- **There are no ads in the game.** Real-money purchases are a placeholder: "Buy coins" is free in demo mode. Real payments need store accounts, child-safety settings (COPPA / Families policy) and a parental gate review before release.
- **Art and music are made from code** (simple shapes and a tiny synthesizer) so the game is playable now. The drawing scripts live in `scripts/draw/`, and the synthesizer lives in `scripts/core/sound.gd`.
- "New cities" (the world beyond the town) is only a sign at the end of the street.
