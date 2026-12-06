extends "res://tests/unit_test.gd"
## PuzzleCode: round trips, check bits, forgiving input, no crashes.


## An id with this seed, or for Expert the bank seed it maps to.
func _make(level: int, seed_value: int) -> String:
	if level == 4:
		return PuzzleId.make(4, 1 + seed_value % PuzzleSource.EXPERT_BANK_SIZE)
	return PuzzleId.make(level, seed_value)


func _ids() -> Array[String]:
	var out: Array[String] = []
	var rng: SeededRng = SeededRng.new(777)
	for level: int in 5:
		for seed_value: int in [0, 1, 2, 3, PuzzleId.MAX_SEED]:
			out.append(_make(level, seed_value))
		for i: int in 600:
			out.append(_make(level, rng.next_u32()))
	return out


func test_round_trip() -> void:
	for id: String in _ids():
		var code: String = PuzzleCode.encode(id)
		assert_eq(code.length(), 9, id)
		assert_eq(code[4], "-", id)
		assert_eq(PuzzleCode.decode(code), id, code)


func test_code_uses_only_the_alphabet() -> void:
	for id: String in _ids():
		var code: String = PuzzleCode.encode(id).replace("-", "")
		assert_eq(code.length(), PuzzleCode.LENGTH)
		for i: int in code.length():
			assert_true(PuzzleCode.ALPHABET.contains(code[i]), code)


func test_codes_are_unique() -> void:
	var seen: Dictionary = {}
	for level: int in 5:
		for seed_value: int in (1000 if level == 4 else 2000):
			var code: String = PuzzleCode.encode(_make(level, seed_value))
			assert_false(seen.has(code), code)
			seen[code] = true


func test_neighbor_seeds_do_not_look_alike() -> void:
	var a: String = PuzzleCode.encode("1.2.1").replace("-", "")
	var b: String = PuzzleCode.encode("1.2.2").replace("-", "")
	var c: String = PuzzleCode.encode("1.2.3").replace("-", "")
	var same_ab: int = 0
	var same_bc: int = 0
	for i: int in 7:
		if a[i] == b[i]:
			same_ab += 1
		if b[i] == c[i]:
			same_bc += 1
	assert_true(same_ab <= 3, "1 and 2 share %d of 7 characters" % same_ab)
	assert_true(same_bc <= 3, "2 and 3 share %d of 7 characters" % same_bc)


func test_every_single_character_change_is_rejected() -> void:
	var rng: SeededRng = SeededRng.new(5)
	var ids: Array[String] = ["1.0.0", "1.4.1000", "1.2.1"]
	for i: int in 40:
		ids.append(_make(rng.next_int(5), rng.next_u32()))
	for id: String in ids:
		var code: String = PuzzleCode.encode(id).replace("-", "")
		for pos: int in PuzzleCode.LENGTH:
			for k: int in PuzzleCode.ALPHABET.length():
				var replacement: String = PuzzleCode.ALPHABET[k]
				if replacement == code[pos]:
					continue
				var changed: String = code.substr(0, pos) + replacement + code.substr(pos + 1)
				assert_eq(PuzzleCode.decode(changed), "", "%s at %d to %s" % [code, pos, replacement])


func test_most_neighbor_swaps_are_rejected() -> void:
	var rng: SeededRng = SeededRng.new(9)
	var swaps: int = 0
	var missed: int = 0
	for n: int in 200:
		var code: String = PuzzleCode.encode(_make(rng.next_int(5), rng.next_u32())).replace("-", "")
		for pos: int in 7:
			if code[pos] == code[pos + 1]:
				continue
			var swapped: String = code.substr(0, pos) + code[pos + 1] + code[pos] + code.substr(pos + 2)
			swaps += 1
			if PuzzleCode.decode(swapped) != "":
				missed += 1
	assert_true(missed * 10 < swaps, "missed %d of %d swaps" % [missed, swaps])


func test_forgiving_input() -> void:
	var id: String = "1.3.123456789"
	var code: String = PuzzleCode.encode(id)
	assert_eq(PuzzleCode.decode(code.to_lower()), id)
	assert_eq(PuzzleCode.decode(code.replace("-", "")), id)
	assert_eq(PuzzleCode.decode("  " + code.replace("-", " ") + "  "), id)
	assert_eq(PuzzleCode.decode(code.substr(0, 4) + "--" + code.substr(5)), id)
	# Look-alikes: write 0 as O and 1 as I or L.
	for sample: String in [id, "1.0.0", "1.1.1", "1.4.1000", "1.4.1", "1.2.4294967295"]:
		var plain: String = PuzzleCode.encode(sample)
		var odd: String = plain.replace("0", "O").replace("1", "i")
		assert_eq(PuzzleCode.decode(odd), sample, odd)
		odd = plain.replace("1", "L").to_lower()
		assert_eq(PuzzleCode.decode(odd), sample, odd)


func test_garbage_gives_empty() -> void:
	var bad: Array[String] = [
		"", " ", "-", "----", "ABCD", "ABCD-EFGH-J", "UUUU-UUUU", "0000-0000",
		"ABCD-EFG", "ABCD-EFGHJ", "ABCD EFGH K", "1.2.3", "!@#$%^&*",
		"ÄÄÄÄ-ÄÄÄÄ", "ABCD-EFGé", "ABCD-EFG\n", "😀😀😀😀😀😀😀😀",
		"1234567", "123456789", "ABCDEFGHJKMNPQRSTVWXYZ0123456789ABCDEFGHJK",
	]
	for text: String in bad:
		assert_eq(PuzzleCode.decode(text), "", text)


func test_long_input_gives_empty_quickly() -> void:
	var good: String = PuzzleCode.encode("1.2.5").replace("-", "")
	assert_eq(PuzzleCode.decode(good + " ".repeat(30)), "")
	assert_eq(PuzzleCode.decode("-".repeat(PuzzleCode.MAX_INPUT + 1) + good), "")
	assert_eq(PuzzleCode.decode("A".repeat(100000)), "")
	# Exactly at the cap with padding is still read.
	assert_eq(PuzzleCode.decode(good + " ".repeat(PuzzleCode.MAX_INPUT - 8)), "1.2.5")


func test_level_out_of_range_is_rejected() -> void:
	# Build characters for level 5, 6 and 7 with a correct check by hand.
	var found_valid: int = 0
	for level: int in range(5, 8):
		var payload: int = PuzzleCode._scramble((level << 32) | 12345)
		var chars: PackedInt32Array = PackedInt32Array()
		chars.resize(8)
		for i: int in 7:
			chars[i] = (payload >> (5 * (6 - i))) & 31
		chars[7] = PuzzleCode._check_of(chars)
		var text: String = ""
		for i: int in 8:
			text += PuzzleCode.ALPHABET[chars[i]]
		assert_eq(PuzzleCode.decode(text), "", "level %d" % level)
		found_valid += 1
	assert_eq(found_valid, 3)


func test_encode_rejects_what_parse_rejects() -> void:
	var bad: Array[String] = [
		"", "1.5.0", "2.0.5", "0.0.5", "1.0.4294967296", "1.-1.5", "01.0.5", "1.0", "x",
		"c" + "0".repeat(81),
	]
	for id: String in bad:
		assert_eq(PuzzleCode.encode(id), "", id)


func test_a_different_version_does_not_decode() -> void:
	# Re-compute the check as another version would and show it fails here.
	var code: String = PuzzleCode.encode("1.3.999").replace("-", "")
	var value: int = PuzzleCode.ALPHABET.find(code[7])
	var other: String = code.substr(0, 7) + PuzzleCode.ALPHABET[(value + PuzzleCode.VERSION_WEIGHT) & 31]
	assert_eq(PuzzleCode.decode(other), "")


func test_expert_codes_only_for_bank_seeds() -> void:
	for seed_value: int in [1, 2, 500, PuzzleSource.EXPERT_BANK_SIZE]:
		var id: String = PuzzleId.make(4, seed_value)
		assert_eq(PuzzleCode.decode(PuzzleCode.encode(id)), id)
	for seed_value: int in [0, PuzzleSource.EXPERT_BANK_SIZE + 1, 99999, PuzzleId.MAX_SEED]:
		var id: String = PuzzleId.make(4, seed_value)
		assert_eq(PuzzleCode.encode(id), "", id)
		# A code with a valid check but an Expert seed outside the bank.
		var payload: int = PuzzleCode._scramble((4 << 32) | seed_value)
		var chars: PackedInt32Array = PackedInt32Array()
		chars.resize(8)
		for i: int in 7:
			chars[i] = (payload >> (5 * (6 - i))) & 31
		chars[7] = PuzzleCode._check_of(chars)
		var text: String = ""
		for i: int in 8:
			text += PuzzleCode.ALPHABET[chars[i]]
		assert_eq(PuzzleCode.decode(text), "", id)
	# Other levels keep every seed.
	assert_eq(PuzzleCode.decode(PuzzleCode.encode("1.3.0")), "1.3.0")
	# What the game makes is never refused.
	for k: int in 300:
		var seed_value: int = PuzzleSource.pick_seed(4, k * 7919)
		assert_ne(PuzzleCode.encode(PuzzleId.make(4, seed_value)), "")
	assert_ne(PuzzleCode.encode(DailyPuzzle.puzzle_id_for("2026-12-05", 4)), "")
