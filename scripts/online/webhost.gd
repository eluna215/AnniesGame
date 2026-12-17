extends Node
## The public door of the online server (only used when the game is started with --relay).
## One port does two jobs:
##  - a browser asking for a page gets the browser version of the game from the web folder
##  - a game asking to connect (a WebSocket) is passed straight through to the relay in net.gd
##  - a game saving or opening a player profile (POST /api/...) is answered by profiles.gd
## It only ever reads files inside the web folder.

const TYPES := {
	"html": "text/html; charset=utf-8", "js": "application/javascript", "wasm": "application/wasm",
	"pck": "application/octet-stream", "png": "image/png", "ico": "image/x-icon", "svg": "image/svg+xml",
	"json": "application/json", "txt": "text/plain; charset=utf-8", "ttf": "font/ttf",
}
const MAX_CONNS := 200
const MAX_BODY := 400000
const Profiles = preload("res://scripts/online/profiles.gd")

var profiles = null    # set by start(); answers the /api/ requests
const SAFE := "abcdefghijklmnopqrstuvwxyzABCDEFGHIJKLMNOPQRSTUVWXYZ0123456789._-/"

var tcp := TCPServer.new()
var root := ""         # folder holding index.html and friends
var ws_port := 0       # where the relay listens on this PC
var conns := []        # [{s, state, buf, t, up, out, sent}]
var cache := {}        # path -> {bytes, tag}


func start(port: int, relay_port: int, folder: String, profile_folder: String, bind_address := "*") -> bool:
	root = folder
	profiles = Profiles.new(profile_folder)
	ws_port = relay_port
	return tcp.listen(port, bind_address) == OK


func _process(dt: float) -> void:
	while tcp.is_connection_available():
		var s = tcp.take_connection()
		if conns.size() >= MAX_CONNS:
			s.disconnect_from_host()
			continue
		s.set_no_delay(true)
		conns.append({"s": s, "state": "head", "buf": PackedByteArray(), "t": 0.0, "up": null, "out": PackedByteArray(), "sent": 0, "need": -1, "body_at": 0, "api": ""})
	var keep = []
	for c in conns:
		if _step(c, dt):
			keep.append(c)
		else:
			c.s.disconnect_from_host()
			if c.up != null:
				c.up.disconnect_from_host()
	conns = keep


func _take(s: StreamPeerTCP) -> PackedByteArray:
	var n = s.get_available_bytes()
	if n <= 0:
		return PackedByteArray()
	var r = s.get_data(n)
	return r[1] if r[0] == OK else PackedByteArray()


## Moves one connection forward. Returns false when it is finished.
func _step(c: Dictionary, dt: float) -> bool:
	var s: StreamPeerTCP = c.s
	s.poll()
	if s.get_status() != StreamPeerTCP.STATUS_CONNECTED:
		return false
	match c.state:
		"head":
			c.t += dt
			c.buf.append_array(_take(s))
			if c.t > 15.0:
				return false
			if c.need >= 0:
				# waiting for the rest of a profile request
				if c.buf.size() >= c.need:
					return _api(c)
				return true
			# the first lines of a request are short; a big profile save may follow them
			var text = c.buf.slice(0, 16384).get_string_from_ascii()
			var end = text.find("\r\n\r\n")
			if end >= 0:
				return _request(c, text.substr(0, end + 4))
			if c.buf.size() > 16384:
				return false
		"dial":
			c.t += dt
			c.up.poll()
			var st = c.up.get_status()
			if st == StreamPeerTCP.STATUS_CONNECTED:
				c.up.set_no_delay(true)
				c.up.put_data(c.buf)
				c.buf = PackedByteArray()
				c.state = "pipe"
			elif st != StreamPeerTCP.STATUS_CONNECTING or c.t > 10.0:
				return false
		"pipe":
			c.up.poll()
			if c.up.get_status() != StreamPeerTCP.STATUS_CONNECTED:
				return false
			var a = _take(s)
			if a.size() > 0 and c.up.put_data(a) != OK:
				return false
			var b = _take(c.up)
			if b.size() > 0 and s.put_data(b) != OK:
				return false
		"send":
			# a little at a time, so a big file never freezes the players already connected
			for i in 8:
				if c.sent >= c.out.size():
					return false
				var r = s.put_partial_data(c.out.slice(c.sent, min(c.sent + 65536, c.out.size())))
				if r[0] != OK:
					return false
				c.sent += r[1]
				if r[1] == 0:
					break
	return true


func _request(c: Dictionary, text: String) -> bool:
	var lines = text.split("\r\n")
	var first = lines[0].split(" ")
	var head = {}
	for i in range(1, lines.size()):
		var at = lines[i].find(":")
		if at > 0:
			head[lines[i].substr(0, at).strip_edges().to_lower()] = lines[i].substr(at + 1).strip_edges()
	if str(head.get("upgrade", "")).to_lower() == "websocket":
		c.up = StreamPeerTCP.new()
		if c.up.connect_to_host("127.0.0.1", ws_port) != OK:
			return false
		c.state = "dial"
		c.t = 0.0
		return true
	# profiles: POST /api/new, /api/load or /api/save with a small JSON body
	if first.size() >= 2 and first[0] == "POST" and profiles != null and first[1] in ["/api/new", "/api/load", "/api/save"]:
		var length = int(str(head.get("content-length", "-1")))
		if length < 0 or length > MAX_BODY:
			return _reply(c, "413 Payload Too Large", "text/plain", "too big".to_utf8_buffer(), "", false)
		c.api = first[1].substr(5)
		c.body_at = text.find("\r\n\r\n") + 4
		c.need = c.body_at + length
		if c.buf.size() >= c.need:
			return _api(c)
		return true
	if first.size() < 2 or (first[0] != "GET" and first[0] != "HEAD"):
		return _reply(c, "405 Method Not Allowed", "text/plain", "no".to_utf8_buffer(), "", false)
	var path = first[1].split("?")[0]
	if path == "/":
		path = "/index.html"
	for ch in path:
		if not SAFE.contains(ch):
			return _reply(c, "404 Not Found", "text/plain", "not found".to_utf8_buffer(), "", false)
	if path.contains("..") or path.contains("//") or path.contains("/.") or path.ends_with(".br"):
		return _reply(c, "404 Not Found", "text/plain", "not found".to_utf8_buffer(), "", false)
	var f = _file(path)
	if f.is_empty():
		return _reply(c, "404 Not Found", "text/plain", "not found".to_utf8_buffer(), "", false)
	var encoding = _pick_encoding(str(head.get("accept-encoding", "")), f)
	var tag: String = f.tag if encoding == "" else f.tag.insert(f.tag.length() - 1, "-" + encoding)
	if str(head.get("if-none-match", "")) == tag:
		return _reply(c, "304 Not Modified", "", PackedByteArray(), tag, false)
	return _reply(c, "200 OK", TYPES.get(path.get_extension(), "application/octet-stream"),
		f.get(encoding, f.bytes), tag, first[0] == "HEAD", encoding)


func _pick_encoding(accept: String, file: Dictionary) -> String:
	var best := ""
	var best_quality := 0.0
	for value in accept.to_lower().split(","):
		var parts = value.split(";", false, 1)
		if parts.is_empty():
			continue
		var encoding = parts[0].strip_edges()
		if encoding not in ["gzip", "br"] or not file.has(encoding):
			continue
		var quality = parts[1].strip_edges().trim_prefix("q=").to_float() if parts.size() > 1 else 1.0
		if quality > 0.0 and (quality > best_quality or (quality == best_quality and encoding == "br")):
			best = encoding
			best_quality = quality
	return best


func _api(c: Dictionary) -> bool:
	var json = JSON.new()
	var body = json.data if json.parse(c.buf.slice(c.body_at, c.need).get_string_from_utf8()) == OK else null
	var out = profiles.handle(c.api, body)
	return _reply(c, "200 OK", "application/json", JSON.stringify(out).to_utf8_buffer(), "", false)


func _file(path: String) -> Dictionary:
	var full = root.path_join(path.substr(1))
	if not FileAccess.file_exists(full):
		return {}
	var modified = FileAccess.get_modified_time(full)
	var brotli = full + ".br"
	var br_time = FileAccess.get_modified_time(brotli) if path.ends_with(".wasm") and FileAccess.file_exists(brotli) else 0
	var tag = "\"%d-%d-%d\"" % [modified, FileAccess.get_size(full), br_time]
	if not cache.has(path) or cache[path].tag != tag:
		var bytes = FileAccess.get_file_as_bytes(full)
		cache[path] = {"bytes": bytes, "tag": tag}
		if path.get_extension() in ["wasm", "js", "html", "pck"]:
			var gz = bytes.compress(FileAccess.COMPRESSION_GZIP)
			if gz.size() > 0 and gz.size() < bytes.size() * 0.9:
				cache[path]["gzip"] = gz
		if br_time >= modified and br_time > 0:
			var packed = FileAccess.get_file_as_bytes(brotli)
			if not packed.is_empty() and packed.size() < cache[path].get("gzip", bytes).size():
				cache[path]["br"] = packed
	return cache[path]


## Reads the game's files ahead of time, so the first visitor does not wait for the squeezing.
func warm_up() -> void:
	for f in DirAccess.get_files_at(root):
		if not f.ends_with(".br") and not f.ends_with(".ttf"):
			_file("/" + f)


func _reply(c: Dictionary, status: String, type: String, body: PackedByteArray, tag: String, head_only: bool, encoding := "") -> bool:
	var h = "HTTP/1.1 %s\r\nConnection: close\r\nCache-Control: no-cache\r\nX-Content-Type-Options: nosniff\r\nVary: Accept-Encoding\r\n" % status
	if encoding != "":
		h += "Content-Encoding: %s\r\n" % encoding
	if status.begins_with("304"):
		h += "ETag: %s\r\n\r\n" % tag
		c.out = h.to_ascii_buffer()
	else:
		h += "Content-Type: %s\r\nContent-Length: %d\r\n" % [type, body.size()]
		if tag != "":
			h += "ETag: %s\r\n" % tag
		h += "\r\n"
		c.out = h.to_ascii_buffer()
		if not head_only:
			c.out.append_array(body)
	c.sent = 0
	c.state = "send"
	return true
