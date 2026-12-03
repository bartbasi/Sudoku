class_name RecordsSizes
extends RefCounted
## The sizes of the Scores screen (DESIGN_SYSTEM.md 11.3 and 11.4) that are
## not in Layout, UiSizes or the skin, in dp, in one place.
## Owner: ui-systems-dev.

## The place box of a Top 10 row, and the medal in it (places 1 to 3).
const PLACE_BOX: float = 28.0
## The stepper's value face and the tab faces are Layout.ICON_FACE tall.
## The tab rail's width when the window is side by side.
const RAIL_W: float = 128.0
## The "empty list" medal icon.
const EMPTY_ICON: float = 32.0
## The icon at the left of the trophy count row, and its bar.
const COUNT_ICON: float = 24.0
const COUNT_BAR_H: float = 16.0
## A trophy cell: the badge, then the title in up to two CAPTION lines.
const BADGE: float = 56.0
const CELL_TITLE_H: float = 26.0
## A title wraps at this width inside its 76 dp cell, so two neighbors never
## touch (4 dp each side). A narrower cell (the scroll bar takes some of the
## body's width) narrows the wrap by the same amount.
const TITLE_WRAP: float = 68.0
const TITLE_SIDE: float = 8.0
const TITLE_WRAP_MIN: float = 40.0
## A body at least this wide shows five trophy columns, else four.
const FIVE_COLUMNS_FROM: float = 380.0
## The badge in the detail dialog.
const BADGE_BIG: float = 96.0
## Content boxes shorter than this lay the detail dialog out in two columns.
const DIALOG_SIDE_BELOW_H: float = 400.0
