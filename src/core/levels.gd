class_name Levels
extends RefCounted
## The five levels (GDD 11.2), and the grade of an own puzzle (GDD 27.4).

const BEGINNER := 0
const EASY := 1
const MEDIUM := 2
const HARD := 3
const EXPERT := 4
const COUNT := 5
## The grade of an own puzzle that the technique solver cannot finish. It is
## NOT a level: COUNT stays 5 and is_valid(5) stays false, so every table that
## is indexed by level ignores it.
const BEYOND := 5

const _NAMES: PackedStringArray = ["Beginner", "Easy", "Medium", "Hard", "Expert"]


## "Beginner" to "Expert", or "" for a level outside 0 to 4.
static func name_of(level: int) -> String:
	if not is_valid(level):
		return ""
	return _NAMES[level]


static func is_valid(level: int) -> bool:
	return level >= 0 and level < COUNT


## 0 to 5: a level or Beyond Expert.
static func is_grade(grade: int) -> bool:
	return grade >= 0 and grade <= BEYOND


## "Beginner" to "Expert", "Beyond Expert" for 5, "" otherwise.
static func grade_name(grade: int) -> String:
	if grade == BEYOND:
		return "Beyond Expert"
	return name_of(grade)


## name_of(grade), but "Beyond" for 5 (the sticker reads "Own Beyond").
static func grade_tag(grade: int) -> String:
	if grade == BEYOND:
		return "Beyond"
	return name_of(grade)
