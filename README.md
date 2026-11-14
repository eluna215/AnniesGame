# AnniesGame — "Bloomville"

A side-scrolling city life game for kids, made with Godot 4.7.

## How to play it

1. Open Godot, choose **Import**, and pick `project.godot` in this folder.
2. Press **F5** (or the Play button, top right).

Controls: tap/click anywhere to walk there, or hold the ◀ ▶ buttons (arrow keys also work).
Tap a building to walk to it and go in. Tap people to talk. Tap **Map** at the top to travel fast.

## What's in the game

- Character creator with up to 6 characters: 14 hairstyles, 7 eyes, 7 mouths, cheek marks, 11 tops, 6 bottoms, 16 hats, 8 glasses and 9 extras (backpack, cape, wings, balloon...)
- Three districts: Downtown, then Uptown and Seaside, which you open with coins at their gates
- Four neighbor houses you can visit (Mimi, Otto, Juno, Leo). Say hi once a day for a gift
- A town map button that shows every place, locked or unlocked
- Daily goals (the star button) that pay bonus coins, and a how-to-play screen (the ? button)
- Library (memory pairs), ice cream stand (stack the scoops), farm (pick ripe veggies) and beach (fishing)
- Seven kinds of pet (hamster, bunny, kitten, puppy, fox, panda, unicorn) with 10 accessories, spots, treats, and pet furniture for the home
- School asks how hard class should be, then offers Numbers, Letters and Shapes at that level:
  - Easy: learn and trace numbers 1-9, letters A-Z and six shapes with a finger. No clock
  - Medium: count the dots, find the missing letter, find the named shape
  - Hard: add and take away, spell the whole word, finish the pattern
- Job Center listing every job, each with its own mini game: teacher, mail carrier (find the matching stamp), chef (serve customers before they get angry), bank teller (count out the right coins), doctor, dentist, police officer, firefighter
- The character changes into the job's uniform while a job is running, and back afterwards
- Race Track: steer a kart between three lanes, dodge cones, grab stars, beat three other racers
- A caterpillar hides somewhere in town every in-game day. A message says when a new one is out; tap it for 20 coins
- Play together: one player starts a game and gets a code, friends type the code to join, and everyone sees each other walking around town (see below)
- The Mall: clothes shop, home store, pet shop, vending machines for food, and an arcade (Balloon Pop, Light Chase)
- Needs: the character gets hungry, sleepy and bored. Eat, sleep at home, and play to fix them. A happy character earns a 25% job bonus; a worn-out one walks slowly
- Night life: a dance floor that lights up after 8 PM with a dance mini game, townsfolk who dance, and friendly ghosts floating behind the rooftops
- Three kinds of home and a decorate mode
- Pets (hamster, bunny, kitten, puppy) you can name, recolor and dress, plus two pet mini games in the park
- The game saves by itself

## Play together

Tap the 👫 button. One player taps **Start a game** and reads out the code; the others type it in and tap **Join**.

- **Same Wi-Fi game** works with no setup. The code is the host's local address plus two secret letters, so a wrong code is turned away.
- **Online game** works over the internet through a small server you run yourself (below). It gives a 7-letter code.
- Up to 4 players. Friends are visible in the street (not inside homes, the mall or mini games). Each player keeps their own coins and save.
- There is no chat. Players can only send four fixed emotes, and tapping a friend waves at them. Friends do see each other's character name.

### Running the online server on your PC

The server is this same game started without a window. It only passes positions, looks and emotes between the players in a room. It saves nothing and does not log addresses.

1. Double-click `start_online_server.bat` and leave its window open. (If Godot is not in your Downloads folder, edit the path inside the file.)
2. The first time, Windows may ask whether to allow Godot through the firewall. Choose **Allow**.
3. In your router's settings, forward **UDP port 24843** to this PC. Without this step only devices on your own Wi-Fi can reach the server.
4. In the game on each device, tap 👫 and type the server's address into **Grown-ups: online server**, then **Save**:
   - on the server PC itself: `127.0.0.1`
   - on other devices at home: the PC's local address (for example `10.0.0.5`)
   - on devices elsewhere: your home's public address (search "what is my IP"), or a dynamic DNS name if you set one up
5. A blue **Online game** button appears. One player taps it and shares the code; the others type it in and tap **Join**.

Good to know:

- The server only runs while the window is open and the PC is awake.
- A home's public address can change. If online play stops finding the server, check the address again.
- Giving friends the address tells them your home's public IP address. Only share it with people you know.
- The server limits itself to 64 players and 32 rooms, drops anyone who sends too many messages, and closes the connection after 5 wrong codes.
- Before releasing the game to the public, online play for children still needs a proper child-safety and privacy review (COPPA / app store family policies), and a hosted server instead of a home PC.

## Not finished yet

- **Ads and real-money purchases are placeholders.** "Watch a video" shows a countdown and "Buy coins" is free in demo mode. Real ads and payments need store accounts, child-safety settings (COPPA / Families policy) and a parental gate review before release.
- **Art and music are made from code** (simple shapes and a tiny synthesizer) so the game is playable now. Real artwork and music can replace them in `scripts/art.gd` and `scripts/sound.gd`.
- "New cities" (the world beyond the town) is only a sign at the end of the street.

## Where things are

| File | What it does |
|---|---|
| `scripts/game.gd` | Save data, prices, item lists, the list of places |
| `scripts/art.gd` | All the drawings (people, pets, furniture, buildings) |
| `scripts/city.gd` | The street, day/night, people, cars |
| `scripts/home.gd` | Inside the home and decorate mode |
| `scripts/mall.gd` | Inside the mall: shops, vending machines, arcade |
| `scripts/games.gd` | Every mini game |
| `scripts/ui.gd` | Buttons, menus, shops, character creator |
| `scripts/main.gd` | Switches between screens; test helpers at the bottom |
| `scripts/sound.gd` | Sound effects and music |
| `scripts/net.gd` | Play together: join codes, sending positions between players, and the online server |
| `start_online_server.bat` | Starts the online play server on this PC |

## Testing from the command line

```
godot --path . -- --flow          # plays through the whole game automatically and prints a report
godot --path . -- --shot=city     # saves a picture of one screen into shots/
godot --path . -- --mphost        # play-together test: start this one first...
godot --path . -- --mpjoin        # ...then this one in a second window while the first waits
godot --headless --path . -- --relay=24899   # online test: start a test server...
godot --path . -- --mphost=net               # ...then a host...
godot --path . -- --mpjoin=net               # ...then a friend
```
