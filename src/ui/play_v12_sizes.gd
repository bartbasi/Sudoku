class_name PlaySizes
extends RefCounted
## The sizes of the 1.2 play side screens that are not in Layout or UiSizes
## (DESIGN_SYSTEM.md 12.6, 12.7, 12.8 and 12.12), in dp, in one place.
## Owner: ui-systems-dev.

## The code plate and the Copy button face (12.8).
const CODE_PLATE_H: float = 48.0
const COPY_H: float = 48.0
## The Copy button is one size for Copy and Copied (the check, 4, COPIED, padding 28).
const COPY_W: float = 110.0
## The Rank up sticker is one line, 30 dp tall like a trophy sticker, with a
## 24 dp emblem (12.5).
const RANK_STICKER_H: float = 30.0
const RANK_EMBLEM: float = 24.0
## The Rank up sticker slides up this far as it arrives (12.5).
const RANK_RISE: float = 8.0
## The Mistakes line in the pause menu: its marks are the normal 16 dp ones (12.12).
const MISTAKES_ROW_H: float = 22.0
## The gap between the level sticker and the time in the pause menu (12.12).
const PAUSE_TIME_GAP: float = 12.0
## The line under the stars row's room, and the gap below the stars row (12.6).
const STARS_GAP: float = 8.0
## The pause menu's buttons on the third shrink step (12.12).
const PAUSE_BUTTON_SMALL: float = 48.0
