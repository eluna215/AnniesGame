extends Node
## Global game data: the save file, the item catalogue and the city layout.

signal changed
signal emoji_font_changed
signal toast(msg)

const GY := 430.0                 # y of the pavement line in world space
const SAVE_PATH := "user://save.dat"
const SaveFile = preload("res://scripts/core/save_file.gd")
const DEVICE_SETTINGS_PATH := "user://device_settings.cfg"
const DEVICE_DEFAULTS := {"reduced_motion": false, "online": true}
const KitchenProps = preload("res://scripts/world/kitchen_props.gd")
const PortableProp = preload("res://scripts/world/portable_prop.gd")
const HomePlay = preload("res://scripts/world/home_play.gd")
const TownPlay = preload("res://scripts/world/town_play.gd")
const Discovery = preload("res://scripts/world/discovery.gd")
const AdventureData = preload("res://scripts/world/adventure_data.gd")
const SaveFiles = preload("res://scripts/core/save_files.gd")
const DAY_SECONDS := 300.0        # real seconds for one in-game day
const MAX_CHARS := 6

const OPT := {
	"skin": ["#ffe0c4", "#f6c8a0", "#e0a676", "#c1845a", "#94603c", "#6b4226"],
	"hair": ["bald", "short", "bob", "long", "puffs", "spiky", "pony", "curly", "buns", "pigtails", "afro", "side", "braid", "mohawk"],
	"hairColor": ["#2b1d14", "#111111", "#5a3a1e", "#a5642a", "#e8b54a", "#f26b4f", "#c0392b", "#ff8ac4", "#8e44ad", "#6b7bff", "#4fd1c5", "#27ae60", "#eeeeee"],
	"eyes": ["dot", "big", "happy", "lash", "wink", "sleepy", "sparkle"],
	"mouth": ["smile", "open", "tiny", "grin", "tongue", "cat", "teeth"],
	"face": ["none", "freckles", "hearts", "whiskers", "star", "bandage"],
	"top": ["tee", "stripes", "dress", "polka", "hoodie", "overalls", "star", "heart", "jersey", "sailor", "jacket"],
	"bottom": ["pants", "shorts", "skirt", "jeans", "tutu", "leggings"],
	"colors": ["#ff6b6b", "#ff9f43", "#ffd93d", "#6bcb77", "#b8f2e6", "#4d96ff", "#9b5de5", "#ff8ac4", "#ffb7d5", "#ffffff", "#8d6748", "#3d3d5c", "#2b2b3a", "#00c2c7"],
	"hat": ["none", "cap", "beanie", "bow", "flower", "party", "straw", "catears", "bunnyears", "headphones", "cowboy", "tophat", "pirate", "wizard", "halo", "crown"],
	"glasses": ["none", "round", "eyepatch", "monocle", "shades", "heart", "goggles", "star"],
	"acc": ["none", "balloon", "bowtie", "scarf", "necklace", "backpack", "medal", "cape", "wings"],
}

# Things you can wear. Price 0 = free for everyone.
const WEAR := {
	"hat": {"none": 0, "cap": 0, "beanie": 0, "bow": 0, "flower": 30, "party": 40, "straw": 40, "catears": 50, "bunnyears": 50,
		"headphones": 60, "cowboy": 70, "tophat": 90, "pirate": 90, "wizard": 100, "halo": 120, "crown": 150},
	"glasses": {"none": 0, "round": 0, "eyepatch": 40, "monocle": 50, "shades": 60, "heart": 60, "goggles": 70, "star": 80},
	"top": {"tee": 0, "stripes": 0, "dress": 0, "polka": 0, "hoodie": 50, "overalls": 50, "star": 70, "heart": 40, "jersey": 60, "sailor": 70, "jacket": 80},
	"acc": {"none": 0, "balloon": 25, "bowtie": 30, "scarf": 30, "necklace": 40, "backpack": 50, "medal": 60, "cape": 90, "wings": 150},
}
const WEAR_NAMES := {
	"flower": "Flower clip", "party": "Party hat", "tophat": "Top hat", "crown": "Crown", "straw": "Straw hat",
	"catears": "Cat ears", "bunnyears": "Bunny ears", "headphones": "Headphones", "cowboy": "Cowboy hat",
	"pirate": "Pirate hat", "wizard": "Wizard hat", "halo": "Halo",
	"shades": "Sunglasses", "star": "Star", "heart": "Heart", "eyepatch": "Eye patch", "monocle": "Monocle", "goggles": "Goggles",
	"hoodie": "Hoodie", "overalls": "Overalls", "jersey": "Jersey", "sailor": "Sailor top", "jacket": "Jacket",
	"balloon": "Balloon", "bowtie": "Bow tie", "scarf": "Scarf", "necklace": "Necklace", "backpack": "Backpack",
	"medal": "Medal", "cape": "Hero cape", "wings": "Fairy wings",
}

const DISTRICTS := {
	1: {"name": "Downtown", "icon": "🏙️", "cost": 0},
	# A job pays about 30 to 60 coins and the daily goals 90, so Uptown is roughly 25 jobs
	# of saving up and Seaside roughly 60. These are the big things to save for.
	2: {"name": "Uptown", "icon": "🌆", "cost": 1000},
	3: {"name": "Seaside", "icon": "🏖️", "cost": 2500},
	4: {"name": "Greenwood", "icon": "🌿", "cost": 3200},
	5: {"name": "Hilltop", "icon": "⛰️", "cost": 4600},
}

# Neighbors whose houses you can visit.
const NEIGHBORS := {
	"mimi": {"name": "Mimi", "room": 900, "wall": "#ffd1dc", "floor": "#e8d2b0",
		"items": [["rug", 520], ["bed", 330], ["plant", 470], ["bookshelf", 620], ["picture", 480], ["toybox", 780]],
		"char": {"name": "Mimi", "skin": "#f6c8a0", "hair": "buns", "hairColor": "#ff8ac4", "eyes": "sparkle", "mouth": "smile", "face": "hearts",
			"top": "heart", "topColor": "#ff8ac4", "bottom": "tutu", "bottomColor": "#ffffff", "shoes": "#9b5de5", "hat": "none", "glasses": "none", "acc": "none"},
		"pet": {"type": "cat", "color": "#ffffff", "acc": "bow"},
		"lines": ["Welcome to my house!", "Do you like my room? Pink is the best!", "My kitty is called Snowball!", "Come back any time!"]},
	"otto": {"name": "Otto", "room": 1300, "wall": "#cdeffd", "floor": "#8d6748",
		"items": [["sofa", 360], ["tv", 580], ["fishtank", 800], ["clock", 470], ["piano", 1030], ["lamp", 1180]],
		"char": {"name": "Otto", "skin": "#c1845a", "hair": "afro", "hairColor": "#2b1d14", "eyes": "big", "mouth": "grin", "face": "none",
			"top": "jersey", "topColor": "#4d96ff", "bottom": "shorts", "bottomColor": "#3d3d5c", "shoes": "#ff6b6b", "hat": "headphones", "glasses": "none", "acc": "none"},
		"lines": ["Hey! Want to hear my piano?", "I love music more than anything!", "My fish are named Do, Re and Mi.", "The dance floor at night is so cool!"]},
	"juno": {"name": "Juno", "room": 1300, "wall": "#e6d9ff", "floor": "#9aa7b8",
		"items": [["rug", 700], ["bookshelf", 330], ["table", 520], ["beanbag", 700], ["picture", 620], ["plant", 880], ["bed", 1090]],
		"char": {"name": "Juno", "skin": "#94603c", "hair": "braid", "hairColor": "#111111", "eyes": "lash", "mouth": "smile", "face": "freckles",
			"top": "jacket", "topColor": "#9b5de5", "bottom": "jeans", "bottomColor": "#4d96ff", "shoes": "#ffffff", "hat": "none", "glasses": "round", "acc": "necklace"},
		"lines": ["Oh hello! I was just reading.", "Books take you anywhere!", "Have you tried working at the library?", "I'm a doctor at the hospital, you know!"]},
	"leo": {"name": "Leo", "room": 900, "wall": "#fff7e0", "floor": "#7fc8a9",
		"items": [["beanbag", 330], ["fridge", 500], ["plant", 620], ["tv", 760], ["picture", 400]],
		"char": {"name": "Leo", "skin": "#e0a676", "hair": "spiky", "hairColor": "#e8b54a", "eyes": "happy", "mouth": "teeth", "face": "none",
			"top": "tee", "topColor": "#ffd93d", "bottom": "shorts", "bottomColor": "#00c2c7", "shoes": "#ff9f43", "hat": "straw", "glasses": "shades", "acc": "none"},
		"pet": {"type": "dog", "color": "#c98f5a", "acc": "bandana"},
		"lines": ["Welcome to the beach house, dude!", "The fish are biting today!", "Sandy says woof!", "Life is better by the sea."]},
}

# Daily goals: id -> [text, how many times]
const GOAL_DEFS := {
	"job": ["Do 2 jobs", 2], "class": ["Go to School and finish an activity", 1], "visit": ["Visit a neighbor's house", 1],
	"talk": ["Say hi to 3 people", 3], "eat": ["Eat something yummy", 1], "arcade": ["Play an arcade game", 1],
	"pet": ["Play a game with your pet", 1], "shop": ["Buy something new", 1],
}
const GOAL_REWARD := 30
const STAR_LIMIT := 999_999_999

const HOMES := {
	"apartment": {"name": "Apartment", "price": 0, "room": 900, "w": 230, "h": 260, "color": "#ffb86b", "roof": "flat"},
	"cottage": {"name": "Cottage", "price": 400, "room": 1300, "w": 270, "h": 200, "color": "#ffe08a", "roof": "tri", "place": "cottage"},
	"mansion": {"name": "Mansion", "price": 1200, "room": 1900, "w": 370, "h": 260, "color": "#f3d9ff", "roof": "tri", "place": "mansion"},
	"garden_house": {"name": "Garden House", "price": 2200, "room": 2450, "w": 440, "h": 245, "color": "#a5d8b2", "roof": "tri", "place": "garden_house"},
	"hilltop_estate": {"name": "Hilltop Estate", "price": 3800, "room": 3200, "w": 550, "h": 285, "color": "#d0c5ef", "roof": "tri", "place": "hilltop_estate"},
}
const HOME_STATE_KEYS := ["home", "kitchen", "home_play", "pet_bowl_full", "pet_water_full"]
const WALLS := ["#ffe6b3", "#ffd1dc", "#cdeffd", "#d8f5c8", "#e6d9ff", "#fff7e0", "#ffc9a8"]
const FLOORS := ["#d19a66", "#b07a4a", "#8d6748", "#e8d2b0", "#9aa7b8", "#7fc8a9"]

# Furniture. layer 0 = on the floor under everything, 1 = on the wall, 2 = standing.
const FURN := {
	"bed": {"name": "Bed", "price": 0, "w": 170, "layer": 2},
	"lamp": {"name": "Lamp", "price": 0, "w": 60, "layer": 2},
	"plant": {"name": "Plant", "price": 25, "w": 70, "layer": 2},
	"clock": {"name": "Wall clock", "price": 30, "w": 60, "layer": 1},
	"picture": {"name": "Picture", "price": 35, "w": 90, "layer": 1},
	"rug": {"name": "Rug", "price": 40, "w": 210, "layer": 0},
	"toybox": {"name": "Toy box", "price": 45, "w": 110, "layer": 2},
	"table": {"name": "Table", "price": 50, "w": 130, "layer": 2},
	"beanbag": {"name": "Bean bag", "price": 55, "w": 110, "layer": 2},
	"sofa": {"name": "Sofa", "price": 80, "w": 180, "layer": 2},
	"bookshelf": {"name": "Bookshelf", "price": 90, "w": 120, "layer": 2},
	"fridge": {"name": "Fridge", "price": 110, "w": 90, "layer": 2},
	"tv": {"name": "TV", "price": 120, "w": 140, "layer": 2},
	"fishtank": {"name": "Fish tank", "price": 150, "w": 120, "layer": 2},
	"piano": {"name": "Piano", "price": 220, "w": 150, "layer": 2},
	"toyball": {"name": "Pet ball", "price": 15, "w": 50, "layer": 2},
	"petbowl": {"name": "Pet bowl", "price": 20, "w": 70, "layer": 2},
	"petbed": {"name": "Pet bed", "price": 60, "w": 110, "layer": 2},
	"cattree": {"name": "Climbing tree", "price": 130, "w": 110, "layer": 2},
	"desk": {"name": "Desk", "price": 70, "w": 130, "layer": 2},
	"wardrobe": {"name": "Wardrobe", "price": 100, "w": 110, "layer": 2},
	"stars": {"name": "Star lights", "price": 45, "w": 150, "layer": 1},
}

const PET_TYPES := {
	"hamster": {"name": "Hamster", "price": 60, "color": "#f5d6a0"},
	"bunny": {"name": "Bunny", "price": 100, "color": "#ffffff"},
	"cat": {"name": "Kitten", "price": 120, "color": "#f2a65a"},
	"dog": {"name": "Puppy", "price": 120, "color": "#c98f5a"},
	"fox": {"name": "Fox", "price": 150, "color": "#ff9f43"},
	"panda": {"name": "Panda", "price": 180, "color": "#ffffff"},
	"unicorn": {"name": "Unicorn", "price": 300, "color": "#ffffff"},
}
const PET_COLORS := ["#c98f5a", "#8d6748", "#f2a65a", "#ff9f43", "#9aa0a8", "#ffffff", "#4a4a55", "#f5d6a0", "#ffb7d5", "#b583f0", "#a8d8ff", "#7fd98c"]
# Pet accessories and their prices (0 = free).
const PET_ACC := {"none": 0, "collar": 0, "bow": 0, "scarf": 20, "party": 20, "bandana": 25, "flower": 25, "glasses": 40, "cape": 60, "crown": 100}
const TREAT_COST := 5

# What you can do inside each place: [button label, mini game id]
const PLACE_GAMES := {
	"bank": [["🏦 Bank teller: count out coins", "bank"], ["🪙 Bank teller: sort the coins", "coinsort"]],
	"track": [["🏁 Start a race", "race"]],
	"library": [["📚 Librarian: find the pairs", "pairs"], ["🔮 Librarian: what comes next?", "shelf"]],
	"icecream": [["🍦 Work at the ice cream stand", "icecream"]],
	"farm": [["🚜 Farmer: pick the veggies", "farm"], ["🐤 Farmer: find the lost chick", "chick"]],
	"beach": [["🎣 Go fishing", "fish"]],
	"post": [["📬 Mail carrier: match the stamps", "mail"], ["📮 Mail carrier: sort the mail", "mailsort"]],
	"cafe": [["🍔 Work as a chef", "chef"]],
	"park": [["🔎 Scavenger hunt", "hunt"], ["🚦 Red light, green light", "redlight"], ["🙈 Hide and seek", "hide"]],
	"fern_trail": [["🔎 Scavenger hunt", "hunt"]],
	"dance": [["💃 Dance party: copy the moves", "dance"], ["🎵 Dance beat: tap in time", "rhythm"]],
	"hospital": [["🩺 Doctor: help the patients", "doctor"], ["🥦 Doctor: healthy or treat?", "healthy"]],
	"dentist": [["🦷 Dentist: clean the teeth", "dentist"], ["🍬 Dentist: find the candy", "cavity"]],
	"police": [["🚓 Police officer: on patrol", "cop"], ["🔍 Police officer: spot the clue", "clue"]],
	"fire": [["🚒 Firefighter: put out fires", "fire"], ["🪜 Firefighter: climb the ladder", "ladder"]],
}

# Jobs with more than one task: the first is the job's own id, the rest are extra mini games.
const JOB_TASKS := {
	"mail": ["mail", "mailsort"], "pairs": ["pairs", "shelf"], "bank": ["bank", "coinsort"],
	"doctor": ["doctor", "healthy"], "dentist": ["dentist", "cavity"], "cop": ["cop", "clue"],
	"fire": ["fire", "ladder"], "farm": ["farm", "chick"],
}
# Which job each extra mini game belongs to (for the uniform).
const JOB_OF := {"pastry":"chef","mailsort": "mail", "shelf": "pairs", "coinsort": "bank", "healthy": "doctor",
	"cavity": "dentist", "clue": "cop", "ladder": "fire", "chick": "farm"}

# Mini games that ask how hard they should be: 0 = easy, 1 = medium, 2 = hard.
const LEVELED := ["teacher", "rhythm"]
## The arcade's games, and the play-together game (party.gd) that goes with some of them.
const ARCADE := [["🎈 Balloon Pop", "balloons", ""], ["🔨 Whack the Mole", "mole", ""], ["🎳 Bowling", "bowl", "p_bowl"],
	["🎱 Billiards", "pool", "p_pool"], ["🏀 Basketball", "hoops", ""], ["⚽ Soccer Kicks", "goal", "p_goal"],
	["🏒 Air Hockey", "hockey", "p_hockey"], ["🏎️ Mini Racers", "kart", "p_kart"]]
## Extra park games for players who have a pet.
const PET_GAMES := [["🦴 Treat catch", "treats"], ["🐾 Pet hide and seek", "pethide"]]


func is_arcade(gid: String) -> bool:
	return ARCADE.any(func(a): return a[1] == gid)
const LEVEL_NAMES := ["🌱 Easy", "🌟 Medium", "🚀 Hard"]

# The Job Center offers starter jobs. Career Hall keeps all district jobs as they unlock.
# [button label, mini game id, city level needed]
const JOBS := [
	["🍎 Teacher", "teacher", 1], ["📬 Mail carrier", "mail", 1], ["🍔 Chef", "chef", 1], ["📚 Librarian", "pairs", 1],
	["🏦 Bank teller", "bank", 1], ["🏗️ Architect", "architect", 1],
	["🩺 Doctor", "doctor", 2], ["🦷 Dentist", "dentist", 2], ["🚓 Police officer", "cop", 2], ["🚒 Firefighter", "fire", 2],
	["🍦 Ice cream seller", "icecream", 3], ["🚜 Farmer", "farm", 3],
]

# School: for each difficulty, the three subjects as [button label, what you do, mini game id]
const SCHOOL_LEVELS := [["easy", "🌱 Easy", "Learn and trace. No clock, take your time!"],
	["medium", "🌟 Medium", "Quick questions. A wrong answer costs time."],
	["hard", "🚀 Hard", "Tricky questions for big kids!"]]
const SCHOOL := {
	"easy": [["🔢 Numbers", "Learn and trace 1 to 9", "trace_num"], ["🔤 Letters", "Learn and trace A to Z", "trace_abc"], ["🔺 Shapes", "Learn and trace shapes", "trace_shape"]],
	"medium": [["🔢 Numbers", "Count the dots", "math"], ["🔤 Letters", "Find the missing letter", "spell"], ["🔺 Shapes", "Find the right shape", "shapes"]],
	"hard": [["🔢 Numbers", "Add and take away", "sums"], ["🔤 Letters", "Spell the whole word", "words"], ["🔺 Shapes", "What comes next?", "pattern"]],
}

# What the character wears while doing each job (only while the mini game is running).
const JOB_LOOK := {
	"teacher": {"hat": "teacher", "top": "jacket", "topColor": "#3d3d5c", "bottom": "pants", "bottomColor": "#8d6748", "glasses": "round"},
	"mail": {"hat": "mail", "top": "jacket", "topColor": "#4d96ff", "bottom": "shorts", "bottomColor": "#3d3d5c", "acc": "backpack"},
	"chef": {"hat": "chef", "top": "tee", "topColor": "#ffffff", "bottom": "pants", "bottomColor": "#2b2b3a", "acc": "scarf"},
	"pairs": {"hat": "none", "top": "stripes", "topColor": "#8d6748", "bottom": "pants", "bottomColor": "#3d3d5c", "glasses": "round"},
	"bank": {"hat": "none", "top": "jacket", "topColor": "#2b2b3a", "bottom": "pants", "bottomColor": "#2b2b3a", "acc": "bowtie"},
	"doctor": {"hat": "doctor", "top": "jacket", "topColor": "#ffffff", "bottom": "pants", "bottomColor": "#b8f2e6", "acc": "none"},
	"dentist": {"hat": "doctor", "top": "tee", "topColor": "#b8f2e6", "bottom": "pants", "bottomColor": "#b8f2e6", "acc": "none"},
	"cop": {"hat": "police", "top": "jacket", "topColor": "#4d96ff", "bottom": "pants", "bottomColor": "#3d3d5c", "acc": "medal"},
	"fire": {"hat": "fire", "top": "hoodie", "topColor": "#ff6b6b", "bottom": "pants", "bottomColor": "#ffd93d", "acc": "none"},
	"icecream": {"hat": "scoop", "top": "stripes", "topColor": "#ff8ac4", "bottom": "shorts", "bottomColor": "#ffffff", "acc": "none"},
	"farm": {"hat": "straw", "top": "overalls", "topColor": "#ff6b6b", "bottom": "jeans", "bottomColor": "#4d96ff", "acc": "none"},
	"architect": {"hat": "hardhat", "top": "jacket", "topColor": "#ff9f43", "bottom": "jeans", "bottomColor": "#4d96ff", "acc": "none"},
	"race": {"hat": "helmet", "top": "jersey", "topColor": "#ff6b6b", "bottom": "pants", "bottomColor": "#2b2b3a", "glasses": "none", "acc": "none"},
}

const BUG_REWARD := 20

# Art class at school: [button label, what you do, mini game id]
const ART := [["🖌️ Paint", "Paint anything you like", "art_paint"], ["✏️ Trace", "Go over a faint picture", "art_trace"],
	["🔢 Dot to dot", "Join the numbered dots", "art_dots"]]
const PIANO = preload("res://scripts/minigames/piano_songs.gd").SONGS
const PIANO_EASY_SUFFIX := "_easy"
const SCRAP_MAX := 50             # pages in the scrapbook at home
const TINY_DOORS := {
	"downtown": {"place": "library", "offset": -101.0, "name": "Sleepy Knock", "clue": "Where stories live", "color": Color("#567eab")},
	"uptown": {"place": "house3", "offset": 93.0, "name": "Mouse Gardener", "clue": "Near a lavender roof", "color": Color("#8c66a5")},
	"seaside": {"place": "beach", "offset": 173.0, "name": "Shy Crab", "clue": "Where sand meets the sea", "color": Color("#ce734b")},
}
const TOWN_STICKERS := {
	"shadow_show": {"name": "Library Shadow Show", "hint": "A show after dark", "background": Color("#b7acd8")},
	"duck_parade": {"name": "Park Duck Parade", "hint": "Take a seat in the park", "background": Color("#b9dbab")},
	"shell_song": {"name": "Seaside Shell Song", "hint": "Three shells make a song", "background": Color("#a9d9dc")},
}


func has_door_sticker(id: String) -> bool:
	return save.door_stickers.get(id, false) == true


## The bonus is earned by the set, including saves made before the bonus existed.
func has_all_door_stickers() -> bool:
	return TINY_DOORS.keys().all(has_door_sticker)


func collect_door_sticker(id: String) -> bool:
	if not TINY_DOORS.has(id) or place_locked(place(TINY_DOORS[id].place)) or has_door_sticker(id):
		return false
	save.door_stickers[id] = true
	save_game()
	return true


func has_town_sticker(id: String) -> bool:
	return save.town_stickers.get(id, false) == true


func collect_town_sticker(id: String) -> bool:
	if not TOWN_STICKERS.has(id) or has_town_sticker(id):
		return false
	save.town_stickers[id] = true
	save_game()
	return true


## The scrapbook: the pictures from art class that the player chose to keep, oldest first.
func scrap() -> Array:
	if not save.has("scrap"):
		save["scrap"] = []
	return save.scrap


## Puts a picture in the scrapbook. When all the pages are used, the oldest one makes room.
func scrap_add(page: Dictionary) -> void:
	var s = scrap()
	while s.size() >= SCRAP_MAX:
		_remove_page(s, 0)
	page["day"] = save.day
	s.append(page)
	save_game()


func scrap_remove(i: int) -> void:
	var s = scrap()
	if i >= 0 and i < s.size():
		_remove_page(s, i)
		save_game()


# A frame points at a page, so a picture never needs a second copy in a save.
func _remove_page(pages: Array, index: int) -> void:
	pages.remove_at(index)
	for address in save.framed_art.keys():
		var current: int = save.framed_art[address]
		if current == index:
			save.framed_art.erase(address)
		elif current > index:
			save.framed_art[address] = current - 1


# Vending machine food: [label, price, food points, fun points]
const VEND := [
	["🍎 Apple", 5, 20, 0], ["🧃 Juice", 6, 20, 0], ["🥪 Sandwich", 12, 45, 0],
	["🍕 Pizza slice", 15, 60, 0], ["🍦 Ice cream", 8, 15, 15],
]
const MEAL_COST := 15
const NEED_ICON := {"food": "🍔", "sleep": "💤", "fun": "🎈"}
const NEED_SAY := {"food": "I'm getting hungry! 🍔", "sleep": "I'm getting sleepy... 💤", "fun": "I'm bored! Let's play! 🎈"}

var places := [
	{"id": "home", "name": "Home", "icon": "🏠", "w": 380, "h": 220, "color": "#ffb86b", "roof": "tri", "lvl": 1},
	{"id": "house1", "name": "Mimi's House", "icon": "🏡", "w": 230, "h": 200, "color": "#ffc2d6", "roof": "tri", "lvl": 1, "house": "mimi"},
	{"id": "school", "name": "School", "icon": "🏫", "w": 360, "h": 240, "color": "#ff7b7b", "roof": "flat", "lvl": 1},
	{"id": "library", "name": "Library", "icon": "📚", "w": 290, "h": 230, "color": "#d9b38c", "roof": "tri", "lvl": 1},
	{"id": "jobs", "name": "Job Center", "icon": "💼", "w": 280, "h": 230, "color": "#8fb8de", "roof": "flat", "lvl": 1},
	{"id": "post", "name": "Post Office", "icon": "📮", "w": 260, "h": 200, "color": "#6fa8ff", "roof": "flat", "lvl": 1},
	{"id": "cafe", "name": "Restaurant", "icon": "🍔", "w": 280, "h": 210, "color": "#ffd166", "roof": "awning", "lvl": 1},
	{"id": "bank", "name": "Bank", "icon": "🏦", "w": 290, "h": 230, "color": "#f1e6c4", "roof": "tri", "lvl": 1},
	{"id": "mall", "name": "Mall", "icon": "🛍️", "w": 520, "h": 260, "color": "#ffc2e0", "roof": "awning", "lvl": 1},
	{"id": "house2", "name": "Otto's House", "icon": "🏡", "w": 250, "h": 200, "color": "#a8d8ff", "roof": "tri", "lvl": 1, "house": "otto"},
	{"id": "park", "name": "Park", "icon": "🌳", "w": 440, "h": 200, "color": "#7fd18b", "roof": "none", "lvl": 1},
	{"id": "track", "name": "Race Track", "icon": "🏁", "w": 460, "h": 200, "color": "#8a8f9c", "roof": "none", "lvl": 1},
	{"id": "dance", "name": "Dance Floor", "icon": "💃", "w": 400, "h": 210, "color": "#3d3d5c", "roof": "none", "lvl": 1},
	{"id": "bakery", "name": "Bakery", "icon": "🧁", "w": 290, "h": 202, "color": "#f7b2bb", "roof": "awning", "lvl": 1},
	{"id": "grocery", "name": "Grocery", "icon": "🛒", "w": 320, "h": 210, "color": "#a9d799", "roof": "awning", "lvl": 1},
	{"id": "salon", "name": "Salon", "icon": "✂️", "w": 270, "h": 206, "color": "#cab6eb", "roof": "flat", "lvl": 1},
	{"id": "studio", "name": "Music Studio", "map_name": "Music Studio", "icon": "🎵", "w": 355, "h": 224, "color": "#90cbd8", "roof": "flat", "lvl": 1},
	{"id": "daycare", "name": "Daycare", "icon": "🧸", "w": 290, "h": 208, "color": "#f5d593", "roof": "tri", "lvl": 1},
	{"id": "cottage", "name": "Cottage", "icon": "🏡", "w": 270, "h": 200, "color": "#ffe08a", "roof": "tri", "lvl": 1, "property": "cottage"},
	{"id": "mansion", "name": "Mansion", "icon": "🏡", "w": 370, "h": 260, "color": "#f3d9ff", "roof": "tri", "lvl": 1, "property": "mansion"},
	{"id": "careers", "name": "Career Hall", "icon": "💼", "w": 320, "h": 248, "color": "#84c9bf", "roof": "tri", "lvl": 1},
	{"id": "hospital", "name": "Hospital", "icon": "🏥", "w": 340, "h": 260, "color": "#f4f7fb", "roof": "flat", "lvl": 2},
	{"id": "dentist", "name": "Dentist", "icon": "🦷", "w": 250, "h": 200, "color": "#a8ecf0", "roof": "tri", "lvl": 2},
	{"id": "house3", "name": "Juno's House", "icon": "🏡", "w": 250, "h": 200, "color": "#d6c2ff", "roof": "tri", "lvl": 2, "house": "juno"},
	{"id": "police", "name": "Police Station", "icon": "🚓", "w": 300, "h": 230, "color": "#7d8fe0", "roof": "flat", "lvl": 2},
	{"id": "fire", "name": "Fire Station", "icon": "🚒", "w": 320, "h": 230, "color": "#ff6b5b", "roof": "flat", "lvl": 2},
	{"id": "icecream", "name": "Ice Cream Stand", "icon": "🍦", "w": 250, "h": 200, "color": "#ffe3f1", "roof": "awning", "lvl": 3},
	{"id": "beach", "name": "Beach", "icon": "🏖️", "w": 460, "h": 200, "color": "#ffe8a8", "roof": "none", "lvl": 3},
	{"id": "farm", "name": "Farm", "icon": "🚜", "w": 300, "h": 230, "color": "#e0574f", "roof": "tri", "lvl": 3},
	{"id": "house4", "name": "Leo's Beach House", "icon": "🏡", "w": 250, "h": 200, "color": "#9be3d6", "roof": "tri", "lvl": 3, "house": "leo"},
	{"id": "fern_trail", "name": "Fern Trail", "icon": "🌿", "w": 480, "h": 200, "color": "#a2c782", "roof": "none", "lvl": 4},
	{"id": "greenhouse", "name": "Greenhouse", "icon": "🌼", "w": 390, "h": 220, "color": "#b8ded3", "roof": "tri", "lvl": 4},
	{"id": "garden_house", "name": "Garden House", "icon": "🏡", "w": 440, "h": 245, "color": "#a5d8b2", "roof": "tri", "lvl": 4, "property": "garden_house"},
	{"id": "kite_meadow", "name": "Kite Meadow", "icon": "🪁", "w": 530, "h": 215, "color": "#afd189", "roof": "none", "lvl": 5},
	{"id": "star_lookout", "name": "Star Lookout", "icon": "⭐", "w": 410, "h": 240, "color": "#c7c8ed", "roof": "none", "lvl": 5},
	{"id": "hilltop_estate", "name": "Hilltop Estate", "icon": "🏡", "w": 550, "h": 285, "color": "#d0c5ef", "roof": "tri", "lvl": 5, "property": "hilltop_estate"},
]
var lamps := []
var gates := []       # [{x, lvl}] one in front of each district that can be locked
var score_groups := {}
var _scored_games := {}
var world_w := 0.0
var gate_x := 0.0
var sign_x := 0.0

var save := {}
var save_path := SAVE_PATH
var device_settings_path := DEVICE_SETTINGS_PATH
var device_settings := DEVICE_DEFAULTS.duplicate()
var _system_reduced_motion := false
var no_save := false # used by test runs so they never touch the real save
var local_save_loaded := false
var _saved_bytes := PackedByteArray()
var _save_warning := false
var modal := false   # a menu is open
var move := 0        # -1 / 0 / 1 from the on-screen arrows


func _ready() -> void:
	_layout()
	_catalog_scores()
	load_game()
	load_device_settings()
	if OS.has_feature("web"):
		_system_reduced_motion = JavaScriptBridge.eval("window.matchMedia('(prefers-reduced-motion: reduce)').matches") == true


func _layout() -> void:
	var x := 140.0
	var prev = null
	for b in places:
		if prev != null:
			if prev.lvl != b.lvl:
				gates.append({"x": x + 160.0, "lvl": b.lvl})
				if gates.size() == 1:
					gate_x = x + 160.0
				x += 320.0
			else:
				lamps.append(x + 65.0)
				x += 130.0
		x += b.w * 0.5
		b["x"] = x
		x += b.w * 0.5
		prev = b
	sign_x = x + 260.0
	world_w = x + 560.0


func place(id: String) -> Dictionary:
	for b in places:
		if b.id == id:
			return b
	return {}


func place_dims(b: Dictionary) -> Dictionary:
	if b.id == "home":
		var id: String = save.home.type
		var h = HOMES[id if home_address(id) == "home" else "apartment"]
		return {"w": h.w, "h": h.h, "color": h.color, "roof": h.roof}
	return {"w": b.w, "h": b.h, "color": b.color, "roof": b.roof}


func place_locked(b: Dictionary) -> bool:
	return b.lvl > save.cityLevel


func max_x() -> float:
	for g in gates:
		if g.lvl > save.cityLevel:
			return g.x - 70.0
	return world_w - 80.0


func home_address(id: String) -> String:
	return HOMES[id].get("place", "home")


func owns_home(id: String) -> bool:
	return HOMES.has(id) and save.homes.get(id, false) == true


func buy_home(id: String) -> bool:
	if not HOMES.has(id) or owns_home(id) or place_locked(place(home_address(id))):
		return false
	if not spend(HOMES[id].price):
		return false
	save.homes[id] = true
	save_game()
	event("shop")
	return true


## The current home uses the existing save fields so its activities and decorators keep working.
func select_home(id: String) -> bool:
	if not owns_home(id):
		return false
	var previous: String = save.home.type
	if id == previous:
		return true
	var next: Dictionary = save.house_interiors.get(id, {})
	if next.is_empty():
		next = _fresh_home_state(id)
	var previous_state := {}
	for key in HOME_STATE_KEYS:
		previous_state[key] = save[key]
		save[key] = next[key]
	save.house_interiors[previous] = previous_state
	save.house_interiors.erase(id)
	return true


func _fresh_home_state(id: String) -> Dictionary:
	var h = HOMES[id]
	return {
		"home": {"type": id, "wall": "#ffe6b3" if id == "apartment" else h.color, "floor": "#d19a66",
			"items": [{"id": "bed", "x": 360.0}, {"id": "lamp", "x": 560.0}]},
		"kitchen": KitchenProps.empty(), "home_play": HomePlay.fresh(),
		"pet_bowl_full": false, "pet_water_full": false,
	}


func _prepare_properties(data: Dictionary, legacy_homes: bool) -> void:
	var active: String = data.home.type
	var owned = data.get("homes", {})
	var states = data.get("house_interiors", {})
	data.homes = {"apartment": true}
	data.homes[active] = true
	data.house_interiors = {}
	for id in HOMES:
		if owned is Dictionary and owned.get(id, false) == true:
			data.homes[id] = true
		if id == active or not data.homes.has(id) or not states is Dictionary or not states.get(id) is Dictionary:
			continue
		var raw: Dictionary = states[id]
		var state := _fresh_home_state(id)
		var room = raw.get("home")
		if room is Dictionary and room.get("type") == id:
			for key in ["wall", "floor"]:
				if room.get(key) is String and Color.html_is_valid(room[key]):
					state.home[key] = room[key]
			if room.get("items") is Array:
				state.home.items = []
				for item in room.items:
					if item is Dictionary and FURN.has(item.get("id")) and typeof(item.get("x")) in [TYPE_INT, TYPE_FLOAT] and is_finite(item.x):
						state.home.items.append(item)
		state.kitchen = KitchenProps.prepare(raw.get("kitchen"))
		state.home_play = HomePlay.prepare(raw.get("home_play"), mini(data.chars.size(), MAX_CHARS))
		state.pet_bowl_full = raw.get("pet_bowl_full") == true
		state.pet_water_full = raw.get("pet_water_full") == true
		data.house_interiors[id] = state
	var locations = data.get("character_homes", [])
	data.character_homes = []
	for i in data.character_places.size():
		var id = locations[i] if locations is Array and i < locations.size() else active
		data.character_homes.append((id if id is String and data.homes.has(id) else active) if data.character_places[i] == "home" else "")
	for prop in [data.portable_prop] + data.extra_props.values():
		if prop.scene != "home":
			continue
		var id: String = prop.get("home_id", active if legacy_homes else "apartment")
		if not data.homes.has(id):
			id = active
		if id == "apartment":
			prop.erase("home_id")
		else:
			prop.home_id = id


# ------------------------------------------------------------ daily goals

func ensure_goals() -> void:
	if save.has("goals") and save.goals.get("day", -1) == save.day:
		return
	var ids = ["job", "class", "visit", "talk", "eat", "arcade", "shop"]
	if not save.pets.is_empty():
		ids.append("pet")
	ids.shuffle()
	var list = []
	for i in 3:
		list.append({"id": ids[i], "need": GOAL_DEFS[ids[i]][1], "have": 0, "done": false})
	save["goals"] = {"day": save.day, "list": list}


## Tell the goals that something happened ("job", "talk", "eat", ...).
func event(id: String) -> void:
	ensure_goals()
	for g in save.goals.list:
		if g.id == id and not g.done:
			g.have += 1
			if g.have >= g.need:
				g.done = true
				add_coins(GOAL_REWARD)
				Snd.sfx("win")
				say("⭐ Goal done: %s  +%d 🪙" % [GOAL_DEFS[id][0], GOAL_REWARD])
			changed.emit()


func goals_left() -> int:
	ensure_goals()
	var n = 0
	for g in save.goals.list:
		if not g.done:
			n += 1
	return n


# ------------------------------------------- school and job helper lookups

func school_level() -> String:
	return save.get("schoolLevel", "")


func is_piano_game(id: String) -> bool:
	return PIANO.has(id.trim_suffix(PIANO_EASY_SUFFIX))


func is_school_game(id: String) -> bool:
	if is_piano_game(id):
		return true
	for lv in SCHOOL:
		for s in SCHOOL[lv]:
			if s[2] == id:
				return true
	return false


## Every solo mini-game listed in the existing town menus, once per game ID.
func _catalog_scores() -> void:
	var school: Array = []
	for level in SCHOOL_LEVELS:
		for activity in SCHOOL[level[0]]:
			school.append(activity[2])
	for activity in ART:
		school.append(activity[2])
	school.append_array(PIANO.keys())
	var town := {"mechanic":true,"carwash":true,"cashier":true,"pastry":true,"stylist":true,"nursery":true,"keys":true,"guitar":true,"drums":true,"paint_mix":true}
	for building in places:
		for activity in PLACE_GAMES.get(building.id, []):
			town[activity[1]] = true
	for job in JOBS:
		for task in JOB_TASKS.get(job[1], [job[1]]):
			town[task] = true
	for activity in PET_GAMES:
		town[activity[1]] = true
	score_groups = {"arcade": ARCADE.map(func(game): return game[1]), "school": school, "town": town.keys()}
	for group in score_groups.values():
		for id in group:
			_scored_games[id] = true


## Recorded before the round's coin payout saves the player's progress.
func record_game_stars(id: String, stars: int) -> void:
	if not _scored_games.has(id):
		return
	var entry: Dictionary = save.game_scores.get(id, {"best": 0, "total": 0})
	var earned := clampi(stars, 0, STAR_LIMIT)
	entry.best = maxi(entry.best, earned)
	entry.total = mini(entry.total + earned, STAR_LIMIT)
	save.game_scores[id] = entry


func _prepare_scores(raw) -> Dictionary:
	var scores := {}
	if not raw is Dictionary:
		return scores
	for id in _scored_games:
		var entry = raw.get(id)
		if entry is Dictionary and entry.get("best") is int and entry.get("total") is int:
			var best := clampi(entry.best, 0, STAR_LIMIT)
			scores[id] = {"best": best, "total": clampi(entry.total, best, STAR_LIMIT)}
	return scores


## The active character dressed for a job. Outside a job this is just the character.
func in_uniform(gid: String) -> Dictionary:
	var c = me().duplicate()
	var look = JOB_LOOK.get(JOB_OF.get(gid, gid), {})
	for k in look:
		c[k] = look[k]
	return c


func has_uniform(gid: String) -> bool:
	return JOB_LOOK.has(JOB_OF.get(gid, gid))


## How hard a mini game is set to: 0 easy, 1 medium, 2 hard.
func level(gid: String) -> int:
	return clamp(int(save.get("levels", {}).get(gid, 0)), 0, 2)


func set_level(gid: String, lv: int) -> void:
	if not save.has("levels"):
		save["levels"] = {}
	save.levels[gid] = clamp(lv, 0, 2)
	save_game()


# --------------------------------------------- the daily hidden caterpillar

## Every in-game day a caterpillar hides somewhere in the open part of town.
## Returns true when a new one has just come out.
func ensure_bug() -> bool:
	if save.has("bug") and save.bug.day >= save.day:
		return false
	var spots = bug_spots()
	var s: Vector2 = spots.pick_random()
	save["bug"] = {"day": save.day, "x": s.x, "y": s.y, "found": false}
	return true


func bug_spots() -> Array:
	var out = []
	var lim = max_x()
	for i in lamps.size():
		if lamps[i] < lim:
			if i % 2 == 1:
				# peeking out from the leaves of a little tree, on either side
				out.append(Vector2(lamps[i] + (36.0 if randf() < 0.5 else -36.0), GY - 50.0))
			else:
				# behind the foot of a street lamp, half hidden by the pavement
				out.append(Vector2(lamps[i] + 12.0, GY + 2.0))
	for b in places:
		if place_locked(b) or b.id == "home":
			continue
		if b.roof == "none":
			out.append(Vector2(b.x + b.w * 0.5 - 30.0, GY + 2.0))
		else:
			# in the corner of a window sill, on the edge of the roof, or by the wall on the ground
			var cols = max(2, int((b.w - 40) / 85.0))
			var cw = b.w / float(cols)
			var c = randi() % cols
			out.append(Vector2(b.x - b.w * 0.5 + cw * c + cw * 0.5 + 16.0, GY - b.h + 38.0 + 52.0 - 2.0))
			out.append(Vector2(b.x + (b.w * 0.5 - 22.0) * (1.0 if randf() < 0.5 else -1.0), GY - b.h + 1.0))
			out.append(Vector2(b.x + (b.w * 0.5 - 16.0) * (1.0 if randf() < 0.5 else -1.0), GY + 2.0))
	return out


func bug_hiding() -> bool:
	return save.has("bug") and save.bug.day == save.day and not save.bug.found


func find_bug() -> void:
	save.bug.found = true
	save["bugs"] = int(save.get("bugs", 0)) + 1
	add_coins(BUG_REWARD)
	Snd.sfx("win")
	say("🐛 You found the caterpillar!  +%d 🪙" % BUG_REWARD)


# ---------------------------------------------------------------- saving

func new_save() -> Dictionary:
	return {
		"coins": 60, "chars": [], "active": 0, "character_places": [], "character_homes": [], "owned": {},
		"furn": {"bed": true, "lamp": true},
		"home": {"type": "apartment", "wall": "#ffe6b3", "floor": "#d19a66",
			"items": [{"id": "bed", "x": 360.0}, {"id": "lamp", "x": 560.0}]},
		"homes": {"apartment": true},
		"house_interiors": {},
		"door_stickers": {},
		"town_stickers": {},
		"game_scores": {},
		"pets": [], "activePet": 0, "pet_bowl_full": false, "pet_water_full": false,
		"clock": 480.0, "day": 1, "cityLevel": 1, "jobs": 0, "gifts": {}, "sound": true,
		"play_mode": "challenge", "music": true, "effects": true, "instruments": true,
		"kitchen": KitchenProps.empty(),
		"portable_prop": PortableProp.fresh(),
		"extra_props": {}, "mimi_cake": {}, "piano_wait": true, "framed_art": {},
		"home_play": HomePlay.fresh(),
		"town_play": TownPlay.fresh(),
		"town_lots": true,
		"discovery": Discovery.fresh(),
		"adventures": AdventureData.fresh(),
		"needs": {"food": 80.0, "sleep": 80.0, "fun": 80.0},
	}


func load_game() -> void:
	save = new_save()
	local_save_loaded = false
	_saved_bytes.clear()
	var backups = [FileAccess.get_file_as_bytes(save_path), FileAccess.get_file_as_bytes(save_path + ".bak")]
	if save_path == SAVE_PATH and OS.has_feature("web"):
		backups.push_front(SaveFile.browser_copy(save_path))
	for bytes in backups:
		if bytes.size() < 8 or bytes.decode_u32(0) != bytes.size() - 4:
			continue
		var data = _prepare_save(bytes_to_var(bytes.slice(4)))
		if not data.is_empty():
			save = data
			local_save_loaded = true
			_saved_bytes = bytes
			return


func local_status() -> String:
	if _save_warning:
		return "Save needs attention. Keep this game open."
	if not local_save_loaded:
		return "No device save yet"
	var time := FileAccess.get_modified_time(save_path)
	if time == 0:
		return "Saved on this device"
	var local := time + 60 * int(Time.get_time_zone_from_system().bias)
	return "Saved on this device · " + Time.get_datetime_string_from_unix_time(local, true).left(16)


func save_game(sync_profile := true, replace_identity := false, before_web_reload := false) -> bool:
	if no_save:
		return true
	var keep_browser_copy := before_web_reload
	if save_path == SAVE_PATH and OS.has_feature("web"):
		keep_browser_copy = keep_browser_copy or JavaScriptBridge.eval("window.bloomvilleUpdateReady ? 'ready' : ''") == "ready"
		if keep_browser_copy and browser_save_changed():
			if not _save_warning:
				say("Another Bloomville tab saved newer progress. Keep playing in that tab.")
			_save_warning = true
			return false
	var payload = var_to_bytes(save)
	var bytes = PackedByteArray()
	bytes.resize(4)
	bytes.encode_u32(0, payload.size())
	bytes.append_array(payload)
	var write_needed := bytes != _saved_bytes or replace_identity or not FileAccess.file_exists(save_path)
	if write_needed:
		var backup_error := OK
		if replace_identity and FileAccess.file_exists(save_path + ".bak"):
			backup_error = DirAccess.remove_absolute(save_path + ".bak")
		elif not replace_identity and not _saved_bytes.is_empty():
			backup_error = SaveFile.replace(save_path + ".bak", _saved_bytes)
		if backup_error != OK or SaveFile.replace(save_path, bytes) != OK:
			if not _save_warning:
				say("This device couldn't save your game. We'll try again.")
			_save_warning = true
			return false
	if save_path == SAVE_PATH and (write_needed or before_web_reload):
		var mirrored := SaveFile.remember_in_browser(save_path, bytes, not keep_browser_copy)
		if not mirrored and (keep_browser_copy or not OS.is_userfs_persistent()):
			if not _save_warning:
				say("This browser is blocking saves. Keep this tab open to keep playing.")
			_save_warning = true
			return false
	if write_needed:
		_saved_bytes = bytes
		local_save_loaded = true
		if sync_profile:
			Prof.mark()
	_save_warning = false
	return true


func browser_save_changed() -> bool:
	var current := SaveFile.browser_copy(save_path)
	return current.size() >= 8 and current.decode_u32(0) == current.size() - 4 and current != _saved_bytes


func use_save(data) -> bool:
	var prepared = _prepare_save(data)
	if prepared.is_empty():
		return false
	save = prepared
	changed.emit()
	return true


func _prepare_save(data) -> Dictionary:
	if typeof(data) != TYPE_DICTIONARY or typeof(data.get("chars")) != TYPE_ARRAY:
		return {}
	data = data.duplicate(true)
	var defaults = new_save()
	var places = data.get("character_places", [])
	data.character_places = []
	if places is Array:
		for location in places.slice(0, mini(data.chars.size(), MAX_CHARS)):
			data.character_places.append("home" if location is String and location == "home" else "city")
	data.kitchen = KitchenProps.prepare(data.get("kitchen"))
	data.portable_prop = PortableProp.prepare(data.get("portable_prop"), mini(data.chars.size(), MAX_CHARS), world_w)
	var legacy_street: bool = not data.has("town_play")
	data.home_play = HomePlay.prepare(data.get("home_play"), mini(data.chars.size(), MAX_CHARS))
	data.town_play = TownPlay.prepare(data.get("town_play"))
	data.discovery = Discovery.prepare(data.get("discovery"))
	data.adventures = AdventureData.prepare(data.get("adventures"))
	data.game_scores = _prepare_scores(data.get("game_scores"))
	var saved_props = data.get("extra_props", {})
	data.extra_props = {}
	if typeof(saved_props) == TYPE_DICTIONARY:
		for id in PortableProp.EXTRA_NAMES:
			if saved_props.has(id):
				data.extra_props[id] = PortableProp.prepare(saved_props[id], mini(data.chars.size(), MAX_CHARS), world_w)
		var recipe := PortableProp.recipe(saved_props.get("cake"))
		if not recipe.is_empty():
			var cake := PortableProp.prepare(saved_props.cake, mini(data.chars.size(), MAX_CHARS), world_w)
			cake.merge(recipe)
			data.extra_props.cake = cake
	data.mimi_cake = PortableProp.recipe(data.get("mimi_cake"))
	var frames = data.get("framed_art")
	data.framed_art = {}
	if frames is Dictionary and data.get("scrap") is Array:
		for address in HOMES:
			var index = frames.get(address)
			if index is int and index >= 0 and index < data.scrap.size() and data.scrap[index] is Dictionary:
				data.framed_art[address] = index
	if not data.get("piano_wait") is bool:
		data.piano_wait = true
	if legacy_street or data.get("town_lots") != true:
		_shift_legacy_street_positions(data, "dance" if legacy_street else "daycare")
	data.town_lots = true
	data.pet_water_full = data.get("pet_water_full", false) if data.get("pet_water_full") is bool else false
	data.pet_bowl_full = data.get("pet_bowl_full", false) if data.get("pet_bowl_full") is bool else false
	data.play_mode = "relaxed" if data.get("play_mode") is String and data.play_mode == "relaxed" else "challenge"
	# A family who had effects muted should not hear instruments unexpectedly.
	if not data.get("instruments") is bool:
		data.instruments = data.effects if data.get("effects") is bool else true
	for key in ["sound", "music", "effects"]:
		if not data.get(key) is bool:
			data[key] = true
	var needs = data.get("needs", {})
	if not needs is Dictionary:
		needs = {}
	for key in defaults.needs:
		var value = needs.get(key)
		needs[key] = clampf(value, 0.0, 100.0) if typeof(value) in [TYPE_INT, TYPE_FLOAT] and is_finite(value) else defaults.needs[key]
	data.needs = needs
	for key in defaults:
		if key in ["house_interiors", "character_homes"] or not data.has(key):
			continue
		var expected = typeof(defaults[key])
		var actual = typeof(data[key])
		if expected != actual and not (expected == TYPE_FLOAT and actual == TYPE_INT):
			return {}
	for group in ["chars", "pets"]:
		for entry in data.get(group, []):
			if typeof(entry) != TYPE_DICTIONARY or typeof(entry.get("name")) != TYPE_STRING:
				return {}
	var house: Dictionary = data.get("home", {})
	for key in defaults.home:
		if house.has(key) and typeof(house[key]) != typeof(defaults.home[key]):
			return {}
	if not HOMES.has(house.get("type", defaults.home.type)):
		return {}
	for item in house.get("items", []):
		if not item is Dictionary or not FURN.has(item.get("id")) or typeof(item.get("x")) not in [TYPE_INT, TYPE_FLOAT]:
			return {}
	defaults.home.merge(house, true)
	defaults.needs.merge(data.get("needs", {}), true)
	var merged_home: Dictionary = defaults.home
	var merged_needs: Dictionary = defaults.needs
	for key in ["food", "sleep", "fun"]:
		if typeof(merged_needs[key]) not in [TYPE_INT, TYPE_FLOAT]:
			return {}
	defaults.merge(data, true)
	defaults.home = merged_home
	defaults.needs = merged_needs
	_prepare_properties(defaults, not data.has("house_interiors"))
	return defaults


func add_coins(n: int) -> void:
	save.coins = max(0, save.coins + n)
	save_game()
	changed.emit()


## The caller saves after applying the purchase, so the charge and reward go together.
func spend(n: int) -> bool:
	if save.coins < n:
		say("Not enough coins. Try a job! 💪")
		Snd.sfx("bad")
		return false
	save.coins -= n
	Snd.sfx("coin")
	changed.emit()
	return true


func say(msg: String) -> void:
	toast.emit(msg)


# ---------------------------------------------------------------- helpers

func me() -> Dictionary:
	if save.chars.is_empty():
		return {}
	return save.chars[clampi(save.active, 0, save.chars.size() - 1)]


func my_pet() -> Dictionary:
	if save.pets.is_empty():
		return {}
	return save.pets[clampi(save.activePet, 0, save.pets.size() - 1)]


func owns(slot: String, id: String) -> bool:
	return WEAR[slot][id] == 0 or save.owned.has(slot + ":" + id)


func wear_name(id: String) -> String:
	return WEAR_NAMES.get(id, id.capitalize())


## 1 in full daylight, 0 in the middle of the night.
func daylight() -> float:
	var h = save.clock / 60.0
	if h >= 7.0 and h <= 18.0:
		return 1.0
	if h >= 20.5 or h <= 5.0:
		return 0.0
	if h < 7.0:
		return (h - 5.0) / 2.0
	return 1.0 - (h - 18.0) / 2.5


func is_night() -> bool:
	var h = save.clock / 60.0
	return h >= 20.0 or h < 5.0


# ----------------------------------------------- needs: food, sleep, fun

func need(k: String) -> float:
	return save.needs.get(k, 80.0)


func need_add(k: String, v: float) -> void:
	if v < 0.0 and is_relaxed():
		return
	save.needs[k] = clamp(need(k) + v, 0.0, 100.0)
	changed.emit()


## The need that most wants attention right now ("" if all are fine).
func low_need() -> String:
	if is_relaxed():
		return ""
	var worst = ""
	var val = 25.0
	for k in ["food", "sleep", "fun"]:
		if need(k) < val:
			val = need(k)
			worst = k
	return worst


## Everyone works better when they are fed, rested and happy.
func is_happy() -> bool:
	return is_relaxed() or (need("food") >= 50.0 and need("sleep") >= 50.0 and need("fun") >= 50.0)


func is_worn_out() -> bool:
	return not is_relaxed() and (need("food") < 8.0 or need("sleep") < 8.0 or need("fun") < 8.0)


func clock_text() -> String:
	var m = int(save.clock)
	var h = (m / 60) % 24
	var mm = (m % 60) / 10 * 10
	var h12 = h % 12
	if h12 == 0:
		h12 = 12
	var icon = "🌞" if (h >= 6 and h < 19) else "🌙"
	return "%s %d:%02d %s" % [icon, h12, mm, "AM" if h < 12 else "PM"]


func random_char() -> Dictionary:
	return {
		"name": "",
		"skin": OPT.skin.pick_random(),
		"hair": ["short", "bob", "long", "puffs", "spiky", "pony", "curly", "buns", "pigtails", "afro", "side", "braid"].pick_random(),
		"hairColor": OPT.hairColor.pick_random(),
		"eyes": OPT.eyes.pick_random(),
		"mouth": OPT.mouth.pick_random(),
		"top": ["tee", "stripes", "dress", "polka"].pick_random(),
		"topColor": OPT.colors.pick_random(),
		"bottom": OPT.bottom.pick_random(),
		"bottomColor": OPT.colors.pick_random(),
		"shoes": OPT.colors.pick_random(),
		"hat": ["none", "none", "none", "cap", "beanie", "bow"].pick_random(),
		"glasses": ["none", "none", "none", "round"].pick_random(),
		"face": ["none", "none", "none", "freckles", "hearts"].pick_random(),
		"acc": "none",
	}


func load_device_settings() -> void:
	device_settings = DEVICE_DEFAULTS.duplicate()
	var cfg = ConfigFile.new()
	if cfg.load(device_settings_path) == OK:
		for key in DEVICE_DEFAULTS:
			var value = cfg.get_value("device", key, DEVICE_DEFAULTS[key])
			if typeof(value) == TYPE_BOOL:
				device_settings[key] = value


## Device controls stay in effect when players open or switch cloud profiles.


func set_device_setting(key: String, value: bool) -> bool:
	if not DEVICE_DEFAULTS.has(key):
		return false
	if not no_save:
		var cfg = ConfigFile.new()
		for setting in device_settings:
			cfg.set_value("device", setting, value if setting == key else device_settings[setting])
		if cfg.save(device_settings_path) != OK:
			say("Could not save this device setting.")
			return false
	device_settings[key] = value
	if key == "online" and not value:
		Net.leave()
		Prof.disconnect_for_offline()
	changed.emit()
	return true


func online_allowed() -> bool:
	return device_settings.online


func reduced_motion() -> bool:
	return device_settings.reduced_motion or _system_reduced_motion


## Keep gameplay coordinates stable across rotation. UI stays on its own canvas layer.
func frame_world(node: Node2D, viewport: Vector2) -> float:
	var ratio := viewport.y / viewport.x
	var zoom := clampf(1.0 + (ratio - 1.0) * 1.55, 1.0, 1.8)
	var floor_offset := minf(0.23 * viewport.y, maxf(0.0, viewport.y - 540.0 * zoom) * 0.64)
	if not is_equal_approx(node.scale.x, zoom):
		node.scale = Vector2.ONE * zoom
	var top := viewport.y - 540.0 * zoom - floor_offset
	if not is_equal_approx(node.position.y, top):
		node.position.y = top
	return viewport.x / zoom


func is_relaxed() -> bool:
	return save.play_mode == "relaxed"


func audio_enabled(channel: String) -> bool:
	return save.sound and save.get(channel, true)


func character_place(index: int) -> String:
	if index < 0 or index >= save.chars.size() or index >= save.character_places.size():
		return "city"
	return save.character_places[index]


func character_home(index: int) -> String:
	if character_place(index) != "home":
		return ""
	if index < save.character_homes.size() and owns_home(save.character_homes[index]):
		return save.character_homes[index]
	return save.home.type


func remember_character_place(index: int, location: String) -> void:
	if index < 0 or index >= mini(save.chars.size(), MAX_CHARS) or location not in ["home", "city"]:
		return
	var house: String = save.home.type if location == "home" else ""
	if character_place(index) == location and character_home(index) == house:
		return
	while save.character_places.size() <= index:
		save.character_places.append("city")
	while save.character_homes.size() <= index:
		save.character_homes.append("")
	save.character_places[index] = location
	save.character_homes[index] = house
	save_game()


func remove_character(index: int) -> void:
	for id in portable_props():
		var prop := portable_item(id)
		if prop.carrier == index:
			prop.carrier = -1
		elif prop.carrier > index:
			prop.carrier -= 1
	HomePlay.remove_guest(save.home_play, index)
	for state in save.house_interiors.values():
		HomePlay.remove_guest(state.home_play, index)
	save.chars.remove_at(index)
	if index < save.character_places.size():
		save.character_places.remove_at(index)
	if index < save.character_homes.size():
		save.character_homes.remove_at(index)
	if save.active > index:
		save.active -= 1
	elif save.active == index:
		save.active = mini(index, maxi(0, save.chars.size() - 1))
	save_game()


func toggle_portable_prop(scene: String, position_x: float, face: float, bounds: Vector2, id := "teddy") -> bool:
	if save.active < 0 or save.active >= mini(save.chars.size(), MAX_CHARS):
		return false
	var prop := portable_item(id)
	if prop.is_empty():
		return false
	if prop.carrier == save.active:
		prop.scene = scene
		_set_prop_home(prop)
		prop.x = clampf(position_x + face * 57.0, bounds.x, bounds.y)
		prop.carrier = -1
	elif prop.carrier == -1 and _prop_is_here(prop, scene):
		if absf(PortableProp.resting_x(prop, bounds) - position_x) > PortableProp.REACH:
			say("Walk closer to pick it up.")
			return false
		if carried_prop(save.active) != "":
			say("Put down what you're holding first.")
			return false
		prop.carrier = save.active
	else:
		return false
	save_game()
	Snd.sfx("pop")
	return true


func fill_pet_bowl(water := false) -> bool:
	var key := "pet_water_full" if water else "pet_bowl_full"
	if save[key] or my_pet().is_empty():
		return false
	save[key] = true
	save_game()
	return true


func pet_groomed_today(pet: Dictionary, activity: String) -> bool:
	var day = pet.get(PET_GROOMING[activity].day_key)
	return typeof(day) == TYPE_INT and day == save.day


func finish_pet_grooming(pet: Dictionary, activity: String) -> void:
	var result: Dictionary = PET_GROOMING[activity]
	if not _reward_active_pet(pet, result.gain):
		return
	pet[result.day_key] = save.day
	save_game()
	changed.emit()


func finish_pet_fetch(pet: Dictionary) -> bool:
	if not _reward_active_pet(pet, 8):
		return false
	var rounds = pet.get("fetch_rounds", 0)
	if typeof(rounds) != TYPE_INT:
		rounds = 0
	pet["fetch_rounds"] = maxi(0, rounds) + 1
	event("pet")
	save_game()
	changed.emit()
	return true


func _reward_active_pet(pet: Dictionary, gain: int) -> bool:
	if pet.is_empty() or not is_same(pet, my_pet()):
		return false
	var happy = pet.get("happy", 50)
	if typeof(happy) not in [TYPE_INT, TYPE_FLOAT] or not is_finite(happy):
		happy = 50
	pet["happy"] = mini(100, clampi(int(happy), 0, 100) + gain)
	return true
func _shift_legacy_street_positions(prepared: Dictionary, last_shop: String) -> void:
	# Only move objects beyond the previous end of Downtown, once per save.
	var previous := place(last_shop)
	var current := place("mansion")
	var old_end: float = previous.x + previous.w * 0.5
	var added_width: float = current.x + current.w * 0.5 - old_end
	var props: Array = [prepared.portable_prop] + prepared.extra_props.values()
	for prop in props:
		if prop.scene == "city" and prop.x > old_end:
			prop.x += added_width
	var bug = prepared.get("bug")
	if typeof(bug) == TYPE_DICTIONARY:
		var x = bug.get("x")
		if typeof(x) in [TYPE_INT, TYPE_FLOAT] and is_finite(x) and x > old_end:
			prepared.bug = bug.duplicate()
			prepared.bug.x += added_width


func recovery_progress() -> Dictionary:
	return SaveFiles.read_game(save_path + ".recovery", SaveFiles.WEB_RECOVERY if save_path == SAVE_PATH else "")


func keep_recovery(data: Dictionary) -> bool:
	var key := SaveFiles.WEB_RECOVERY if save_path == SAVE_PATH else ""
	return no_save or SaveFiles.write_game(save_path + ".recovery", data, key)


func replace_local_progress(data: Dictionary) -> bool:
	if not SaveFiles.valid_progress(data):
		return false
	var progress := _prepare_save(data)
	if progress.is_empty() or not keep_recovery(save):
		return false
	var previous = save
	save = progress
	if not save_game(false, true):
		save = previous
		return false
	changed.emit()
	return true


func portable_props() -> Array:
	return ["teddy"] + save.extra_props.keys()


func portable_item(id: String) -> Dictionary:
	return save.portable_prop if id == "teddy" else save.extra_props.get(id, {})


func carried_prop(character: int) -> String:
	for id in portable_props():
		if portable_item(id).carrier == character:
			return id
	return ""


func nearest_portable_prop(scene: String, x: float, bounds: Vector2) -> String:
	var held := carried_prop(save.active)
	if held != "":
		return held
	var nearest := ""
	var distance := PortableProp.REACH
	for id in portable_props():
		var prop := portable_item(id)
		if prop.carrier == -1 and _prop_is_here(prop, scene):
			var gap := absf(PortableProp.resting_x(prop, bounds) - x)
			if gap <= distance:
				nearest = id
				distance = gap
	return nearest


func _prop_is_here(prop: Dictionary, scene: String) -> bool:
	return prop.scene == scene and (scene != "home" or prop.get("home_id", "apartment") == save.home.type)


func _set_prop_home(prop: Dictionary) -> void:
	if prop.scene == "home" and save.home.type != "apartment":
		prop.home_id = save.home.type
	else:
		prop.erase("home_id")


func put_out_prop(id: String, x: float) -> void:
	if not PortableProp.EXTRA_NAMES.has(id) or save.extra_props.has(id):
		return
	var prop := PortableProp.fresh()
	prop.x = x
	_set_prop_home(prop)
	save.extra_props[id] = prop
	save_game()


func hand_over_prop(id: String, recipient: int) -> bool:
	var prop := portable_item(id)
	if prop.is_empty() or prop.carrier != save.active or recipient == save.active:
		return false
	if recipient < 0 or recipient >= save.chars.size() or character_home(recipient) != save.home.type or carried_prop(recipient) != "":
		return false
	prop.carrier = recipient
	save_game()
	return true


func finish_pet_bowl(pet: Dictionary, water: bool) -> bool:
	var key := "pet_water_full" if water else "pet_bowl_full"
	if not save[key] or not _reward_active_pet(pet, 5 if water else 10):
		return false
	save[key] = false
	pet["drank_day" if water else "fed_day"] = save.day
	save_game()
	changed.emit()
	return true


func set_pet_asleep(pet: Dictionary, asleep: bool) -> void:
	if pet.is_empty() or not is_same(pet, my_pet()):
		return
	if asleep:
		pet["asleep"] = true
	else:
		pet.erase("asleep")
	save_game()


const PET_GROOMING := {
	"brush": {"day_key": "brushed_day", "gain": 12},
	"bath": {"day_key": "bathed_day", "gain": 15},
}
