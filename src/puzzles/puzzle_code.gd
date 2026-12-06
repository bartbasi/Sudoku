class_name PuzzleCode
extends RefCounted
## A short code a player can read out or type on another phone to get the
## same puzzle (docs/ARCHITECTURE.md section 18). "K7Q2-9FXM" style: eight
## Crockford base32 characters, shown as two groups of four.
##
## Layout, 40 bits, most significant first:
##   7 characters (35 bits): 3 bits level, 32 bits seed, scrambled
##   1 character (5 bits): the check
## The 35 payload bits go through a fixed bijection (multiply by an odd
## constant modulo 2^35, xor shift, multiply, xor shift) so that seeds 1, 2, 3
## do not give look-alike codes. THIS IS NOT SECRET AND NOT ENCRYPTION: anyone
## can read the constants here. It only makes codes look unrelated.
##
## The check is the weighted sum of the seven payload characters (odd weights
## 1, 3, 5 and so on up to 13, so weights of neighbors differ by 2) plus a term
## for PuzzleId.VERSION, modulo 32. An odd weight means any change of one
## character changes the sum, so every single wrong character is caught. Two
## neighbors swapped are caught unless their values differ by exactly 16. A
## code from another generator version fails the check.
##
## decode() never crashes: input is capped before any work and every
## character is looked at once.

const LENGTH: int = 8
const MAX_INPUT: int = 32
const ALPHABET: String = "0123456789ABCDEFGHJKMNPQRSTVWXYZ"

const PAYLOAD_CHARS: int = 7
const PAYLOAD_BITS: int = 35
const MASK35: int = 0x7FFFFFFFF
const MASK32: int = 0xFFFFFFFF
## Odd multipliers for the scramble, both below 2^35.
const MUL_A: int = 0x5F3A9C1B7
const MUL_B: int = 0x2D6B4F5E3
const SHIFT_A: int = 17
const SHIFT_B: int = 19
const CHECK_SALT: int = 11
const VERSION_WEIGHT: int = 7


## The code, "XXXX-XXXX", for an ID PuzzleId.parse accepts; "" otherwise,
## and for an Expert id whose seed is not a bank seed.
static func encode(puzzle_id: String) -> String:
	var parsed: Dictionary = PuzzleId.parse(puzzle_id)
	if parsed.is_empty():
		return ""
	var level: int = parsed["level"]
	var seed_value: int = parsed["seed"]
	if not _is_valid_puzzle(level, seed_value):
		return ""
	var payload: int = _scramble((level << 32) | seed_value)
	var chars: PackedInt32Array = PackedInt32Array()
	chars.resize(LENGTH)
	for i: int in PAYLOAD_CHARS:
		chars[i] = (payload >> (5 * (PAYLOAD_CHARS - 1 - i))) & 31
	chars[PAYLOAD_CHARS] = _check_of(chars)
	var out: String = ""
	for i: int in LENGTH:
		if i == 4:
			out += "-"
		out += ALPHABET[chars[i]]
	return out


## The puzzle ID for what a player typed, or "" if it is not a valid code.
## Spaces and hyphens are dropped, lower case is accepted, O reads as 0 and
## I and L read as 1.
static func decode(text: String) -> String:
	if text.length() > MAX_INPUT:
		return ""
	var chars: PackedInt32Array = PackedInt32Array()
	for i: int in text.length():
		var code: int = text.unicode_at(i)
		if code == 32 or code == 45:
			continue
		if code > 127:
			return ""
		if code >= 97 and code <= 122:
			code -= 32
		if code == 79:
			code = 48
		elif code == 73 or code == 76:
			code = 49
		var value: int = ALPHABET.find(char(code))
		if value < 0:
			return ""
		if chars.size() >= LENGTH:
			return ""
		chars.append(value)
	if chars.size() != LENGTH:
		return ""
	if chars[PAYLOAD_CHARS] != _check_of(chars):
		return ""
	var payload: int = 0
	for i: int in PAYLOAD_CHARS:
		payload = (payload << 5) | chars[i]
	var plain: int = _unscramble(payload)
	var level: int = plain >> 32
	if level >= PuzzleId.LEVEL_COUNT:
		return ""
	if not _is_valid_puzzle(level, plain & MASK32):
		return ""
	return PuzzleId.make(level, plain & MASK32)


## Every Expert puzzle the game makes has a bank seed, 1 to
## PuzzleSource.EXPERT_BANK_SIZE (PuzzleSource.pick_seed and DailyPuzzle). Any
## other Expert seed would be generated on the phone, which takes too long, so
## it has no code.
static func _is_valid_puzzle(level: int, seed_value: int) -> bool:
	if level != PuzzleSource.EXPERT:
		return true
	return seed_value >= 1 and seed_value <= PuzzleSource.EXPERT_BANK_SIZE


## The check value (0 to 31) for the first seven characters of chars.
static func _check_of(chars: PackedInt32Array) -> int:
	var sum: int = CHECK_SALT + VERSION_WEIGHT * PuzzleId.VERSION
	for i: int in PAYLOAD_CHARS:
		sum += (2 * i + 1) * chars[i]
	return sum & 31


## a * b modulo 2^35 without leaving 64 bits. Both are below 2^35.
static func _mul35(a: int, b: int) -> int:
	var a_low: int = a & 0x3FFFF
	var a_high: int = a >> 18
	return (a_low * b + (((a_high * b) & 0x1FFFF) << 18)) & MASK35


## The inverse of an odd number modulo 2^35 (Newton steps).
static func _inverse35(a: int) -> int:
	var x: int = a
	for _i: int in 6:
		x = _mul35(x, (2 - _mul35(a, x)) & MASK35)
	return x


static func _scramble(value: int) -> int:
	var x: int = _mul35(value, MUL_A)
	x ^= x >> SHIFT_A
	x = _mul35(x, MUL_B)
	x ^= x >> SHIFT_B
	return x


static func _unscramble(value: int) -> int:
	var x: int = _undo_xor_shift(value, SHIFT_B)
	x = _mul35(x, _inverse35(MUL_B))
	x = _undo_xor_shift(x, SHIFT_A)
	return _mul35(x, _inverse35(MUL_A))


static func _undo_xor_shift(value: int, shift: int) -> int:
	var x: int = value
	var s: int = shift
	while s < PAYLOAD_BITS:
		x ^= value >> s
		s += shift
	return x
