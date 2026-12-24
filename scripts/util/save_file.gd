class_name SaveFile
extends RefCounted
## A save as a text file, to keep somewhere or to carry to another device.
##
## Two lines anybody can read, and then the save: squeezed, locked (AES-256, a
## new start every time) and sealed (HMAC-SHA256), in letters and digits, so that
## it comes through a mail or a chat in one piece. A file that was cut short or
## changed does not open.
##
## The key is in the game, as any copy of it must be able to open the file, and
## the game's source is public. So it keeps out the curious and the careless, not
## somebody set on it. Nothing in a save is a secret: no address, no password.

const TITLE := "STICK SLAYER SAVE"
const HINT := "Open the game, then Saves, Load a save. Changing anything below breaks it."
const EDGE := "-----"
const FORMAT := 1
const LINE := 76
## No save is anywhere near this big; a film chosen by mistake is.
const MOST := 4 * 1024 * 1024
const PHRASE := "he was buried once already"


## `text` as SaveManager.save_text() gives it.
static func lock(text: String) -> String:
	var plain := JSON.stringify({"build": Account.BUILD, "save": text}).to_utf8_buffer().compress(FileAccess.COMPRESSION_GZIP)
	var short := 16 - plain.size() % 16
	for _i in short:
		plain.append(short)
	var crypto := Crypto.new()
	var start := crypto.generate_random_bytes(16)
	var aes := AESContext.new()
	aes.start(AESContext.MODE_CBC_ENCRYPT, _key("lock"), start)
	var body := PackedByteArray([FORMAT])
	body.append_array(start)
	body.append_array(aes.update(plain))
	aes.finish()
	body.append_array(crypto.hmac_digest(HashingContext.HASH_SHA256, _key("seal"), body))
	var letters := Marshalls.raw_to_base64(body)
	var lines: PackedStringArray = [TITLE, HINT, EDGE]
	for at in range(0, letters.length(), LINE):
		lines.append(letters.substr(at, LINE))
	lines.append(EDGE)
	return "\n".join(lines) + "\n"


## {"save": the text} or {"wrong": why not, to be shown}.
static func unlock(written: String) -> Dictionary:
	var parts := written.split(EDGE)
	if parts.size() < 2 or not parts[0].contains(TITLE):
		return {"wrong": "That is not a Stick Slayer save."}
	var broken := {"wrong": "That save is damaged: part of it is missing or was changed."}
	if parts.size() < 3:
		return broken
	var letters := ""
	for piece: String in parts[1].split("\n"):
		letters += piece.strip_edges()
	letters = letters.replace(" ", "")
	if letters.is_empty() or letters.length() % 4 != 0 or RegEx.create_from_string("[^A-Za-z0-9+/=]").search(letters) != null:
		return broken
	var body := Marshalls.base64_to_raw(letters)
	if body.size() < 1 + 16 + 16 + 32:
		return broken
	if body[0] > FORMAT:
		return {"wrong": "That save is from a newer version of the game. Update this one first."}
	var crypto := Crypto.new()
	var sealed := body.slice(0, -32)
	if not crypto.constant_time_compare(crypto.hmac_digest(HashingContext.HASH_SHA256, _key("seal"), sealed), body.slice(-32)):
		return broken
	var locked := sealed.slice(17)
	if locked.size() % 16 != 0:
		return broken
	var aes := AESContext.new()
	aes.start(AESContext.MODE_CBC_DECRYPT, _key("lock"), sealed.slice(1, 17))
	var plain := aes.update(locked)
	aes.finish()
	var short := plain[-1]
	if short < 1 or short > 16:
		return broken
	var inside: Variant = JSON.parse_string(plain.slice(0, -short).decompress_dynamic(
		2 * MOST, FileAccess.COMPRESSION_GZIP).get_string_from_utf8())
	if not inside is Dictionary or not (inside as Dictionary).get("save") is String:
		return broken
	if int((inside as Dictionary).get("build", 0)) > Account.BUILD:
		return {"wrong": "That save is from a newer version of the game. Update this one first."}
	return {"save": String((inside as Dictionary)["save"])}


## "" if it went well, or what went wrong. `path` may be Android's address of a file.
static func write(path: String, written: String) -> String:
	var file := FileAccess.open(path, FileAccess.WRITE)
	if file == null:
		return "It could not be written there. Try another folder."
	file.store_string(written)
	file.close()
	# A full disk takes a file and says nothing.
	if FileAccess.get_file_as_string(path) != written:
		return "It was not written in one piece. Is there room left?"
	return ""


## {"save"} or {"wrong"}.
static func read(path: String) -> Dictionary:
	var file := FileAccess.open(path, FileAccess.READ)
	if file == null:
		return {"wrong": "That file cannot be opened."}
	if file.get_length() > MOST:
		return {"wrong": "That is not a Stick Slayer save."}
	return unlock(file.get_buffer(file.get_length()).get_string_from_utf8())


static func name_for(index: int) -> String:
	var about := SaveManager.slot_summary(index)
	return "Stick Slayer save %d, world %d stage %d, level %d.txt" % [
		index + 1, about["world"], about["stage"], about["level"]]


static func _key(what: String) -> PackedByteArray:
	return ("stick slayer %s: %s" % [what, PHRASE]).sha256_buffer()
