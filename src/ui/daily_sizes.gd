class_name DailySizes
extends RefCounted
## The sizes of the Daily screen (DESIGN_SYSTEM.md 11.5) that are not in
## Layout, UiSizes or the skin, in dp, in one place so the screen and the
## calendar do not repeat a number. Level rows use UiSizes.ROW and the
## header rows Layout.HEADER_ROW.
## Owner: ui-systems-dev.

## The streak card's badge, and the flame in it.
const STREAK_BADGE: float = 48.0
const STREAK_ICON: float = 32.0
## The weekday row of the calendar.
const WEEKDAY_ROW: float = 14.0
## A day cell is this tall, and at least this wide. It is as wide as the
## calendar gives (41.7 dp at the smallest window), which is the named
## exception to the 48 dp touch rule in DESIGN_SYSTEM.md 4.4.
const DAY_H: float = 48.0
const DAY_MIN_W: float = 41.0
## The check or star at the bottom right of a done day, and its distance
## from the cell's edges.
const GLYPH: float = 12.0
const GLYPH_INSET: float = 4.0
## The ring of today, inset from the cell's edge, and the underline.
const RING_INSET: float = 2.0
const RING_W: float = 3.0
const UNDERLINE_W: float = 2.0
const UNDERLINE_GAP: float = 1.0
## The check or play icon before a level row's caption.
const CAPTION_ICON: float = 14.0
## Day cells overlap by one line so a line between two cells is 1 dp.
const CELL_OVERLAP: float = -1.0

## The two column arrangement of wide windows (DESIGN_SYSTEM.md 11.5). The
## left column (streak card and month) is LEFT_MIN to LEFT_MAX wide, the right
## column (the day block) at least RIGHT_MIN, so the two columns need
## LEFT_MIN + Layout.SIDE_GAP + RIGHT_MIN of content width. The right column
## stops growing at Layout.COLUMN_MAX, like every list.
const LEFT_MIN: float = 336.0
const LEFT_MAX: float = 360.0
const RIGHT_MIN: float = 300.0
const WIDE_FROM: float = LEFT_MIN + Layout.SIDE_GAP + RIGHT_MIN
