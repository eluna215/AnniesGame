extends Node
## Play-together mini games: who is invited, who said yes, and passing the moves around.
## One player (the "host" of that game) picks a game and invites the friends in town.
## The host's copy is the referee: it keeps the real board and sends it to everyone,
## and the other players only send what they tapped. The games are in party_games.gd.

signal changed

const GAMES := {
	"p_grocery": {"name":"Grocery", "icon":"🛒", "max":4, "shared":true, "work":true},
	"p_chef": {"name":"Bloom Diner", "icon":"🍔", "max":4, "shared":true, "work":true},
	"p_farm": {"name":"Farming", "icon":"🥕", "max":4, "shared":true, "work":true},
	"p_fish": {"name":"Fishing", "icon":"🐟", "max":4, "shared":true, "work":true},
	"p_ttt": {"name": "Tic Tac Toe", "icon": "⭕", "max": 2},
	"p_c4": {"name": "Four in a Row", "icon": "🔴", "max": 2},
	"p_rps": {"name": "Rock Paper Scissors", "icon": "✌️", "max": 2},
	"p_hide": {"name": "Hide and Seek", "icon": "🙈", "max": 4},
	"p_bowl": {"name": "Bowling", "icon": "🎳", "max": 4},
	"p_pool": {"name":"Billiards", "icon":"🎱", "max":2},
	"p_hockey": {"name": "Air Hockey", "icon": "🏒", "max": 2},
	"p_goal": {"name": "Penalty Kicks", "icon": "⚽", "max": 2},
	"p_kart": {"name": "Mini Racers", "icon": "🏎️", "max": 4},
	"p_cake": {"name": "Decorate a cake", "icon": "🎂", "max": 4, "shared": true},
	"p_fort": {"name": "Build a fort", "icon": "🛋️", "max": 4, "shared": true},
	"p_hunt": {"name": "Shared scavenger hunt", "icon": "🔎", "max": 4, "shared": true},
	"p_visit": {"name": "Home visit", "icon": "🏠", "max": 4, "shared": true},
	"p_birthday": {"name": "Birthday visit", "icon": "🎉", "max": 4, "shared": true},
}
const WAIT := 14.0      # how long an invite stays open

var main
var phase := ""         # "" | "inviting" | "invited" | "waiting" | "playing"
var sess := {}          # {g, n, host, players}
var game = null         # the running game object (party_games.gd)
var wait_t := 0.0
var answered := {}
var auto_yes := false   # test helper: say yes to every invite


func _ready() -> void:
	Net.game_msg.connect(_msg)
	Net.changed.connect(_net_changed)


func is_host() -> bool:
	return sess.get("host", 0) == Net.my_id()


func name_of(id: int) -> String:
	if id == Net.my_id():
		return G.me().name
	return Net.friends[id].name if Net.friends.has(id) else "Friend"


func char_of(id: int) -> Dictionary:
	if id == Net.my_id():
		return G.me()
	return Net.friends[id].char if Net.friends.has(id) else G.me()


func _say(d: Dictionary) -> void:
	d["n"] = sess.get("n", 0)
	Net.send_game(d)


# ------------------------------------------------------------- inviting

func invite(g: String) -> void:
	if phase != "" or not GAMES.has(g) or Net.friends.is_empty():
		return
	sess = {"g": g, "n": randi() % 1000000 + 1, "host": Net.my_id(), "players": [Net.my_id()]}
	phase = "inviting"
	wait_t = 0.0
	answered = {}
	_say({"t": "inv", "g": g})
	changed.emit()


func cancel() -> void:
	if phase == "inviting":
		_say({"t": "stop"})
	elif phase == "invited" or phase == "waiting":
		_say({"t": "no"})
	phase = ""
	sess = {}
	changed.emit()


func accept() -> void:
	if phase == "invited":
		phase = "waiting"
		wait_t = 0.0
		_say({"t": "yes"})
		changed.emit()


func _can_play() -> bool:
	return phase == "" and main != null and main.scene in ["city", "home", "mall"]


func _go() -> void:
	_say({"t": "go", "g": sess.g, "p": sess.players})
	_start()


func _start() -> void:
	phase = "playing"
	changed.emit()
	main.start_game(sess.g)


func _process(dt: float) -> void:
	if phase == "inviting":
		wait_t += dt
		if wait_t > WAIT:
			if sess.players.size() >= 2:
				_go()
			else:
				cancel()
				G.say("Nobody could play right now. Try again later!")
	elif phase == "invited" or phase == "waiting":
		wait_t += dt
		if wait_t > WAIT + 6.0:
			phase = ""
			sess = {}
			changed.emit()


func _everyone_answered() -> bool:
	for id in Net.friends:
		if not answered.has(id):
			return false
	return true


# ------------------------------------------------------------- messages

func _msg(from: int, d: Dictionary) -> void:
	var t = d.get("t")
	var n = d.get("n")
	if typeof(t) != TYPE_STRING or typeof(n) != TYPE_INT:
		return
	if t == "inv":
		var g = d.get("g")
		if typeof(g) != TYPE_STRING or not GAMES.has(g):
			return
		if not _can_play():
			Net.send_game({"t": "no", "n": n})
			return
		sess = {"g": g, "n": n, "host": from, "players": []}
		phase = "invited"
		wait_t = 0.0
		Snd.sfx("win")
		changed.emit()
		if auto_yes:
			accept()
		return
	if sess.is_empty() or n != sess.n:
		return
	match t:
		"yes":
			if phase == "inviting" and not sess.players.has(from):
				answered[from] = true
				if sess.players.size() < GAMES[sess.g].max:
					sess.players.append(from)
				if sess.players.size() >= GAMES[sess.g].max or _everyone_answered():
					_go()
				else:
					changed.emit()
		"no":
			if phase == "inviting":
				answered[from] = true
				if _everyone_answered():
					if sess.players.size() >= 2:
						_go()
					else:
						cancel()
						G.say("Your friend can't play right now.")
		"stop":
			if from == sess.host and (phase == "invited" or phase == "waiting"):
				phase = ""
				sess = {}
				changed.emit()
		"go":
			if from == sess.host and (phase == "invited" or phase == "waiting"):
				var p = d.get("p")
				var ok = typeof(p) == TYPE_ARRAY and p.size() >= 2 and p.size() <= 4 and p.has(Net.my_id()) and phase == "waiting"
				if ok:
					for id in p:
						if typeof(id) != TYPE_INT or (id != Net.my_id() and not Net.friends.has(id)):
							ok = false
				if ok:
					sess.players = p.duplicate()
					_start()
				else:
					if phase == "waiting":
						G.say("That game was full. Try the next one!")
					phase = ""
					sess = {}
					changed.emit()
		"st":
			if phase == "playing" and from == sess.host and game != null and typeof(d.get("s")) == TYPE_DICTIONARY:
				game.on_state(d.s)
		"in":
			if phase == "playing" and is_host() and game != null and sess.players.has(from) and typeof(d.get("a")) == TYPE_DICTIONARY:
				game.on_input(from, d.a)
		"ev":
			if phase == "playing" and from == sess.host and game != null and typeof(d.get("e")) == TYPE_DICTIONARY:
				game.on_event(d.e)
		"bye":
			if phase == "playing" and sess.players.has(from):
				_left(from)


func _left(id: int) -> void:
	if not sess.players.has(id):
		return
	sess.players.erase(id)
	if game != null:
		game.on_left(id)


func _net_changed() -> void:
	if phase == "playing":
		for id in sess.players.duplicate():
			if id != Net.my_id() and not Net.friends.has(id):
				_left(id)
	elif phase != "" and not sess.is_empty():
		# the game being set up falls apart if its host, or everyone, has gone
		if not Net.online or (not is_host() and not Net.friends.has(sess.host)) or Net.friends.is_empty():
			phase = ""
			sess = {}
			changed.emit()


# ---------------------------------------------------- used by the games

func send_state(s: Dictionary) -> void:
	_say({"t": "st", "s": s})


func send_input(a: Dictionary) -> void:
	_say({"t": "in", "a": a})


func send_event(e: Dictionary) -> void:
	_say({"t": "ev", "e": e})


## The mini game is over (or the player tapped the close button).
func leave() -> void:
	if phase == "playing":
		_say({"t": "bye"})
	phase = ""
	sess = {}
	game = null
	changed.emit()
