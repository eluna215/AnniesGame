extends Node
## Play together. One player starts a game and gets a code; friends type the code to join.
## Everyone then sees each other walking around the town.
##
## Two ways to connect:
##  - Same Wi-Fi ("lan"): the code holds the host's local address plus a secret key, and
##    the friends connect straight to the host.
##  - Online ("net"): everyone connects by WebSocket to a relay server (this same game
##    started with --relay, see serve()). The relay hands out a 7-character room code and passes
##    messages between the players in a room. Players never connect to each other directly.
##    This is the only way that works in the browser version (iPads).
## There is no chat: players can only send one of a few fixed emotes.

signal changed
signal game_msg(from: int, d: Dictionary)

const PORT := 24842
const MAX_FRIENDS := 3
const RELAY_PORT := 24843
const RELAY_MAX_PEERS := 64
const RELAY_MAX_ROOMS := 32
const ROOM_LEN := 7
const SERVER_FILE := "user://server.txt"
const ALPHA := "ABCDEFGHJKLMNPQRSTUVWXYZ23456789"   # no I, O, 0 or 1: they look alike
const EMOTES := ["👋", "😀", "❤️", "🎉"]

var main
var code := ""
var key := ""
var hosting := false
var online := false
var joining := false
var join_t := 0.0
var friends := {}      # peer id -> {char, name, x, face, walking, scene, emote, emote_t}
var my_emote := ""
var my_emote_t := 0.0
var send_t := 0.0
var look_t := 0.0
var look_hash := 0
var mode := ""         # "" | "lan" | "net"
var server := ""       # online server address, "name" or "name:port"
var want := ""         # room code to enter once the online server answers ("" = open a new room)
var relay := false     # true when this copy is the online server
var peers := {}        # relay only: peer id -> {room, fast, slow, bad, char}
var rooms := {}        # relay only: room code -> [peer ids]
var relay_t := 0.0


func _ready() -> void:
	multiplayer.peer_connected.connect(_peer_in)
	multiplayer.peer_disconnected.connect(_peer_out)
	multiplayer.connected_to_server.connect(_joined)
	multiplayer.connection_failed.connect(func(): _fail("Could not reach the online server." if mode == "net" else "Could not find that game. Check the code!"))
	multiplayer.server_disconnected.connect(func(): _fail("The online server stopped." if mode == "net" else "The game was closed by the host."))
	if FileAccess.file_exists(SERVER_FILE):
		server = _clean_server(FileAccess.get_file_as_string(SERVER_FILE))
	elif OS.has_feature("bloomville_testflight"):
		server = _clean_server(str(ProjectSettings.get_setting("bloomville/beta_profile_server", "")))


static func _clean_server(s: String) -> String:
	var out = ""
	for ch in s.strip_edges().to_lower():
		if "abcdefghijklmnopqrstuvwxyz0123456789.-:/".contains(ch):
			out += ch
	# a pasted web link works too
	if out.begins_with("https://"):
		out = "wss://" + out.substr(8)
	elif out.begins_with("http://"):
		out = "ws://" + out.substr(7)
	while out.ends_with("/"):
		out = out.substr(0, out.length() - 1)
	return out.substr(0, 100)


## The web address of the online server, or "" if online play is not set up.
## In a browser the server is wherever the game page came from, so nothing needs typing.
func server_url() -> String:
	if server == "":
		if OS.has_feature("web"):
			var secure = str(JavaScriptBridge.eval("location.protocol")) == "https:"
			return ("wss://" if secure else "ws://") + str(JavaScriptBridge.eval("location.host"))
		return ""
	if server.contains("://"):
		return server
	if server.contains(":"):
		return "ws://" + server
	if server.is_valid_ip_address() or server == "localhost":
		return "ws://%s:%d" % [server, RELAY_PORT]
	return "wss://" + server


func set_server(s: String) -> void:
	if Prof.who != "":
		G.say("Switch out of your profile before changing the server.")
		return
	server = _clean_server(s)
	var f = FileAccess.open(SERVER_FILE, FileAccess.WRITE)
	if f != null:
		f.store_string(server)
	changed.emit()


## Letters of a code only, in capitals.
static func letters(text: String) -> String:
	var s = ""
	for ch in text.to_upper():
		if ALPHA.contains(ch):
			s += ch
	return s


# ------------------------------------------------------------------ codes

static func _pack(n: int, length: int) -> String:
	var s = ""
	for i in length:
		s = ALPHA[n & 31] + s
		n >>= 5
	return s


static func _unpack(s: String) -> int:
	var n = 0
	for i in s.length():
		var k = ALPHA.find(s[i])
		if k < 0:
			return -1
		n = (n << 5) | k
	return n


## Home Wi-Fi addresses (192.168.x.y) make a short code; anything else makes a longer one.
static func ip_to_code(ip: String) -> String:
	var p = ip.split(".")
	if p.size() != 4:
		return ""
	if p[0] == "192" and p[1] == "168":
		return _pack(int(p[2]) * 256 + int(p[3]), 4)
	return _pack((int(p[0]) << 24) | (int(p[1]) << 16) | (int(p[2]) << 8) | int(p[3]), 7)


## Returns [ip, key], or [] if the code is not a real code.
static func read_code(text: String) -> Array:
	var s = ""
	for ch in text.to_upper():
		if ALPHA.contains(ch):
			s += ch
	if s.length() != 6 and s.length() != 9:
		return []
	var k = s.substr(s.length() - 2)
	var n = _unpack(s.substr(0, s.length() - 2))
	if n < 0:
		return []
	if s.length() == 6:
		if n > 65535:
			return []
		return ["192.168.%d.%d" % [n >> 8, n & 255], k]
	if n > 0xFFFFFFFF:
		return []
	return ["%d.%d.%d.%d" % [(n >> 24) & 255, (n >> 16) & 255, (n >> 8) & 255, n & 255], k]


static func local_ip() -> String:
	var best = "127.0.0.1"
	var rank = 0
	for a in IP.get_local_addresses():
		if a.contains(":") or a.split(".").size() != 4:
			continue
		var r = 0
		if a.begins_with("192.168."):
			r = 3
		elif a.begins_with("10."):
			r = 2
		elif a.begins_with("172."):
			var second = int(a.split(".")[1])
			if second >= 16 and second <= 31:
				r = 1
		if r > rank:
			rank = r
			best = a
	return best


# --------------------------------------------------------- start and stop

func host() -> bool:
	if not G.online_allowed() or OS.has_feature("web"):
		return false   # a browser cannot host a same-Wi-Fi game
	leave()
	var peer = ENetMultiplayerPeer.new()
	if peer.create_server(PORT, MAX_FRIENDS) != OK:
		G.say("Could not start a game. Is another one already open?")
		return false
	multiplayer.multiplayer_peer = peer
	key = ALPHA[randi() % 32] + ALPHA[randi() % 32]
	code = ip_to_code(local_ip()) + key
	mode = "lan"
	hosting = true
	online = true
	changed.emit()
	return true


## Connect to the online server. room = "" opens a new room, otherwise enters that room.
func _go_online(room: String) -> bool:
	if not G.online_allowed():
		return false
	var url = server_url()
	if url == "":
		G.say("Online play needs a server address first. Ask a grown-up!")
		return false
	leave()
	var peer = WebSocketMultiplayerPeer.new()
	if peer.create_client(url) != OK:
		G.say("Could not reach the online server.")
		return false
	multiplayer.multiplayer_peer = peer
	mode = "net"
	want = room
	joining = true
	join_t = 0.0
	changed.emit()
	return true


func host_online() -> bool:
	return _go_online("")


func join(text: String) -> bool:
	if not G.online_allowed():
		return false
	# online room codes are 7 letters; same-Wi-Fi codes are 6 or 9
	if letters(text).length() == ROOM_LEN:
		return _go_online(letters(text))
	var r = read_code(text)
	if r.is_empty():
		G.say("That code doesn't look right. Try again!")
		return false
	leave()
	var peer = ENetMultiplayerPeer.new()
	if peer.create_client(r[0], PORT) != OK:
		G.say("Could not join that game.")
		return false
	multiplayer.multiplayer_peer = peer
	mode = "lan"
	key = r[1]
	joining = true
	join_t = 0.0
	changed.emit()
	return true


func leave() -> void:
	if relay:
		return
	if not multiplayer.multiplayer_peer is OfflineMultiplayerPeer:
		multiplayer.multiplayer_peer.close()
		multiplayer.multiplayer_peer = OfflineMultiplayerPeer.new()
	friends.clear()
	hosting = false
	online = false
	joining = false
	code = ""
	mode = ""
	changed.emit()


func _fail(msg: String) -> void:
	if online or joining:
		leave()
		G.say(msg)


func _joined() -> void:
	if mode == "net":
		# still "joining" until the server answers with r_room
		if want == "":
			r_open.rpc_id(1, G.me())
		else:
			r_enter.rpc_id(1, want, G.me())
		return
	joining = false
	online = true
	changed.emit()


func _peer_in(id: int) -> void:
	if relay:
		if peers.size() >= RELAY_MAX_PEERS:
			multiplayer.multiplayer_peer.disconnect_peer(id)
			return
		peers[id] = {"room": "", "fast": 0, "slow": 0, "bad": 0, "char": {}}
		return
	if mode != "lan":
		return
	# the host stays quiet until the newcomer has shown the right key
	if not hosting:
		_say_hello(id)


## Only the host (peer 1) is ever sent the secret key.
func _say_hello(id: int) -> void:
	hello.rpc_id(id, key if id == 1 else "", G.me())


func _peer_out(id: int) -> void:
	if relay:
		_relay_drop(id)
		return
	if mode == "lan":
		_friend_gone(id)


func _friend_gone(id: int) -> void:
	if friends.has(id):
		G.say("👋 %s left the game" % friends[id].name)
		friends.erase(id)
		changed.emit()


func _friend_seen(id: int, c) -> bool:
	var ch = _clean_char(c)
	if main != null and main.ui != null:
		main.ui.prepare_friend_name(ch.name)
	var is_new = not friends.has(id)
	if is_new:
		friends[id] = {"char": ch, "name": ch.name, "x": 330.0, "face": 1.0, "walking": false, "scene": "", "emote": "", "emote_t": 0.0}
		G.say("👫 %s joined the game!" % ch.name)
		Snd.sfx("win")
	else:
		friends[id].char = ch
		friends[id].name = ch.name
	changed.emit()
	return is_new


func _friend_state(id: int, x: float, f: float, w: bool, s: String) -> void:
	if friends.has(id) and is_finite(x):
		var fr = friends[id]
		fr.x = clamp(x, 0.0, G.world_w)
		fr.face = -1.0 if f < 0.0 else 1.0
		fr.walking = w
		fr.scene = s.substr(0, 8)


func _friend_emote(id: int, e: String) -> void:
	if friends.has(id) and EMOTES.has(e):
		friends[id].emote = e
		friends[id].emote_t = 2.5
		Snd.sfx("pop")


# --------------------------------------------------------------- messages

## Never trust what arrives: rebuild the character from known options only.
func _clean_char(c) -> Dictionary:
	var out = G.random_char()
	out.name = "Friend"
	if typeof(c) != TYPE_DICTIONARY:
		return out
	for k in ["hair", "eyes", "mouth", "face", "top", "bottom", "hat", "glasses", "acc"]:
		if typeof(c.get(k)) == TYPE_STRING and G.OPT[k].has(c[k]):
			out[k] = c[k]
	for k in ["skin", "hairColor", "topColor", "bottomColor", "shoes"]:
		if typeof(c.get(k)) == TYPE_STRING and Color.html_is_valid(c[k]):
			out[k] = c[k]
	if typeof(c.get("name")) == TYPE_STRING and c.name.strip_edges() != "":
		out.name = c.name.strip_edges().substr(0, 12)
	return out


@rpc("any_peer", "call_remote", "reliable")
func hello(k: String, c: Dictionary) -> void:
	var id = multiplayer.get_remote_sender_id()
	if mode != "lan":
		return
	if hosting and k != key:
		# someone guessed the address but not the secret part of the code
		multiplayer.multiplayer_peer.disconnect_peer(id)
		return
	if _friend_seen(id, c) and hosting:
		_say_hello(id)


@rpc("any_peer", "call_remote", "unreliable_ordered")
func state(x: float, f: float, w: bool, s: String) -> void:
	if mode == "lan":
		_friend_state(multiplayer.get_remote_sender_id(), x, f, w, s)


@rpc("any_peer", "call_remote", "reliable")
func emote(e: String) -> void:
	if mode == "lan":
		_friend_emote(multiplayer.get_remote_sender_id(), e)


func send_emote(e: String) -> void:
	my_emote = e
	my_emote_t = 2.5
	Snd.sfx("pop")
	if online and not friends.is_empty():
		if mode == "net":
			r_emote.rpc_id(1, e)
		else:
			emote.rpc(e)


# ------------------------------------------------------- game messages
# Small messages for the play-together mini games (see party.gd). They reach everyone in
# the same game, by either route. Whatever arrives is checked again by the game using it.

const GAME_MSG_MAX := 4000   # bytes


func my_id() -> int:
	return multiplayer.get_unique_id()


func send_game(d: Dictionary) -> void:
	if not online or friends.is_empty():
		return
	if mode == "net":
		r_gmsg.rpc_id(1, d)
	else:
		gmsg.rpc(d)


@rpc("any_peer", "call_remote", "reliable")
func gmsg(d: Dictionary) -> void:
	var id = multiplayer.get_remote_sender_id()
	if mode == "lan" and friends.has(id) and var_to_bytes(d).size() <= GAME_MSG_MAX:
		game_msg.emit(id, d)


@rpc("any_peer", "call_remote", "reliable")
func r_gmsg(d: Dictionary) -> void:
	var id = _ok()
	if id == 0 or var_to_bytes(d).size() > GAME_MSG_MAX:
		return
	for m in _others(id):
		r_gm.rpc_id(m, id, d)


@rpc("any_peer", "call_remote", "reliable")
func r_gm(id: int, d: Dictionary) -> void:
	if _from_server() and friends.has(id):
		game_msg.emit(id, d)


# ------------------------------------------------- online: player's side
# Messages from the online server. Anything not sent by the server (peer 1) is ignored.

func _from_server() -> bool:
	return mode == "net" and not relay and multiplayer.get_remote_sender_id() == 1


@rpc("any_peer", "call_remote", "reliable")
func r_room(c: String) -> void:
	if not _from_server():
		return
	code = letters(c).substr(0, ROOM_LEN)
	hosting = want == ""
	joining = false
	online = true
	changed.emit()


@rpc("any_peer", "call_remote", "reliable")
func r_no(why: String) -> void:
	if not _from_server():
		return
	var msg = "Could not find that game. Check the code!"
	if why == "full":
		msg = "That game is full."
	elif why == "busy":
		msg = "The online server is full right now. Try again later."
	_fail(msg)


@rpc("any_peer", "call_remote", "reliable")
func r_hello(id: int, c: Dictionary) -> void:
	if _from_server() and id > 1 and (friends.has(id) or friends.size() < MAX_FRIENDS):
		_friend_seen(id, c)


@rpc("any_peer", "call_remote", "reliable")
func r_bye(id: int) -> void:
	if _from_server():
		_friend_gone(id)


@rpc("any_peer", "call_remote", "unreliable_ordered")
func r_st(id: int, x: float, f: float, w: bool, s: String) -> void:
	if _from_server():
		_friend_state(id, x, f, w, s)


@rpc("any_peer", "call_remote", "reliable")
func r_em(id: int, e: String) -> void:
	if _from_server():
		_friend_emote(id, e)


# ------------------------------------------------- online: server's side
# The relay keeps nothing on disk and writes no addresses to its log.

## Listens on this PC only. The web host (webhost.gd) is the public door: it hands
## game connections through to this port and serves the browser version of the game.
func serve(port: int) -> bool:
	var peer = WebSocketMultiplayerPeer.new()
	if peer.create_server(port, "127.0.0.1") != OK:
		return false
	# players only ever talk to the server, never to each other
	multiplayer.server_relay = false
	multiplayer.multiplayer_peer = peer
	relay = true
	return true


## Counts a message from this player. Too many in one second and they are dropped.
func _ok(fast: bool = false) -> int:
	var id = multiplayer.get_remote_sender_id()
	if not relay or not peers.has(id):
		return 0
	var p = peers[id]
	var k = "fast" if fast else "slow"
	p[k] += 1
	if p[k] > (40 if fast else 20):
		_kick(id)
		return 0
	return id


func _kick(id: int) -> void:
	_relay_drop(id)
	multiplayer.multiplayer_peer.disconnect_peer(id)


func _relay_drop(id: int) -> void:
	if not peers.has(id):
		return
	var room = peers[id].room
	peers.erase(id)
	if rooms.has(room):
		rooms[room].erase(id)
		if rooms[room].is_empty():
			rooms.erase(room)
			print("relay: room closed (%d open)" % rooms.size())
		else:
			for m in rooms[room]:
				if _relay_connected(m):
					r_bye.rpc_id(m, id)


func _relay_connected(id: int) -> bool:
	var transport = multiplayer.multiplayer_peer as WebSocketMultiplayerPeer
	var socket = transport.get_peer(id)
	return socket != null and socket.get_ready_state() == WebSocketPeer.STATE_OPEN


func _others(id: int) -> Array:
	var room = peers[id].room
	if room == "" or not rooms.has(room):
		return []
	return rooms[room].filter(func(m): return m != id and _relay_connected(m))


@rpc("any_peer", "call_remote", "reliable")
func r_open(c: Dictionary) -> void:
	var id = _ok()
	if id == 0 or peers[id].room != "":
		return
	if rooms.size() >= RELAY_MAX_ROOMS:
		r_no.rpc_id(id, "busy")
		return
	var room = ""
	while room == "" or rooms.has(room):
		room = ""
		for i in ROOM_LEN:
			room += ALPHA[randi() % 32]
	rooms[room] = [id]
	peers[id].room = room
	peers[id].char = _clean_char(c)
	r_room.rpc_id(id, room)
	print("relay: room opened (%d open)" % rooms.size())


@rpc("any_peer", "call_remote", "reliable")
func r_enter(room: String, c: Dictionary) -> void:
	var id = _ok()
	if id == 0 or peers[id].room != "":
		return
	if not rooms.has(room):
		# a few wrong guesses and the connection is closed
		peers[id].bad += 1
		r_no.rpc_id(id, "nocode")
		if peers[id].bad >= 5:
			_kick(id)
		return
	if rooms[room].size() > MAX_FRIENDS:
		r_no.rpc_id(id, "full")
		return
	peers[id].char = _clean_char(c)
	peers[id].room = room
	r_room.rpc_id(id, room)
	for m in rooms[room]:
		r_hello.rpc_id(m, id, peers[id].char)
		r_hello.rpc_id(id, m, peers[m].char)
	rooms[room].append(id)


@rpc("any_peer", "call_remote", "reliable")
func r_look(c: Dictionary) -> void:
	var id = _ok()
	if id == 0:
		return
	peers[id].char = _clean_char(c)
	for m in _others(id):
		r_hello.rpc_id(m, id, peers[id].char)


@rpc("any_peer", "call_remote", "unreliable_ordered")
func r_state(x: float, f: float, w: bool, s: String) -> void:
	var id = _ok(true)
	if id == 0 or not is_finite(x) or not is_finite(f):
		return
	for m in _others(id):
		r_st.rpc_id(m, id, clamp(x, 0.0, 100000.0), f, w, s.substr(0, 8))


@rpc("any_peer", "call_remote", "reliable")
func r_emote(e: String) -> void:
	var id = _ok()
	if id == 0 or not EMOTES.has(e):
		return
	for m in _others(id):
		r_em.rpc_id(m, id, e)


func _process(dt: float) -> void:
	if relay:
		relay_t += dt
		if relay_t >= 1.0:
			relay_t = 0.0
			for id in peers:
				peers[id].fast = 0
				peers[id].slow = 0
		return
	my_emote_t = max(0.0, my_emote_t - dt)
	for id in friends:
		friends[id].emote_t = max(0.0, friends[id].emote_t - dt)
	if joining:
		join_t += dt
		if join_t > 8.0:
			_fail("Could not reach the online server." if mode == "net" else "Could not find that game. Check the code, and make sure you are on the same Wi-Fi!")
		return
	if not online or main == null or friends.is_empty():
		return
	send_t += dt
	if send_t >= 0.1:
		send_t = 0.0
		if mode == "net":
			r_state.rpc_id(1, main.city.px, main.city.face, main.city.walk != 0.0, main.scene)
		else:
			state.rpc(main.city.px, main.city.face, main.city.walk != 0.0, main.scene)
	# tell friends when the character changes clothes or is swapped
	look_t += dt
	if look_t > 1.0:
		look_t = 0.0
		var h = G.me().hash()
		if h != look_hash:
			look_hash = h
			if mode == "net":
				r_look.rpc_id(1, G.me())
			else:
				for id in friends:
					_say_hello(id)
