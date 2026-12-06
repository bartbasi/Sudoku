class_name MenuSizes
extends RefCounted
## The sizes of the version 1.2 menu and record screens (DESIGN_SYSTEM.md 12.5,
## 12.8, 12.9, 12.10 and 12.11) that are not in Layout, UiSizes or the skin, in
## dp, in one place. Spacing comes from the skin.
## Owner: ui-systems-dev.

## The rank emblem on the main menu row, and on the Scores strip.
const EMBLEM_MENU: float = 20.0
const EMBLEM_STRIP: float = 24.0
## The filled star before "{n} stars".
const STAR_MARK: float = 16.0
## From the emblem to "Rank:".
const EMBLEM_GAP: float = 6.0
## Between the two lines of the Scores strip.
const STRIP_LINE_GAP: float = 2.0
## The two quiet rows under the levels (12.8): their face, the gap before them
## and the arrow at the right end.
const QUIET_ROW_H: float = 48.0
const QUIET_GAP: float = 16.0
const QUIET_ICON: float = 20.0
## The code field's face height (the brief; the theme sets the face itself).
const CODE_FIELD_H: float = 68.0
## The most characters the code field takes: a long paste still reaches the
## shape message (PuzzleCode.MAX_INPUT is 32, and one hyphen is added).
const CODE_FIELD_MAX: int = 40
## The gap under the rank row on the main menu.
const ROW_GAP: float = 6.0
## A check message: two lines of BODY_SMALL, and the bar before it.
const MESSAGE_H: float = 36.0
const MESSAGE_BAR_W: float = 4.0
## The shield before the saver line.
const SAVER_ICON: float = 14.0
## The Start button of the code screen.
const START_H: float = 56.0
