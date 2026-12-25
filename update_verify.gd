extends RefCounted





static func message(m: Dictionary) -> String:
	var s: = "skull-update-manifest-v1\n"
	for k in ["version", "channel", "platform", "zip"]:
		s += "%s=%s\n" % [k, str(m.get(k, ""))]
	var files: Dictionary = m.get("files", {})
	var paths: Array = files.keys()
	paths.sort()
	for p in paths:
		var f: Dictionary = files[p]
		s += "file\t%s\t%s\t%d\n" % [p, str(f.get("sha256", "")), int(f.get("size", 0))]
	return s



static func check(m: Dictionary, pem: String) -> String:
	if pem.strip_edges() == "":
		return "this build has no update key"
	var sig: = str(m.get("sig", ""))
	if sig == "":
		return "the update list is not signed"
	var key: = CryptoKey.new()
	if key.load_from_string(pem, true) != OK:
		return "the update key can not be read"
	var hash: = message(m).sha256_buffer()
	if not Crypto.new().verify(HashingContext.HASH_SHA256, hash, Marshalls.base64_to_raw(sig), key):
		return "the update list's signature is wrong"
	return ""
