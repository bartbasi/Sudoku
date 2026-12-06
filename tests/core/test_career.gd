extends "res://tests/unit_test.gd"
## Career: lifetime points and stars, the rank ladder (GDD 29.3 to 29.7,
## AT-151, AT-153 core part).

const TITLES: Array[String] = [
	"Rookie", "Apprentice", "Puzzler", "Solver", "Adept",
	"Specialist", "Veteran", "Master", "Champion", "Grandmaster",
]


func _json(value: Variant) -> Variant:
	return JSON.parse_string(JSON.stringify(value))


## A career whose rank points are exactly this (lifetime points, no stars).
func _with_points(points: int) -> Career:
	return Career.from_dict({"points": points, "stars": 0})


func test_the_ladder_constants() -> void:
	assert_eq(Career.RANK_COUNT, 10)
	assert_eq(Career.RANK_FROM, PackedInt32Array([0, 500, 2000, 5000, 10000, 20000, 40000, 80000, 150000, 300000]))
	assert_eq(Career.STAR_POINTS, 50)
	for rank: int in 10:
		assert_eq(Career.rank_title(rank), TITLES[rank])
		assert_eq(Career.rank_from(rank), Career.RANK_FROM[rank])
	for outside: int in [-1, 10, 99]:
		assert_eq(Career.rank_title(outside), "")
		assert_eq(Career.rank_from(outside), -1)


func test_every_rank_edge() -> void:
	# AT-151: rank points and the rank they give.
	var points: Array[int] = [0, 499, 500, 1999, 2000, 4999, 5000, 9999, 10000, 19999, 20000, 39999, 40000, 79999, 80000, 149999, 150000, 299999, 300000, 450000]
	var ranks: Array[int] = [0, 0, 1, 1, 2, 2, 3, 3, 4, 4, 5, 5, 6, 6, 7, 7, 8, 8, 9, 9]
	for i: int in points.size():
		assert_eq(Career.rank_of(points[i]), ranks[i], "rank of %d" % points[i])
		var career: Career = _with_points(points[i])
		assert_eq(career.rank(), ranks[i])
		assert_eq(Career.rank_title(career.rank()), TITLES[ranks[i]])
		var expected_to_go: int = 0 if ranks[i] == 9 else Career.RANK_FROM[ranks[i] + 1] - points[i]
		assert_eq(career.points_to_next(), expected_to_go, "to go from %d" % points[i])
	assert_eq(Career.rank_of(-1), 0)
	assert_eq(Career.rank_of(-999999), 0)
	assert_eq(Career.rank_of(Career.MAX_POINTS), 9)


func test_the_gdd_examples() -> void:
	# 29.3: 4120 points and 17 stars is 4970, Puzzler. A 420 point, 2 star
	# completion makes 5490, Solver, and the rank went up.
	var career: Career = Career.from_dict({"points": 4120, "stars": 17})
	assert_eq(career.rank_points(), 4970)
	assert_eq(career.rank(), 2)
	assert_eq(Career.rank_title(career.rank()), "Puzzler")
	assert_eq(career.points_to_next(), 30)
	var before: int = career.rank()
	career.add(420, 2)
	assert_eq(career.rank_points(), 5490)
	assert_eq(career.lifetime_points(), 4540)
	assert_eq(career.lifetime_stars(), 19)
	assert_eq(career.rank(), 3)
	assert_eq(Career.rank_title(career.rank()), "Solver")
	assert_true(career.rank() > before)
	# 29.6 and AT-152: 156 and 3 stars is 306, Rookie, 194 to go; then 420 and 2
	# stars makes 826, Apprentice, 1174 to go.
	var fresh: Career = Career.new()
	fresh.add(156, 3)
	assert_eq(fresh.rank_points(), 306)
	assert_eq(fresh.rank(), 0)
	assert_eq(fresh.points_to_next(), 194)
	fresh.add(420, 2)
	assert_eq(fresh.rank_points(), 826)
	assert_eq(fresh.rank(), 1)
	assert_eq(fresh.points_to_next(), 1174)
	assert_eq(fresh.lifetime_stars(), 5)
	# 29.6: 1637 from a 1.1 total is Apprentice with 363 to go.
	var old: Career = Career.from_total(1637)
	assert_eq(old.rank(), 1)
	assert_eq(old.rank_points(), 1637)
	assert_eq(old.points_to_next(), 363)
	assert_eq(old.lifetime_stars(), 0)


func test_the_top_rank_has_no_next() -> void:
	var top: Career = _with_points(300000)
	assert_eq(top.rank(), 9)
	assert_eq(top.points_to_next(), 0)
	var beyond: Career = _with_points(450000)
	assert_eq(beyond.points_to_next(), 0)


func test_add_clamps_and_never_decreases() -> void:
	var career: Career = Career.new()
	career.add(-50, -2)
	assert_eq(career.lifetime_points(), 0)
	assert_eq(career.lifetime_stars(), 0)
	career.add(5000, 9)
	assert_eq(career.lifetime_points(), 2000, "a score is held to 2000")
	assert_eq(career.lifetime_stars(), 3, "stars are held to 3")
	var last: int = career.rank_points()
	for i: int in 50:
		career.add((i * 37) % 2500 - 200, i % 5 - 1)
		assert_true(career.rank_points() >= last, "rank points never decrease")
		last = career.rank_points()


func test_caps_never_wrap() -> void:
	var career: Career = Career.from_dict({"points": Career.MAX_POINTS - 5, "stars": Career.MAX_STARS - 1})
	assert_eq(career.lifetime_points(), Career.MAX_POINTS - 5)
	career.add(2000, 3)
	assert_eq(career.lifetime_points(), Career.MAX_POINTS)
	assert_eq(career.lifetime_stars(), Career.MAX_STARS)
	career.add(2000, 3)
	assert_eq(career.lifetime_points(), Career.MAX_POINTS)
	assert_eq(career.lifetime_stars(), Career.MAX_STARS)
	assert_eq(career.rank(), 9)
	assert_eq(career.rank_points(), Career.MAX_POINTS + Career.STAR_POINTS * Career.MAX_STARS)
	# Above the cap in a file is held to the cap.
	var big: Career = Career.from_dict({"points": 1.0e15, "stars": 5.0e12})
	assert_eq(big.lifetime_points(), Career.MAX_POINTS)
	assert_eq(big.lifetime_stars(), Career.MAX_STARS)
	var huge: Career = Career.from_dict({"points": 1.0e300, "stars": 9223372036854775807})
	assert_eq(huge.lifetime_points(), Career.MAX_POINTS)
	assert_eq(huge.lifetime_stars(), Career.MAX_STARS)


func test_round_trip() -> void:
	var career: Career = Career.new()
	career.add(420, 2)
	career.add(156, 3)
	var dict: Dictionary = career.to_dict()
	assert_eq(dict["points"], 576)
	assert_eq(dict["stars"], 5)
	assert_eq(dict.size(), 2)
	var loaded: Career = Career.from_dict(_json(dict), 12345)
	assert_eq(loaded.lifetime_points(), 576)
	assert_eq(loaded.lifetime_stars(), 5)
	assert_eq(JSON.stringify(dict).length() < 100, true, "a few dozen bytes")


func test_damaged_data_rebuilds_from_the_total() -> void:
	# AT-153 (core): missing or damaged is the 1.1 total and 0 stars.
	var damaged: Array = [
		null, 5, "x", [], {}, {"points": 10}, {"stars": 2}, {"points": "10", "stars": 2},
		{"points": 10.5, "stars": 2}, {"points": 10, "stars": 2.5}, {"points": -1, "stars": 2},
		{"points": 10, "stars": -1}, {"points": null, "stars": 0}, {"points": true, "stars": 0},
		{"points": INF, "stars": 0}, {"points": NAN, "stars": 0}, {"points": [10], "stars": 0},
	]
	for data: Variant in damaged:
		var career: Career = Career.from_dict(data, 1637)
		assert_ne(career, null)
		assert_eq(career.lifetime_points(), 1637, "points from %s" % str(data))
		assert_eq(career.lifetime_stars(), 0)
		assert_eq(career.rank(), 1)
		var none: Career = Career.from_dict(data)
		assert_eq(none.lifetime_points(), 0, "no fallback is 0")
		assert_eq(none.rank(), 0)
	# A negative fallback total is held to 0.
	assert_eq(Career.from_dict(null, -40).lifetime_points(), 0)
	assert_eq(Career.from_total(-1).lifetime_points(), 0)
	assert_eq(Career.from_total(Career.MAX_POINTS * 5).lifetime_points(), Career.MAX_POINTS)


func test_a_good_file_ignores_the_fallback() -> void:
	# Once the file exists the scoreboard's total is never read for it again.
	var career: Career = Career.from_dict({"points": 700, "stars": 4}, 99999)
	assert_eq(career.lifetime_points(), 700)
	assert_eq(career.lifetime_stars(), 4)
	var zero: Career = Career.from_dict({"points": 0, "stars": 0}, 99999)
	assert_eq(zero.lifetime_points(), 0, "a stored zero is not a damaged file")
	# JSON floats with no fraction load.
	var floats: Career = Career.from_dict(_json({"points": 700, "stars": 4}), 99999)
	assert_eq(floats.lifetime_points(), 700)
