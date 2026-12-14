extends SceneTree
## Scratch (brief 28): (1) a short challenge code that carries seed + build tag + a check
## character, round-tripped; (2) does WebRTC work in a stock Godot 4.8 desktop build?

const ALPHABET := "0123456789ABCDEFGHJKMNPQRSTVWXYZ"  # Crockford base32: no I, L, O, U


static func encode(seed_value: int, build_tag: int) -> String:
	# 32-bit seed, 16-bit build tag, 8-bit check = 56 bits -> 12 characters (60 bits, top 4 zero)
	var s := seed_value & 0xFFFFFFFF
	var b := build_tag & 0xFFFF
	var check := (s * 31 + b * 17 + 7) % 251
	var n := (s << 24) | (b << 8) | check
	var out := ""
	for i in 12:
		out = ALPHABET[n & 31] + out
		n >>= 5
	return out.substr(0, 4) + "-" + out.substr(4, 4) + "-" + out.substr(8, 4)


static func decode(code: String) -> Dictionary:
	var clean := code.to_upper().replace("-", "").replace(" ", "").replace("O", "0").replace("I", "1").replace("L", "1")
	if clean.length() != 12:
		return {}
	var n := 0
	for ch in clean:
		var v := ALPHABET.find(ch)
		if v < 0:
			return {}
		n = (n << 5) | v
	var check := n & 0xFF
	var b := (n >> 8) & 0xFFFF
	var s := (n >> 24) & 0xFFFFFFFF
	if (s * 31 + b * 17 + 7) % 251 != check:
		return {}
	return {"seed": s, "build": b}


func _initialize() -> void:
	var ok := 0
	var typo_caught := 0
	var rng := RandomNumberGenerator.new()
	rng.seed = 1
	for i in 10000:
		var s := rng.randi()
		var b := rng.randi() & 0xFFFF
		var c := encode(s, b)
		var d := decode(c.to_lower())
		if d.get("seed", -1) == s and d.get("build", -1) == b:
			ok += 1
		# one wrong character
		var pos: int = [0, 1, 2, 3, 5, 6, 7, 8, 10, 11, 12, 13][rng.randi_range(0, 11)]
		var wrong := ALPHABET[(ALPHABET.find(c[pos]) + 1 + rng.randi_range(0, 30)) % 32]
		var bad := c.substr(0, pos) + wrong + c.substr(pos + 1)
		if decode(bad).is_empty():
			typo_caught += 1
	print("example code: ", encode(4242, 0x1A2B))
	print("round trips ok: %d / 10000, single-typo codes rejected: %d / 10000" % [ok, typo_caught])
	print("WebRTCPeerConnection class exists: ", ClassDB.class_exists("WebRTCPeerConnection"))
	var pc := WebRTCPeerConnection.new()
	var err := pc.initialize({"iceServers": [{"urls": ["stun:stun.l.google.com:19302"]}]})
	print("WebRTCPeerConnection.initialize without the webrtc-native extension: ", error_string(err))
	var up := UPNP.new()
	print("UPNP class available: ", up != null)
	quit()
