class_name Lesson
extends RefCounted
## One validated lesson (docs/ARCHITECTURE.md section 10). Built only by
## LessonLibrary from a file in src/lessons/data/.
## Owner: lessons-dev.

## "lesson_01" to "lesson_99", matching number.
var id: String = ""
var number: int = 0
var title: String = ""
var subtitle: String = ""
## The full grid every screen's position agrees with.
var solution: PackedInt32Array = PackedInt32Array()
var screens: Array[LessonScreen] = []

## The practice a finished lesson offers (GDD 22.2, ARCHITECTURE 18.6): lesson
## number to PracticePuzzle technique. Lessons 1 to 5 have none.
const PRACTICE: Dictionary[int, StringName] = {
	6: PracticePuzzle.POINTING,
	7: PracticePuzzle.CLAIMING,
	8: PracticePuzzle.NAKED_PAIR,
}


## The technique to practice after this lesson, or &"" for lessons 1 to 5.
func practice_technique() -> StringName:
	return PRACTICE.get(number, &"")
