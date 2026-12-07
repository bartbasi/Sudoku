# Sudoku: Design System

Owner: senior-graphic-designer. Status: Phase 2, 2026-10-11; Phase 3 addition 2026-10-12, the hint cross chip (Bart, Hard Stop 2; sections 1, 2.7 to 2.9); 2026-10-12, the SUDOKU wordmark and the icon placeholder (sections 7.1, 7.2 and 9); 2026-10-12, the final app icon, Ring, made bolder (sections 7.1 and 9); 2026-10-12, number pad labels fit their faces down to 320 by 568 dp (sections 3.2, 3.5, 4.6, 5 and 10); 2026-10-12, Phase 4: the header row, Continue and the hint panel fit their design, the making a puzzle wait, the lesson card's wrong tap tag and height, and which sizes are Layout constants (sections 1, 3.2, 3.6, 4.6, 4.8, 5, 6, 7 and 10); 2026-10-12, Phase 6: window shapes for foldables and split screen, side by side and too small (sections 4.7, 4.8, 4.9, 4.11, 7.6 and 10); 2026-10-14, the title screen, Info and About (Bart, title screen; sections 4.6, 4.9, 4.11, 7.15 to 7.17); 2026-10-17, Buy me a coffee on the title screen and the About card, and the new About card (Bart; sections 4.4, 4.6, 4.11, 7.15 and 7.17); 2026-10-18, the GPL v3 license on About: the copyright line without "All rights reserved.", the license line on the card, and the game's NOTICE and COPYING first in the notices (Bart; section 7.17); 2026-10-22, Buy me a coffee and About on more screens: the small coffee button on the main menu, the pause menu, Settings and the completion screen, the coffee cup in the play screen's band, About on the main menu, the pause menu and Settings, and the main menu's two rows of two (Bart, GDD 15.7; sections 4.1, 4.4, 4.6, 4.7, 4.9, 4.11, 7.1, 7.5 to 7.9, 7.11, 7.15 and 7.17); 2026-12-02, version 1.1, the overnight update: three more skins (Mint, Grape, Ocean), 12 new color tokens, the Scores screen, the trophy badges, the Daily screen, completion receipt lines, trophy stickers and confetti, digit counts on the pad, the group flash, Light candidates and the five skin picker (new section 11; sections 1, 4.1, 4.4, 5, 6, 7.1, 7.5, 7.9, 7.10, 7.11 and 10 updated); 2026-12-05, version 1.2: the held digit key, Redo and the tool row, strict mode marks and the Mistake cell, stars, rank, the completion, Puzzle over, code, own puzzle, progress chart, streak saver, Settings, pause and lessons screens (new section 12; sections 1 and 11.1 gained three color tokens). This is the contract the artists and developers build Phase 3 from. If something you need is missing or would force a guess, ask the senior-graphic-designer through the Development Manager; do not invent a value locally.

Bart's Hard Stop 1 decisions behind it: direction Pop, with the Phase 2 fixes from [design/ranking.md](design/ranking.md); v1 shipped two skins, Pop light (the default) and Pop dark, and version 1.1 has five (section 11.1); candidate ring layout A, reading rows; Godot's built-in font, no font files; a digit crossed by hand is drawn on top of its X with a thin outline; the game fits and works at 320 by 568 dp and readability is judged at 360 dp wide; an app icon whose background follows Pop's palette; "New best time" and "New best score" on the completion screen. The game is called Sudoku for now, a placeholder name Bart may change. The app icon is Ring (section 9).

Read with docs/GDD.md (every state that needs a style), docs/ARCHITECTURE.md (section 6 GameSkin and BoardPainter, section 7 ThemeFactory, Icons and Motion, section 8 PlayArea and ScreenMetrics) and docs/LESSONS.md. The Phase 1 record is [design/direction-pop.md](design/direction-pop.md); its values are superseded by this document.

## What changed from Phase 1 Pop

Each line answers a finding from the team review ([design/ranking.md](design/ranking.md)).

- **Hint moved.** It is now at the top left of the header, at least 48 dp above the board, at the far end of the screen from the pad, and in the opposite corner from Pause. Time and score moved up beside it. (Section 7.5.)
- **Pad gap.** The digits are a 3 by 3 block. Mode, Undo and Erase sit in their own column to its right, 20 dp away. (Section 7.5.)
- **Lemon page toned down** from `#FFE45C` to `#FFEB8F`, a third less saturated. (Section 8.)
- **Selected cell is lemon, not pink.** The magenta hand X on it rises from 3.31:1 to 4.42:1 and no longer shares its hue. (Section 8.)
- **Mode cue on the board.** The selection frame is 3 dp: solid blue in Place mode, broken magenta in Cross Out mode, with the gaps filled so grid lines cannot close them. (Section 2.7.)
- **Selected hint target keeps its marks.** Hint brackets and ticks sit on the cell edge and are drawn over the selection frame, as heavy as the frame. (Sections 2.7 to 2.9.)
- **Auto Cross mark.** One falling slash, top left to bottom right, drawn on top of the digit in blue. It crosses the diagonals of 1, 2, 4 and 7 instead of running along them. (Section 2.5.)
- **Hint panel** covers only the zone above the board, so it never covers a target or reason cell, or any cell. (Section 7.6.)
- **Disabled buttons** lose their shadow and get a hatch, so they read as disabled without color. (Section 4.2.)
- **Stats labels** are full words: BEST TIME, AVERAGE TIME, BEST SCORE. (Section 7.10.)
- **Sizes are dp.** Phase 1 used design units of one pixel on a 1080 px phone, which change size from phone to phone. (Section 0.)

## 0. Units, and how the look reaches the screen

- **dp** (density-independent pixels, 1/160 inch) for every size in this document unless it says otherwise. **share** is a fraction of something named in the same row (the cell side, the slot box, the candidate font size). **deg** is degrees.
- One canvas unit is one dp on every device (ARCHITECTURE section 2; `ScreenMetrics.apply_dp_scale` sets it up). Every dp value here is used as written, fonts included.
- Board strokes (lines, the frame, marks, the X, the slash, the conflict bar) snap to whole device pixels: `px = max(1, round(dp * ScreenMetrics.px_per_unit()))`, at least 1 px. Text, radii and UI outlines need no snapping.
- Colors and the numbers in section 1 live in the skin (`GameSkin`). ThemeFactory (ui-motion-artist) builds the Theme from the skin and the type scale of section 3 and exposes the styles of section 5. BoardPainter (grid-cell-artist) reads the skin directly. The layout constants of section 4.6 are the same in every skin, so they are not skin tokens: they are the `Layout` class in src/design (ARCHITECTURE section 7), which PlayArea, the screens and the lesson player all read.

## 1. Skin tokens

This table is the skin schema. `GameSkin` (ARCHITECTURE section 6) has the three identity fields below and then one exported property per row of the token table, with exactly that name and type, in this order. `src/skins/pop_light.tres` and `src/skins/pop_dark.tres` (senior-graphic-designer) hold the values. Version 1.1 has five skins. The two tables below hold Pop light and Pop dark; the other three, Mint, Grape and Ocean, have only colors that differ, in the second table of section 11.1, with the same rows in the same order (every number is Pop light's). These tables are where a value is changed: `tools/design/write_skins.gd` writes all five files from them, every property written out. The contrast checker and the skins test (`tests/skins/test_game_skin.gd`) fail if the tables and the files disagree on any name, order, type or value.

Identity fields:

| Field | Type | `pop_light` | `pop_dark` |
| --- | --- | --- | --- |
| `id` | StringName | `pop_light` | `pop_dark` |
| `display_name` | String | Light | Dark |
| `is_dark` | bool | false | true |

`pop_light` is the default (`Skins.DEFAULT_ID`). The skin picker shows the display names.

Tokens. Colors are `#RRGGBB`, or `#RRGGBBAA` for the one translucent token. Every number is the same in every skin.

| Token | Type | Pop light | Pop dark | What it is for |
| --- | --- | --- | --- | --- |
| **Page, surfaces and text** | | | | |
| `page_bg` | Color | `#FFEB8F` | `#161616` | Screen background, edge to edge, under every screen and behind the pause menu. Also the Android boot background. |
| `surface_bg` | Color | `#FFFFFF` | `#232323` | Cards, dialogs, the hint panel, the lesson card, the receipt, list rows, the starburst. |
| `surface_alt_bg` | Color | `#FFF6D1` | `#2E2E2E` | Quiet fills inside cards: stat bar track, empty lesson squares, empty difficulty pips. |
| `outline` | Color | `#111111` | `#F0F0F0` | Outline of every card, button, key, sticker and the switch knob; rules inside cards. |
| `shadow` | Color | `#111111` | `#FFE45C` | Hard offset shadow under cards, buttons, keys, stickers and the board. |
| `scrim` | Color | `#111111A6` | `#000000B8` | Translucent layer behind a dialog. The only translucent token. |
| `text` | Color | `#111111` | `#FFFFFF` | Main text on page_bg, surface_bg and surface_alt_bg. |
| `text_muted` | Color | `#3B3B3B` | `#BDBDBD` | Captions, subtitles and secondary text on the same backgrounds. |
| `text_accent` | Color | `#1A40D9` | `#FFE45C` | The final score on the completion screen. |
| **Stickers, tags and charts** | | | | |
| `sticker_bg` | Color | `#2BD47D` | `#2BD47D` | Level sticker, lesson number sticker, finished check badge, lesson praise tag. |
| `sticker_text` | Color | `#111111` | `#111111` | Text and icons on sticker_bg. |
| `celebrate_bg` | Color | `#FF5FA2` | `#FF6FB5` | SOLVED! sticker, NEW BEST labels, the SUDOKU wordmark sticker, the lesson NOT QUITE tag. |
| `celebrate_text` | Color | `#111111` | `#111111` | Text on celebrate_bg. |
| `hint_tag_bg` | Color | `#087A38` | `#5BE08F` | Technique tag on the hint panel. |
| `hint_tag_text` | Color | `#FFFFFF` | `#111111` | Text on hint_tag_bg. |
| `chart_bar` | Color | `#1A40D9` | `#FFE45C` | Stat bar fill, finished lesson squares, filled difficulty pips. |
| `medal_gold` | Color | `#FFC83D` | `#FFC83D` | Place 1 on the Top 10 list, and the face of the gold trophy badges (11.4). |
| `medal_silver` | Color | `#D5DAE0` | `#D5DAE0` | Place 2, and the face of the silver trophy badges. |
| `medal_bronze` | Color | `#E0894A` | `#E0894A` | Place 3, and the face of the bronze trophy badges. |
| `medal_ink` | Color | `#111111` | `#111111` | Number, glyph and outline on the three medal colors (the medal's own edge, 11.4). |
| **HUD** | | | | |
| `hud_bg` | Color | `#FFFFFF` | `#232323` | TIME block in the header. |
| `hud_text` | Color | `#111111` | `#FFFFFF` | Time value on hud_bg. |
| `hud_label` | Color | `#3B3B3B` | `#BDBDBD` | TIME caption on hud_bg. |
| `hud_score_bg` | Color | `#FF5FA2` | `#FF6FB5` | SCORE block in the header. |
| `hud_score_text` | Color | `#111111` | `#111111` | Caption and value on hud_score_bg. |
| **Buttons** | | | | |
| `button_bg` | Color | `#FFFFFF` | `#232323` | Secondary buttons: Undo, Erase, Pause, back, close, Menu, Keep playing, Cancel, Skip, list rows. |
| `button_text` | Color | `#111111` | `#FFFFFF` | Label and icon on button_bg. |
| `button_primary_bg` | Color | `#1A40D9` | `#FFE45C` | Primary buttons: Hint, Continue, Resume, Play again, Start lesson, Next. |
| `button_primary_text` | Color | `#FFFFFF` | `#111111` | Label and icon on button_primary_bg. |
| `button_danger_bg` | Color | `#C2004F` | `#FF7A8A` | Destructive confirmations: Start new, Reset. |
| `button_danger_text` | Color | `#FFFFFF` | `#111111` | Label on button_danger_bg. |
| `button_disabled_bg` | Color | `#F4EDCF` | `#262626` | Face of a disabled button (Hint, Undo). |
| `button_disabled_text` | Color | `#67634E` | `#8C8C8C` | Label and icon of a disabled button. |
| `button_disabled_outline` | Color | `#7D7862` | `#727272` | Outline of a disabled button. |
| `button_disabled_hatch` | Color | `#DCD09B` | `#3A3A3A` | Diagonal hatch lines across a disabled face. |
| **Number pad, mode toggle and switch** | | | | |
| `pad_key_place_bg` | Color | `#FFFFFF` | `#232323` | Digit key face in Place mode. |
| `pad_key_place_text` | Color | `#111111` | `#FFFFFF` | Digit on a Place mode key. |
| `pad_key_cross_bg` | Color | `#111111` | `#FFFFFF` | Digit key face in Cross Out mode. |
| `pad_key_cross_text` | Color | `#FFFFFF` | `#111111` | Digit on a Cross Out mode key. |
| `pad_key_cross_mark` | Color | `#FF5FA2` | `#D1005A` | Corner stripe on Cross Out mode keys. |
| `pad_count_place` | Color | `#3B3B3B` | `#BDBDBD` | Small remaining count on a Place mode key (11.7), on `pad_key_place_bg`. |
| `pad_count_cross` | Color | `#FF9CC8` | `#A8004F` | Small remaining count on a Cross Out mode key, on `pad_key_cross_bg`. |
| `pad_done_bg` | Color | `#EDE4B8` | `#2E2E2E` | Face of a digit key whose digit is all placed (remaining 0), in both modes (11.7). |
| `pad_done_text` | Color | `#4A4630` | `#A6A6A6` | Digit and check mark on `pad_done_bg`. |
| `mode_toggle_bg` | Color | `#FFFFFF` | `#232323` | Mode button that is not active (raised). |
| `mode_toggle_text` | Color | `#111111` | `#FFFFFF` | Label and icon on mode_toggle_bg. |
| `mode_toggle_active_bg` | Color | `#111111` | `#FFFFFF` | Active mode button (sunk into its shadow). |
| `mode_toggle_active_text` | Color | `#FFFFFF` | `#111111` | Label and icon on mode_toggle_active_bg. |
| `switch_on_bg` | Color | `#1A40D9` | `#FFE45C` | Switch track when on (knob right). |
| `switch_off_bg` | Color | `#E6DFC2` | `#3A3A3A` | Switch track when off (knob left). |
| `switch_knob` | Color | `#FFFFFF` | `#111111` | Switch knob, drawn with an outline. |
| **Board: frame, lines and cell fills** | | | | |
| `board_bg` | Color | `#FFFFFF` | `#1E1E1E` | Board card under the cells; shows at the rounded corners. |
| `line_cell` | Color | `#4A4A4A` | `#6A6A6A` | Lines between cells. |
| `line_box` | Color | `#111111` | `#FFE45C` | Lines between 3 by 3 boxes. |
| `line_outer` | Color | `#111111` | `#FFE45C` | The board's outer line. |
| `cell_bg` | Color | `#FFFFFF` | `#1E1E1E` | Plain cell. |
| `cell_selected_bg` | Color | `#FFE873` | `#424242` | Selected cell (fill priority 1). |
| `cell_peer_bg` | Color | `#DDF0FF` | `#1B2E3D` | Row, column and box of the selected cell (priority 6). |
| `cell_same_digit_bg` | Color | `#E5DDFF` | `#2E2552` | Other cells holding the selected cell's digit (priority 5). |
| `cell_conflict_bg` | Color | `#FFC6BE` | `#4A1A16` | Cell in a conflict (priority 2). |
| `cell_hint_target_bg` | Color | `#B4F0CB` | `#1D4A30` | Hint target cell (priority 3). |
| `cell_hint_reason_bg` | Color | `#DEF9E8` | `#163324` | Hint reason cell and lesson marked cell (priority 4). |
| **Board: digits, candidates and marks** | | | | |
| `digit_given` | Color | `#111111` | `#FFFFFF` | Given digit (heavy). |
| `digit_placed` | Color | `#1A40D9` | `#8FB0FF` | Placed digit (semibold). |
| `digit_conflict` | Color | `#9E0024` | `#FF96A3` | Given or placed digit in a conflict. |
| `candidate_open` | Color | `#111111` | `#F0F0F0` | Open candidate, and restored by hand. |
| `candidate_crossed` | Color | `#646464` | `#9A9A9A` | Digit of a candidate crossed by hand or by Auto Cross. |
| `cross_mark_hand` | Color | `#D1005A` | `#FF6FB5` | Hand X, drawn under its digit. |
| `cross_mark_auto` | Color | `#1236B8` | `#B3C8FF` | Auto Cross slash, drawn on top of its digit. |
| `selection_frame_place` | Color | `#1A40D9` | `#8FB0FF` | Selection frame in Place mode (solid). |
| `selection_frame_cross` | Color | `#D1005A` | `#FF6FB5` | Selection frame in Cross Out mode (dashed). |
| `hint_target_mark` | Color | `#087A38` | `#5BE08F` | Corner brackets on hint target cells. |
| `hint_reason_mark` | Color | `#087A38` | `#5BE08F` | Side ticks on hint reason cells and lesson marked cells; ring around a lesson marked control. |
| `hint_cross_bg` | Color | `#087A38` | `#5BE08F` | Chip behind an open candidate a hint says to cross, and the outline of its digit. The digit is drawn in `cell_bg`. |
| `conflict_mark` | Color | `#B8002A` | `#FF7A8A` | Bar under a conflict digit; the mark on the full board message. |
| `faint_candidate_open` | Color | `#858585` | `#8A8A8A` | Light candidates setting (11.9): open candidate, and restored by hand. On the ring fills only. |
| `faint_candidate_crossed` | Color | `#9E9E9E` | `#747474` | Light candidates: digit of a candidate crossed by hand or by Auto Cross. |
| `faint_cross_mark_hand` | Color | `#E0508F` | `#C25A92` | Light candidates: hand X. |
| `faint_cross_mark_auto` | Color | `#5C7BE0` | `#7C93D6` | Light candidates: Auto Cross slash. |
| **Version 1.2** | | | | |
| `pad_key_held_bg` | Color | `#E5DDFF` | `#2E2552` | Face of a digit key that is held in Place mode (12.2), on the lilac of the Same digit state, so the key and the board's matching cells agree. |
| `mistake_mark` | Color | `#B34E00` | `#FFB04A` | Strict mode (12.3): the corner mark on a cell that holds a counted wrong digit, and the filled mistake mark in the band and on the Puzzle over screen. |
| `mistake_mark_ink` | Color | `#FFFFFF` | `#111111` | The X on a filled mistake mark, on `mistake_mark`. |
| **Board shape** | | | | |
| `line_cell_w` | float | `0.6` | `0.6` | Cell line weight, dp, at least 1 px. |
| `line_box_w` | float | `2.0` | `2.0` | Box line weight, dp. |
| `line_outer_w` | float | `3.0` | `3.0` | Outer line weight, dp, centered on the board edge. |
| `board_radius` | float | `5.0` | `5.0` | Corner radius of the board card, dp. |
| `ring_inset` | float | `2.75` | `2.75` | Cell edge to ring box, dp. |
| `candidate_gap` | float | `0.14` | `0.14` | Gap between neighboring candidate ink boxes, share of the candidate font size. |
| `digit_size` | float | `0.64` | `0.64` | Given and placed digit font size, share of the cell side. |
| `given_embolden` | float | `0.9` | `0.9` | Embolden of given digits (heavy). |
| `placed_embolden` | float | `0.0` | `0.0` | Embolden of placed digits (semibold). |
| `candidate_embolden` | float | `0.0` | `0.0` | Embolden of candidates (semibold). |
| `cross_mark_span` | float | `0.8` | `0.8` | Hand X and Auto Cross slash span this share of the slot box. |
| `cross_mark_w` | float | `1.4` | `1.4` | Stroke of the hand X and the Auto Cross slash, dp. |
| `knockout_w` | float | `0.4` | `0.4` | Outline around a hand-crossed digit, in the cell's fill, dp, at least 1 px. |
| `selection_frame_w` | float | `3.0` | `3.0` | Selection frame weight, dp, centered on the cell edge. |
| `selection_gap` | float | `0.15` | `0.15` | Cross Out frame: each of the two gaps per side, share of the side. |
| `selection_mid_dash` | float | `0.2` | `0.2` | Cross Out frame: the middle dash per side, share of the side. |
| `hint_mark_w` | float | `3.0` | `3.0` | Hint bracket and tick weight, dp, centered on the cell edge. |
| `hint_bracket_len` | float | `0.25` | `0.25` | Hint bracket arm from the corner, share of the side. |
| `hint_tick_len` | float | `0.22` | `0.22` | Hint tick length, share of the side. |
| `hint_cross_pad` | float | `0.05` | `0.05` | Hint cross chip: grows the slot box this share of the candidate font size above and below; its corner radius is twice that. |
| `conflict_bar_w` | float | `2.4` | `2.4` | Conflict bar weight, dp. |
| `conflict_bar_len` | float | `0.4` | `0.4` | Conflict bar length, share of the side. |
| `conflict_bar_y` | float | `0.84` | `0.84` | Conflict bar center from the cell top, share of the side. |
| **UI shape and spacing** | | | | |
| `outline_w` | float | `2.0` | `2.0` | UI outline weight, dp. |
| `shadow_offset` | float | `4.0` | `4.0` | Hard shadow offset right and down, dp. A press moves the face this far. |
| `radius_control` | float | `5.0` | `5.0` | Corner radius of buttons, keys, stickers, tags, switch track, dp. |
| `radius_card` | float | `6.0` | `6.0` | Corner radius of cards, panels and dialogs, dp. |
| `sticker_tilt` | float | `3.0` | `3.0` | Tilt of level stickers, degrees (counterclockwise). |
| `celebrate_tilt` | float | `6.0` | `6.0` | Tilt of the SOLVED! sticker, degrees (counterclockwise). |
| `hatch_w` | float | `1.5` | `1.5` | Disabled hatch line weight, dp. |
| `hatch_gap` | float | `6.0` | `6.0` | Disabled hatch line spacing, center to center, dp. |
| `page_margin` | float | `8.0` | `8.0` | Margin inside the safe area on every side, dp. |
| `space_xs` | float | `4.0` | `4.0` | Spacing step, dp. |
| `space_s` | float | `8.0` | `8.0` | Spacing step: key and row gaps, dp. |
| `space_m` | float | `12.0` | `12.0` | Spacing step: card padding, list gaps, dp. |
| `space_l` | float | `16.0` | `16.0` | Spacing step: dialog padding, dp. |
| `space_xl` | float | `24.0` | `24.0` | Spacing step: section gaps, dp. |
| `group_gap` | float | `20.0` | `20.0` | Gap between the digit keys and the right column of the pad, dp. |

Notes:

- 120 tokens: 82 colors and 38 numbers (version 1.1 added 12 colors: four medals, four for the pad, four for the light ring, section 11; version 1.2 added three: the held key and the mistake mark, section 12). A token row is one whose first cell is a name in backticks and whose type is Color or float; the rows in bold are group headings, not tokens.
- Shadows are hard: a copy of the shape in `shadow`, moved `shadow_offset` right and down, no blur.
- The fill priority numbers are explained in section 2.6.
- Draw a foreground only on the backgrounds the checker pairs it with (`SKIN_RULES` in `tools/design/check_contrast.gd`). Need another pair? Ask, and the checker gets it first.

## 2. The board

BoardPainter draws everything here from the skin. Sizes scale with nothing but the cell side, so the same rules hold from a 245 dp board on a 320 by 568 dp screen to a 593 dp board on a tablet.

### 2.1 Frame and lines

- The board is a square of 81 square cells. The cell side is the board side divided by 9. Lines are centered on cell edges, so every cell has the same pitch.
- The board card: `board_bg`, corners rounded by `board_radius` (the corner cells clip to it). The outer line, `line_outer_w` in `line_outer`, is centered on the board edge, so half of it falls outside. Behind it, the hard shadow in `shadow`, offset `shadow_offset`.
- Box lines: `line_box_w` in `line_box`. Cell lines: `line_cell_w` in `line_cell`. After pixel snapping the box line is at least 2.5 times the cell line at every density (the checker proves it at 2, 2.625 and 3); at density 2 that is 4 px against 1 px.

### 2.2 Digits

- Given and placed digits sit large in the center of the cell, centered on their ink box (the visible shape), not on the line box.
- Font size `digit_size` times the cell side.
- Given: `given_embolden` (heavy) in `digit_given`, ink black in light. Placed: `placed_embolden` (semibold) in `digit_placed`, electric blue. They differ by weight as well as color.
- In a conflict: the digit turns `digit_conflict` and gets the conflict bar (2.7).

### 2.3 The candidate ring

Layout A, reading rows. Every digit sits in the same slot in every cell; the center stays open.

```
1  2  3  4
5        6
7   8    9
```

- The ring box is the cell inset by `ring_inset` on every side. Each row of slots runs edge to edge in the ring box; rows are spread evenly top to bottom (as in `tools/design/directions/ring_layouts.gd`, which BoardPainter may copy).
- Candidate font size: the largest whole pixel size at which every digit's ink box fits with `candidate_gap` times the font size between neighbors, measured from the real digit shapes of the font with `candidate_embolden`. The size floor is in section 3.4.
- Open, and restored by hand: the digit in `candidate_open`. Restored by hand looks exactly like open.
- The slot box of a digit is the widest and tallest digit ink box centered on the slot. The mark box is the slot box scaled by `cross_mark_span`, centered, so marks on neighbors never touch.

### 2.4 Crossed by hand

1. Draw the X: both diagonals of the mark box, `cross_mark_w`, square ends, `cross_mark_hand`.
2. Draw the digit on top in `candidate_crossed`, with an outline of `knockout_w` (at least 1 px) in the color the cell is filled with right now (after the fill priority of 2.6).

The X shows at its four tips and between the strokes, and the digit reads clearly, even with all nine crossed (Bart's rule from Hard Stop 1).

### 2.5 Crossed by Auto Cross

1. Draw the digit in `candidate_crossed`, with no outline.
2. Draw one falling slash on top of it: the mark box's diagonal from top left to bottom right, `cross_mark_w`, square ends, `cross_mark_auto`.

Why this mark. The Phase 1 mark was a rising slash, bottom left to top right. It runs almost along the diagonal stroke of 7, and close to the strokes of 1, 2 and 4, so an auto-crossed 7 looked like a heavier 7. The study [design/auto-cross-study.png](design/auto-cross-study.png) (and [x3](design/auto-cross-study-x3.png)) draws six options on all nine digits at true size on a 720 px phone, in light and dark, on plain, selected and peer cells, next to hand Xs:

| Option | 1, 4 and 7 at 720 px | Verdict |
| --- | --- | --- |
| A rising slash on top, gray (Phase 1) | 1 and 7 read as italic digits, not crossed | Rejected |
| B falling slash on top, gray | Crosses 1, 4, 7, but gray on gray fuses: 7 turns into an X shape | Rejected |
| C falling slash under the digit, gray, with knockout | Digits read, but the slash breaks into short bits that look like noise | Rejected |
| D horizontal strike on top | 1 reads as a plus sign, the strike vanishes into the bar of 4, and a struck 7 is a normal European 7 | Rejected |
| E falling slash on top, blue | 1, 4 and 7 read as themselves and clearly crossed, light and dark | **Chosen** |
| F falling slash under, blue, with knockout | Same breakup as C | Rejected |

The falling direction crosses the rising strokes most digits have (1, 2, 4, 7, the tails of 6 and 9) instead of following them. The blue keeps the slash from fusing with the gray digit: it differs by hue, and by at least 1.5:1 in lightness (1.58:1 light, 1.69:1 dark; a checker rule), so it still separates in grayscale. Against the hand X it differs by shape (one stroke on top, against two strokes under the digit) and by color (blue against magenta).

### 2.6 Cell fills and their priority

A cell has one fill: the first that applies.

| Priority | State (GDD 2.3) | Fill | Only on |
| --- | --- | --- | --- |
| 1 | Selected | `cell_selected_bg` (lemon in light) | The selected cell |
| 2 | Conflict | `cell_conflict_bg` | Cells holding a digit |
| 3 | Hint target | `cell_hint_target_bg` | Hint target cells |
| 4 | Hint reason, lesson marked | `cell_hint_reason_bg` | Hint reason cells, lesson marked cells |
| 5 | Same digit | `cell_same_digit_bg` | Cells holding the selected cell's digit |
| 6 | Peer | `cell_peer_bg` | Row, column and box of the selected cell |
| 7 | Plain | `cell_bg` | Every other cell |

The fill is never the only sign of selected, conflict, hint target or hint reason: each has its own mark (2.7), drawn whatever the fill is. Same digit and peer are helpers and are shown by fill alone, which the GDD allows.

### 2.7 Marks

All marks except the hint cross chip are drawn on the cell edge or inside the cell's edge band (the band between the cell edge and the ring box). None covers a candidate: the ring box clears the frame and the marks by at least 1 dp (a checker rule). The hint cross chip is the one mark inside the ring; it sits behind its own candidate and clears the frame and the hint marks too.

**Selection frame.** `selection_frame_w`, centered on the cell edge. It shows the mode on the board, by shape and by color:

- Place mode: a solid frame in `selection_frame_place` (blue in light).
- Cross Out mode: a broken frame in `selection_frame_cross` (magenta, the color of the hand X and of the corner stripe on the Cross Out keys). Each side has a corner dash, a gap, a middle dash, a gap and a corner dash. The gaps are `selection_gap` of the side each, the middle dash `selection_mid_dash`, and each corner dash takes the rest, 0.25 of the side, joining the next side's corner dash into an L. First paint the whole frame band in the selected cell's fill, then the dashes on top, so the gaps show the fill and never a grid line underneath. In Phase 1 the lines showing through the gaps made the dashed frame look solid.

At arm's length the frame reads as a closed blue square or an open magenta one ([design/selection-study.png](design/selection-study.png), [x3](design/selection-study-x3.png)).

**Hint target.** Four corner brackets in `hint_target_mark`, `hint_mark_w` heavy, centered on the cell edge, each arm `hint_bracket_len` of the side long (it covers a corner dash of the Cross Out frame exactly).

**Hint reason, and lesson marked cells.** A tick centered on each side in `hint_reason_mark`, `hint_mark_w` heavy, centered on the cell edge, `hint_tick_len` of the side long (it covers a middle dash).

**Hint cross chip.** When a hint step crosses candidates, each candidate in `BoardDrawState.hint_crosses` (Hint.eliminations) that is still open, or restored by hand, is drawn inverted on a small solid chip. A candidate already crossed, by hand or by Auto Cross, is drawn as usual (2.4, 2.5) and gets no chip. The chip only ever appears in hint target cells, because GDD 10.2 makes every cell with a candidate to cross a target, so it always sits inside the green brackets.

1. The chip: the candidate's slot box (2.3), its full width, grown above and below by `hint_cross_pad` times the candidate font size, with corners rounded by twice that. Filled in `hint_cross_bg`. Snap its edges to whole device pixels.
2. The digit on top, in the slot, at the candidate font size and weight, in `cell_bg` (white in light, near black in dark), with an outline of `knockout_w` (at least 1 px) in `hint_cross_bg`. The outline keeps a rim of chip color around the ink wherever the digit's ink reaches the chip's sides, so a wide digit (2, 3, 4, 7, 8, 9 fill the slot box) never melts into the cell fill.

The chip does not grow sideways. In the top row (1 2 3 4) the slot boxes are only about 1.3 px apart at density 2 on the judged screen, so a wider chip would touch its neighbor's ink. Above and below there is room: the checker requires chips in neighboring rows to stay at least 1 px apart and every chip to clear the frame and the hint marks by at least 0.5 dp, at every judged density. Two highlighted neighbors in a row read as a short green band with two white digits in it, still 1 px apart; that is intended.

Why it reads, and what it is never confused with:

- **The highlight is a fill, everything else is a stroke.** An open candidate is dark ink on the cell fill. A crossed candidate is gray ink under a magenta X or a blue slash. A hint cross is a solid green block with the digit punched out of it, light on dark in light mode and dark on light in dark mode. No other state on the board puts a filled shape behind a candidate, so it differs from crossed by shape (filled block, no strokes) and by lightness (the digit flips), not only by color.
- **It is not the conflict state.** Conflict lives only in cells holding a digit, which show no ring, and uses red: a red digit, a red bar under it and a salmon fill. The chip is green, sits behind a small candidate in an empty cell, and has no bar.
- **It is not the same digit helper.** Same digit fills whole cells holding a digit in lilac. The chip marks one candidate inside an empty cell and is the hint green.
- **It belongs to the hint.** It is the same green as the brackets around it and the technique tag on the hint panel, so the player sees "the hint says: cross these".
- The checker holds `hint_cross_bg` at 3:1 against every fill a ring can sit on, `cell_bg` at 4.5:1 on the chip (the open candidate target), and `hint_cross_bg` at least 0.3 apart in color from the crossed digit, the hand X, the Auto Cross slash, the conflict colors and the same digit fill.

When the player crosses a highlighted candidate, its chip goes at once and the candidate draws as crossed, with the usual CROSS effect on top (section 6). Restoring it while the hint is still on screen brings the chip back. The chips appear and go with the hint, with no animation of their own (section 6: highlights change instantly).

**Conflict.** A bar under the digit in `conflict_mark`: `conflict_bar_w` heavy, `conflict_bar_len` of the side long, centered on `conflict_bar_y` of the side from the top. Only on cells holding a digit.

The hint marks are as heavy as the frame and drawn after it, so on a selected cell they replace the frame where they lie and stay whole; the frame still shows between them. The checker requires `hint_mark_w` at least `selection_frame_w`, brackets at least as long as the corner dash and ticks at least as long as the middle dash, and the frame, the hint marks and the box lines to differ in color.

### 2.8 How the states combine

| Cell | Fill | What else shows |
| --- | --- | --- |
| Selected, Place mode | Lemon | Solid blue frame |
| Selected, Cross Out mode | Lemon | Broken magenta frame |
| Selected and hint target | Lemon | Frame in its mode; green brackets over its corners |
| Hint target with candidates to cross, not selected | Mint | Green brackets; each open candidate the hint names sits on a green chip with its digit in white (near black in dark); every other candidate as usual |
| Selected hint target with candidates to cross, Place mode | Lemon | Solid blue frame; green brackets over its corners; the green chips |
| Selected hint target with candidates to cross, Cross Out mode | Lemon | Broken magenta frame; green brackets; the green chips. Crossing a chipped candidate takes its chip away at once and shows the hand X look |
| Selected and hint reason, or lesson marked | Lemon | Frame in its mode; green ticks over the middle of each side |
| Selected, in conflict, and hint target (wrong digit hint) | Lemon | Red digit and red bar; frame; green brackets. Never a chip: the cell holds a digit, so it shows no ring, and a wrong digit hint names nothing to cross |
| Conflict and hint target, not selected | Salmon | Red digit and red bar; green brackets. Never a chip, for the same reason |
| Hint target next to the selected cell | Mint | Its brackets are drawn over the selected cell's frame on the shared edge |
| Hint target and hint reason (if a hint ever names both) | Mint | Brackets and ticks |
| Same digit or peer | Lilac or sky blue | Nothing else |

Dark mode is the same with its own colors: a lifted gray selected cell, a light blue Place frame and a pink Cross Out frame.

### 2.9 Draw order

Bottom to top: board shadow and card; cell fills; cell lines; box lines; outer line; digits and rings (per candidate: the X, then the outlined digit; or the digit, then the slash; or, for a hint cross, the chip, then the outlined digit in `cell_bg`; or the plain digit); conflict bars; selection frame; hint ticks; hint brackets. Effects (section 6) draw last, through `draw_effects` on a layer above the board, so an animation never forces the whole board to redraw.

### 2.10 Show candidates off

Bart, 2026-10-14: a Settings switch, Show candidates, on by default, hides the candidate ring on the play screen (`BoardDrawState.show_ring` false, set through `PlayArea.set_show_candidates`). Lessons always show the ring. With it off, the board is the same board with one layer left out:

- **Empty cells are plain.** Same fill by the priority of 2.6, same selection frame, same hint brackets and ticks, same lines. No small digits, no hand X, no Auto Cross slash. An empty cell shows only its fill and its marks.
- **Digits, conflicts and helpers do not change.** Given and placed digits (2.2), the conflict bar (2.7), the same digit and peer fills all draw exactly as with the ring on.
- **The frame is always the solid Place frame,** because the session is always in Place mode while the ring is hidden (CLAUDE.md, 2026-10-14). The broken Cross Out frame never shows.
- **The one exception: hint cross chips.** While a hint is on screen, each candidate in `hint_crosses` that is still open (or restored by hand) is drawn in its usual ring slot (2.3), at the usual candidate font size, in the hint cross chip look of 2.7: the green chip in `hint_cross_bg`, the digit on it in `cell_bg` with its `knockout_w` outline in `hint_cross_bg`. Nothing else in that cell's ring draws. A candidate in `hint_crosses` that is already crossed, by hand or by Auto Cross, draws nothing at all (with the ring on it would draw as crossed with no chip; hidden, crossed marks never show).
- Draw order (2.9) is unchanged, with the ring step reduced to the chips.

**The chip alone in an empty cell reads well; no change.** Checked against what makes it work with the ring on:

- It is still a filled shape with the digit punched out, inside the green brackets of a hint target cell (GDD 10.2 makes every cell with a candidate to cross a target), so it reads as "the hint, about this digit" and not as a stray pencil mark.
- It sits in the digit's own slot, so a player who knows the ring finds the digit where it always is; a player who never turned the ring on still reads the digit, because it is the only shape in the cell.
- Without neighbors it has more room, not less: the 1 px gap to a neighboring chip (2.7) is the tightest case, and that case is unchanged when two chips in a row show.
- Colors are the pairs the checker already holds on every fill a ring sits on: `hint_cross_bg` at 3:1 against the fill, `cell_bg` at 4.5:1 on the chip. Hidden adds no fill and no pair, so the checker needs no new rule.

When the hint closes, its chips go with it, instantly, and the cell is plain again. When Auto Cross crosses a chipped candidate while the hint is on screen, the chip goes at once, as it does with the ring on.

## 3. Type

### 3.1 Font and weights

Godot's built-in font only (Open Sans SemiBold, compiled into the engine). No font files ship. Weights and widths are made with `FontVariation`:

| Weight | `variation_embolden` | Used for |
| --- | --- | --- |
| Semibold | 0.0 | Body text, placed digits, candidates |
| Bold | 0.5 | Not used in v1; kept for a later need |
| Heavy | 0.9 | Display, titles, headings, buttons, captions, values, pad digits, given digits |

- Width below 1.0 condenses: `variation_transform` scales x by the width, and `spacing_glyph` pulls the letters back together by 0.55 times the font size times (1 minus the width), in pixels at the drawn size.
- Tracking is extra `spacing_glyph`, in dp converted to the drawn size.
- Capitals: the role sets text in capitals at display time (`to_upper()`); the source strings stay in sentence case.
- The default font's digits all have the same width, so the timer and scores do not jitter.

### 3.2 Roles

Sizes in dp. Line height is a multiple of the font size. ThemeFactory turns each role into the font settings of the styles in section 5.

| Role | Size | Weight | Capitals | Tracking | Width | Line height | Used for |
| --- | --- | --- | --- | --- | --- | --- | --- |
| display | 44 | Heavy | Yes | -0.5 | 0.84 | 1.0 | SOLVED!, PAUSED, the final score, the wordmark |
| title | 24 | Heavy | Yes | -0.25 | 0.86 | 1.1 | Screen titles |
| heading | 16 | Heavy | Yes | 0.25 | 1.0 | 1.2 | Level names, lesson titles, settings row names |
| value | 20 | Heavy | No | 0 | 0.86 | 1.0 | Stats values, receipt values |
| button | 14 | Heavy | Yes | 0.5 | 1.0 | 1.2 | Button labels, stickers, tags |
| mode | 14 | Heavy | Yes | 0 | 0.88 | 1.2 | PLACE and CROSS OUT on the mode buttons (3.5) |
| body | 14 | Semibold | No | 0 | 1.0 | 1.3 | Lesson text, dialog text, the first launch offer |
| body_small | 13 | Semibold | No | 0 | 1.0 | 1.3 | Hint text, subtitles, setting descriptions |
| body_small_12 | 12 | Semibold | No | 0 | 1.0 | 1.3 | Step down of body_small and body (below) |
| body_small_11 | 11 | Semibold | No | 0 | 1.0 | 1.3 | Last step down of body_small (below) |
| caption | 10 | Heavy | Yes | 0.75 | 1.0 | 1.2 | BEST TIME and other labels, STEP 5 OF 8, the level and time on Continue |
| pad_caption | 10 | Heavy | Yes | 0.75 | 1.0 | 1.2 | UNDO and ERASE under their icons, and TIME and SCORE in the header; line box trimmed by 2 dp at the top and the bottom (3.5, 3.6) |
| hud_value | 20 | Heavy | No | 0 | 0.86 | 1.0 | Time and score in the header: the value role with its line box trimmed by 4 dp at the top and the bottom (3.6) |
| pad_digit | 26 | Heavy | No | 0 | 1.0 | 1.0 | Digits on the pad keys; line box trimmed by 6 dp at the top and the bottom (3.5) |

**Role `pad_count`** (ruling 2026-12-03, version 1.1): 11 dp, Heavy, no capitals, tracking 0, width 1.0, line height 1.0, for the count of a digit still missing at a pad key's top left (11.7). It is the candidate size floor (3.4). It is `ThemeFactory.ROLE_PAD_COUNT`, read through `role_font`, and has no variation. It is kept out of the table above on purpose: the test `test_roles_match_section_3_2` counts that table's 15 rows (the Development Manager can add the row and change the 15 to 16 if the table should list it).

Text that can be long steps down instead of overflowing: body to 13 and then 12 dp in the lesson card (section 4.8), body_small to 12 and then 11 dp in the hint panel (7.6). A step down is a change of `theme_type_variation`, never a font or size override: body (`BODY`) steps to `BODY_SMALL` (13 dp, the same 1.3 line height) and then `BODY_SMALL_12`; body_small (`BODY_SMALL`) steps to `BODY_SMALL_12` and then `BODY_SMALL_11`. Each variation carries its own line spacing, so a stepped text keeps its 1.3 line height. Nothing is ever cut off.

### 3.3 Board type

From the skin, because BoardPainter does not read the Theme: given and placed digits at `digit_size` of the cell side with `given_embolden` and `placed_embolden`; candidates fitted to the ring box (2.3) with `candidate_embolden`.

### 3.4 Candidate size floor

The floor GDD AT-66 checks against:

- **The candidate font size is at least 11 dp,** and the tallest candidate digit's ink is at least 8.5 dp tall.
- **Where:** on a screen 360 dp wide and tall enough that its width sets the board's size, for example 360 by 800 dp.
- **How it is measured:** the font size BoardPainter passes to `draw_string` for candidates, in device pixels, divided by the density. Or, on a screenshot, the height in pixels of the tallest digit's ink (the 4, 7 or 9) divided by the density.
- **What the design gives:** a 337 dp board, 37.4 dp cells and candidates of 11.5 dp at density 2 (23 px, tallest digit 19 px), 11.8 dp at 2.625 (31 px) and 11.7 dp at 3 (35 px). The checker computes this from the skin and fails below the floor.
- Candidate size is not judged on 320 by 568 dp, where it is 8.0 dp, or on 16:9 screens whose height limits the board (11.0 dp at 360 by 640).

### 3.5 Pad type: every label fits its face

Every pad label must fit inside its face on every screen, raised and sunk, so Godot never grows a button past its face and never clips a label. The faces stay as section 4.6 and 4.7 give them (no Layout constant changes): keys 40 to 64 dp tall, the right column at least 116 dp, Undo and Erase at least 54 dp wide. The look stays the same: same sizes, same weight, same icons, same layout.

How Godot sizes a pad button, in dp. The margins are the outline (2) plus the padding inside it, on each side. When the face sinks, the content moves 4 dp right and down, so the top and left margins grow by 4 and the bottom and right margins shrink by 4; the total stays the same while the padding is 2 dp or more. A line box is the font's ascent plus descent.

- Digit key height: margins plus the line box.
- Mode button width: margins plus the icon (20), the gap (`h_separation`, 8) and the label.
- Undo and Erase height, with the icon above the caption: Godot counts the line box twice (the text, then one more font height) and the icon at its full size. With `expand_icon` on, the icon is not counted and Godot fits it into the room the caption leaves, at most `icon_max_width` (20).

The fix:

1. **Digit keys: the pad_digit line box is trimmed** by 6 dp at the top and 6 at the bottom (`FontVariation.spacing_top` and `spacing_bottom` of -6). Digits have no descenders and nothing above their top, so the trim removes only empty space. The digit's ink keeps its place in the face: before and after, the ink sits 0.7 dp below the center of the line box, and the box is centered in the face.
2. **Mode buttons use the mode role:** 14 dp Heavy capitals like the button role, condensed to width 0.88 with no tracking, the same condensing as the value role. The side padding drops from `space_s` to `space_xs`. The label size and height do not change.
3. **Undo and Erase: the pad_caption line box is trimmed** by 2 dp at the top and the bottom (caption text is all capitals, so nothing below the baseline is used), their padding is 2 dp at the top and bottom, and their icon is fitted to the face (`expand_icon`). On 64 dp faces the icon draws as it does now; on 40 dp faces it steps down to about 14 dp, with the caption under it.

The arithmetic (measured with the real Theme by `tools/design/pad_fit.gd`; Godot rounds text sizes to whole dp):

| Button | Part | Before | After |
| --- | --- | --- | --- |
| Digit key, height | margins (2 + 4) x 2 | 12 | 12 |
| | pad_digit line box (ascent 28 + descent 8; trimmed 22 + 2) | 36 | 24 |
| | needs | 48 | 36 |
| CROSS OUT, width | margins: before (2 + 8) x 2, after (2 + 4) x 2 | 20 | 12 |
| | icon 20 and gap 8 | 28 | 28 |
| | label: button role 87, mode role 71 | 87 | 71 |
| | needs | 135 | 111 |
| PLACE, width | the same, label 48 then 40 | 96 | 80 |
| Mode buttons, height | margins (2 + 4) x 2 and the 20 dp line box | 32 | 32 |
| Undo and Erase, height | margins: before (2 + 4) x 2, after (2 + 2) x 2 | 12 | 8 |
| | icon: 20, then fitted to the room left | 20 | 0 |
| | caption line box counted twice: 14 + 14, then 10 + 10 | 28 | 20 |
| | needs | 60 | 28 |
| Undo and Erase, width | margins (2 + 4) x 2 and UNDO or ERASE, 35 | 47 | 47 |

What each screen gives and needs (face, then need, in dp):

| Screen | Digit key | PLACE | CROSS OUT | Undo and Erase |
| --- | --- | --- | --- | --- |
| 320 by 568 | 49.3 by 40; 27 by 36 | 116 by 40; 80 by 32 | 116 by 40; 111 by 32 | 54 by 40; 47 by 28 |
| 360 by 640 | 62.7 by 40; 27 by 36 | 116 by 40; 80 by 32 | 116 by 40; 111 by 32 | 54 by 40; 47 by 28 |
| 360 by 800 (judged) | 62.7 by 64; 27 by 36 | 116 by 64; 80 by 32 | 116 by 64; 111 by 32 | 54 by 64; 47 by 28 |
| 411 by 914 | 74 by 64; 27 by 36 | 133.3 by 64; 80 by 32 | 133.3 by 64; 111 by 32 | 62.6 by 64; 47 by 28 |
| 1024 by 1366 tablet | 102.4 by 64; 27 by 36 | 160 by 64; 80 by 32 | 160 by 64; 111 by 32 | 76 by 64; 47 by 28 |

The tightest fit is CROSS OUT, with 5 dp to spare on a 116 dp face; then the digit keys, with 4 dp in height on 40 dp faces. Touch areas do not change: every face plus the 8 dp gaps is at least 48 by 48. Before the fix, 26 pad labels on these five screens did not fit (`pad_fit.gd -- current`). Renders: [design/pad-fit.png](design/pad-fit.png) after, [design/pad-fit-current.png](design/pad-fit-current.png) before.

The mode names stay Place and Cross Out (GDD); nothing is shortened.

### 3.6 Header, Continue and hint panel: every label fits

Phase 4 found three places where the Theme made a control taller or wider than its design: the play screen's header row (62 dp against 48, so the board shrank), the Continue button (57 against 56) and the hint panel (124 dp against an 88 dp minimum). The fix is the pad's (3.5): trimmed line boxes, smaller paddings, and variations instead of overrides. The design does not change: the header row stays 48 dp with 40 dp faces, Continue stays 56, the hint panel stays inside the info zone. `tools/design/ui_fit.gd` measures all of it with the real Theme and the real PlayHud, HintPanel and UiKit code on the five screens of 4.10. Renders: [design/ui-fit.png](design/ui-fit.png) after, [design/ui-fit-current.png](design/ui-fit-current.png) before.

The fix:

1. **Time and score blocks** (`HUD_TIME`, `HUD_SCORE`): padding `space_s` at the sides and 2 dp at the top and bottom. Their captions use the pad_caption role (line box trimmed to 10 dp; TIME and SCORE are capitals, nothing below the baseline). Their values use the hud_value role: the value role with its line box trimmed by 4 dp at the top and the bottom (digits and the colon have no descenders and nothing above the digit top). The faces are 40 dp tall, the two lines centered in them.
2. **Hint button** (`HINT_BUTTON`): padding 2 dp on every side. The icon stays 20 dp at the left, the HINT caption and the cost stay in the caption role, untrimmed.
3. **Continue**: the second line gets its own variation; see 7.1.
4. **Hint panel**: padding `space_xs` at the top and bottom, and the close button moves out of the top row into its own column at the right; see 7.6.

The arithmetic, in dp (margins are the outline, 2, plus the padding, on each side):

| Control | Part | Before | After |
| --- | --- | --- | --- |
| Time and score block, height | margins: before (2 + 8) x 2, after (2 + 2) x 2 | 20 | 8 |
| | caption line box: caption 14, then pad_caption 10 | 14 | 10 |
| | value line box: value 28, then hud_value 20 | 28 | 20 |
| | needs (face 40) | 62 | 38 |
| Hint button, width | margins: before (2 + 4) x 2, after (2 + 2) x 2 | 12 | 8 |
| | icon 20, gap 4, HINT 28 (the cost is at most 27, "−200"), rounding 1 | 53 | 53 |
| | needs (face 64) | 65 | 61 |
| Hint button, height | margins, then two caption lines 14 + 14 less 2 of line spacing | 12 + 26 | 8 + 26 |
| | needs (face 40) | 38 | 34 |
| Header row, width at 320 by 568 | Hint 64, guard 4, time 80 (9:59:59 needs 79), score 61 (1000), guard 4, Pause 48, five gaps of 8 | 302 | 301 |
| | column | 304 | 304 |
| Header row, height | the tallest of: the blocks, the 48 dp touch areas of Hint and Pause | 62 | 48 |

What the header costs the board (4.7 rules, with the 32 dp notch and the 24 dp gesture bar):

| Screen | Header 62 (before) | Header 48 (after, the design) |
| --- | --- | --- |
| 320 by 568: 496 dp inside the margins, less info zone, 7 of outer line and shadow, gap 12, keys 136 | info zone 110, board 231, cells 25.7 | info zone 96, board 245, cells 27.2 |
| 360 by 800: 728 dp inside the margins | board 337 (width-bound), band 75, info zone 137, gap 39 | board 337, band 82, info zone 130, gap 40 |

On the judged screen the board keeps its size either way; the header only ate band. On 320 by 568 it cost the board 14 dp, a cell 1.5 dp and the candidates about half a dp, which is why the header must hold 48.

## 4. Shape, spacing, touch targets, safe areas and adaptation

### 4.1 Outlines, shadows, radii and stickers

- Every card, button, key, sticker, tag and the switch knob has an outline of `outline_w` in `outline`. Rules inside cards use the same weight and color.
- Cards, buttons, keys, stickers and the board cast a hard shadow (`shadow`, offset `shadow_offset` right and down). Tags, the scrim and the hatch cast none.
- Radii: `radius_control` for buttons, keys, stickers, tags and the switch track; `radius_card` for cards, panels and dialogs; `board_radius` for the board.
- Stickers tilt counterclockwise by `sticker_tilt`; the SOLVED! sticker by `celebrate_tilt`. Alternate stickers in a list tilt the other way.
- Icons (ARCHITECTURE section 7) are one color, with a stroke of 0.14 of the icon side, square ends and mitered corners, 20 dp in buttons and 24 dp in icon buttons. The set (`Icons.ALL`): `UNDO`, `ERASE`, `MODE_PLACE` (pencil), `MODE_CROSS_OUT` (crossed box), `HINT`, `PAUSE`, `PLAY`, `SETTINGS`, `BACK`, `CLOSE`, `CHECK`, `LOCK` and `COFFEE`; version 1.1 adds `TROPHY`, `CALENDAR`, `FLAME`, `STAR`, `MEDAL` and `NEXT` (11.11).
- `COFFEE` (2026-10-22, GDD 15.7): a mug, a filled body narrowing a little to its foot, a round open handle at the right and two wavy wisps of steam rising above it, all in the one icon color. It is used only on the play screen's coffee cup button (7.5), at 24 dp. The text buttons that say Buy me a coffee carry no icon.

### 4.2 Button states

| State | Look | Shown by more than color |
| --- | --- | --- |
| Normal | Face, outline and hard shadow | |
| Pressed | The face moves `shadow_offset` right and down into its shadow and the shadow hides; it springs back on release (section 6) | Position |
| Disabled | No shadow, the face stays where it is. Fill `button_disabled_bg`, outline `button_disabled_outline`, label and icon `button_disabled_text`. Diagonal hatch lines across the face: `hatch_w` heavy, `hatch_gap` apart center to center, rising at 45 degrees, in `button_disabled_hatch`, clipped to the face inside its outline and drawn under the label | No shadow and the hatch |
| Active (mode buttons, the selected skin) | Fill and text swap to the active colors and the face stays pressed into its shadow | Position, and the label names the mode |

The hatch needs code: a StyleBox subclass that draws the lines in `_draw` is one way (ui-motion-artist decides). Disabled never looks like active: active is pressed and solid, disabled is flat and hatched. Hint and Undo use the disabled state (GDD 10.4 and 7.2); tapping a disabled button does nothing and plays no press motion.

### 4.3 Spacing

The scale is `space_xs` 4, `space_s` 8, `space_m` 12, `space_l` 16 and `space_xl` 24 dp, plus `page_margin` 8 and `group_gap` 20. Key and row gaps are `space_s`; card padding and list gaps `space_m`; dialog padding `space_l`; gaps between sections `space_xl`.

### 4.4 Touch targets

- Everything the player taps has a touch area of at least 48 by 48 dp. The face may be smaller; its touch area then extends into the gaps around it and over its own shadow, never into another control's touch area.
- Keys: faces at least 40 dp tall, with 8 dp gaps, so each touch area is at least 48 dp. Icon buttons (Pause, the coffee cup, back, close) and the small Buy me a coffee button (7.15, `UiKit.coffee_button`): 40 dp faces, 48 dp touch areas.
- Cells are not held to 48 dp (they are 27 to 66 dp); the board's 81 cells are a deliberate exception, as on every Sudoku.
- **Day cells of the Daily month grid (11.5) are the second named exception:** 48 dp tall and 41.7 dp wide at the smallest window (47.4 at 360 by 800), because seven touch areas of 48 dp need 336 dp. Selecting a day is free and reversible, so a mistap costs nothing.

### 4.5 Safe areas

- `ScreenMetrics.safe_rect(viewport)` gives the safe area. The page color, the board's shadow and full screen overlays run edge to edge; every control, all text and the board stay inside the safe area, inset by `page_margin`.
- Nothing sits under a notch, a camera cutout, the status bar or the gesture bar. The bottom row of keys sits at least `page_margin` above the safe area's bottom edge.

### 4.6 Layout constants

The same in every skin, so not skin tokens. They are the constants of the `Layout` class in src/design (ARCHITECTURE section 7). All dp.

| Constant | Value | What it is |
| --- | --- | --- |
| `TOUCH_MIN` | 48 | Smallest touch area, both ways |
| `HEADER_ROW` | 48 | Height of the play screen's header row and of every title row |
| `BAND_MIN` | 48 | PlayArea's band: from the bottom of the header row to the board's outer edge. The header row plus the band is the info zone, at least 96 |
| `BAND_MAX` | 112 | The most the band grows (info zone 160) |
| `BOARD_GAP_MIN` | 12 | Bottom of the board's shadow to the top of the controls |
| `BOARD_GAP_MAX` | 40 | The most that gap grows |
| `KEY_MIN` | 40 | Key face height, smallest (every pad label fits a 40 dp face, 3.5) |
| `KEY_MAX` | 64 | Key face height, largest |
| `ACTION_RATIO` | 1.8 | Width of the pad's right column, as a multiple of a digit key's width |
| `ACTION_MIN` | 136 | Narrowest right column in the wide rule (version 1.2, 12.2: three tool faces of 40 and two gaps of 8) |
| `ACTION_FLOOR` | 116 | Narrowest right column in the narrow rule, used only when `ACTION_MIN` would leave a digit key under `KEY_W_MIN` (CROSS OUT must fit: it needs 111, 3.5). The column is then `max(ACTION_FLOOR, rest - 3 x KEY_W_MIN)`: 120 at the 320 dp phone (12.2). The floor of 116 only bites in a column under 300 dp, which no supported window has |
| `KEY_W_MIN` | 48 | Narrowest digit key before the right column gives way to `ACTION_FLOOR` (version 1.2) |
| `ACTION_MAX` | 160 | Widest right column |
| `KEY_ASPECT_MAX` | 1.6 | A digit key's face is never wider than this many times its height; the pad narrows and centers instead (4.7) |
| `COLUMN_MAX` | 600 | Widest content column, centered, on tablets |
| `HINT_FACE_W` | 64 | Width of the Hint button's face |
| `ICON_FACE` | 40 | Face of every icon button (Pause, the coffee cup, back, close on screens), height of the header faces (Hint, time, score) and of the Buy me a coffee face (7.15); its touch area is `TOUCH_MIN` |
| `CLOSE_FACE` | 32 | Face of the close button on the hint panel and the lesson card; touch area `TOUCH_MIN` |
| `BUTTON_TALL` | 56 | Face height of full width buttons: title screen, main menu, pause menu, completion, the first launch offer, the lesson NEXT button |
| `TIME_MIN_W` | 80 | Narrowest time block (it grows to fit 1:02:05) |
| `SCORE_MIN_W` | 60 | Narrowest score block |
| `HEADER_GUARD` | 12 | Smallest gap between Hint and the time block, and between the score block and Pause |
| `LESSON_TOP_ROW` | 32 | Height of the lesson card's top row |
| `LESSON_TITLE_MIN_BOARD` | 260 | The lesson title line hides when the board would be smaller |
| `LESSON_BOARD_FLOOR` | 220 | The lesson board never gets smaller; the lesson text scrolls instead |
| `COLUMN_MIN` | 304 | Narrowest column that holds the header row and the pad, stacked or beside the board. It is the 320 dp screen's column, where both are proven to fit (3.5; 3.6: the header row needs 301) |
| `SIDE_MAX` | 360 | Widest side column. Wider windows center the board and the side column as a group |
| `SIDE_GAP` | 16 | From the board's outer line and shadow to the side column |
| `BOARD_MIN` | 240 | Smallest play board in either arrangement. Under it the window is too small |
| `CONTENT_MIN_H` | 264 | Shortest content box in any arrangement: the main menu's button stack (4 rows of 56, 3 gaps of 12, the 4 dp shadow) |

`tools/design/layout_model.gd` implements these rules for the play and lesson screens, and `check_samples.gd` runs it on the screens in 4.10.

**Which sizes are Layout constants** (Phase 4 decision). A size goes in `Layout` when more than one area reads it, so no two areas keep their own copy of a number. `ICON_FACE`, `CLOSE_FACE` and `BUTTON_TALL` moved there for that reason: src/ui, src/lessons and ThemeFactory each had their own 40, 32 and 56. A size that one area alone uses stays a named constant in that area's code, as long as this document gives its value. Today that is `UiSizes` in src/ui (ui-systems-dev):

| UiSizes constant | Value | Section |
| --- | --- | --- |
| `BUTTON_DIALOG` | 48 | Dialog button faces (7.4, 7.11) |
| `ROW` | 64 | Level select rows and settings rows (7.3, 7.11) |
| `SKIN_OPTION_H` | 120 | Skin option cards (7.11) |
| `PIP` | 10 | Level select pips (7.3) |
| `LESSON_SQUARE` | 24 | Lessons completed squares (7.10) |
| `DIALOG_MAX_W` | 328 | Widest dialog card (4.9) |
| `HERO_MIN`, `HERO_MAX` | 64, 200 | The hero on the title screen, the main menu and the first launch offer (7.1, 7.2, 7.15) |
| `HERO_LAYER` | 108/66 | Hero drawing rect against its box (7.1) |

And in src/lessons (lessons-dev): the lessons list row (72) and number sticker (36) of 7.12. If a second area ever needs one of these, it moves to `Layout` first.

### 4.7 The play screen, and how it adapts

Top to bottom inside the safe area, inset by `page_margin`, in a column `min(width, COLUMN_MAX)` wide and centered:

1. **Info zone:** the header row (Hint, time and score, Pause; the play screen's own) and below it the band, the top of PlayArea (`band_rect_global()`), which holds the level sticker at one end and the coffee cup, under Pause, at the other (7.5). The hint panel and the full board message cover the whole info zone, header row and band together, and the coffee cup hides while they show (7.6).
2. **Board:** the largest square that fits, plus its outer line and shadow.
3. **Gap.**
4. **Controls:** three rows of keys.

This is the stacked arrangement. Wide and short windows put the pad beside the board instead, and very small windows show a message; section 4.11 says when. From Phase 6 PlayArea receives the whole safe rect, reserves the header row at the top of its column (the play screen sets its height to `HEADER_ROW`, the lesson player to 0) and lays out items 1 to 4; the numbers below do not change. How the height is shared:

1. Start from the minimums: band `BAND_MIN`, gap `BOARD_GAP_MIN`, keys `KEY_MIN`.
2. The board takes the rest, up to the column width minus its outer line and shadow. On tall screens it is width-bound; on short ones the height limits it.
3. Leftover height grows the keys to `KEY_MAX`.
4. Then half of what is left grows the band, up to `BAND_MAX` (the Hint button moves further from the board), and the rest grows the gap, up to `BOARD_GAP_MAX`.
5. Anything still left is split equally above and below the whole stack.

Widths: the three digit columns, the `group_gap`, and the right column share the column width minus the shadow; the right column is `ACTION_RATIO` times a key's width, clamped to `ACTION_MIN` and `ACTION_MAX`.

**The pad keeps its proportions** (Phase 6 fix). A digit key's face is never wider than `KEY_ASPECT_MAX` (1.6) times its height. When the column would make it wider, the pad gets narrower instead and is centered in its column, with its shadow, under the board's center: the pad's faces are `Layout.pad_faces_width(column_w, key_h, skin)` wide, that is the smaller of the column less the shadow and `3 k + 2 space_s + group_gap + clamp(ACTION_RATIO k, ACTION_MIN, ACTION_MAX)` with `k = KEY_ASPECT_MAX × key_h`. NumberPad then lays out its widths from that narrower width by the rule above, so the right column follows. 1.6 is just above the flattest key the phones give (62.7 by 40 at 360 by 640), so no phone changes; the full Fold5 inner screen (133 by 40 before, now 64 by 40, pad 344 wide) and the tablet (133 by 64, now 102.4 by 64, pad 503) do. The area left and right of a narrowed pad holds nothing tappable.

**No board is traded for pad height.** On wide stacked windows the board stays as large as the height allows and the keys stay at what 4.7 gives them (40 dp on the Fold5 inner screen). Reasons: readability first, and the board is the game; touch areas are already 48 dp or more; every dp of key height costs 3 dp of board; and a width dependent key height would change `stacked_board`, and with it the arrangement rule and every breakpoint of 4.11. The narrowed pad at 64 by 40 is exactly the 360 by 640 phone's pad.

### 4.8 The lesson screen, and how it adapts

The same stack, with no header row: the lesson card sits in PlayArea's band, and the band is as tall as the card. The card holds a top row (the lesson sticker, the step caption and the close button), the lesson title and the step text.

**Height: the card reserves room for its tallest text** (Phase 4 decision, approving lessons-dev's approach). The card is as tall as the tallest of: the step text, and each wrong tap text of the same screen with the NOT QUITE tag above it. So the board never moves when a wrong tap shows or goes. The text sits at the top of its room; when a shorter text shows, the room under it stays empty card. That empty space is the price of a board that never jumps, and a still board matters more (readability first). Two limits keep it small: the room is per screen, never per lesson, and only that screen's wrong tap texts count. If a screen leaves more than about two empty lines under its step text, the fix is shorter wrong tap text (lesson-designer), not a moving board.

Side by side (4.11) the card sits in the side column, with a simpler rule; see 4.11. Stacked, on short screens, in this order:

1. The text steps down from 14 to 13 to 12 dp (`BODY`, then `BODY_SMALL`, then `BODY_SMALL_12`; section 3.2) while the board would be under 80 percent of its width-bound size.
2. The title line hides when the board would be under `LESSON_TITLE_MIN_BOARD`. The lesson sticker still says which lesson it is.
3. The board never goes under `LESSON_BOARD_FLOOR`. If the text still does not fit, the card stops growing and the text scrolls inside it, with a fade at the bottom edge and a small down arrow while there is more. This happens only on screens as short as 320 by 568 dp.

### 4.9 Every other screen

- Title row (`HEADER_ROW`): a back or close icon button at the left, the title in title style beside it.
- Lists (level select, stats, lessons list, settings) and the two text screens (Info, About) scroll when they do not fit; the title row stays put. At 360 by 800 dp every list fits without scrolling except stats and, with a notch and a gesture bar, settings (it gained About and Buy me a coffee on 2026-10-22, 7.11); Info and About always scroll.
- Dialogs: centered, at most 328 dp wide and at least 16 dp from the safe area's sides, over the scrim.
- Full screen overlays (the pause menu, the first launch offer) fill the screen in `page_bg` and center their content in the safe area.
- The same `COLUMN_MAX` and centering apply on tablets.
- In wide and short windows the title screen, the main menu, the first launch offer, the pause menu and the completion screen split into two halves; lists, the text screens and dialogs do not change (4.11).

### 4.10 Sizes on the screens we design for

From `check_samples.gd`, with insets for a notch (24 to 32 dp) and a gesture bar (24 dp). Candidates at density 2.

| Screen | Board | Cell | Candidates | Info zone | Keys (face) | Right column |
| --- | --- | --- | --- | --- | --- | --- |
| 320 by 568 | 245 (height-bound) | 27.2 | 8.0 dp | 96 | 49 by 40 | 116 |
| 360 by 640 | 325 (height-bound) | 36.1 | 11.0 dp | 96 | 63 by 40 | 116 |
| 360 by 800 (judged) | 337 (width-bound) | 37.4 | 11.5 dp | 130 | 63 by 64 | 116 |
| 411 by 914 (1080 by 2400 px) | 388 (width-bound) | 43.2 | 13.5 dp | 160 | 74 by 64 | 133 |
| 1024 by 1366 tablet | 593 (width-bound) | 65.9 | 22.0 dp | 160 | 102 by 64 (pad 503 wide, centered) | 160 |

Lesson screen boards: 220 dp at 320 by 568 (12 dp text, no title line, the text scrolls), 277 dp at 360 by 640, and the full width-bound board from 360 by 800 up.

### 4.11 Window shapes: foldables and split screen

Bart, Phase 6: split screen is allowed, and the game must lay out well in any window a foldable gives it (Galaxy Z Fold5 cover and inner screens, split screen on either), including wide and short windows. The device stays portrait; the window shape varies. Two arrangements cover every shape, and below a floor the game says the window is too small.

**The content box.** Every rule here starts from the content box: the window's safe area (4.5) inset by `page_margin` on every side. W and H are its width and height in dp. Every screen gets the arrangement from one shared function (below), so the play screen, the lesson player and the menus always agree.

**The two arrangements.**

- **Stacked** (4.7, 4.8, unchanged): info zone, board, gap, pad, top to bottom, in a column `min(W, COLUMN_MAX)` wide.
- **Side by side**: the board at the left, as large as H allows; then `SIDE_GAP`; then the **side column**, `COLUMN_MIN` to `SIDE_MAX` wide, holding top to bottom the header row, the band (together the info zone, as on the stacked screen) and the pad. The board's top and the side column's top line up, and the pad's bottom lines up with the board's bottom whenever the side column is full.

```
┌───────────────────────────────────────────────────────────────┐
│ ┌───────────────────────────┐  [II] [TIME][SCORE]    [HINT ]  │ header row 48, mirrored:
│ │                           │  [cup]                          │ Hint at the far end from the board
│ │                           │                                 │ band: cup under Pause, level sticker
│ │        board 345          │                                 │ at the far end, 8 above the pad;
│ │                           │                      (MEDIUM)   │ the hint panel covers both rows
│ │                           │  [1][2][3]   20   [ PLACE     ] │
│ │                           │  [4][5][6]        [ CROSS OUT ] │ the same pad, side column width
│ │                           │  [7][8][9]        [UNDO][ERASE] │
│ └───────────────────────────┘                                 │
└───────────────────────────────────────────────────────────────┘
  board 345 + 7          16          side column 306           (inner top half, 690 by 400)
```

**Which one.** Work out the play board both ways and take the larger; stacked on a tie or near tie:

- Stacked board: `Bs = min(min(W, COLUMN_MAX) - 7, H - 251)`, or 0 when `W < COLUMN_MIN`. 7 is the outer line (3) plus the shadow (4); 251 is the header row 48, `BAND_MIN` 48, the 7, `BOARD_GAP_MIN` 12 and the pad at its minimum, 3 keys of 40 and 2 gaps of 8, 136.
- Side by side board: `Bw = min(H - 7, W - 7 - SIDE_GAP - COLUMN_MIN, COLUMN_MAX - 7)`, that is `min(H - 7, W - 327, 593)`, or 0 when H is under the side column's minimum, 48 + 48 + 136 = 232.
- **Side by side when `Bw > Bs + 0.5`**, otherwise stacked. The 0.5 dp margin keeps rounding from picking side by side when the two boards are the same size (the tablet: both 593).
- **Too small** when `H < CONTENT_MIN_H` or `max(Bs, Bw) < BOARD_MIN`.

The breakpoints, in content box dp:

- Stacked works from 304 wide and 491 tall: a window of 320 by 507 plus its insets. 320 by 568 with a 32 dp status bar and a 24 dp gesture bar is inside that (H 496, board 245), so the Hard Stop 1 promise holds.
- Side by side works from 567 wide and 264 tall: a window of 583 by 280 plus its insets, board 240.
- Between them, side by side wins whenever `min(H - 7, W - 327) > min(min(W, 600) - 7, H - 251)`. Roughly: once the window is wider than about its height plus 76 dp, and H is under about 600.
- No hysteresis: Android split screen snaps to fixed ratios, so the shape does not wobble around a breakpoint.

**Layout constants.** `COLUMN_MIN`, `SIDE_MAX`, `SIDE_GAP`, `BOARD_MIN` and `CONTENT_MIN_H` are in the 4.6 table (Phase 6).

`LESSON_BOARD_FLOOR` (220) stays for the stacked lesson screen, under `BOARD_MIN` on purpose: a window that can play can always show a lesson, because the lesson card can scroll.

**The shared function.** `Layout.arrangement(content: Rect2, skin: GameSkin) -> int` (the content box; only its size is used) returns `Layout.Arrangement.STACKED`, `SIDE` or `TOO_SMALL` by the rule above, with `Layout.stacked_board(content, skin)` and `Layout.side_board(content, skin)` beside it (the skin gives the outer line, the shadow and `space_s`). `tools/design/layout_model.gd` holds the reference version of all three; the code must give the same answers on every window in the table below.

#### The play screen, side by side

- PlayArea lays out everything from the whole safe rect: the board at the left, the side column at the right, the two centered as a group when the content box is wider than they need. When the board's width limits it, the board is centered vertically in H.
- The side column's height is shared like the stacked one, with no board in it: start from the header row 48, `BAND_MIN` and the pad at `KEY_MIN`; the keys grow first, to `KEY_MAX`; then the band, to `BAND_MAX`; anything left is split above and below the side column.
- **Header row, mirrored:** Pause at the left, next to the board; time and score centered; Hint at the right end. Hint must never sit next to the board, where a slip from a cell would buy a hint (the reason Hint moved in Phase 2). Next to the board, Pause is harmless: a slip there only pauses. Faces, guards and sizes are those of 7.5.
- **Band, mirrored with the header row:** the coffee cup at the top of the band at the left end, right under Pause and next to the board (7.5); the level sticker at the right end, its right edge `space_s` in from the band's right end and its bottom `space_s` above the pad. Stacked, the two sit the other way round. A slip from the board onto the cup only pauses, as for Pause.
- **Hint panel and full board message:** they cover the side column's info zone (header row and band, down to `space_s` above the pad): the 7.6 rule in a different place, and the coffee cup hides while they show. They never cover a cell. The panel is the side column's width, and its text steps down by the 7.6 rule (`ui_fit.gd` measures every hint text on every window below; side by side the longest need 12 dp, as at 320 by 568).
- **Pad:** NumberPad does not change (with Show candidates off too, 7.5); it lays out in the side column's width with the 4.7 widths, including the `KEY_ASPECT_MAX` limit (never reached side by side: the side column is at most 360 and its keys at least 50.7 tall, so a key is at most 68 by 50.7, 1.34).
- Touch areas stay at least 48 by 48. The pad is never narrower than at 320 by 568.

#### The lesson player, side by side

- The board sits at the left like the play board. The side column holds the lesson card (there is no header row) and the pad.
- The card takes the height its text needs (4.8: the tallest of the step text and the wrong tap texts), up to H minus the pad at its minimum (136). If it does not fit, in this order: the text steps from 14 to 13 to 12 dp; the title line hides; the text scrolls in the card (4.8). The board does not change with the card, so the stacked rule "while the board is under 80 percent" does not apply here.
- The keys grow from what the card leaves. The praise card and NEXT cover the pad as on the stacked screen (7.13), growing upward over the lesson card when needed. The pulsing ring around a marked control follows the control.

#### Menus, lists, dialogs and overlays

Every screen reads the same arrangement. Stacked, every screen is as in section 7. Side by side:

- **Title screen:** as the main menu below, with its four tall buttons (264 dp, the main menu's stack) on the right. They fill the right half at the smallest height, so the small Buy me a coffee button moves to the bottom of the left half, under the hero; see 7.15.
- **Main menu:** two halves of the column `min(W, COLUMN_MAX)`, `space_xl` apart. Left: the wordmark at the top, the hero under it with `space_l` above and below, filling the height left (64 to 200, 7.1), and the small Buy me a coffee button at the bottom, centered under the hero. Right: the button stack (Continue, New puzzle and the two rows of two, 264 dp), centered vertically. Buy me a coffee moves to the left half for the title screen's reason: the stack fills the right half exactly at the smallest height, 264. At 264 the left half has 264 - 66 - 32 - 48 = 118 for the hero. At the inner top half the halves are 288 wide; the left has 352 - 66 - 32 - 48 = 206, so the hero is 200; the buttons take 264 of 352.
- **First launch offer:** the main menu's halves without Buy me a coffee, with the hero's gap `space_xl` as before. Right: the card and its two buttons, centered vertically.
- **Pause menu:** two halves the same way. Left: PAUSED, the level sticker and the paused time (about 118), centered, then the small Buy me a coffee button at the bottom of the group, under the time. Right: RESUME, SETTINGS, MENU and ABOUT (264, the main menu's height), centered; like the main menu's, they fill the right half at the smallest height, so Buy me a coffee moves left.
- **Completion:** two halves. Left: the starburst with SOLVED! and the level sticker, shrinking to the height. Right: the receipt, then PLAY AGAIN and MENU, then the small Buy me a coffee button, pinned at the bottom. When the receipt with both NEW BEST labels does not fit above the buttons, the receipt scrolls; the buttons and Buy me a coffee never move. Buy me a coffee stays in the right half here: the receipt scrolls, so the half always has room for it.
- **Lists** (level select, stats, settings, lessons list) **and the text screens** (Info, About): no change. One column `min(W, COLUMN_MAX)` wide, the title row fixed, the list scrolls (all six scroll).
- **Dialogs** (7.4, the Reset dialog of 7.11, the making a puzzle card of 7.14): no change in either arrangement; centered, at most 328 wide. A dialog card is never taller than the content box: if it would be, its text scrolls and its buttons stay in view. At the smallest supported height, 264, the tallest one (7.4: three lines of text and two 48 dp buttons) needs about 215.

#### Smaller than that: the too small message

When the window is too small, the game does not squeeze the board. At 344 by 430 the best board would be 131 dp, with cells of 14.6 dp and candidates under 4 dp: nobody can read that. Instead:

- A full screen layer over every screen, in `PAGE` (`page_bg`), takes every tap. Centered in the safe area: the hero (the app icon foreground) in a 64 dp box when the content box is at least 160 tall, hidden below that; under it, in `BODY`, centered and wrapped: "This window is too small. Make it bigger to play." (the lead-game-designer owns the exact words in the GDD). Nothing on it is tappable. Its colors are a pair the checker already holds (`text` on `page_bg`).
- On the play screen the timer stops at once and the pause menu opens under the layer, exactly as when the app loses focus (GDD 8). When the window grows back, the layer goes and the player is on the pause menu. A puzzle that is being made when the window shrinks opens paused, as for focus loss (Phase 6 fix).
- Android Back does what it does on the screen underneath, with one exception (GDD 8.1): in the pause menu under the layer, Back does nothing, so it cannot resume a puzzle the player cannot see.
- Layout underneath still runs, clamped so no size goes below zero; the layer covers it.

#### The windows, with the arithmetic

Fold5 density is 2.625 (the cover is 904 by 2316 px, the inner screen 1812 by 2176 px). A window gets the 32 dp status bar inset only when it touches the top of the screen, and the 24 dp gesture bar inset only when it touches the bottom; the taskbar row assumes 48 at the bottom of the inner screen. W = width - 16; H = height - insets - 16. Candidates in dp at 2.625. Numbers from `check_samples.gd`.

| Window | W by H | Bs (stacked) | Bw (side by side) | Result | Board, cell, candidates | Column, keys, info zone |
| --- | --- | --- | --- | --- | --- | --- |
| Cover, 344 by 882 | 328 by 810 | min(321, 810 - 251 = 559) = **321** | min(803, 328 - 327 = 1) = 1 | Stacked | 321 width-bound, 35.7, 11.0 dp | column 328; keys 57 by 64; info zone 160, gap 40, 37 spare above and below |
| Inner, 690 by 829 | 674 by 757 | min(600 - 7 = 593, 757 - 251 = 506) = **506** | min(750, 674 - 327 = 347) = 347 | Stacked | 506 height-bound, 56.2, 18.7 dp | column 600; keys 64 by 40 (were 133 by 40), pad 344 wide centered, right column 116; info zone 96 |
| Inner, taskbar shown | 674 by 733 | **482** | 347 | Stacked | 482, 53.6, 17.5 dp | as above: keys 64 by 40, pad 344 |
| Inner left or right half, 345 by 829 | 329 by 757 | min(322, 506) = **322** | min(750, 2) = 2 | Stacked | 322 width-bound, 35.8, 11.0 dp | column 329; keys 58 by 64; info zone 152 |
| Inner top half, 690 by 400 (status bar) | 674 by 352 | min(593, 352 - 251 = 101) = 101 | min(345, 347) = **345** | Side by side | 345 height-bound, 38.3, 11.8 dp | side column 674 - 352 - 16 = 306; keys 50 by 64; info zone 144 (hint panel 136) |
| Inner bottom half, 690 by 400 (gesture bar) | 674 by 360 | 109 | min(353, 347) = **347** | Side by side | 347 width-bound, 38.6, 12.2 dp | side column 304; keys 49 by 64; info zone 152; board centered, 3 above and below |
| Cover top half, 344 by 430 | 328 by 382 | 131 | 1 | **Too small** | | message |
| Cover bottom half, 344 by 430 | 328 by 390 | 139 | 1 | **Too small** | | message |
| Inner two thirds wide, 460 by 829 | 444 by 757 | **437** | 117 | Stacked | 437, 48.6, 15.6 dp | |
| Inner one third wide, 230 by 829 | 214 by 757 | 0 (under 304 wide) | 0 | **Too small** | | message |
| Inner top two thirds, 690 by 553 | 674 by 505 | 254 | **347** | Side by side | 347 width-bound, 38.6, 12.2 dp | side column 304; info zone 160 |
| Inner bottom third, 690 by 276 | 674 by 236 | 0 | 229 | **Too small** (H under 264) | | message |
| Cover top two thirds, 344 by 588 | 328 by 540 | **289** | 1 | Stacked | 289 height-bound, 32.1, 9.5 dp | |
| QA L6 window, 700 by 420, no insets | 684 by 404 | 153 | **357** | Side by side | 357, 39.7, 12.6 dp | the board there is about 160 today (QA L6) |

The lesson screen on the same windows: the cover and the inner halves keep the full board, 14 dp text and the title; the full inner screen gets a 448 dp board with 12 dp text (424 with the taskbar); the inner top half, side by side, a 345 dp board with 13 dp text and the title; the cover top two thirds a 224 dp board, 12 dp text, no title line, all text showing.

**Readability.** The judgment stays at 360 dp wide (3.4) and does not move. On the windows Bart uses: 11.0 dp candidates on the cover screen and on an inner half (exactly the 11 dp floor, at 344 and 345 dp wide), 11.8 to 12.6 dp side by side on the inner screen, and 18.7 dp on the full inner screen. The smallest supported boards (240 dp, about 7.6 dp candidates) are like 320 by 568: they fit and work, and are not judged.

Picture: [design/window-shapes.png](design/window-shapes.png), drawn by `tools/design/window_fit.gd` from the model. The faces are drawn at their real sizes, the digit keys in their Cross Out look with the fixed corner stripe; digits and labels are left out.

## 5. Theme styles

`ThemeFactory` exposes one type variation per row as a constant (ARCHITECTURE section 7). Screens set `theme_type_variation` and never set colors, sizes or fonts. Names are final: the constant, and the variation name in quotes.

Text (base `Label`):

| Constant | Variation | Look |
| --- | --- | --- |
| `DISPLAY` | "Display" | display role, `text` |
| `DISPLAY_ACCENT` | "DisplayAccent" | display role, `text_accent` (the final score) |
| `TITLE` | "Title" | title role, `text` |
| `HEADING` | "Heading" | heading role, `text` |
| `BODY` | "Body" | body role, `text` |
| `BODY_SMALL` | "BodySmall" | body_small role, `text` |
| `BODY_MUTED` | "BodyMuted" | body_small role, `text_muted` |
| `BODY_SMALL_12` | "BodySmall12" | body_small_12 role, `text` (step down, 3.2) |
| `BODY_SMALL_11` | "BodySmall11" | body_small_11 role, `text` (last step down of the hint text, 3.2) |
| `CAPTION` | "Caption" | caption role, `text_muted` |
| `VALUE` | "Value" | value role, `text` |
| `HUD_CAPTION` | "HudCaption" | pad_caption role (trimmed, 3.6), `hud_label` |
| `HUD_VALUE` | "HudValue" | hud_value role (trimmed, 3.6), `hud_text` |
| `SCORE_CAPTION` | "ScoreCaption" | pad_caption role, `hud_score_text` |
| `SCORE_VALUE` | "ScoreValue" | hud_value role, `hud_score_text` |
| `STICKER_LABEL` | "StickerLabel" | button role, `sticker_text` |
| `CELEBRATE_LABEL` | "CelebrateLabel" | caption role, `celebrate_text` (NEW BEST labels, the lesson NOT QUITE tag) |
| `CELEBRATE_DISPLAY` | "CelebrateDisplay" | display role, `celebrate_text` (SOLVED!, the SUDOKU wordmark) |
| `HINT_TAG_LABEL` | "HintTagLabel" | caption role, `hint_tag_text` |
| `PRIMARY_LABEL` | "PrimaryLabel" | button role, `button_primary_text`: a label inside a primary button (the first line of Continue, 7.1) |
| `PRIMARY_CAPTION` | "PrimaryCaption" | caption role, `button_primary_text`: a caption line inside a primary button (the level and time on Continue, 7.1) |
| `CELEBRATE_STICKER_LABEL` | "CelebrateStickerLabel" | button role, `celebrate_text` (version 1.1, 11.12: the daily level sticker, "And 2 more") |

Panels (base `PanelContainer`, except `PAGE` and `SCRIM`, base `Panel`):

| Constant | Variation | Look |
| --- | --- | --- |
| `PAGE` | "Page" | `page_bg`, no outline, no shadow |
| `SCRIM` | "Scrim" | `scrim` |
| `CARD` | "Card" | `surface_bg`, outline, shadow, `radius_card`, padding `space_m` |
| `DIALOG` | "Dialog" | as `CARD`, padding `space_l` |
| `HINT_PANEL` | "HintPanel" | as `CARD`, padding `space_xs` at the top and bottom, `space_m` at the sides (3.6) |
| `LESSON_CARD` | "LessonCard" | as `CARD` |
| `BOARD_MESSAGE` | "BoardMessage" | as `HINT_PANEL`, with a bar in `conflict_mark` along its left inside edge, `conflict_bar_w` wide (the full board message) |
| `HUD_TIME` | "HudTime" | `hud_bg`, outline, shadow, `radius_control`, padding `space_s` at the sides and 2 dp at the top and bottom (3.6) |
| `HUD_SCORE` | "HudScore" | `hud_score_bg`, outline, shadow, `radius_control`, padding as `HUD_TIME` |
| `STICKER` | "Sticker" | `sticker_bg`, outline, shadow, `radius_control`, padding `space_s` by `space_xs` |
| `CELEBRATE_STICKER` | "CelebrateSticker" | as `STICKER` in `celebrate_bg` |
| `HINT_TAG` | "HintTag" | `hint_tag_bg`, no outline, no shadow, `radius_control`, padding `space_s` by 2 dp |
| `CALENDAR_CARD` | "CalendarCard" | as `CARD`, padding 2 dp at the sides and `space_m` at the top and bottom (version 1.1, 11.12) |

Controls:

| Constant | Variation | Base | Look |
| --- | --- | --- | --- |
| `BUTTON_PRIMARY` | "ButtonPrimary" | Button | `button_primary_bg` and `button_primary_text`, button role, all states of 4.2 |
| `BUTTON_SECONDARY` | "ButtonSecondary" | Button | `button_bg` and `button_text` |
| `BUTTON_DANGER` | "ButtonDanger" | Button | `button_danger_bg` and `button_danger_text` |
| `HINT_BUTTON` | "HintButton" | Button | as `BUTTON_PRIMARY`; holds the hint icon (20 dp, at the left) and two caption role lines, HINT and the cost, all in `button_primary_text`; padding 2 dp on every side, `h_separation` `space_xs` (3.6) |
| `ICON_BUTTON` | "IconButton" | Button | as `BUTTON_SECONDARY`, a `Layout.ICON_FACE` (40 dp) square face, a 24 dp icon |
| `PAD_KEY_PLACE` | "PadKeyPlace" | Button | `pad_key_place_bg` and `pad_key_place_text`, `radius_control`, pad_digit role with its trimmed line box (3.5), padding `space_xs` |
| `PAD_KEY_CROSS` | "PadKeyCross" | Button | `pad_key_cross_bg` and `pad_key_cross_text`, and a stripe in `pad_key_cross_mark` across the top right corner, from 10 to 20 dp from the corner along the top edge and down the right edge, drawn inside the outline. A fixed size on every key, never a share of the face (Phase 6 fix: as a share it became a long band on wide keys). It stays at least 4.9 dp clear of the digit's ink on the smallest key, 49.3 by 40 (`layout_model.gd` checks 2 dp on every window) |
| `PAD_ACTION` | "PadAction" | Button | as `BUTTON_SECONDARY`; the icon over a caption in the pad_caption role (Undo, Erase); padding `space_xs` at the sides and 2 dp at the top and bottom; `icon_max_width` 20 and the icon fitted to the face (`expand_icon`, set by the pad), so it is 20 dp at most (3.5) |
| `MODE_BUTTON` | "ModeButton" | Button (toggle) | normal: `mode_toggle_bg` and `mode_toggle_text`, raised; pressed: `mode_toggle_active_bg` and `mode_toggle_active_text`, sunk; icon and label on one line, the label in the mode role; padding `space_xs` on every side, `h_separation` `space_s` (3.5) |
| `LIST_BUTTON` | "ListButton" | Button | as `BUTTON_SECONDARY`, content left aligned, padding `space_m` (level select and lesson rows) |
| `SKIN_OPTION` | "SkinOption" | Button (toggle) | a card that sinks when selected and shows the check icon in a `sticker_bg` badge |
| `SWITCH` | "Switch" | CheckButton | track `radius_control`, 44 by 26 dp, `switch_off_bg` or `switch_on_bg` with the outline; a 20 dp square knob in `switch_knob` with the outline, left when off and right when on; an OFF or ON caption beside it. Drawn in code, no textures |
| `RULE` | "Rule" | HSeparator | `outline`, `outline_w` |
| `STAT_BAR` | "StatBar" | ProgressBar | track `surface_alt_bg` with the outline, fill `chart_bar`, 16 dp tall, `radius_control` |
| `TAB_BUTTON` | "TabButton" | Button (toggle) | version 1.1 (11.12): as `MODE_BUTTON` with the button role label; the active tab is sunk |
| `BUTTON_HALF` | "ButtonHalf" | Button | version 1.1 (11.12): as `BUTTON_SECONDARY` with side padding `space_s`; the main menu's half width rows |
| `BUTTON_HALF_PRIMARY` | "ButtonHalfPrimary" | Button | version 1.1 (11.12): as `BUTTON_PRIMARY` with side padding `space_s` |
| `DAY_BUTTON` | "DayButton" | Button (toggle) | version 1.1 (11.12): a Daily calendar cell; flat, 1 dp lines, selected is inverted, future is hatched |
| `DAY_BUTTON_DONE` | "DayButtonDone" | Button (toggle) | version 1.1: as `DAY_BUTTON` on `sticker_bg` |
| `DAY_BUTTON_ALL` | "DayButtonAll" | Button (toggle) | version 1.1: as `DAY_BUTTON` on `celebrate_bg` |
| `BADGE_BUTTON` | "BadgeButton" | Button | version 1.1 (11.12): a flat trophy cell; pressed shows a `surface_alt_bg` face |
| `PAD_KEY_PLACE_DONE` | "PadKeyPlaceDone" | Button | version 1.1 (11.7, 11.12): a Place key whose digit is all placed: `pad_done_bg` and `pad_done_text`, still raised and tappable |
| `PAD_KEY_CROSS_DONE` | "PadKeyCrossDone" | Button | version 1.1: as `PAD_KEY_CROSS` (stripe kept) on `pad_done_bg` with `pad_done_text` |

## 6. Motion

Motion is quick and never blocks input:

- The game state changes the moment the input arrives; animations only show it. The click plays at once.
- A new input finishes any running animation on the same thing at once and starts its own. Input is never queued behind an animation, and no control waits for one before it accepts taps.
- No single animation runs longer than 400 ms, except the completion score count (600 ms), the confetti burst (2200 ms, once, 11.6) and two loops: the lesson mark pulse and the rocking hero while a puzzle is made (7.14). The group flash (11.8) is 392 ms from the input.
- Board effects run through `CellEffect` and `BoardPainter.draw_effects` on a layer above the board, so the board itself does not redraw every frame.
- Undo plays the effect of the reverse action (undoing a placement plays ERASE).
- Selection, highlights, hint cross chips, the selection frame's mode, conflicts and Auto Cross marks change instantly, with no animation.
- Show candidates off (2.10): effects draw no ring. `PLACE` and `ERASE` play on the digit only, with no ring fade; `CROSS` and `RESTORE` (only reachable through Undo while hidden) draw nothing. Turning the switch on or off changes the board and the pad instantly; the change happens in Settings, so the player sees the result on returning.

`Motion` holds these as constants. Times in ms; transition and ease are Godot `Tween` names.

| Constant | Time | Transition, ease | What moves |
| --- | --- | --- | --- |
| `PRESS_DOWN` | 60 | QUAD, OUT | Face into its shadow on touch down |
| `PRESS_UP` | 140 | BACK, OUT | Face springs back on release |
| `PLACE` | 140 | BACK, OUT | Placed digit scales from 0.6 to 1 and fades in; the ring fades out over the first 80 ms |
| `ERASE` | 100 | QUAD, IN | Digit scales to 0.8 and fades out; the ring fades in over 120 ms from the start |
| `CROSS` | 100 | QUAD, OUT | Hand X scales from 1.3 to 1 around the slot center and fades in; the digit turns gray at once |
| `RESTORE` | 80 | QUAD, IN | Hand X scales to 0.8 and fades out; the digit turns open at once |
| `COMPLETE_WAVE` | 180 | SINE, IN_OUT | Each digit scales to 1.08 and back |
| `COMPLETE_STAGGER` | 12 | | Delay per step of row plus column, from the top left (the wave ends after 372 ms) |
| `MODE_SWITCH` | 120 | QUAD, OUT | Pad keys cross-fade between their Place and Cross Out looks; the corner stripe slides in from the corner |
| `SCORE_CHANGE` | 300 | CUBIC, OUT | The score value counts down to its new value after a hint, and its block does a press |
| `PANEL_IN` | 200 | QUART, OUT | Hint panel and full board message slide down from above the info zone and fade in |
| `PANEL_OUT` | 140 | QUART, IN | Reverse |
| `MARK_POP` | 160 | BACK, OUT | Hint brackets and ticks scale from 1.4 to 1 around their cell as the panel opens |
| `DIALOG_IN` | 180 | BACK, OUT | Dialog card scales from 0.9 to 1 and fades in; the scrim fades in over 150 ms (`Motion.appear`) |
| `DIALOG_OUT` | 120 | QUAD, IN | Reverse (`Motion.disappear`) |
| `SCREEN_IN` | 200 | QUART, OUT | New screen slides 24 dp from the side it comes from and fades in; input goes to it at once |
| `SCREEN_OUT` | 120 | QUAD, IN | Old screen fades out, at the same time |
| `PAUSE_IN` | 150 | QUAD, OUT | Pause menu fades in. The board is hidden on the frame of the tap, not faded |
| `PAUSE_OUT` | 120 | QUAD, IN | Pause menu fades out on Resume; the board is already showing under it |
| `BURST_IN` | 320 | BACK, OUT | Starburst scales from 0.6 to 1 and turns from -15 to 0 degrees |
| `SOLVED_IN` | 220 | BACK, OUT | SOLVED! sticker slams in, scaling from 1.6 to 1 |
| `SOLVED_WOBBLE` | 360 | SINE, OUT | Then it rocks 3 degrees either side of its tilt, twice, settling |
| `RECEIPT_STAGGER` | 50 | QUART, OUT | Receipt rows slide up 8 dp and fade in, 50 ms apart, 200 ms each |
| `SCORE_COUNT` | 600 | QUART, OUT | The final score counts up from 0 |
| `NEW_BEST_IN` | 200 | BACK, OUT | NEW BEST labels pop from 0.4 to 1 when the count ends |
| `LESSON_SHAKE` | 240 | SINE, IN_OUT | Lesson card shakes 4 dp left and right, three times, after a wrong tap |
| `PRAISE_IN` | 200 | QUART, OUT | Praise card and Next button slide up 16 dp and fade in over the controls |
| `LESSON_PULSE` | 1200 | SINE, IN_OUT | Ring around a lesson marked control fades from full to 35 percent and back, looping until the step is done |
| `MAKING_DELAY` | 300 | | Wait before the making a puzzle card shows; a puzzle made sooner shows no card at all (7.14) |
| `MAKING_MIN` | 400 | | Once the card shows, it stays at least this long, so it never blinks (7.14) |
| `MAKING_LOOP` | 900 | SINE, IN_OUT | The hero on the making a puzzle card rocks from 4 degrees counterclockwise to 4 clockwise and back, looping while the card shows (7.14) |
| `GROUP_FLASH` | 140 | SINE, IN_OUT | Version 1.1 (11.8): one cell of a completed group inverts to ink and back |
| `GROUP_STAGGER` | 14 | | Version 1.1: delay per step along the group, after `PLACE` |
| `TROPHY_IN` | 200 | BACK, OUT | Version 1.1 (11.6): a new trophy sticker slams in from 1.5 to 1 |
| `TROPHY_STAGGER` | 120 | | Version 1.1: delay between trophy stickers |
| `CONFETTI` | 2200 | | Version 1.1 (11.6): the whole confetti burst, once |

The completion screen's buttons work from its first frame, whatever is still moving.

## 7. Screens and overlays

Sketches are at 360 by 800 dp, the judged screen, with a 32 dp notch inset and a 24 dp gesture bar. Numbers are dp. The page is `page_bg` everywhere.

### 7.1 Main menu

```
┌──────────────────────────────────────┐ safe top + 8
│                                      │
│         ╔══════════════╗             │ SUDOKU: CELEBRATE_STICKER +
│         ║   SUDOKU     ║             │ CELEBRATE_DISPLAY, tilted
│         ╚══════════════╝             │ sticker_tilt, centered
│                                      │ 16 (space_l)
│            ┌────────┐                │ hero: the app icon foreground
│            │  icon  │                │ (app_icon.gd draw_foreground),
│            └────────┘                │ 64 to 200 square
│                                      │ 16 (space_l)
│ [ CONTINUE                         ] │ BUTTON_PRIMARY, 56: PRIMARY_LABEL
│ [ MEDIUM, 12:48                    ] │ over PRIMARY_CAPTION
│ [ NEW PUZZLE     ] [ DAILY         ] │ row of two, 56, 12 apart (11.2)
│ [ LESSONS        ] [ SCORES        ] │ row of two, 56
│ [ SETTINGS       ] [ ABOUT         ] │ row of two, 56
│                                      │ 8 between faces
│         [ BUY ME A COFFEE ]          │ UiKit.coffee_button: 40 face,
└──────────────────────────────────────┘ 48 touch; safe bottom - 8
```

- **Wordmark.** One word, SUDOKU, on one sticker: a `CELEBRATE_STICKER` panel (pink `celebrate_bg`, outline, hard shadow, `radius_control`) holding a `CELEBRATE_DISPLAY` label (display role, capitals, `celebrate_text`), tilted counterclockwise by `sticker_tilt` and centered in the column. The source string is "Sudoku"; the display role sets it in capitals. Its face is about 184 by 52 dp (the word about 168 dp wide at 44 dp, plus the sticker padding); with the tilt and the shadow it takes about 66 dp of height. It reuses the SOLVED! look, so its contrast is already checked (`celebrate_text` on `celebrate_bg`, both skins). It is not tappable.
- **Hero.** The app icon's foreground, Ring (section 9), drawn in code by `app_icon.gd` `draw_foreground`: the white cell sticker with its ink outline and hard shadow, the nine Heavy candidates and the two magenta X, straight on the lemon page. It reads at both ends of its range: at 64 dp the candidates are about 11 dp Heavy, larger than on the board; at 200 dp they are about 34 dp. Checked on `build/icon_options/ring-final-sheet.png` (last row). The hero is a square box, centered. The foreground's art sits inside the 66 dp safe zone of a 108 dp layer, so the painter passes `draw_foreground` a rect 108/66 times the box side, centered on the box; the art then fills the box. No background layer and no tile: the art sits straight on `page_bg`. It is not tappable.
- **Version 1.1 (11.2):** the rows are now Continue; New puzzle and Daily; Lessons and Scores; Settings and About. Stats became Scores (11.3). The rest of this section, the heights and the arithmetic, is unchanged: still 4 rows of 56. The paragraph below is the 1.0 text, kept for the reasons it gives.
- **The buttons** (Bart, 2026-10-22, GDD 15.1 and 15.7) sit at the bottom, `space_m` (12) apart, all `BUTTON_TALL` (56) faces: CONTINUE and NEW PUZZLE full width, then LESSONS and STATS as one row of two, then SETTINGS and ABOUT as a second row of two. In a row the two faces share the width equally, 12 apart. Reading order, left to right and top to bottom, is Continue, New puzzle, Lessons, Stats, Settings, About, then Buy me a coffee. 4 rows of 56, 3 gaps of 12 and the 4 dp shadow: 264 dp, as before. Why rows of two: a fifth full width row has no height in the right half of the smallest side by side window, and a row of three does not fit its width.
- **ABOUT** (`BUTTON_SECONDARY`, source string "About") opens the About screen (7.17); Back there returns here. It does nothing while a puzzle is being made.
- **Buy me a coffee** comes last: `UiKit.coffee_button()`, the title screen's small button (7.15: `BUTTON_SECONDARY`, a 40 dp face only as wide as its label in a 48 dp touch area), centered under the stack, its touch area right under the stack's 4 dp shadow room, so 8 dp between ABOUT's face and its face. Less prominent by size alone. It does nothing while a puzzle is being made. Side by side it moves to the bottom of the left half (4.11).
- The wordmark sits at the top. The hero takes the height between it and the buttons less a `space_l` (16 dp) gap above and below it, clamped to 64 to 200 dp, and is centered in that space when it stops at 200. (Before 2026-10-22 the gap was `space_xl`; it is `space_l` now, as on the title screen, to make room for Buy me a coffee. The first launch offer keeps `space_xl`.)
- **Continue** has two lines in two styles, set with variations only. The `BUTTON_PRIMARY` button has no text of its own. It holds a centered `VBoxContainer` (separation 0, mouse filter ignore) with two centered labels: CONTINUE in `PRIMARY_LABEL` (button role) and the level and time, "MEDIUM, 12:48", in `PRIMARY_CAPTION` (caption role); both in `button_primary_text`, a pair the checker already holds at 4.5:1. The box fills the button's content rect (the normal style's content margins), and it follows the face when the button sinks: on every draw of the button, move the box by the current style's `PopBox.face_rect(Rect2()).position` (the style for `get_draw_mode()`, which includes the press copy `Motion.press` puts on). Height: margins (2 + 8) x 2 = 20, plus 20 and 14 for the two lines, 54 of the 56 dp face. Before, both lines in the button role needed 57.
- With no puzzle in progress there is no CONTINUE, and NEW PUZZLE becomes primary (in 1.1 the left half of its row, 11.2).
- Heights: the stack 264 plus the 48 dp coffee touch area, 312, exactly the title screen's (7.15).
- At 360 by 800 (32 dp notch, 24 dp gesture bar): 744 safe, 728 inside the margins; 728 minus 66, 312 and 32 leaves 318, so the hero is 200 dp.
- At 320 by 568 with the same insets: 512 safe, 496 inside the margins; 496 minus 66, 312 and 32 leaves 86, so the hero is 86 dp, or 154 dp with no CONTINUE row (one row and one gap fewer). Everything fits.
- The smallest stacked window (content box 491, 4.11): 491 minus 66, 312 and 32 leaves 81, above the 64 dp minimum. With `space_xl` it would be 65, which is why the gap changed.
- Screenshots (2026-10-22, not committed): `build/ui/coffee2/360x800-light-main_menu.png`, `320x568-dark-main_menu.png`, `690x400-light-main_menu.png`.

### 7.2 First launch lesson offer

A full screen before the main menu (GDD 15.3). The SUDOKU wordmark and the hero as on the main menu (the hero's gap stays `space_xl` here); below them a `CARD` with the GDD text in body ("New to Sudoku? Lesson 1 shows you how to play.") and two full width buttons, 12 dp apart: START LESSON (`BUTTON_PRIMARY`) and SKIP (`BUTTON_SECONDARY`). The hero takes the height left between the wordmark and the card, less a 24 dp gap above and below, clamped to 64 to 200 dp; at 320 by 568 it may stop at 64 when the card text wraps to three lines, and it never pushes the buttons out of the safe area.

### 7.3 Level select

```
│ [<]  NEW PUZZLE                      │ title row 48
│                                      │
│ [ BEGINNER                  ■□□□□ ] │ LIST_BUTTON, 64, gaps 12
│ [ 100 POINTS                       ] │ caption under the name
│ [ EASY                      ■■□□□ ] │
│ [ MEDIUM                    ■■■□□ ] │
│ [ HARD                      ■■■■□ ] │
│ [ EXPERT                    ■■■■■ ] │
```

- Each row: the level name in heading style, its points in caption style under it ("400 POINTS"), and five 10 dp square pips on the right, filled in `chart_bar` up to the level and empty in `surface_alt_bg`, all outlined. The pips show the order without color.
- All five levels are open. Height: 48 + 8 + 5 rows of 64 + 4 gaps of 12 = 424, which fits 320 by 568.

### 7.4 New puzzle confirm dialog

Over the level select, behind a `SCRIM`. A `DIALOG` card, centered, 328 dp wide at most: the GDD 15.2 text in body ("You have a Medium puzzle in progress. Start a new Hard puzzle? The current one will count as started, not completed."), then two full width buttons, 48 dp faces, 12 dp apart: KEEP PLAYING (`BUTTON_SECONDARY`) on top, START NEW (`BUTTON_DANGER`) below. Back and a tap on the scrim mean Keep playing.

### 7.5 Play screen

```
┌────────────────────────────────────────┐ y 40 (safe top 32 + 8)
│ [ HINT ]  [ TIME   ][ SCORE ]    [ II ] │ header row 48: faces 40, shadows 4
│ [ -80  ]  [ 12:48  ][ 320   ]           │
│                                  [cup ] │ band: coffee cup right under Pause
│  (MEDIUM)                               │ level sticker, 8 above the board
├─────────────────────────────────────────┤ info zone 130 from y 40
│                                         │
│              board 337                  │ cells 37.4, candidates 11.5
│                                         │
└─────────────────────────────────────────┘ + outer line and 4 shadow
                 gap 40
 [ 1 ][ 2 ][ 3 ]    20    [ PLACE      ]   keys 63 by 64, gaps 8
 [ 4 ][ 5 ][ 6 ]          [ CROSS OUT  ]   right column 116
 [ 7 ][ 8 ][ 9 ]          [UNDO][ERASE ]   54 each
                                           bottom: safe bottom 24 + 8
```

Header row (the HUD), left to right:

- **Hint** (`HINT_BUTTON`): a 64 by 40 face with the hint icon, a HINT caption and the cost under it as "−80" (a real minus sign, U+2212, which the font has). At the top left, the corner farthest from the pad, at least 48 dp above the board (the band) and the whole header away from Pause. The band and the gaps around Hint hold nothing tappable, so a slip toward the board lands on nothing. Disabled when GDD 10.4 says (4.2).
- **Time** (`HUD_TIME`): TIME caption over the value, a 40 dp tall face (`Layout.ICON_FACE`) with the two lines centered in it, at least 80 wide, growing to fit 9:59:59.
- **Score** (`HUD_SCORE`): SCORE caption over the value, the same 40 dp face, at least 60 wide. Time and score are centered between Hint and Pause, at least 12 from each.
- The row is `HEADER_ROW` (48) tall at every screen size; nothing in it may make it taller (3.6).
- **Pause** (`ICON_BUTTON`): at the top right, with the coffee cup under it in the band.

The band below the header row (Bart, 2026-10-22, GDD 15.7) holds two things, at its two ends:

- **The coffee cup** (`UiKit.icon_button(Icons.COFFEE)`, `ICON_BUTTON`): a 40 dp face with the 24 dp `COFFEE` icon (4.1) in a 48 dp touch area, the size and touch area of Pause. Its touch area sits at the top of the band, right under Pause's: at the right end stacked, at the left end, next to the board, side by side (4.11). Its face lines up with Pause's face. It first does what Pause does, then opens the browser (GDD 15.7); it does nothing while a puzzle is being made. At the smallest band, `BAND_MIN` (48), its touch area fills the band's height, so its face's bottom is 4 dp above the board's outer line; a slip from a top right cell onto it only pauses, as Pause would. Why the band and not the header row: the header row has no room for a fifth 48 dp control at 304 dp (Hint, time, score, cup and Pause would need 357).
- **The level name** on a `STICKER`, tilted, its bottom `space_s` (8) above the board, at the other end: stacked, `space_s` in from the band's left end; side by side, `space_s` in from the band's right end, so its bottom is 8 dp above the pad (4.11). It is not tappable.

The cup shows exactly when Pause does: it hides while the hint panel (7.6) or the full board message (7.7) shows, even where a short panel would leave part of the band uncovered, and the too small layer covers it with everything else (4.11). Show candidates and Auto Cross do not change it. The lesson player has no header row and no cup (7.13). Colors: `button_text` on `button_bg`, as Pause.

The pad:

- Digits 1 to 9 in a 3 by 3 block, in the phone's order (1 2 3 on top). `PAD_KEY_PLACE` in Place mode, `PAD_KEY_CROSS` in Cross Out mode: white keys against ink keys with a pink corner stripe, so the pad shows the mode by fill and by the stripe.
- The right column, `group_gap` (20) from the digits: PLACE and CROSS OUT as two `MODE_BUTTON`s, each with its icon (pencil, crossed box) and label, the active one sunk and inverted; under them UNDO and ERASE as two `PAD_ACTION`s side by side, icon over caption. The columns line up with the digit rows.
- The 20 dp gap leaves 12 dp between touch areas, with nothing tappable in it, between every digit and Undo, Erase or the mode buttons.

**The pad with Show candidates off** (`NumberPad.set_mode_visible(false)`, 2.10). PLACE and CROSS OUT hide, and UNDO and ERASE take the whole right column, one over the other:

```
 [ 1 ][ 2 ][ 3 ]    20    [            ]
 [ 4 ][ 5 ][ 6 ]          [ (i) UNDO    ]   right column 116, two faces
 [ 7 ][ 8 ][ 9 ]          [            ]   each 1.5 keys + 4 tall,
                          [ (i) ERASE   ]   gap 8 between them
                          [            ]
```

- **Nothing else moves.** The pad's rect, the digit block, `group_gap`, the right column's x and width (`ACTION_RATIO`, `ACTION_MIN`, `ACTION_MAX`) and the narrowed pad of `KEY_ASPECT_MAX` are exactly as with the mode buttons shown. So PlayArea's height sharing (4.7), the arrangement rule and every breakpoint of 4.11, and the board size do not change with the setting.
- **The faces.** With `k` the digit key face height and `space_s` the gap: UNDO at the top of the right column and ERASE at the bottom, each the right column's full width and `1.5 k + 0.5 space_s` tall, `space_s` apart, so together they span the three key rows exactly (`3 k + 2 space_s`). The top of UNDO lines up with the top of the 1 2 3 row and the bottom of ERASE with the bottom of the 7 8 9 row. Undo above Erase keeps the reading order of the side by side pair (Undo left, Erase right).
- **Their content.** The same `PAD_ACTION` variation, states and disabled hatch (Undo stays disabled when GDD 7.2 says). On these wide faces the icon sits to the left of the caption on one line, as on the mode buttons (`vertical_icon_alignment` center and `icon_alignment` left, the Button defaults the mode buttons use), instead of over it. With the icon over the caption a face this tall would leave a large empty band between the two. No new theme style: `PAD_ACTION` already has `h_separation` `space_xs` and `icon_max_width` 20, and with `expand_icon` on the icon fits the face height, so it draws at 20 dp.
- **Touch areas** are the faces grown by half the key gap, as for every key (4.4). The hidden mode buttons have no touch area; a tap where they were lands on UNDO or ERASE, which now cover that space. `control_rect_global(&"mode")` returns an empty Rect2 while hidden; lessons never hide the mode buttons, so no pointer needs it.
- **Digit keys** always show the `PAD_KEY_PLACE` look, since the session stays in Place mode.

Why this one. Leaving the two mode slots empty would put a 116 by 136 dp hole next to the digits, which reads as something failed to load. Making the digit keys wider would change the pad's proportions and the `KEY_ASPECT_MAX` rule for a setting. Two equal faces filling the column keep the pad's outline and rhythm, look deliberate, make Undo and Erase bigger targets, and need the least code: the same two buttons with new rects and one icon alignment.

The arithmetic (margins are the outline 2 plus the `PAD_ACTION` padding, `space_xs` at the sides and 2 dp at the top and bottom; caption widths from 3.5):

| Screen | Key face k | UNDO and ERASE face | Needs (width by height) |
| --- | --- | --- | --- |
| 320 by 568 | 40 | 116 by 64 | (2 + 4) x 2 + icon 20 + `space_xs` 4 + ERASE 35 = 71; (2 + 2) x 2 + the larger of icon 20 and caption 10 = 28. 71 by 28 |
| 360 by 640 | 40 | 116 by 64 | 71 by 28 |
| 360 by 800 (judged) | 64 | 116 by 100 | 71 by 28 |
| 411 by 914 | 64 | 133.3 by 100 | 71 by 28 |
| 1024 by 1366 tablet | 64 | 160 by 100 | 71 by 28 |
| Side by side, inner bottom half (4.11) | 64 | 116 by 100 | 71 by 28 |

The smallest face, 116 by 64 at 320 by 568, leaves 45 dp of width and 36 of height to spare, and its touch area is 124 by 72, well over `TOUCH_MIN`. Side by side the pad is the same NumberPad in the side column, so the same rule applies; the side column's keys are at least 49 dp wide and 40 to 64 tall, so the faces are at least 116 by 64 there too.

**Version 1.1 (11.7):** each digit key shows a small count of that digit still missing, top left, and a key whose digit is all placed shows a check and a quiet face but still works; the sticker of a daily puzzle reads "Daily: Medium" on a pink `CELEBRATE_STICKER` with a calendar icon. A placement that completes a row, column or box flashes it (11.8). With Show candidates off the pad and the counts follow the same rules.

When the puzzle completes, the board locks and the completion screen follows (6, `COMPLETE_WAVE`).

### 7.6 Hint panel

```
┌────────────────────────────────────────┐ covers the info zone,
│ [HIDDEN SINGLE] LESSON: HIDDEN SI…  (x) │ from y 40 to 8 above the board
│ In this box, 1 fits in only one         │ body_small, 3 lines at most;
│ cell. It goes here.                     │ close in its own column
└────────────────────────────────────────┘
├─────────────────────────────────────────┤ board: never covered
```

- A `HINT_PANEL` over the whole info zone, from the top of the header row to 8 dp above the board (the header row's rect joined with `band_rect_global()`), full column width: at least 88 dp tall (122 at 360 by 800). The band alone is too short for it at its minimum (48 dp). It covers the header row, never any cell, so it can never cover a target or reason cell.
- Two columns side by side (an `HBoxContainer`, separation 0). The left column fills the width: the top row, then 4 dp (`space_xs`), then the hint text. The right column is the close button alone: an `ICON_BUTTON` with a `Layout.CLOSE_FACE` (32 dp) face in its 48 by 48 touch area, at the top of the column (size flags shrink begin). Its touch area is the column's width, so the text never runs under it.
- Top row: the technique name in a `HINT_TAG`, then the lesson title in caption style when the GDD gives one ("LESSON: HIDDEN SINGLE"), cut with an ellipsis when it is too long. The row is as tall as the tag, 18 dp.
- Then the hint text in `BODY_SMALL`, three lines at most. Before it would need a fourth line, or would make the panel taller than the info zone, it steps down to `BODY_SMALL_12` and then `BODY_SMALL_11`, by changing the label's `theme_type_variation` (3.2). The rule: use the first of the three at which the text wraps to three lines or fewer at the column's width and the panel fits the info zone.
- Height at the smallest info zone, 88 dp (320 by 568 and 360 by 640): outline and padding (2 + 4) x 2 = 12, the top row 18, the gap 4, and three lines of 13 dp text 52, 86 in all. At 320 by 568 the longest texts need `BODY_SMALL_12` (three lines, 83 dp); everywhere else every hint text the game writes fits at 13 dp. `ui_fit.gd` checks every hint text template on all five screens. The 11 dp step is kept for safety; no text needs it today.
- Side by side (4.11) the info zone is at the top of the side column, so the panel is the side column's width (304 to 360) and sits beside the board, never over it.
- While it shows, the Hint button is covered (it is disabled anyway, GDD 10.2), as are the time, score and Pause, and the coffee cup in the band hides (7.5). The timer keeps running; Android Back still opens the pause menu.
- The board marks the targets and reasons (2.7) for as long as the panel shows. Motion: `PANEL_IN`, `MARK_POP`, `PANEL_OUT`.

### 7.7 Full board message

The GDD 6.3 text ("The board is full, but some digits clash. Fix the marked cells.") in a `BOARD_MESSAGE` panel in the same place and size as the hint panel, so it never covers a conflict cell; the coffee cup hides while it shows, as for the hint panel. No close button: it closes at the player's next action (GDD 6.3). The two never show together, because the placement that fills the board closes any hint first.

### 7.8 Pause menu

```
│                                        │
│                PAUSED                  │ DISPLAY
│               (MEDIUM)                 │ STICKER
│                 6:20                   │ VALUE; 12 apart
│                                        │ 24
│ [ >             RESUME               ] │ BUTTON_PRIMARY, 56, play icon
│ [ *            SETTINGS              ] │ BUTTON_SECONDARY, 56, settings icon
│ [               MENU                 ] │ BUTTON_SECONDARY, 56
│ [               ABOUT                ] │ BUTTON_SECONDARY, 56, gaps 12
│                                        │ 8 between faces
│          [ BUY ME A COFFEE ]           │ UiKit.coffee_button: 40 face, 48 touch
│                                        │
```

A full screen overlay in `PAGE` that covers everything, the board included (GDD 8). Centered in the safe area as one group: PAUSED in display style; the level `STICKER` and the paused time in value style under it, `space_m` apart; `space_xl` below them, full width buttons with 56 dp faces, 12 apart: RESUME (`BUTTON_PRIMARY`, with the play icon), SETTINGS (with the settings icon), MENU and ABOUT (`BUTTON_SECONDARY`); then the small Buy me a coffee button (`UiKit.coffee_button()`, 7.15), centered, its touch area right under ABOUT's 4 dp shadow room, 8 dp between the faces. Back resumes.

- **ABOUT** (Bart, 2026-10-22) opens the About screen over the paused puzzle; Back there returns here, still paused (GDD 15.7).
- **Buy me a coffee** opens the browser; the puzzle stays paused and coming back shows this menu. The play screen's coffee cup (7.5) also lands here: it pauses, then opens the browser.
- Neither does anything while a puzzle is being made.
- Heights: the four buttons are 264 with the shadow, plus 48 for Buy me a coffee. At 320 by 568 everything fits (`build/ui/coffee2/320x568-dark-pause.png`).
- Side by side (4.11): the info group and Buy me a coffee in the left half, the four buttons in the right.

### 7.9 Completion

```
│              ✶ starburst ✶             │ CARD colors, outline, shadow
│            ╔═══════════════╗           │
│            ║   SOLVED!     ║           │ CELEBRATE_STICKER, tilted 6 deg
│            ╚═══════════════╝           │
│                 (HARD)                 │ STICKER
│ ┌────────────────────────────────────┐ │ receipt: CARD
│ │ TIME                         22:30 │ │ caption left, value right
│ │ [NEW BEST TIME]                    │ │ only when it is a new best
│ │ POINTS AFTER HINTS             420 │ │
│ │ TIME BONUS                     175 │ │
│ │ ────────────────────────────────── │ │ RULE
│ │ SCORE                          595 │ │ title left, DISPLAY_ACCENT right
│ │ [NEW BEST SCORE]                   │ │
│ │ HINTS USED                       2 │ │
│ └────────────────────────────────────┘ │
│ [ PLAY AGAIN        ] [ MENU         ] │ PRIMARY and SECONDARY, 56
│                                        │ 8 between faces
│          [ BUY ME A COFFEE ]           │ UiKit.coffee_button: 40 face, 48 touch
```

- The NEW BEST labels are small `CELEBRATE_STICKER`s with `CELEBRATE_LABEL` text, "NEW BEST TIME" under the TIME caption and "NEW BEST SCORE" under the SCORE title, tilted like stickers. They show only when `CompletionResult` says so (GDD 12.1), and they are words, not color.
- **Version 1.1 (11.6):** the receipt gains Top 10 place, Daily puzzle and Daily streak rows, there are stickers for new trophies (three, then "And n more") and a confetti burst that never takes a tap.
- **Buy me a coffee** (Bart, 2026-10-22, GDD 15.7): the small button (`UiKit.coffee_button()`, 7.15) under PLAY AGAIN and MENU, centered. The buttons and Buy me a coffee are one block: its touch area sits right under the buttons' 4 dp shadow room, so there are 8 dp between their faces and its face, as on every screen with the small button. It works from the first frame like the others, and does nothing while a puzzle is being made (so after PLAY AGAIN it stays quiet). Coming back from the browser shows this screen as left.
- The starburst and SOLVED! take the height above the receipt, shrinking on short screens, but the starburst never gets shorter than the tilted SOLVED! sticker, so the level sticker always sits under SOLVED!, never over it. The buttons and Buy me a coffee keep their size.
- When a stacked window is too short for the stickers, the receipt, the buttons and Buy me a coffee, only the receipt gives: it scrolls in the height left, and the buttons stay put. This replaces the earlier rule that a stacked receipt never scrolls. With both NEW BEST labels (receipt 311 dp) it shows 223 dp at 320 by 507, 228 at 320 by 568, 272 at 344 by 588 and 308 at 360 by 640; every other window we design for shows it whole. Screenshot: `build/ui/coffee2/320x568-dark-completion.png`.

### 7.10 Stats

Version 1.1: this is the content of the Stats tab of the Scores screen (11.3), under its title row and tab row; it has no title row of its own. Everything below holds.

```
│ [<]  STATS                             │ title row
│ ┌────────────────────────────────────┐ │ one CARD per level, gaps 12
│ │ (MEDIUM)  [██████████████░░░░░░]   │ │ STICKER, STAT_BAR completed/started
│ │ STARTED     COMPLETED   BEST SCORE │ │ captions
│ │ 17          13          578        │ │ values
│ │ BEST TIME   AVERAGE TIME           │ │
│ │ 11:05       15:22                  │ │
│ └────────────────────────────────────┘ │
│ ...Beginner to Expert...               │
│ ┌────────────────────────────────────┐ │
│ │ LESSONS COMPLETED   4 OF 5         │ │ caption, value
│ │ ■ ■ ■ ■ □                          │ │ five 24 dp squares
│ └────────────────────────────────────┘ │
```

- Every label is in full words. "BEST TIME" is never shortened to "BEST", and "BEST SCORE" sits apart from it.
- Before a level's first completion, its best time, average time and best score show "-" (GDD 13.1), and its bar is empty.
- The list scrolls when it does not fit (most phones); the title row stays.

### 7.11 Settings

```
│ [<]  SETTINGS                          │
│ ┌────────────────────────────────────┐ │ CARD rows, 64, gaps 12
│ │ SOUND                     ON [  ■] │ │ heading, caption, SWITCH
│ └────────────────────────────────────┘ │
│ ┌────────────────────────────────────┐ │
│ │ SHOW CANDIDATES           ON [  ■] │ │
│ │ One line about what it does        │ │ BODY_MUTED
│ └────────────────────────────────────┘ │
│ ┌────────────────────────────────────┐ │
│ │ AUTO CROSS               OFF [■  ] │ │
│ │ One line about what it does        │ │ BODY_MUTED
│ └────────────────────────────────────┘ │
│ SKIN                                   │ caption
│ ┌───────────────┐ ┌───────────────┐    │ two SKIN_OPTIONs, 120 tall
│ │  mini board   │ │  mini board   │    │ each drawn in its own skin
│ │  LIGHT    (✓) │ │  DARK         │    │ check badge on the selected one
│ └───────────────┘ └───────────────┘    │
│                                        │ 24
│ [ RESET STATS                        ] │ BUTTON_SECONDARY, 56
│ [ ABOUT                              ] │ BUTTON_SECONDARY, 56, 12 apart
│                                        │ 8 between faces
│          [ BUY ME A COFFEE ]           │ UiKit.coffee_button: 40 face, 48 touch
```

- Switches show on and off by the knob's side and the ON or OFF caption as well as by color.
- The Auto Cross description text is the lead-game-designer's to write (one short line); the row grows to fit it.
- **Show candidates** (Bart, 2026-10-14) is the same switch row as Auto Cross: a `CARD` row, the name in heading style, the `SWITCH` with its ON or OFF caption, and one short line in `BODY_MUTED` under it; the row grows to fit. It sits between Sound and Auto Cross, so the two ring settings are together and the one that decides whether the ring shows at all comes first. On by default. The description line is the lead-game-designer's to write; until the GDD gives one, the row is a plain 64 dp row like Sound. The Auto Cross switch stays usable when the ring is hidden, because Auto Cross keeps working out of sight. The skin cards keep drawing their ring whatever this switch says: they show the skin, not the setting.
- **ABOUT and Buy me a coffee** (Bart, 2026-10-22, GDD 15.7) end the list, under RESET STATS. ABOUT is a full width `BUTTON_SECONDARY` with a 56 dp face, `space_m` under RESET STATS; it opens About (7.17), and Back there returns to Settings. Buy me a coffee is the small button (`UiKit.coffee_button()`, 7.15), centered. ABOUT and Buy me a coffee are one block: its touch area sits right under ABOUT's 4 dp shadow room, so 8 dp between the faces, as on every screen with the small button. Opened from the pause menu, the puzzle stays paused through both. Neither does anything while a puzzle is being made.
- Height: the list needs about 748 dp (measured on `build/ui/coffee2/360x800-light-settings_end.png`, which has no insets). At 360 by 800 with a 32 dp notch and a 24 dp gesture bar (728 dp) it now scrolls by about 20 dp; at 320 by 568 it scrolls as before (4.9).
- Each skin card draws a 3 by 3 corner of a board in that skin (a given, a placed digit, a ring with a hand X, the selected cell) on that skin's page color, with its display name. Selecting one switches the skin at once (`Skins.apply`).
- RESET STATS opens a `DIALOG` with the GDD 13.2 text ("Reset all stats? This cannot be undone.") and CANCEL (`BUTTON_SECONDARY`) over RESET (`BUTTON_DANGER`), laid out like 7.4.
- Settings opens from the main menu and from the pause menu; back returns to where it came from.
- **Version 1.1 (11.10):** a Light candidates switch row between Show candidates and Auto Cross, and five skin cards (two columns: Light and Dark, Mint and Grape, Ocean). The sketch above shows the 1.0 order; the list is now about 1,116 dp and scrolls.

### 7.12 Lessons list

```
│ [<]  LESSONS                           │
│ [ (1)  HOW SUDOKU WORKS           (✓) ] │ LIST_BUTTON, 72, gaps 12
│ [      Rows, columns and boxes        ] │ subtitle in BODY_MUTED
│ [ (2)  THE RING AND CROSS OUT         ] │
│ ...                                    │
```

Each row: the lesson number on a 36 dp `STICKER`, the title in heading style and the subtitle in body_small muted under it, and for a finished lesson the check icon on a `sticker_bg` badge at the right (an icon, not color). 48 + 8 + 5 rows of 72 + 4 gaps of 12 = 464, which fits 320 by 568.

### 7.13 Lesson screen

```
┌────────────────────────────────────────┐
│ ┌────────────────────────────────────┐ │ LESSON_CARD
│ │ (LESSON 2 OF 5)  STEP 5 OF 8   (x) │ │ top row 32: STICKER, caption, close
│ │ THE RING AND CROSS OUT             │ │ heading (hides on short screens)
│ │ A column can have each digit only  │ │ body 14
│ │ once, too. This column has a 4 and │ │
│ │ a 6. Cross out 4 and 6.            │ │
│ └────────────────────────────────────┘ │
├─────────────────────────────────────────┤ board, as on the play screen
│                                         │ marked cells: mint fill and ticks
└─────────────────────────────────────────┘
 [ 1 ][ 2 ][ 3 ]          [ PLACE      ]   the same pad as play
 [ 4 ][ 5 ][ 6 ]          [ CROSS OUT  ]
 [ 7 ][ 8 ][ 9 ]          [UNDO][ERASE ]
```

- No timer, score or Hint (GDD 15.4). Close leaves the lesson.
- Marked cells use the hint reason look (2.6, 2.7). A marked control (the mode buttons, a digit key, Undo, Erase) gets a ring around its face: `hint_mark_w` in `hint_reason_mark`, 4 dp outside the face and its shadow, corners `radius_control` plus 4, pulsing (`LESSON_PULSE`).
- A wrong tap: the card shows the wrong tap text in place of the step text, led by a pink `CELEBRATE_STICKER` tag that says NOT QUITE (the source string is "Not quite", Bart, Hard Stop 2; `CELEBRATE_LABEL` sets it in capitals), and shakes (`LESSON_SHAKE`). Nothing else changes, and the card does not change height (4.8).
- After the right tap: the controls are covered by a `CARD` with the praise line in body, a green check `STICKER`, and a full width NEXT `BUTTON_PRIMARY` (56 dp face) under it (`PRAISE_IN`). The board stays in view.
- Adaptation: section 4.8.

### 7.14 Making a puzzle

A new puzzle is made on a worker thread after the player picks a level (level select, Start new in the confirm dialog, or Play again). Expert comes from the bank and is ready at once; Beginner to Medium usually take well under half a second; Hard can take a second or two, about 4 at worst on a mid-range phone (docs/GENERATION_TIMING.md). So most waits should show nothing at all, and a long one should show that the game is working, not frozen.

```
│                                        │ the screen the player was on,
│ ┌────────────────────────────────────┐ │ under the SCRIM
│ │              (HARD)                │ │ STICKER, tilted sticker_tilt
│ │            ┌────────┐              │ │
│ │            │  icon  │              │ │ hero, 64, rocking (MAKING_LOOP)
│ │            └────────┘              │ │
│ │        Making your puzzle.         │ │ BODY, centered
│ └────────────────────────────────────┘ │ DIALOG, centered
```

1. **At once** (the frame of the tap): a clear layer over the whole screen takes every tap, so nothing else can start. Nothing is drawn on it. The button that was tapped plays its normal press.
2. **If the puzzle is ready within `MAKING_DELAY` (300 ms)**: the play screen comes in (`SCREEN_IN`) and nothing else ever showed. This is every Expert puzzle and most others.
3. **Otherwise, at 300 ms**: the `SCRIM` fades in and a `DIALOG` card appears (`Motion.appear`, `DIALOG_IN`), centered in the safe area, as wide as a dialog (at most `UiSizes.DIALOG_MAX_W`, at least 16 dp from the safe area's sides). In it, centered, `space_m` apart: the level name on a `STICKER` (tilted `sticker_tilt`), so the player sees which level is coming; the hero, the app icon's foreground (as on the main menu, 7.1) in a 64 dp box, rocking 4 degrees either side (`MAKING_LOOP`, around its center); and "Making your puzzle." in `BODY`. Nothing on it is tappable: there is no Cancel, because the longest wait is a few seconds.
4. **When the puzzle is ready**: if the card has shown for less than `MAKING_MIN` (400 ms), wait until it has; then the play screen comes in (`SCREEN_IN`) while the card and scrim go (`Motion.disappear`). The timer starts when the board first appears (GDD 8), so none of this counts.

Every color here is a pair the checker already holds (`sticker_text` on `sticker_bg`, `text` on `surface_bg`). The hero rocks by rotating its Control; it redraws nothing, so it costs nothing at 60 fps.

### 7.15 Title screen

Bart, 2026-10-14: every app start opens the title screen. PLAY goes straight into a puzzle (ARCHITECTURE `App.play_now`), MENU opens the main menu (Bart, 2026-10-14, a fourth button under PLAY), INFO and ABOUT open the two text screens below. Android Back on the title screen closes the app; Back on the main menu now opens the title screen. Bart, 2026-10-17: a fifth button, Buy me a coffee, after ABOUT and less prominent than the other four, opens https://buymeacoffee.com/playinc in the phone's browser (`OS.shell_open`; the game itself still sends nothing, GDD 15.0).

```
┌──────────────────────────────────────┐ safe top + 8
│                                      │
│         ╔══════════════╗             │ SUDOKU: the main menu's wordmark
│         ║   SUDOKU     ║             │ (7.1), unchanged
│         ╚══════════════╝             │
│                                      │ 16 (the main menu has 24)
│            ┌────────┐                │ hero: the main menu's hero (7.1),
│            │  icon  │                │ 64 to 200 square, centered
│            └────────┘                │
│                                      │ 16
│ [ PLAY                             ] │ BUTTON_PRIMARY, BUTTON_TALL 56
│ [ MENU                             ] │ BUTTON_SECONDARY, 56, gaps 12
│ [ INFO                             ] │ BUTTON_SECONDARY, 56
│ [ ABOUT                            ] │ BUTTON_SECONDARY, 56
│                                      │ 8 between faces
│         [ BUY ME A COFFEE ]          │ BUTTON_SECONDARY, 40 face, 48 touch,
└──────────────────────────────────────┘ as wide as its label; safe bottom - 8
```

- **Built from the main menu's parts, nothing new.** A `HalvesBox` made exactly as the main menu makes it (`stacked_mode` FILL_FIRST, `side_gap` `space_xl`), in the screen's `ScreenColumn`. First part: the main menu's brand, the wordmark (`CELEBRATE_STICKER` holding `CELEBRATE_DISPLAY`, tilted `sticker_tilt`) over the hero (`HeroIcon`), the same code as 7.1, with the hero's gap above and below `space_l` (16), not `space_xl` (24), to make room for the fifth button. Since 2026-10-22 the main menu uses `space_l` too, for the same reason; the first launch offer keeps `space_xl`. Second part, centered vertically: the four tall buttons in a VBox, `space_m` apart, with room for the shadow under the last one (`UiKit.with_shadow_room`), as on the main menu; then Buy me a coffee right under that shadow room.
- **The four tall buttons.** Full column width, `Layout.BUTTON_TALL` (56) faces, `space_m` (12) gaps: PLAY in `BUTTON_PRIMARY`, then MENU, INFO and ABOUT in `BUTTON_SECONDARY`, in that order. Labels: the source strings are "Play", "Menu", "Info" and "About" in sentence case; the button role sets them in capitals at display time (3.1), so they read PLAY, MENU, INFO and ABOUT, as Bart wrote them. No icons. The stack is 4 rows of 56, 3 gaps of 12 and the 4 dp shadow: 264 dp, exactly the main menu's stack with Continue (7.1).
- **Buy me a coffee.** `UiKit.coffee_button()`, which is `UiKit.small_button(BUTTON_SECONDARY, "Buy me a coffee", Layout.ICON_FACE)` with size flags shrink center. The same button, built by the same call, is on the main menu, the pause menu, Settings and the completion screen (2026-10-22; 7.1, 7.8, 7.9, 7.11), and About uses the same look left aligned (7.17). A 40 dp face, only as wide as its label (about 165 dp), centered in a 48 dp touch area (4.4) and centered under the stack. The source string is in sentence case; the button role sets it in capitals, BUY ME A COFFEE. It reads as less prominent than the four above by size alone: a shorter face and a face that does not fill the column, in the same style and colors. Its touch area starts right under ABOUT's 4 dp shadow room, so there are 8 dp between ABOUT's face and its face, and its own shadow sits in the 4 dp under its face. No icon. Tapping it opens the browser and nothing else (GDD 15.0); while a puzzle is being made, it does nothing, like every title button.
- PLAY is the one primary button, because it is what nearly every visit is for. It always says PLAY, with or without a puzzle in progress: the title screen shows no level or time (that stays Continue on the main menu).
- Nothing else on the screen is tappable: no back button, no settings. Back is Android Back.
- **Stacked heights.** The buttons take 264 plus the 48 dp coffee touch area, 312. The hero takes the height the wordmark (66) and the buttons leave, less a `space_l` gap above and below it (32), clamped to 64 to 200 dp and centered when it stops at 200.
  - 360 by 800 (32 dp notch, 24 dp gesture bar): 728 inside the margins; 728 minus 66, 312 and 32 leaves 318, so the hero is 200, with 59 dp of page above and below it.
  - 320 by 568, the same insets: 496 inside the margins; 496 minus 66, 312 and 32 leaves 86, so the hero is 86 dp.
  - The smallest stacked window, 320 by 507 plus its insets (content box 491, 4.11): 491 minus 66, 312 and 32 leaves 81, above the 64 dp minimum. With the main menu's `space_xl` it would have been 65, too close to the floor; that is why the title screen uses `space_l`.
- **Side by side** (4.11): the main menu's halves. Right: the four tall buttons, centered vertically. Left: the wordmark at the top, the hero under it, and Buy me a coffee at the bottom of the left half, centered under the hero. It moves there because at the smallest supported height, 264 (`CONTENT_MIN_H`, which is the four button stack), the four tall buttons fill the right half exactly and leave no room for it. The screen moves the button between the halves when the arrangement changes. Left half at 264: 66 for the wordmark, 32 of gaps and 48 for the coffee button leave a 118 dp hero. Inner top half (674 by 352): halves 288 wide, the hero 200 (206 available), the buttons 264 of 352. Halves are at least 271 dp wide at the narrowest side by side window (567 dp), so every label, the coffee label included, has room to spare.
- Too small windows get the too small layer (4.11), as every screen.
- **Motion.** No entrance animation on app start: the screen is there on the first frame after the boot background. The buttons press as every button (4.2), Buy me a coffee included. Info and About come in with `SCREEN_IN` and leave with `SCREEN_OUT`, as every pushed screen. Leaving for the browser has no animation of its own: the browser takes the screen.
- **Colors.** Every pair is one the main menu already uses and the checker already holds: `celebrate_text` on `celebrate_bg`, `button_primary_text` on `button_primary_bg`, `button_text` on `button_bg` (Buy me a coffee too), the hero's own colors on `page_bg`.

### 7.16 Info

Version 1.1: the layout does not change. The lead game designer adds the text for Scores, Daily puzzles, trophies, Light candidates and the digit counts as more `CARD` sections in the same style.

A text screen that explains the game: scoring, the time bonus, hints and their cost, every control, the candidate ring, Cross Out, Auto Cross, mistakes, levels and stats (Bart, 2026-10-14). The words, the order of the sections and their titles are the lead-game-designer's (GDD); this section gives only the layout.

```
│ [<]  INFO                              │ title row 48, as Stats
│                                        │ 8
│ ┌────────────────────────────────────┐ │ one CARD per section, gaps 12
│ │ THE CANDIDATE RING                 │ │ HEADING
│ │                                    │ │ 8
│ │ Every empty cell shows the nine    │ │ BODY, wrapped
│ │ digits around its edge...          │ │
│ │                                    │ │ 8
│ │ A second paragraph.                │ │ BODY
│ └────────────────────────────────────┘ │
│ ┌────────────────────────────────────┐ │
│ │ SCORING                            │ │
│ │ ...                                │ │
│ └────────────────────────────────────┘ │
│ ...                                    │ the list scrolls
```

- **Title row:** the one Stats and Settings use, `UiKit.title_row("Info", space_s, back)`: the back `ICON_BUTTON` (40 dp face, 48 dp touch area) and the title in `TITLE`, reading INFO. The back button and Android Back both return to the title screen.
- **Under it,** `space_s` below, a `ScrollContainer` filling the rest of the column, built as on Stats: `horizontal_scroll_mode` disabled, so nothing ever scrolls sideways. In it, a VBox of `CARD`s, `space_m` apart, with the shadow room under the last card, exactly as the stats list.
- **Each section is one `CARD`:** the section title in `HEADING` (capitals; the source string in sentence case), then `space_s`, then the section's paragraphs in `BODY`, one label per paragraph, `space_s` apart. Every label wraps (`UiKit.label(variation, text, true)`: smart word wrap, minimum width 1). A paragraph may be a single line, such as one control and what it does; there is no inline bold or other mixed style inside a label.
- **Names of controls** in the text are written as the button shows them in sentence case ("Cross Out", "Undo"), so the player can match them; the GDD owns the words.
- **Widths.** At 320 by 568 the column is 304 dp and a card's text is about 272 dp wide (the card less its outline, padding and shadow), about 40 characters of 14 dp body a line. On wider screens the column grows to `COLUMN_MAX` (600) and is centered.
- **Side by side** (4.11): no change. The column is `min(W, COLUMN_MAX)`, the title row stays, the list scrolls. At the smallest supported height, 264, the list gets 264 minus 48 and 8, 208 dp.
- It opens at the top each time.
- **Colors:** `text` on `surface_bg` (body, heading), `text` on `page_bg` (title). All held by the checker.

### 7.17 About

A card with the game name and version, the credit, the copyright line, a short paragraph (free, offline, collects nothing), the license line, the support line with Buy me a coffee, the contact and privacy lines and the Godot line; then the open source notices: the game's own NOTICE and COPYING, read from `res://` at run time, then the notices for Godot and what it ships, read from the engine at run time (ARCHITECTURE: `Engine.get_license_text()`, `Engine.get_copyright_info()`, `Engine.get_license_info()`; no engine notice text is copied into the repo). The words other than the engine's and the two files' are the lead-game-designer's (GDD 15.6). Bart, 2026-10-17: the credit is "Designed and written by Bart Basi." (this replaces the 2026-10-14 line). The repo is public, so the old rule that nothing on the screen says "github" is retired. Bart, 2026-10-18: Sudoku is free software under the GNU General Public License, version 3, with additional terms under its section 7 (NOTICE; the full license is COPYING). The copyright line is exactly "Copyright 2026 Play, Inc.", with no "All rights reserved.", and the card gains the license line.

**The credit and copyright lines are license terms** (NOTICE, section 7(b)). They always show in full, in the words, capitals and style given here: never cut off, recased, shrunk, stepped down or hidden, at any window size.

```
│ [<]  ABOUT                             │ title row 48, as Stats
│                                        │ 8
│ ┌────────────────────────────────────┐ │ CARD
│ │ SUDOKU                             │ │ TITLE
│ │                                    │ │ 8
│ │ VERSION 1.0                        │ │ CAPTION
│ │                                    │ │ 8
│ │ Designed and written by Bart Basi. │ │ BODY_SMALL
│ │                                    │ │ 8
│ │ Copyright 2026 Play, Inc.          │ │ BODY_SMALL
│ │                                    │ │ 8
│ │ Sudoku is free. It works offline,  │ │ BODY
│ │ with no ads and no accounts...     │ │
│ │                                    │ │ 8
│ │ Sudoku is free software under the  │ │ BODY_SMALL
│ │ GNU General Public License, ...    │ │
│ │ Source code: github.com/           │ │
│ │ bartbasi/Sudoku                    │ │
│ │                                    │ │ 8
│ │ If you enjoy it and want to        │ │ BODY
│ │ support the game, you can buy me   │ │
│ │ a coffee.                          │ │
│ │                                    │ │ 8
│ │ [ BUY ME A COFFEE ]                │ │ the title screen's small button,
│ │                                    │ │ left aligned; 48 touch, 8
│ │ Questions, feedback and notices:   │ │ BODY_SMALL
│ │ bartbasi@gmail.com                 │ │
│ │                                    │ │ 8
│ │ Privacy policy:                    │ │ BODY_SMALL
│ │ bartbasi.github.io/Sudoku/privacy  │ │
│ │                                    │ │ 8
│ │ Made with the Godot Engine.        │ │ BODY
│ └────────────────────────────────────┘ │
│                                        │ 24
│ OPEN SOURCE NOTICES                    │ HEADING, on the page
│                                        │ 24
│ SUDOKU                                 │ CAPTION
│ Sudoku                                 │ BODY_SMALL_12, the NOTICE text;
│ Copyright 2026 Play, Inc.              │ short lines keep their break
│ Designed and written by Bart Basi.     │
│ ...                                    │
│                                        │ 24
│ GNU GENERAL PUBLIC LICENSE, VERSION 3  │ CAPTION
│ GNU GENERAL PUBLIC LICENSE             │ BODY_SMALL_12, the COPYING text
│ Version 3, 29 June 2007                │
│ ...                                    │
│ ────────────────────────────────────── │ RULE, 24 above and below
│ GODOT ENGINE                           │ CAPTION
│ Copyright (c) 2014-present Godot       │ BODY_SMALL_12, the MIT text
│ Engine contributors...                 │
│ ────────────────────────────────────── │ RULE, 24 above and below
│ THIRD PARTY COMPONENTS                 │ HEADING
│ FREETYPE                               │ CAPTION, 12 above each component
│ Copyright 1996-2024, David Turner...   │ BODY_SMALL_12, one line per holder
│ License: FTL                           │ BODY_SMALL_12
│ ...                                    │
│ ────────────────────────────────────── │ RULE
│ LICENSES                               │ HEADING
│ APACHE-2.0                             │ CAPTION
│ Apache License, Version 2.0...         │ BODY_SMALL_12, one label per paragraph
│ ...                                    │ the page scrolls
```

- **Title row:** as Info, `UiKit.title_row("About", space_s, back)`, reading ABOUT. About opens from the title screen, the main menu, the pause menu and Settings (2026-10-22, GDD 15.7); the back button and Android Back return to the screen it was opened from, as left. Opened over a paused puzzle, the puzzle stays paused. Under it, `space_s` below, the same `ScrollContainer` as Info (horizontal scrolling disabled) holding one VBox.
- **The card** (`CARD`, full list width, shadow room under it as on Info) holds eleven items, each `space_s` below the one above, in this order and style:
  1. "Sudoku" in `TITLE` (capitals: SUDOKU).
  2. "Version 1.0" in `CAPTION`, the version from `ProjectSettings` `application/config/version`.
  3. "Designed and written by Bart Basi." in `BODY_SMALL`.
  4. "Copyright 2026 Play, Inc." in `BODY_SMALL`, with nothing after it.
  5. The short paragraph in `BODY`.
  6. "Sudoku is free software under the GNU General Public License, version 3, with additional terms. It comes with no warranty. The license and its terms are below. Source code: github.com/bartbasi/Sudoku" in `BODY_SMALL`.
  7. "If you enjoy it and want to support the game, you can buy me a coffee." in `BODY`.
  8. The Buy me a coffee button, the same small button as on the title screen (7.15: `BUTTON_SECONDARY`, a 40 dp face only as wide as its label, in a 48 dp touch area), left aligned in the card. Its touch area is the item, so its face sits 4 dp further in at the top and bottom than the `space_s` gap alone.
  9. "Questions, feedback and notices: bartbasi@gmail.com" in `BODY_SMALL`.
  10. "Privacy policy: bartbasi.github.io/Sudoku/privacy" in `BODY_SMALL`.
  11. "Made with the Godot Engine." in `BODY`, the last line of the card.

  Every text item wraps. The email, privacy and source addresses are plain text in the same style as their line, not links: no underline, no link color, nothing happens on a tap. On the whole screen only Back and Buy me a coffee take taps. `BODY` (14 dp) carries the sentences a player reads; `BODY_SMALL` (13 dp) carries the credit, copyright, license and contact lines, so the two groups differ by size, not by color.
- **The notices** sit on the page under the card, not in a card: they are far too long for one, and a card thousands of dp tall reads as a wall. Their labels line up with the card's face: the same left edge, and the list width less `shadow_offset` at the right. Top to bottom, `space_xl` under the card:
  1. "Open source notices" in `HEADING`, with no lead sentence under it (GDD 15.6).
  2. `space_xl`, then "Sudoku" in `CAPTION`, `space_xs`, and the text of `res://NOTICE` in `BODY_SMALL_12`.
  3. `space_xl`, then "GNU General Public License, version 3" in `CAPTION`, `space_xs`, and the text of `res://COPYING` in `BODY_SMALL_12`. Both files are read at run time, so the screen always matches them word for word. If a file is missing, its caption and text are left out.
  4. A `RULE` with `space_xl` above and below, then "Godot Engine" in `CAPTION`, `space_xs`, and `Engine.get_license_text()` in `BODY_SMALL_12`, as before.
  5. A `RULE` with `space_xl` above and below, then a heading in `HEADING` for the component list (GDD words, for example "Third party components"). Then, for each entry of `Engine.get_copyright_info()` in the engine's order, `space_m` above it: its name in `CAPTION`, `space_xs`, then for each of its parts, in `BODY_SMALL_12`, one line per copyright holder, "Copyright " followed by the engine's string, and a last line "License: " followed by the license name. The parts' file lists are left out: they are source paths, meaningless to a player, and the copyright and license lines carry the notice.
  6. A `RULE` the same way, a heading in `HEADING` for the license texts (GDD words, for example "Licenses"), then for each entry of `Engine.get_license_info()`, `space_m` above it: the license name in `CAPTION`, `space_xs`, and its full text in `BODY_SMALL_12`.
- **Every line wraps; nothing scrolls sideways.** Every label wraps with smart word wrap and a minimum width of 1 (`UiKit.label(variation, text, true)`), and fills the width (size flags expand fill). Smart word wrap also breaks inside a word that is longer than the line. That matters here: three of the license texts (glslang, FTL and MPL-2.0) hold divider lines of 80 hyphens, about 480 dp at 12 dp, and some lines hold long web addresses; they break across lines instead of widening the page.
- **Paragraphs, not the engine's line breaks.** The engine's license texts are hard wrapped at 66 to 82 characters for an 80 column terminal. On a 300 dp line (about 45 characters at 12 dp) every one of those lines would wrap again into one long and one short line, a ragged column that is hard to read. So the screen splits each text into paragraphs at blank lines and, inside a paragraph, joins the lines with a single space. A line with no letter or digit in it (a divider) stays a paragraph of its own. Only white space changes; every word of the notice shows, in order. Each paragraph is its own label, `space_s` apart. One exception, for the game's own NOTICE and COPYING only: a line shorter than 40 characters keeps its line break, so titles and short heads ("Sudoku", "Copyright 2026 Play, Inc.", "GNU GENERAL PUBLIC LICENSE", "Version 3, 29 June 2007") stay on lines of their own instead of running into the next sentence. The engine's texts are joined as before.
- **Type.** Headings in `HEADING` (16 dp Heavy capitals), names in `CAPTION` (10 dp Heavy capitals, `text_muted`), notice text in `BODY_SMALL_12` (12 dp Semibold, line height 1.3, `text`). The three differ by size, weight and capitals, not by color alone. 12 dp is the hint panel's step down size, readable at arm's length and small enough that the notices are not endless; it is fixed here, never stepped.
- **Size and speed.** Godot 4.7.2 gives about 77,000 characters of license text (19 licenses), 102 components and the 1,100 character MIT text (measured from the 4.7.2 editor binary; the export template ships fewer modules and may list fewer), plus about 35,000 characters of COPYING and 2,000 of NOTICE. At 320 dp wide the engine's part alone is roughly 35,000 dp of page, about 50 screen heights, and the game's two files add about a third more. Two rules keep it at 60 fps:
  - One label per paragraph, never one label for a whole license or the whole page. The renderer then skips labels that are off screen, and no single label holds hundreds of lines.
  - The card and the notices heading are built with the screen; the notice blocks are built after the screen's first frame, a few at a time over the following frames, appended at the bottom. The screen slides in (`SCREEN_IN`) without a dropped frame, and Back works at once. Nobody reaches the bottom before the list is complete.
- It opens at the top each time.
- **Side by side** (4.11): no change, as Info.
- **Colors:** `text` and `text_muted` on `page_bg` (both held by the checker; `text_muted` on `page_bg` is already used by the SKIN caption on Settings), `text` and `text_muted` on `surface_bg` inside the card, `button_text` on `button_bg` for Buy me a coffee (as on the title screen), `outline` for the rules.

**Styles for 7.15 to 7.17.** All exist today; no new theme style is needed: `CELEBRATE_STICKER`, `CELEBRATE_DISPLAY`, `BUTTON_PRIMARY`, `BUTTON_SECONDARY`, `ICON_BUTTON` (inside `UiKit.title_row`), `TITLE`, `HEADING`, `BODY`, `BODY_SMALL`, `BODY_SMALL_12`, `CAPTION`, `CARD`, `RULE`, `PAGE`. Layout constants: `BUTTON_TALL`, `HEADER_ROW`, `ICON_FACE`, `TOUCH_MIN`, `COLUMN_MAX`. The scroll bar is the one the other lists use today.

## 8. Two color decisions

**The lemon page.** Phase 1's `#FFE45C` is a saturated lemon (64 percent saturation) that fills every screen edge to edge; over a 45 minute puzzle it is tiring and tints everything around it. `page_bg` is now `#FFEB8F`: the same hue, 44 percent saturation, a little lighter (relative luminance 0.83 against 0.78). Pop's character stays: the page is still lemon, and the black outlines, hard shadows, stickers and condensed capitals are unchanged. The full lemon moves to where it says "here": the selected cell. Ink text on the page is 15.8:1 and muted text 9.4:1. In dark, lemon stays the line and shadow color, as before.

**The magenta X on the selected cell.** In Phase 1 the selected cell was pink `#FFB3DE`, so the magenta hand X `#D1005A` on it had 3.31:1, just over the 3:1 floor, and the same hue, which made it the softest X on the board in the cell the player works in. The selected cell is now lemon `#FFE873`: the X has 4.42:1 and a hue far from its background, and the crossed digit on it 4.80:1. In dark, the selected cell is a lifted gray `#424242` (Phase 1: deep pink `#5E1F48`), for the same reason: the pink X `#FF6FB5` on it has 3.92:1 and a different hue. The checker covers both.

## 9. App icon and boot background

The app icon is **Ring** (Bart, 2026-10-12): one empty cell as a Pop sticker, with the nine candidates around its inside edge in ring layout A and two of them crossed out with the magenta hand X. Bart's one change was "make the small one bolder", and this spec is the bolder version. The reference drawing is `tools/design/icon_options/option_ring.gd` (it uses `icon_common.gd`); `src/design/app_icon.gd` (ui-motion-artist) ports it exactly, with the same four draw functions and `foreground_outline` (ARCHITECTURE section 7), so the main menu hero (7.1) follows with no other change. Ring as Bart saw it is kept in `option_ring_original.gd` for comparison only. Renders (never committed): `timeout 120 godot --path . --script res://tools/design/icon_options/render_icons.gd` writes `build/icon_options/ring-final-*.png` and `ring-final-sheet.png`.

### 9.1 What made it bolder, and why there is one look

A launcher icon is about 48 dp on every phone, roughly 7 to 8 mm, whatever its pixel count. The 48 px renders on a laptop are about that physical size, so their "cell with specks" is what people would see on a home screen. A pixel size threshold would not help: an xxxhdpi launcher draws 192 px at the same 48 dp. So the icon has **one look at every size**, and that look is bolder for everyone:

| | Ring as picked | Ring final | Why |
| --- | --- | --- | --- |
| Sticker half side | 0.64 R | 0.685 R | More white cell, still inside the safe zone |
| Sticker corner | 0.14 R | 0.20 R | Rounder corners let the square grow inside the circle |
| Outline | 0.06 R | 0.07 R | The cell edge holds at 48 dp |
| Ring inset (from the outline's inner edge) | 9 percent of the face side, about 0.12 R | 0.09 R | Digits closer to the edge, as on the board |
| Candidate weight | Semibold (embolden 0) | Heavy (embolden 0.9) | Strokes survive the downscale |
| Gap between candidates | 0.40 of the font size | 0.32 | Bigger digits; the four across the top still read as four |
| Font size at a 48 dp launcher icon | about 6 dp | about 7.5 dp, Heavy | Digits read as digits, not dots |
| X half span, stroke | 0.42 and 0.13 of the font size | 0.45 and 0.22 | The magenta X is the second thing you see after the cell |
| Crossed digits | 3 and 7 | 3 and 8 | Away from the corners, so the longer X never touches the outline |

R is the safe zone radius. The background is unchanged.

### 9.2 Geometry

All values are shares of the adaptive layer side L (the 108 dp layer; `rect` of `draw_background`, `draw_foreground` and `draw_monochrome`), with the safe zone radius R = 33/108 L = 0.3056 L given too. Pixel values are not rounded unless stated.

| Part | Value |
| --- | --- |
| Safe zone radius R | 0.3056 L, centered |
| Visible area | the middle 72/108 = 0.6667 L |
| Face center | layer center minus (0.04 R, 0.04 R) = minus (0.0122 L, 0.0122 L), so face and shadow together are centered |
| Sticker half side, on the outline's center line | 0.685 R = 0.2093 L (outer edge of the outline 0.72 R = 0.2200 L) |
| Sticker corner radius, on the outline's center line | 0.20 R = 0.0611 L (outer edge 0.235 R; face inner corner 0.165 R) |
| Outline | 0.07 R = 0.0214 L, at least 1 px, centered on the half side line |
| Hard shadow | the outline's outer shape in ink, offset (0.08 R, 0.08 R) = (0.0244 L, 0.0244 L) down and right, drawn first |
| Ring box | a centered square inside the face, side 2 times (0.685 minus 0.035 minus 0.09) R = 1.12 R = 0.3422 L; its edge is 0.09 R inside the outline's inner edge |
| Candidate font size | `roundi(min(box / 3.28, box / 2.98))` = `roundi(box / 3.28)` = about 0.3415 R = 0.1043 L; 3.28 is 4 digits of 0.58 plus 3 gaps of 0.32, 2.98 is 3 rows of 0.78 plus 2 gaps of 0.32 |
| Digit ink, Heavy, shares of the font size s | width 0.58 (the widest, the 4, is 0.60), height 0.78 above the baseline |
| Rows | 1 2 3 4 / 5 (open) 6 / 7 8 9. Row r of 3 has its ink center at y = box top + 0.39 s + r (box minus 0.78 s) / 2 |
| Columns | in a row of n digits, digit i has its ink center at x = box left + 0.29 s + i (box minus 0.58 s) / (n minus 1). The middle row counts as n = 3 with its middle slot empty: the 5 at the left edge, the 6 at the right edge |
| Drawing a digit | baseline x = center x minus half the string advance at s; baseline y = center y + 0.39 s |
| Crossed candidates | 3 and 8 |
| Hand X | two lines through the digit center, half span 0.45 s on each axis, stroke 0.22 s (at least 1 px), antialiased, plain ends |
| Crossed digit outline | `roundi(0.08 s)`, at least 1 px, in white |
| Monochrome frame | the outline alone, no fill, no shadow, stroke 1.4 times the outline (0.098 R = 0.0299 L, rounded to whole px, at least 1), its center line on the 0.685 R half side, corner radius 0.20 R + half the stroke on the outer edge; same face center |
| Farthest point drawn | foreground 0.980 R (the shadow's far corner), monochrome 0.991 R (the frame's top left corner); both inside R. Checked on pixels by `render_icons.gd` |

The full legacy icon: a rounded square over the whole rect, corner radius 0.22 of its side, Pop blue; the grid lines on its thirds; then the same art drawn into the layer whose visible area is the rect (layer side = rect side times 108/72, centered).

### 9.3 Colors and weights

| Part | Color | Pop token |
| --- | --- | --- |
| Background layer | `#1A40D9` | `button_primary_bg` |
| Background grid lines, on the thirds of the visible area, 1.5 percent of the visible side wide (1 percent of L), at least 1 px | `#4362E0` | quiet blue, icon only |
| Sticker face | `#FFFFFF` | `cell_bg` |
| Outline and hard shadow | `#111111` | `outline`, `shadow` |
| Open candidates | `#111111`, Godot's built-in font, `FontVariation` embolden 0.9 (Heavy, section 3.1) | `digit_given` |
| Hand X | `#D1005A` | `cross_mark_hand` |
| Crossed digit | `#111111` drawn over its X, with a `#FFFFFF` outline (as on the board, 2.4) | |
| Monochrome layer | one opaque color, `#FFFFFF`: the frame, the seven open digits and the two X. A crossed digit is not drawn in monochrome, only its X, so the two do not merge into one blob | |

Draw order, foreground: shadow, outline, face, then per candidate in reading order the X and its outlined digit, or the plain digit.

### 9.4 Porting notes for app_icon.gd

- `foreground_outline` and the safe zone test: digits are text and have no vertices. The farthest digit ink (the corner of the 1) is about 0.85 R from the center and the X ends stay within about 0.7 R, so the points that matter are the shadow corner and the frame corner. Include the X end points and the sticker shapes in `foreground_outline`.
- The font size is an int (`draw_string`), rounded from the float; positions use the float box, so the layout stays centered at every size.
- No size threshold and no second look. Do not swap to a simpler drawing below some pixel size.

### 9.5 Boot background

- Boot background (ARCHITECTURE section 13): `#FFEB8F`, Pop light's `page_bg`, so the first frame matches the main menu. platform-dev sets it.

## 10. Checks and studies

To change a skin value, edit the tables in section 1, then write the files and run the checks:

```
timeout 300 godot --headless --path . --script res://tools/design/write_skins.gd
timeout 300 godot --headless --path . --script res://tools/design/check_contrast.gd
timeout 300 godot --headless --path . --script res://tools/design/check_samples.gd
timeout 300 godot --headless --path . --script res://tools/design/pad_fit.gd
timeout 300 godot --headless --path . --script res://tools/design/ui_fit.gd
timeout 300 godot --path . --script res://tools/design/mark_study.gd
timeout 300 godot --path . --script res://tools/design/window_fit.gd
```

- `write_skins.gd`: writes `src/skins/pop_light.tres`, `pop_dark.tres`, `pop_mint.tres`, `pop_grape.tres` and `pop_ocean.tres` from the two tables in section 1 and the table in 11.1 (every property, in table order, in Godot's own text format), keeping each file's uid. It refuses to write if the tables and GameSkin disagree.
- `check_contrast.gd`, part 1, on the five skin files (read as text since 1.1; see 11.14): every file sets every property, and every final skin pair (digits and text 4.5:1; open candidates 4.5:1 on every fill a ring can have; the hand X, the Auto Cross slash and crossed digits 3:1; frame, marks, lines, outlines and chart marks 3:1; disabled text 3:1; the slash 1.5:1 on its own digit), the marks that must differ in color, the sizes on the judged screen at densities 2, 2.625 and 3 (the candidate floor, stroke and line weights, the box to cell line ratio, the ring clear of the frame and marks), and that both tables in section 1 match the files. Part 2 keeps the Phase 1 record for all three directions. Exits 1 on any failure.
- `check_samples.gd`: the Phase 1 sample content, and the layout rules of section 4 on the five screens of 4.10, with the touch targets and the candidate floor; since Phase 6 also the windows of 4.11, each of which must pick its pinned arrangement (stacked, side by side or too small) and, when supported, fit with 48 dp touch targets, a board of at least `BOARD_MIN`, the main menu and the pause menu.
- `pad_fit.gd`: builds the number pad's buttons with the real Theme on the five screens of 4.10 and checks that every label fits its face, raised and sunk (3.5). By default it lays the spec of 3.5 over the Theme in memory; `-- current` checks the Theme as it is. With a window, `-- render` writes docs/design/pad-fit.png (`-- render current` writes pad-fit-current.png).
- `ui_fit.gd`: builds the play screen's header row (the real PlayHud), the main menu's Continue button and the hint panel with the real Theme on the five screens of 4.10, with the widest time (9:59:59), score (1000), Hint cost and every hint text the game writes, and checks that they fit their design (3.6, 7.1, 7.5, 7.6). By default it lays the spec of 3.6 over the Theme in memory; `-- current` checks the Theme and screen code as they are. With a window, `-- render` writes docs/design/ui-fit.png (`-- render current` writes ui-fit-current.png).
- `mark_study.gd`: writes the two studies quoted above to docs/design/. It needs a window.
- `window_fit.gd`: draws the play screen's wireframe on the windows of 4.11 into docs/design/window-shapes.png. It needs a window.
- `pad_fit.gd` and `ui_fit.gd` also measure the pad, the header row, Continue (at the main menu's half width when side by side) and every hint text on each window of 4.11 the game supports.

## 11. Version 1.1

Added 2026-12-02 for the overnight update (CLAUDE.md, ARCHITECTURE section 17), inside the approved Pop direction: same hard shadows, outlines, shapes and numbers, three more skins, and the screens of the new features. Everything is drawn in code from the skin and the Theme; no image, font or audio file. Rules of sections 4.4 (touch targets), 4.5 (safe areas), 4.9 (every other screen) and 4.11 (window shapes) apply to everything here. Wording of text belongs to the GDD; this section says how it looks.

The two windows every screen below is checked on, both from 4.11: the smallest stacked window, 320 by 507, content box 304 by 491, and the smallest side by side window, 583 by 280, content box 567 by 264. Widths of labels were measured with the real Theme and the built in font (`ThemeFactory.role_font`), in dp. Shadows are 4 dp right and down inside a control's width unless a line says otherwise.

### 11.1 Skins and the new tokens

Five built in skins, in the order of `Settings.SKIN_IDS`: `pop_light` Light (default), `pop_dark` Dark, `pop_mint` Mint (light), `pop_grape` Grape (light), `pop_ocean` Ocean (dark). Mint, Grape and Ocean are Pop in other colors. Every number token is Pop light's, so shapes, shadows, outlines, ring geometry and every size are identical, and the layout and fit work of this document holds for all five.

What changes, at a glance:

| Skin | Page | Primary button | Accent stickers | Shadow and box lines | Character |
| --- | --- | --- | --- | --- | --- |
| Light | lemon `#FFEB8F` | blue `#1A40D9` | pink and green | ink | Pop as shipped |
| Dark | near black `#161616` | lemon `#FFE45C` | pink and green | lemon | Pop as shipped |
| Mint | mint `#BDF0D6` | deep teal `#00695C` | coral `#FF8A65` and yellow `#FFD94A` | ink | cool, fresh, soft |
| Grape | lavender `#E4D8FF` | violet `#5B2BD1` | orange `#FF9F43` and green `#7BE0A4` | ink | playful, warm accents |
| Ocean | navy `#0A1A2F` | aqua `#4FD8E0` | pink and green | aqua shadow, white box lines | deep, calm, night |

Rules every new skin keeps, so the board stays calm and readable:

- **The board's states keep their shapes and their colors apart.** Mint and Grape keep Pop light's board colors (white cells, lemon selection, sky peers, lilac same digit, salmon conflict, green hints, ink digits, blue placed digits, magenta hand X, blue Auto Cross slash and Place frame). Only the page, the cards' quiet fill, buttons, stickers, chart and switch colors, text accent and disabled colors change. A new page color never reaches a cell. Ocean has its own dark board: navy cells, a lifted blue selected cell, light blue placed digits, white box lines. Its box lines are white and not aqua so the hint marks (green), the Place frame (light blue) and the box lines stay at least 0.3 apart in color (the checker holds it).
- **Selected, conflict, hint target and hint reason are still told by their marks** (2.7), never by fill alone. Open, crossed by hand and crossed by Auto Cross still differ by shape (2.3 to 2.5).
- **Every pair the checker holds for Light and Dark holds for the three new skins** (`tools/design/check_contrast.gd`, section 11.14). No rule was weakened to pass: where a first color failed, the color changed.

Identity and colors of Mint, Grape and Ocean. Same rows, same order and same types as the color rows of the token table in section 1 (numbers are Pop light's). `tools/design/write_skins.gd` reads this table and the one in section 1 and writes all five files; `check_contrast.gd` fails if a file and its column disagree.

| Token | Type | Mint | Grape | Ocean |
| --- | --- | --- | --- | --- |
| **Identity** | | | | |
| `id` | StringName | `pop_mint` | `pop_grape` | `pop_ocean` |
| `display_name` | String | Mint | Grape | Ocean |
| `is_dark` | bool | false | false | true |
| **Page, surfaces and text** | | | | |
| `page_bg` | Color | `#BDF0D6` | `#E4D8FF` | `#0A1A2F` |
| `surface_bg` | Color | `#FFFFFF` | `#FFFFFF` | `#12263E` |
| `surface_alt_bg` | Color | `#E2F7EC` | `#F3EDFF` | `#1B3454` |
| `outline` | Color | `#111111` | `#111111` | `#E8F2FF` |
| `shadow` | Color | `#111111` | `#111111` | `#4FD8E0` |
| `scrim` | Color | `#111111A6` | `#111111A6` | `#000000B8` |
| `text` | Color | `#111111` | `#111111` | `#FFFFFF` |
| `text_muted` | Color | `#34413A` | `#3F3556` | `#B9C9E0` |
| `text_accent` | Color | `#00695C` | `#5B2BD1` | `#4FD8E0` |
| **Stickers, tags and charts** | | | | |
| `sticker_bg` | Color | `#FFD94A` | `#7BE0A4` | `#2BD47D` |
| `sticker_text` | Color | `#111111` | `#111111` | `#111111` |
| `celebrate_bg` | Color | `#FF8A65` | `#FF9F43` | `#FF6FB5` |
| `celebrate_text` | Color | `#111111` | `#111111` | `#111111` |
| `hint_tag_bg` | Color | `#087A38` | `#087A38` | `#5BE08F` |
| `hint_tag_text` | Color | `#FFFFFF` | `#FFFFFF` | `#111111` |
| `chart_bar` | Color | `#00695C` | `#5B2BD1` | `#4FD8E0` |
| `medal_gold` | Color | `#FFC83D` | `#FFC83D` | `#FFC83D` |
| `medal_silver` | Color | `#D5DAE0` | `#D5DAE0` | `#D5DAE0` |
| `medal_bronze` | Color | `#E0894A` | `#E0894A` | `#E0894A` |
| `medal_ink` | Color | `#111111` | `#111111` | `#111111` |
| **HUD** | | | | |
| `hud_bg` | Color | `#FFFFFF` | `#FFFFFF` | `#12263E` |
| `hud_text` | Color | `#111111` | `#111111` | `#FFFFFF` |
| `hud_label` | Color | `#3B3B3B` | `#3B3B3B` | `#B9C9E0` |
| `hud_score_bg` | Color | `#FF8A65` | `#FF9F43` | `#FF6FB5` |
| `hud_score_text` | Color | `#111111` | `#111111` | `#111111` |
| **Buttons** | | | | |
| `button_bg` | Color | `#FFFFFF` | `#FFFFFF` | `#12263E` |
| `button_text` | Color | `#111111` | `#111111` | `#FFFFFF` |
| `button_primary_bg` | Color | `#00695C` | `#5B2BD1` | `#4FD8E0` |
| `button_primary_text` | Color | `#FFFFFF` | `#FFFFFF` | `#06111F` |
| `button_danger_bg` | Color | `#C2004F` | `#C2004F` | `#FF7A8A` |
| `button_danger_text` | Color | `#FFFFFF` | `#FFFFFF` | `#111111` |
| `button_disabled_bg` | Color | `#E3EFE8` | `#ECE6F8` | `#14283F` |
| `button_disabled_text` | Color | `#4F6459` | `#564E70` | `#8A9DB8` |
| `button_disabled_outline` | Color | `#5E7468` | `#686083` | `#6F829C` |
| `button_disabled_hatch` | Color | `#C9DDD2` | `#D6CCEC` | `#223D5E` |
| **Number pad, mode toggle and switch** | | | | |
| `pad_key_place_bg` | Color | `#FFFFFF` | `#FFFFFF` | `#12263E` |
| `pad_key_place_text` | Color | `#111111` | `#111111` | `#FFFFFF` |
| `pad_key_cross_bg` | Color | `#111111` | `#111111` | `#FFFFFF` |
| `pad_key_cross_text` | Color | `#FFFFFF` | `#FFFFFF` | `#06111F` |
| `pad_key_cross_mark` | Color | `#FF5FA2` | `#FF5FA2` | `#D1005A` |
| `pad_count_place` | Color | `#3B3B3B` | `#3B3B3B` | `#B9C9E0` |
| `pad_count_cross` | Color | `#FF9CC8` | `#FF9CC8` | `#A8004F` |
| `pad_done_bg` | Color | `#D5EBDF` | `#DCD1F3` | `#1F3A5A` |
| `pad_done_text` | Color | `#35493E` | `#40375A` | `#A9BBD3` |
| `mode_toggle_bg` | Color | `#FFFFFF` | `#FFFFFF` | `#12263E` |
| `mode_toggle_text` | Color | `#111111` | `#111111` | `#FFFFFF` |
| `mode_toggle_active_bg` | Color | `#111111` | `#111111` | `#FFFFFF` |
| `mode_toggle_active_text` | Color | `#FFFFFF` | `#FFFFFF` | `#111111` |
| `switch_on_bg` | Color | `#00695C` | `#5B2BD1` | `#4FD8E0` |
| `switch_off_bg` | Color | `#CFE6DA` | `#D7CBF2` | `#2A4566` |
| `switch_knob` | Color | `#FFFFFF` | `#FFFFFF` | `#06111F` |
| **Board: frame, lines and cell fills** | | | | |
| `board_bg` | Color | `#FFFFFF` | `#FFFFFF` | `#0D2033` |
| `line_cell` | Color | `#4A4A4A` | `#4A4A4A` | `#55708F` |
| `line_box` | Color | `#111111` | `#111111` | `#FFFFFF` |
| `line_outer` | Color | `#111111` | `#111111` | `#FFFFFF` |
| `cell_bg` | Color | `#FFFFFF` | `#FFFFFF` | `#0D2033` |
| `cell_selected_bg` | Color | `#FFE873` | `#FFE873` | `#2E4C70` |
| `cell_peer_bg` | Color | `#DDF0FF` | `#DDF0FF` | `#102B45` |
| `cell_same_digit_bg` | Color | `#E5DDFF` | `#E5DDFF` | `#2B2A5C` |
| `cell_conflict_bg` | Color | `#FFC6BE` | `#FFC6BE` | `#4A1A16` |
| `cell_hint_target_bg` | Color | `#B4F0CB` | `#B4F0CB` | `#1D4A30` |
| `cell_hint_reason_bg` | Color | `#DEF9E8` | `#DEF9E8` | `#163324` |
| **Board: digits, candidates and marks** | | | | |
| `digit_given` | Color | `#111111` | `#111111` | `#FFFFFF` |
| `digit_placed` | Color | `#1A40D9` | `#1A40D9` | `#A3BFFF` |
| `digit_conflict` | Color | `#9E0024` | `#9E0024` | `#FFA8B3` |
| `candidate_open` | Color | `#111111` | `#111111` | `#E6EEF9` |
| `candidate_crossed` | Color | `#646464` | `#646464` | `#8A99AF` |
| `cross_mark_hand` | Color | `#D1005A` | `#D1005A` | `#FF6FB5` |
| `cross_mark_auto` | Color | `#1236B8` | `#1236B8` | `#B3C8FF` |
| `selection_frame_place` | Color | `#1A40D9` | `#1A40D9` | `#A3BFFF` |
| `selection_frame_cross` | Color | `#D1005A` | `#D1005A` | `#FF6FB5` |
| `hint_target_mark` | Color | `#087A38` | `#087A38` | `#5BE08F` |
| `hint_reason_mark` | Color | `#087A38` | `#087A38` | `#5BE08F` |
| `hint_cross_bg` | Color | `#087A38` | `#087A38` | `#5BE08F` |
| `conflict_mark` | Color | `#B8002A` | `#B8002A` | `#FF7A8A` |
| `faint_candidate_open` | Color | `#858585` | `#858585` | `#7488A2` |
| `faint_candidate_crossed` | Color | `#9E9E9E` | `#9E9E9E` | `#70839A` |
| `faint_cross_mark_hand` | Color | `#E0508F` | `#E0508F` | `#C25A92` |
| `faint_cross_mark_auto` | Color | `#5C7BE0` | `#5C7BE0` | `#7C93D6` |
| **Version 1.2** | | | | |
| `pad_key_held_bg` | Color | `#E5DDFF` | `#E5DDFF` | `#2B2A5C` |
| `mistake_mark` | Color | `#B34E00` | `#B34E00` | `#FFB04A` |
| `mistake_mark_ink` | Color | `#FFFFFF` | `#FFFFFF` | `#111111` |

**New tokens in 1.1** (12 colors, rows of the section 1 table; `GameSkin` gets them in table order, grid-cell-artist):

| Token | Light | Dark | Mint | Grape | Ocean |
| --- | --- | --- | --- | --- | --- |
| `medal_gold` | `#FFC83D` | `#FFC83D` | `#FFC83D` | `#FFC83D` | `#FFC83D` |
| `medal_silver` | `#D5DAE0` | `#D5DAE0` | `#D5DAE0` | `#D5DAE0` | `#D5DAE0` |
| `medal_bronze` | `#E0894A` | `#E0894A` | `#E0894A` | `#E0894A` | `#E0894A` |
| `medal_ink` | `#111111` | `#111111` | `#111111` | `#111111` | `#111111` |
| `pad_count_place` | `#3B3B3B` | `#BDBDBD` | `#3B3B3B` | `#3B3B3B` | `#B9C9E0` |
| `pad_count_cross` | `#FF9CC8` | `#A8004F` | `#FF9CC8` | `#FF9CC8` | `#A8004F` |
| `pad_done_bg` | `#EDE4B8` | `#2E2E2E` | `#D5EBDF` | `#DCD1F3` | `#1F3A5A` |
| `pad_done_text` | `#4A4630` | `#A6A6A6` | `#35493E` | `#40375A` | `#A9BBD3` |
| `faint_candidate_open` | `#858585` | `#8A8A8A` | `#858585` | `#858585` | `#7488A2` |
| `faint_candidate_crossed` | `#9E9E9E` | `#747474` | `#9E9E9E` | `#9E9E9E` | `#70839A` |
| `faint_cross_mark_hand` | `#E0508F` | `#C25A92` | `#E0508F` | `#E0508F` | `#C25A92` |
| `faint_cross_mark_auto` | `#5C7BE0` | `#7C93D6` | `#5C7BE0` | `#5C7BE0` | `#7C93D6` |

Why each exists, and what was reused instead:

- **Medals.** Gold, silver and bronze for places 1 to 3 on Top 10 and for the trophy badges that are tiers (the solved counts, the streak flames). The three are the same in every skin because gold, silver and bronze are what they are. `medal_ink` is the number and glyph on them, 4.5:1 on each (11.4).
- **Pad counts and the done key** (11.7): the count on a key needs its own pair on each face (`pad_count_place`, `pad_count_cross`), and the done key has its own quiet face and digit (`pad_done_bg`, `pad_done_text`).
- **Light ring** (11.9): four greys and tints for Settings, Light candidates.
- **Reused, no new token:** the calendar states (11.5) use `surface_bg`, `sticker_bg`, `celebrate_bg`, `mode_toggle_active_*`, `button_disabled_*` and their text tokens; locked badges use the disabled tokens; badge fills use the sticker, hint tag, primary, celebrate, danger and medal tokens with their own text tokens; confetti uses `celebrate_bg`, `sticker_bg`, `button_primary_bg`, `medal_gold` and `outline`; the group flash uses `outline` and `cell_bg`.

### 11.2 Main menu

```
┌──────────────────────────────────────┐ safe top + 8
│         ╔══════════════╗             │ wordmark, as 7.1
│         ╚══════════════╝             │
│            ┌────────┐                │ hero 64 to 200
│            └────────┘                │
│ [ CONTINUE                         ] │ BUTTON_PRIMARY, 56 (only with a puzzle)
│ [ MEDIUM, 12:48                    ] │
│ [ NEW PUZZLE    ] [ DAILY          ] │ row of two, 56, 12 apart
│ [ LESSONS       ] [ SCORES         ] │ row of two, 56
│ [ SETTINGS      ] [ ABOUT          ] │ row of two, 56
│                                      │ 8 between faces
│         [ BUY ME A COFFEE ]          │ UiKit.coffee_button, 48 touch
└──────────────────────────────────────┘ safe bottom - 8
```

- **Rows.** Continue full width, then three rows of two, 56 dp faces, 12 dp apart. Reading order: Continue, New puzzle, Daily, Lessons, Scores, Settings, About, Buy me a coffee. Four rows of 56, three gaps of 12 and the 4 dp shadow: 264 dp, exactly as before, so every height figure of 7.1 and 4.11 holds unchanged (hero 81 dp at the smallest stacked window, 200 at 360 by 800).
- **Which button is primary.** With a puzzle in progress, Continue is the one primary button and New puzzle, Daily and the rest are secondary. With no puzzle in progress there is no Continue row, and **New puzzle becomes primary: the left button of its row**. Daily stays secondary, because most visits start a puzzle of the player's own choice, and Daily is the second thing to try. The row stays two halves either way, so the screen does not jump when a puzzle appears. Without Continue the stack is 3 rows, 196 dp, and the hero gets the 68 dp it gives back (7.1).
- **Stats moves** to Scores (11.3): the old Stats button is now Scores, which opens the Scores screen on its Top 10 tab. Settings and About are unchanged.
- **Widths.** The faces share the column, 12 dp apart. The two halves of a row are `BUTTON_HALF` and, for New puzzle when no puzzle is in progress, `BUTTON_HALF_PRIMARY` (11.12): the button styles with side padding `space_s` (8) instead of `space_m` (12). Continue stays a full width `BUTTON_PRIMARY`. A half face needs its label plus 2 x (outline 2 + padding 8) = 20 dp.
  - Smallest stacked window, column 304: a half is (304 - 12) / 2 = 146 dp, 142 for the face (4 dp shadow). The longest label, NEW PUZZLE in the button role, is 98 dp: it needs 118, 24 dp to spare. (With `space_m` it would need 126.)
  - Smallest side by side window, content 567: the halves are (567 - 24) / 2 = 271.5, the right half's row of two (271.5 - 12) / 2 = 129.8 dp, 125.8 for the face. NEW PUZZLE needs 118 with `space_s` padding and has 125.8: 7.8 dp to spare. With `space_m` it would need 126 and not fit, which is why the half buttons have their own padding.
  - DAILY 45, LESSONS 68, SCORES 59, SETTINGS 73 and ABOUT 53 dp all fit with room to spare.
- Side by side the screen is the halves of 4.11: the right half holds the stack of 264, the left half the wordmark, hero and Buy me a coffee. Nothing moves.
- Colors, all pairs already held: `button_primary_text` on `button_primary_bg`, `button_text` on `button_bg`.

### 11.3 Scores screen

Opens from the main menu's SCORES (on the Top 10 tab), from the old STATS entry (on Stats, `AppService.STATS`) and with the payload `&"trophies"` (on Trophies). Title row as every screen (`UiKit.title_row("Scores", space_s, back)`, TITLE reading SCORES), then the tab row, then one body.

```
┌──────────────────────────────────────┐ safe top + 8 = 40
│ [<]  SCORES                          │ title row 48
│ [ TOP 10 ] [ STATS ] [ TROPHIES ]    │ tab row 48 (faces 40), TOP 10 sunk
│ [<]  [     ALL LEVELS      ]  [>]    │ stepper row 48
│ ┌──────────────────────────────────┐ │ CARD
│ │ (1)  595                         │ │ medal 28, score VALUE
│ │      Hard, 22:30, 2 hints, 2 Dec │ │ detail line BODY_SMALL
│ │ ──────────────────────────────── │ │ RULE
│ │ (2)  580               [cal] DAILY│ │ Daily mark at the right of the score line
│ │      Medium, 11:05, 0 hints, 30 N│ │
│ │ ──────────────────────────────── │ │
│ │  4   410                         │ │ plain number from place 4
│ │      Easy, 9:12, 1 hint, 28 Nov  │ │
│ │ ...                              │ │ the list scrolls inside the card
│ │ ──────────────────────────────── │ │
│ │ TOTAL SCORE             12,345   │ │ caption, VALUE; fixed under the list
│ └──────────────────────────────────┘ │
└──────────────────────────────────────┘ safe bottom - 8
```

**Tab row.** Three `TAB_BUTTON`s (11.12) sharing the column with `space_s` (8) gaps: Top 10, Stats, Trophies. A tab is a toggle that looks like the mode buttons: raised in `mode_toggle_bg` with `mode_toggle_text`, and the active one sunk into its shadow and inverted in `mode_toggle_active_bg` and `mode_toggle_active_text`, so the active tab shows by position and by inversion, not by color alone. The face is 40 dp tall (`Layout.ICON_FACE`) in a 48 dp touch area, the row is 48 tall. Labels in the button role (14 dp Heavy capitals): TOP 10 54, STATS 46, TROPHIES 76 dp. A face is (304 - 16) / 3 = 96 dp, 92 for the face with its shadow; the longest needs 76 + 2 x (outline 2 + padding `space_xs` 4) = 88. 4 dp to spare at 304; every wider column has more. Android Back on any tab goes to the screen before, not to the previous tab. A tab change is instant (no animation); the body scrolls to its top.

**Top 10 tab.**

- **Stepper row** (48 tall): previous and next `ICON_BUTTON`s (40 dp faces with the `BACK` and `NEXT` icons, 48 dp touch areas) at the two ends, and between them, filling the rest, a `CARD` face 40 dp tall holding the value centered in `HEADING`: ALL LEVELS (89 dp), BEGINNER (83), EASY, MEDIUM, HARD, EXPERT. At 304 the value face is 304 - 2 x 48 - 2 x 8 = 192 dp wide; the longest value needs 89 + 28 = 117. The two buttons step through six values (All levels, then the five levels) and **stop at both ends** (decided, GDD 17): Previous is disabled, hatched (4.2), on All levels, and Next on Expert. Tapping the value does nothing. The value is the only label of the stepper, so it also says which list shows.
- **The list card** (`CARD`, padding `space_m`): 10 rows at most, each a two line row, 40 dp tall, with a `RULE` of 2 dp between rows (row pitch 42 dp). Left to right inside a row:
  1. **Place**, a 28 dp box. Places 1 to 3: a medal drawn in code, a 28 dp circle in `medal_gold`, `medal_silver` or `medal_bronze` with a 2 dp `outline` ring and the digit 1, 2 or 3 on it in `medal_ink` (button role, no capitals, 14 dp), so a medal is told by its number and its shape, never by its color. Places 4 to 10: the number alone in `VALUE`, right aligned in the same box, no medal.
  2. **Score** in `VALUE` on the top line (1000 is 41 dp wide), and under it the **detail line** in `BODY_SMALL`, `text`: "Hard, 22:30, 2 hints, 2 Dec 2026" (level, time, hints, date, commas, GDD 17). The level is always in the line, for All levels and for a single level alike. An entry with no date (the clock gave none) leaves the date and its comma out, "Expert, 1:01:40, 3 hints". A line that is too long for the row wraps to a second line and the row grows by one 17 dp line; it is never cut off and never steps down.
  3. **Daily mark**, only for an entry made by a daily puzzle: at the right of the top (score) line, right aligned, the 12 dp `CALENDAR` icon in `text_muted`, 4 dp, then "Daily" in `CAPTION`, `text_muted` (about 42 dp wide in all). The detail line has the full row width under it, so the mark never meets it.
  - **Row height.** Two lines, 54 dp, plus the 2 dp `RULE`: **row pitch 56 dp** (as built; the first draft's 42 was for one line). At 360 by 800 the list view is 494 dp, so 8 rows show whole and the 9th and 10th scroll: the list is a scroll, the scroll bar shows, and a row cut by the fold is normal. At the smallest window (view 253) four rows show.
  - Row width at the smallest column: the card is 304 - 4 = 300 wide, 272 inside its outline and padding. Place 28 + 8 leaves 236 for the detail line. The longest ordinary line, "Beginner, 30:00, 4 hints, 20 Nov 2026", is 214 dp: it fits.
- **Total score.** Fixed at the bottom of the card, under a `RULE` with `space_s` above and below: `TOTAL SCORE` in `CAPTION` at the left and the sum in `VALUE` at the right (28 dp row, 38 with the rule and gaps). It is always visible; the list scrolls above it.
- **Empty state.** When the list has no entries the list area shows, centered, a 32 dp `MEDAL` icon in `text_muted` and under it the GDD text in `BODY_MUTED` ("No scores yet. Solve a puzzle to get on the board.", about 310 dp, so two lines at 272), inside the card. Total score still shows "0".
- **Scrolling.** The list scrolls in the card between the stepper and the total, with the scroll bar the other lists use and `horizontal_scroll_mode` disabled. The stepper and the total never scroll.

**Stats tab.** The current Stats content, unchanged (7.10), in a `ScrollContainer` under the tab row. Its own title row is gone: Scores' title row serves. The old stats screen's back button is the Scores back button.

**Trophies tab** (details of the badge in 11.4).

```
│ [ TOP 10 ] [ STATS ] [ TROPHIES ]    │ tab row 48, TROPHIES sunk
│ (cup) 7 OF 20  [██████░░░░░░░░░░░░]  │ count row 48: icon 24, HEADING, STAT_BAR
│ Tap a trophy to see how to earn it.  │ hint line, BODY_SMALL, `text_muted`, 17
│  ┌──────┐ ┌──────┐ ┌──────┐ ┌──────┐ │ 4 columns of 76 at 304; 5 from 380 wide
│  │ star │ │shield│ │shield│ │ lock │ │ badges 56, 4 gap, title CAPTION
│  └──────┘ └──────┘ └──────┘ └──────┘ │ up to two lines
│  FIRST      BEGIN-    EASY      ...    │
│  SOLVE      NER                        │
│  ...                                  │ 5 rows of 4, then scrolls
```

- **Count row**, 48 tall: the 24 dp `TROPHY` icon in `text`, "7 of 20" in `HEADING` (59 dp), and a `STAT_BAR` (16 dp tall, `chart_bar` on `surface_alt_bg`) filling the rest, 7 over 20 full. 24 + 8 + 59 + 8 = 99, the bar gets 205 of 304.
- **Hint line.** Under the count row, 4 dp below it: "Tap a trophy to see how to earn it." in `BODY_SMALL`, `text_muted`, one line (GDD 17). It stays whole; the detail of a tapped trophy is the dialog below, not a line here (decided). The grid starts 8 dp under it.
- **Grid.** Twenty cells in the order of `Trophies.IDS`, left to right then down. Columns: 4 when the body is under 380 dp wide, else 5 (a cell is at least 76 dp: the widest single word title, GRADUATE, is 61 dp in `CAPTION` and the cell leaves 72). A cell is a `BADGE_BUTTON` (11.12), flat, 76 dp wide at 304: the 56 dp badge centered at the top, 4 dp, then the title in `CAPTION` (10 dp Heavy capitals, `text_muted`), centered, wrapped, two lines at most (THREE IN A ROW is 95 dp: two lines). Cell height 56 + 4 + 26 = **86** (two caption lines are 26 dp, not 24), rows 8 apart. At 320 wide the scroll bar leaves cells about 74 dp wide, so the title wraps at the cell width less 8, never more than 68 dp. The whole cell is the touch target: 74 by 86 at the smallest, at least 48 both ways. Pressing a cell sinks its badge's face by `shadow_offset` as a key does and puts a `surface_alt_bg` face behind the cell.
- **Earned and locked.** Earned badges are in color with outline, hard shadow and their glyph. A locked badge keeps its silhouette but is drawn flat: face `button_disabled_bg`, outline `button_disabled_outline`, no shadow, the disabled hatch across it (`hatch_w`, `hatch_gap`, `button_disabled_hatch`, clipped to the shape) and, instead of the glyph, the 24 dp `LOCK` icon in `button_disabled_text` at the center. So locked differs from earned by shape (hatch, lock, no shadow, no glyph), as a disabled button differs from a button (4.2), not by color. It stays tappable: its detail says how to earn it.
- **Detail** (a tap on a badge). A `DIALOG` over the `SCRIM` (7.4: `Motion.appear`, Back and a tap on the scrim close it), card at most 328 wide:

```
┌────────────────────────────────────┐ DIALOG, padding 16
│            ┌──────────┐            │ BadgeView 96, centered
│            │  badge   │            │
│            └──────────┘            │
│              SPEEDY                │ HEADING, centered
│  Solve a puzzle in half the par    │ BODY, centered, 3 lines at most
│  time or less.                     │
│         EARNED 2 DEC 2026          │ CAPTION (or NOT EARNED YET)
│ [ CLOSE                          ] │ BUTTON_SECONDARY, 48 face
└────────────────────────────────────┘
```

  Stacked: padding 16 + outline 2 = 18 on each side (36), badge 96 + 4 shadow 100, 8, title 19, 4, description up to 3 lines 55, 8, date line 12, 12, close 48: 36 + 100 + 8 + 19 + 4 + 55 + 8 + 12 + 12 + 48 = **302 dp**, inside the 491 dp content box. Text width 328 - 36 = 292. The card never exceeds the content box (4.11). **Side by side** (content under 400 dp tall) the card lays out in two columns so it fits 264: the 96 dp badge at the left (100 with its shadow), 12 dp, then the title, description (180 dp wide, 3 or 4 lines, 73 dp), date and, under both, the close button: 36 + (19 + 4 + 73 + 8 + 12 = 116, taller than the badge) + 12 + 48 = 212 dp, inside 264. A locked badge's detail shows the badge drawn locked at 96 dp, the description, and "Not earned yet" in `CAPTION`. Colors: `text` and `text_muted` on `surface_bg`.

**Side by side, the whole Scores screen** (567 by 264). The tab row becomes a **rail**: three tab buttons stacked at the left under the title row, 128 dp wide (face 124), 48 tall with 8 dp gaps (160 dp), and the body takes the rest to the right, 567 - 128 - 16 = 423 dp wide and 264 - 48 - 8 = 208 tall. The title row spans the full width. The rail saves the 56 dp the tab row costs stacked. TROPHIES needs 88 of the rail's 124. Top 10 body: stepper 48, gap 8, card 152 (inner 124, less 38 for the total, a list view of 86 dp: two rows and a bit; the list scrolls). Larger side by side windows give more: the inner top half (content 674 by 352) shows about four rows. Trophies: 5 columns of 84.6, count row 48 and the grid scrolls in 152. Stats scrolls in 208. Everything is a scroll or fits; nothing is cut off.

**Stacked, the arithmetic at 304 by 491.** Title row 48, `space_s` 8, tab row 48, 8, so 112 are fixed above the body, 379 left. Top 10: stepper 48 + 8 = 56, card 323 (face 319): inner 319 - 28 = 291, less the total block 38 leaves a list view of 253 dp, six rows. Trophies: count row 48 + 8, grid view 323 (three rows and a part). Stats: 379 scroll. At 360 by 800 (content 344 by 728): the Top 10 card is 728 - 168 = 560, a list view of 494: all ten rows (420 + 18 for rules) fit without scrolling. All wide enough.

### 11.4 Trophy badges and medals

`Badges.draw(canvas, id, rect, skin, earned)` draws one badge in a square `rect` (ui-motion-artist). Every badge is a medallion (a silhouette from polygons, arcs and circles), a fill color from the tokens and one glyph. Nothing is an image.

**Sizes.** The badge square is 56 dp in the grid and 96 dp in the detail card; the silhouette is drawn in the square minus the hard shadow at the right and bottom, so the badge never leaves its rect.

| | At 56 dp | At 96 dp |
| --- | --- | --- |
| Outline, `outline` | 2 dp (`outline_w`) | 3 dp |
| Hard shadow, `shadow`, right and down | 3 dp | 4 dp (`shadow_offset`) |
| Silhouette box | 53 by 53 | 92 by 92 |
| One digit glyph, Heavy, `medal_ink` or the fill's text token | 18 dp | 32 dp |
| Two or three digit glyph | 13 dp | 22 dp |
| Icon glyph | 24 dp | 40 dp |
| Level pips | 5 dp squares, 2 dp apart (33 wide) | 8 dp squares, 3 dp apart (52 wide) |
| Lock icon on a locked badge | 24 dp | 40 dp |

All coordinates below are shares of the silhouette box, origin top left. Outline is centered on the silhouette edge. Digits are drawn in the Heavy font of the `pad_digit` role (`ThemeFactory.role_font`, 26 dp Heavy, width 1.0) at the size above, centered on their ink box. Text and icons use the text token that pairs with the fill (the checker holds each: `sticker_text` on `sticker_bg`, `hint_tag_text` on `hint_tag_bg`, `button_primary_text` on `button_primary_bg`, `celebrate_text` on `celebrate_bg`, `button_danger_text` on `button_danger_bg`, `medal_ink` on the three medals).

**The silhouettes.**

| Shape | Points, as shares (x, y) | Used by |
| --- | --- | --- |
| `SHIELD` | (0.10, 0.06), (0.90, 0.06), (0.90, 0.50), (0.84, 0.70), (0.70, 0.86), (0.50, 0.98), (0.30, 0.86), (0.16, 0.70), (0.10, 0.50) | the five level badges |
| `STAR` | five points, outer radius 0.50 and inner radius 0.22 around (0.50, 0.53), tip up | `first_solve` |
| `HEXAGON` | pointy top, radius 0.50 around (0.50, 0.50) | `all_levels` |
| `CIRCLE` | radius 0.50 around (0.50, 0.50) | `no_hints`, `expert_no_hints`, `speedy`, `graduate` |
| `OCTAGON` | a square with its corners cut by 0.22, edges from 0.04 to 0.96 | `high_score` |
| `ROSETTE` | a disc of radius 0.38 around (0.50, 0.40) and two ribbon tails: polygons (0.30, 0.70), (0.44, 0.70), (0.38, 0.98), (0.24, 0.90) and the mirror about x = 0.5 (one silhouette) | `solved_10`, `solved_50`, `solved_100` |
| `FLAME` | (0.50, 0.02), (0.60, 0.20), (0.76, 0.36), (0.88, 0.58), (0.84, 0.82), (0.50, 0.98), (0.16, 0.82), (0.12, 0.58), (0.24, 0.42), (0.36, 0.52), (0.40, 0.28), back to the tip. **As built: 17 points with rounded flanks** (the list is the 11 point first draft; the built points are the shipped shape) | `streak_3`, `streak_7`, `streak_30` |
| `CALENDAR` | rounded rectangle from (0.06, 0.12) to (0.94, 0.96), corner radius 0.10, with two ring tabs, rectangles (0.26, 0.02) to (0.34, 0.20) and (0.66, 0.02) to (0.74, 0.20), and a header band across the top 0.30 of the face in the outline color | `daily_first`, `full_month` |

**The twenty badges.**

| Id | Shape | Fill | Glyph | Family |
| --- | --- | --- | --- | --- |
| `first_solve` | `STAR` | `medal_gold` | digit 1 | first |
| `solve_beginner` | `SHIELD` | `sticker_bg` | digit 1, pips: 1 filled of 5 | levels |
| `solve_easy` | `SHIELD` | `hint_tag_bg` | digit 2, 2 of 5 pips | levels |
| `solve_medium` | `SHIELD` | `button_primary_bg` | digit 3, 3 of 5 pips | levels |
| `solve_hard` | `SHIELD` | `celebrate_bg` | digit 4, 4 of 5 pips | levels |
| `solve_expert` | `SHIELD` | `button_danger_bg` | digit 5, 5 of 5 pips | levels |
| `all_levels` | `HEXAGON` | `medal_gold` | the `STAR` icon | full set |
| `no_hints` | `CIRCLE` | `celebrate_bg` | the `HINT` icon with a falling slash across it in the glyph color, 0.07 of the box thick | skill |
| `expert_no_hints` | `CIRCLE` with a second ring at radius 0.40 | `medal_gold` | the `HINT` icon with the slash | skill |
| `speedy` | `CIRCLE` | `sticker_bg` | a lightning bolt polygon: (0.56, 0.18), (0.34, 0.54), (0.48, 0.54), (0.42, 0.82), (0.66, 0.44), (0.52, 0.44) | skill |
| `high_score` | `OCTAGON` | `button_primary_bg` | the text "1000" at the two or three digit size of the table above (13 dp at 56, 22 dp at 96) | skill |
| `solved_10` | `ROSETTE` | `medal_bronze` | the number 10 on the disc | counts |
| `solved_50` | `ROSETTE` | `medal_silver` | 50 | counts |
| `solved_100` | `ROSETTE` | `medal_gold` | 100 | counts |
| `daily_first` | `CALENDAR` | `surface_bg` face, band `celebrate_bg` | the `CHECK` icon below the band | daily |
| `streak_3` | `FLAME` | `medal_bronze` | digit 3 on the lower body | streaks |
| `streak_7` | `FLAME` | `medal_bronze` | digit 7 | streaks |
| `streak_30` | `FLAME` | `medal_bronze` | 30 | streaks |
| `full_month` | `CALENDAR` | `medal_gold` face, band in outline | a 4 by 3 grid of 3 dp squares in `medal_ink` below the band | daily |
| `graduate` | `CIRCLE` | `hint_tag_bg` | a mortarboard: a rhombus (0.50, 0.28), (0.82, 0.42), (0.50, 0.56), (0.18, 0.42), a cap polygon (0.32, 0.50), (0.32, 0.64), (0.50, 0.72), (0.68, 0.64), (0.68, 0.50) and a tassel line from (0.82, 0.42) down to (0.82, 0.62) | learning |

- **Families read at a glance.** The five level badges share the shield and show the level as a digit and as pips, so the order from Beginner to Expert reads without color. The three streaks share the flame and differ only by the number, 3, 7, 30. The three solved counts share the rosette, rising in metal (bronze, silver, gold) and in the number, 10, 50, 100. The two daily calendars share their silhouette. The four skill badges are circles or an octagon with a glyph each. The five level colors are the sticker, hint tag, primary, celebrate and danger tokens, each in its own skin's hue, with their own text tokens.
- **Pips** (level shield): five squares in a row centered at 0.74 of the box height; the first n are filled in the glyph color, the rest are outlined squares of 1 dp in the glyph color (as `LevelPips`). The digit sits at 0.40 of the box height.
- **Not earned** (any badge): the locked look of 11.3: the same silhouette in `button_disabled_bg` with `button_disabled_outline`, no shadow, hatch clipped to the silhouette (`Geometry2D.intersect_polyline_with_polygon` or a polygon clip), and the `LOCK` icon centered in `button_disabled_text`; no digit, pips or glyph. Pair held: `button_disabled_text` on `button_disabled_bg` and on `button_disabled_hatch`, 3:1.
- **Rulings of 2026-12-03 on the built badges.** (1) `high_score` shows "1000" at the two or three digit size, 13 dp at 56 and 22 dp at 96. The first draft's 0.11 of the box was 6 dp, under the 11 dp floor of 3.4; "1000" at 13 dp is about 31 dp wide in the 53 dp box and reads (badge sheet). Any text of four or more digits uses that size. (2) The `FLAME` and `MEDAL` icon points of 11.11 may move by up to 1.6 units to keep the mitered stroke inside the 24 unit grid; the shape and the number of points stay as drawn. The built flame has a blunted tip, two points at y 3.6. (3) The `full_month` grid squares are 0.055 of the box (3 dp at 56, 5 dp at 96, at least 2 dp), not a fixed 3 dp, so the grid keeps its share at 96. All three are accepted and are the shipped values.
- **Unknown id:** draws nothing.
- **Medal on the Top 10 list** (`Badges.draw_medal(canvas, place, rect, skin)`, place 1 to 3, a new function of the contract, 11.15): a circle in the medal color with a 2 dp `outline` ring and the place digit, no shadow, 28 dp square on the list and 24 dp on the completion receipt.
- **Why every badge reads:** the silhouette is delimited by the `outline` ring (held at 3:1 on every card), the fill by the medal or sticker colors, and the glyph by its own text token at 4.5:1. The checker also holds that each medal's edge, by ink or by its own fill, is 3:1 on the card (11.14).

### 11.5 Daily screen

Title row `UiKit.title_row("Daily puzzles", space_s, back)` (TITLE, 155 dp wide), then one `ScrollContainer` (horizontal scrolling disabled) holding one column: streak card, month card, day block, `space_m` (12) apart, with the shadow room under the last. The title row stays put. The column is `min(W, COLUMN_MAX)` wide, as every list (4.9).

```
┌──────────────────────────────────────┐
│ [<]  DAILY PUZZLES                   │ title row 48
│ ┌──────────────────────────────────┐ │ streak CARD, 76
│ │ (flame)  STREAK    BEST STREAK   │ │ 48 dp CELEBRATE badge with the flame
│ │          4 days    9 days        │ │ CAPTION over VALUE
│ └──────────────────────────────────┘ │
│ ┌──────────────────────────────────┐ │ month CALENDAR_CARD
│ │ [<]    DECEMBER 2026         [>] │ │ header 48: ICON_BUTTONs, VALUE
│ │ MON  TUE  WED  THU  FRI  SAT  SUN │ │ weekday names, CAPTION, 14
│ │┌────┬────┬────┬────┬────┬────┬────┐│ day cells, 7 columns, 48 tall,
│ ││    │  1 │  2 │  3 │  4 │  5 │  6 ││ 1 dp lines between them
│ ││  7 │  8 │  9 │ 10 │ 11 │ 12 │ 13 ││ past, done (check), all five (star),
│ ││ 14 │ ...                         ││ today (inner ring), selected (inverted),
│ │└────┴────┴────┴────┴────┴────┴────┘│ future (hatched)
│ └──────────────────────────────────┘ │
│  Today                               │ day block header: VALUE
│ [ BEGINNER                  ■□□□□  ] │ LIST_BUTTON, 64, gaps 12
│ [ (v) Solved: 595 points, 22:30    ] │ caption with a check icon
│ [ EASY                      ■■□□□  ] │
│ [ Not solved yet                   ] │
│ [ MEDIUM                    ■■■□□  ] │
│ [ (>) In progress                  ] │ play icon
│ ...                                  │
└──────────────────────────────────────┘
```

**Streak card** (`CARD`, 76 dp tall with its padding): a 48 dp square `CELEBRATE_STICKER` panel holding the 32 dp `FLAME` icon in `celebrate_text` (pair held), then 12 dp, then two columns, `space_m` apart, each a `CAPTION` label over a `VALUE`: "Streak" with "4 days" and "Best streak" with "9 days". Widths: 48 + 12 + 63 (the wider of STREAK 42 and "30 days" 63) + 16 + 74 (BEST STREAK) = 213 of 272. A streak of zero reads "0 days".

**Month card** (`CALENDAR_CARD`, 11.12: a `CARD` with 2 dp side padding and `space_m` above and below):

- **Header row**, 48 tall: previous and next month `ICON_BUTTON`s (48 dp touch areas, `BACK` and `NEXT` icons), the month title in `VALUE` ("December 2026", 130 dp) centered. Previous is disabled (hatched, 4.2) at January 2026, next at the current month.
- **Weekday row**, 14 dp: Mon Tue Wed Thu Fri Sat Sun in `CAPTION` (the GDD words, shown in capitals by the role; decided), `text_muted`, one per column, centered (Monday first, as `CalDate.weekday`).
- **Day grid**: seven columns, up to six rows of 48 dp, no gaps. The cells share 1 dp lines in `line_cell` (the weight and color of the board's cell lines) and the grid has the card's outline around it, so it reads as a small board. Day numbers in `HEADING` (19 dp wide for two digits), centered. Cells before the first and after the last day of the month are empty and take no taps.
- **Size, and the exception to 4.4.** Seven columns across the card's inner width: 304 - 4 (shadow) - 4 (outline) - 4 (padding) = 292, so a cell is **41.7 dp wide and 48 dp tall** at the smallest window, 47.4 wide at 360 by 800 (content 344) and 48 or more from a content box of 352 dp. Seven touch areas of 48 would need 336 dp, more than a 320 dp phone has. **Decision: the day cells are 48 dp tall and as wide as the column gives, never under 41.7 dp, and this is a named exception to 4.4, as the 81 board cells are** (4.4 lists it). Why it is safe: neighbors are the same kind of control, selecting a day costs nothing and a tap on another day undoes it, and starting a puzzle needs a second tap on a level row below. The alternatives, 48 by 48 cells, would need a sideways scroll or a two column month, both worse for a calendar everyone knows.
- **Cell states, all distinct without color alone.** Each state has a face, a number color and at least one shape:

| State | Face | Number | Shape cue |
| --- | --- | --- | --- |
| Future (cannot be selected) | `button_disabled_bg` | `button_disabled_text` | the disabled hatch across the cell, drawn with **twice `hatch_gap`** so 47 dp cells do not look dense; taps do nothing |
| Past, nothing solved | `surface_bg` | `text` | none (plain) |
| Done (at least one level) | `sticker_bg` | `sticker_text` | a 12 dp `CHECK` icon at the bottom right, in the number color |
| Done all five | `celebrate_bg` | `celebrate_text` | a 12 dp `STAR` icon at the bottom right |
| Today | the face of its state (past plain, or done) | its state's | a 3 dp ring inset 2 dp from the cell edge, in the number color, and the number underlined 2 dp |
| Selected | `mode_toggle_active_bg` | `mode_toggle_active_text` | inverted, with a 3 dp `outline` frame drawn over the lines; the check or star and the today ring stay, in the active text color |

  The day cells are `DAY_BUTTON`, `DAY_BUTTON_DONE` and `DAY_BUTTON_ALL` (11.12: one per face; each is a toggle whose pressed look is the selected look, and each is disabled hatched for the future; the check, star, ring and underline are drawn by the cell's code). A cell that is today, selected and done shows the inverted face, the check, the ring and the underline. Pairs, all held: `text` on `surface_bg`, `sticker_text` on `sticker_bg`, `celebrate_text` on `celebrate_bg`, `mode_toggle_active_text` on `mode_toggle_active_bg`, `button_disabled_text` on `button_disabled_bg` (3:1).
- Tapping a selectable cell selects it at once (no animation) and the day block below follows. The screen opens with today selected.
- Height at 304: card padding (2 + 12) x 2 = 28, header 48, gap 8, weekday row 14, gap 4, grid 5 rows 240 (6 rows 288): 342 for a five week month, 390 for six.

**Day block**: not a card, so no outline sits inside an outline. A header row in `VALUE`: "Today" when the selected day is today, else the date ("2 Dec 2026"). **No sticker** (decided): the word is enough and the selected cell shows today's ring. Then five `LIST_BUTTON` rows, 64 dp tall, 12 dp apart (the level select rows, 7.3). Each row has the level name in `HEADING` and the five pips (`LevelPips`, 10 dp squares, as on level select) at the right, and under the name the caption in `BODY_SMALL`:

- "Not solved yet", no icon;
- "In progress", with a 14 dp `PLAY` icon before it;
- "Solved: 595 points, 22:30", with a 14 dp `CHECK` icon before it.

So the three states differ by an icon and by words, not by color; a solved row's face is the normal list face. Width: the row is 300 wide, 272 inside its outline and padding; the longest caption, "Solved: 1000 points, 1:02:05", is 172 dp, plus the icon and gap 18 = 190, then a gap of 12 and the pips, 66: 268 of 272, 4 dp to spare (a longer text wraps to a second line and the row grows by one 17 dp line). Tapping a row starts or resumes that puzzle (GDD 18; the confirm dialog of 7.4 when another puzzle is in progress). Rows are secondary buttons; none is primary.

**Height.** At 304 by 491 the scroll area is 491 - 48 - 8 = 435: the streak card 80 + 12, the month card 346 + 12 (394 with a sixth row), the day block header 28 + 8 and five rows of 64 with four gaps of 12 (368): about 880 dp, so the column scrolls, and the player scrolls to the day block. At 360 by 800 (content 344 by 728, area 672) the streak card and the month card show whole with the first rows of the day block. Scrolling is the design of this screen (4.9).

**Side by side** (567 by 264): the same one column, `min(W, 600)` = 567 wide, the title row fixed and the column scrolling in 208 dp. Day cells are (567 - 12) / 7 = 79 wide by 48 tall. This is as built and passes.

**Wide windows: two columns (nice to have, not needed for the 1.1 release).** The Galaxy Z Fold5's inner screen (about 690 dp wide) and a wide split screen give a 600 dp column with day cells 85 wide by 48 tall, a stretched calendar and the day block two screens down. When the content box is **652 dp wide or more** (any height; 336 + 16 + 300 = 652, and at 640 the right column's longest caption does not fit), the screen below the title row becomes two columns, `space_m` (16, `SIDE_GAP`) apart, centered as a group in the content box:
- **Left column, 336 to 360 wide** (`min(360, W - 16 - 300)`, never under 336, the width seven 48 dp cells need): the streak card, `space_m`, the month card. Cells are 47 to 50 wide by 48 tall. The column scrolls on its own when the window is shorter than 438 + 8 dp.
- **Right column, the rest (at least 300, at most 600 so the group stays centered on tablets)**: the day block, its header and the five level rows at 64 dp, 12 apart. It scrolls on its own when the window is shorter than 36 + 8 + 5 x 64 + 4 x 12 + 4 = 416 dp. Selecting a day updates it in place and does not scroll the left column.
- Each column has its own scroll bar and `horizontal_scroll_mode` disabled; the title row stays put; nothing else changes (states, text, sizes of the rows). Below 652 dp it is the one column of this section. At 690 by 829 both columns show whole, with no scrolling at all.

### 11.6 Completion screen

New receipt lines, the new trophy stickers and the confetti, on the screen of 7.9.

```
│              ✶ starburst ✶             │ unchanged (hidden when the window is short, 7.9)
│            ╔═══════════════╗           │
│            ║   SOLVED!     ║           │
│                 (HARD)                 │
│  ╔═[bolt] New trophy: Speedy ═╗        │ trophy STICKERs FIRST in the scroll, up to 4,
│  ╔═[1] New trophy: First solve ═╗      │ 30 dp each, all leaning the same way
│ ┌────────────────────────────────────┐ │ receipt CARD (the rest of the scroll)
│ │ TIME                         22:30 │ │ rows 32 dp apart (4 dp gaps)
│ │ POINTS AFTER HINTS             420 │ │
│ │ TIME BONUS                     175 │ │
│ │ ────────────────────────────────── │ │
│ │ SCORE                          595 │ │
│ │ HINTS USED                       2 │ │
│ │ ────────────────────────────────── │ │ RULE, 4 above and below
│ │ TOP 10 PLACE              (3) 3 in Hard │ medal 24 before the text, places 1 to 3
│ │ DAILY PUZZLE            2 Dec 2026 │ │ only for a daily puzzle
│ │ DAILY STREAK            (f) 4 days │ │ flame 16, only for a daily puzzle
│ └────────────────────────────────────┘ │
│ [ PLAY AGAIN        ] [ MENU         ] │ pinned
│          [ BUY ME A COFFEE ]           │ pinned
```

**Ruling of 2026-12-03 (the trophy stickers were cut by the fold).** At 360 by 800 the first build put the receipt (394 dp) before the stickers in a 516 dp scroll area, so the second sticker was cut: the player's proudest screen lost its news. The fix has three parts, all small:
1. **Order: the trophy stickers come first in the scroll, above the receipt.** The news is the first thing under SOLVED! and the level sticker, at every window height; what the fold cuts is the end of the receipt (the Top 10 place and daily lines), which is the least urgent part. (GDD 21.4 and AT-96 say "after the receipt lines"; the lead game designer changes the order word there. The stickers' words do not change.)
2. **Compact stickers.** The earned badge is `UiSizes.TROPHY_BADGE` **24 dp** (was 32). A one line sticker is **30 dp** tall (`UiSizes.TROPHY_STICKER_H`) with **3 dp vertical padding**, as built: the sticker style's own padding would make 30 dp stickers about 40 dp each, and alternating leans need tilt room between rows, which together would make four stickers about 212 dp, not 132. So **all stickers lean the same way** (`sticker_tilt`, counterclockwise), which lets rows sit **4 dp apart** (`space_xs`, was `space_s` 8) without touching, with a little room at the two ends of the block for the swing. A two line sticker ("New trophy: Three in a row" at 304 only) is taller by one line. **At most four stickers show:** with four trophies or fewer every trophy has its own sticker; with five or more, three stickers and one `CELEBRATE_STICKER` "And N more" (N is 2 or more). So the first puzzle ever (First solve, Beginner, On my own and Speedy) shows four names, never "And 1 more". The block is 4 x 30 + 3 x 4 = **132 dp** at most plus the swing room at its ends, 8 dp below it before the receipt.
3. **A tighter receipt.** The gap between receipt rows is `space_xs` **4 dp** instead of `space_s` 8: the row pitch is 32, not 36. The receipt with one New best tag and every other line (rank, daily puzzle, streak) is **about 354 dp** as built (the first estimate of 346 left out the tag's height), instead of 394. The `RULE` keeps 4 dp above and below.

Budget at 360 by 800 (scroll area 516): 132 + swing room + 8 + 354 = about 500 dp, so **everything shows** (checked in the screenshot with four trophies and every line, `360x800-light-completion_4trophies.png`). At 320 by 568 (area about 284) the stickers show first and the receipt scrolls under them; with one or two trophies (30 to 64 dp) Time, Points, Bonus and Score are still in the first view, with four trophies the score is one short scroll away and the scroll bar shows. At 583 by 280 the right half scrolls as before and the trophy stickers are its first items. The buttons and Buy me a coffee stay pinned at the bottom of the column and never move or scroll, at every size.

**Timing change.** The stickers now sit above the receipt, so they slam in first, not after it: sticker i (from 0) starts at `TROPHY_STAGGER x (i + 1)` after the screen opens, so four are in by 600 ms, while the receipt counts. Their space is reserved from the first frame, so nothing jumps.

- **Receipt lines.** A `RULE` closes the old rows, then the new rows, each like the old ones: the caption (`CAPTION`) at the left and the value at the right, 28 dp per row (the `VALUE` line 20 and a gap of 4 since the ruling below), sliding in with `RECEIPT_STAGGER` like the others. They show only when they apply (GDD 12.1):
  - **Top 10 place**, when `rank` is 1 to 10, reads "3 in Hard" in `VALUE` (place, then the level; decided, GDD 21.4). Places 1 to 3 put the 24 dp medal (11.4) with its digit before the text, 4 dp from it; places 4 to 10 have the text alone.
  - **Daily puzzle**: the date in `VALUE`, for a daily puzzle.
  - **Daily streak**: a 16 dp `FLAME` icon in `text` and "4 days" in `VALUE`, for a daily puzzle.
  - If none applies the rule and the section do not show, and the receipt is exactly as in 1.0.
  - Height added: 2 + 2 x 4 + 3 x 32 = 106 dp at most. With the 4 dp row gap the whole receipt, one NEW BEST tag and all three rows, is about **354 dp** (measured 394 with 8 dp gaps). It scrolls when the window is short (7.9) and keeps doing so; the buttons and Buy me a coffee never move.
- **New trophy stickers.** First in the scrolling column (ruling above): one `STICKER` per trophy in `new_trophies`, in `Trophies.IDS` order, `sticker_bg`, outline, hard shadow, all tilted `sticker_tilt` counterclockwise (ruling above; the alternating lean of 4.1 does not apply to this stack). Inside, a 24 dp earned `BadgeView` at the left, 8 dp, then "New trophy: Speedy" in `STICKER_LABEL`, one line. The label takes its full one line width in the wide columns and wraps only at `UiSizes.TROPHY_LABEL_W` (204 dp, 272 - 36 - 24 - 8) in the 272 dp column, where only "New trophy: Three in a row" (241 dp) wraps. They are not tappable. Colors: `sticker_text` on `sticker_bg`, held. Each sticker is fully opaque once in; the screenshots of a sticker mid fade are not the look.
- **Confetti.** `Confetti` (ui-motion-artist) is a Control that fills the completion screen's whole rect and is added as its last child, so it draws above the page, the starburst and the receipt. Its `mouse_filter` is IGNORE and it takes no focus, so it never takes a tap and the buttons work from the first frame. `burst()` runs when the screen opens, once.
  - **Pieces:** 60, in three shapes in equal numbers: a rectangle 6 by 10 dp (it flutters: its short side scales with the cosine of its spin), a circle 5 dp across, and a triangle 9 dp on a side. Each has a 1.5 dp `outline` ring, so a piece shows on any page, including the lemon one. Fills are tokens of the current skin, in turn: `celebrate_bg`, `sticker_bg`, `button_primary_bg`, `medal_gold`.
  - **Flight:** all start at the top center of the screen (x in the middle, y at 22 percent of the height, near the starburst) with a random speed of 380 to 760 dp per second in a random direction inside the upward half circle (10 to 170 degrees above horizontal), a random spin of up to 720 degrees per second either way and a random delay of 0 to 120 ms. Then gravity 1100 dp per second squared and drag 0.6 per second pull them down and slow them, and each sways sideways by up to 12 dp on a sine of 1.5 Hz with a random phase.
  - **Fall and end:** a piece is gone when it passes the bottom of the screen or after 2200 ms, whichever is first; its last 300 ms fade its alpha out. The burst, first piece to last, is at most 2200 ms. `is_running()` goes false and processing stops when the last is gone.
  - **Cost:** one `_draw()` of at most 60 small polygons, redrawn each frame only while running, so 60 fps holds on a mid range phone. It never redraws when idle.
  - **Motion table:** `CONFETTI` 2200 ms (11.13), added to the exceptions of the 400 ms rule (section 6).
- **Pairs.** `sticker_text` on `sticker_bg` and `celebrate_text` on `celebrate_bg`, both held; the medal digit `medal_ink` on the medal fill, held.

### 11.7 Play screen: digit counts and the daily sticker

**Digit keys with counts** (`NumberPad.set_remaining`). A key shows its digit centered, as today, and the number of that digit still missing from the board as a small number at the **top left** of its face. The top right is the Cross Out look's corner stripe, so the count sits at the other corner in both looks.

```
Place look, count 6         Cross Out look, count 6     Done key (count 0)
┌──────────────┐            ┌──────────────┐            ┌──────────────┐
│ 6            │            │ 6          ▓▓│ stripe     │ (v)        ▓▓│ check; stripe only in Cross Out
│      4       │            │      4       │            │      4       │ dimmed face and digit
└──────────────┘            └──────────────┘            └──────────────┘
```

- **The count.** Role `pad_count` (11 dp Heavy, no capitals, width 1.0, line height 1.0; 11.12), drawn by NumberPad at the face's top left: its left edge 6 dp in from the face (outline 2 plus `space_xs` 4) and its ink from 5 to 12.8 dp below the top edge (7.8 dp tall). In `pad_count_place` on a Place key and `pad_count_cross` on a Cross Out key. It moves with the face when the key sinks (4 dp right and down), exactly as the digit does.
- **Size floor.** 11 dp is the candidate size floor of 3.4: the count is not smaller than a candidate. A count is one digit, 0 to 9.
- **Fit at the smallest key** (3.5; 320 by 568 has the smallest face, 49.3 dp wide and 40 tall):
  - The key digit (`pad_digit`, 26 dp) has an ink box about 15 dp wide and 18.5 tall, centered: its left edge is at (49.3 - 15) / 2 = 17.2 dp.
  - The count's ink is 6.4 dp wide (11 x 0.58) from 6 dp: it ends at 12.4 dp. **That leaves 4.8 dp of clear space to the digit's ink**, above a 4 dp minimum. Vertically the two overlap (count 5 to 12.8, digit 10.7 to 29.3) but are 4.8 dp apart sideways.
  - The Cross Out stripe runs from 10 to 20 dp from the top right corner, 29.3 to 39.3 dp along the top: 17 dp from the count.
  - Faces, touch areas and the rules of 3.5 and 4.7 do not change. On the wider keys of every other window the clearances are larger.
- **Done key** (count 0). It stays raised with its outline and hard shadow and **fully tappable**; it is not hatched and not shadowless, because the hatch means disabled (4.2) and this key still works (ARCHITECTURE 17.1). It changes in ways that do not depend on color alone: (1) the face becomes `pad_done_bg`, a quiet fill, and the digit `pad_done_text`; (2) the count is replaced by an **8 dp** `CHECK` icon in `pad_done_text`, its left edge 5 dp in from the face (ruling of 2026-12-03: the 10 dp check from 6 dp came within 1.2 dp of the digit's ink at the smallest key, under the 4 dp minimum the count keeps; 8 dp from 5 dp ends at 13 dp and leaves 4.2 dp), vertically centered on the count's ink, so the key shows a mark where the others show a number; (3) in Cross Out mode the stripe stays, so the mode still reads. The digit keeps its size and weight, so it stays easy to read: `pad_done_text` on `pad_done_bg` is held at 4.5:1 in every skin. The looks are `PAD_KEY_PLACE_DONE` and `PAD_KEY_CROSS_DONE` (11.12). The change is instant.
- **Count and check clearance, one rule.** At every window the nearest ink of the count or the check is at least 4 dp from the digit's ink box. `NumberPad.CHECK_SIDE` is 8 and its left edge `COUNT_LEFT` 5 for the check.
- **Counts hidden** (lessons, `set_remaining` with an empty array): the keys are exactly as today. No count, no check, no done look.
- **Pairs held:** `pad_count_place` on `pad_key_place_bg`, `pad_count_cross` on `pad_key_cross_bg` and `pad_done_text` on `pad_done_bg`, all 4.5:1, and `outline` on `pad_done_bg` 3:1.

**The level sticker of a daily puzzle** (the band, 7.5). A daily puzzle's sticker is a `CELEBRATE_STICKER` (pink in Light, so it differs from the green level sticker by color, and also by its icon and its words), tilted `sticker_tilt`, holding a 14 dp `CALENDAR` icon in `celebrate_text`, 4 dp, then "Daily Medium" in `CELEBRATE_STICKER_LABEL` (the button role in `celebrate_text`; no colon, decided, GDD 21.5). The longest, "Daily Beginner", is about 132 dp: 135 + 14 + 4 + the padding (2 + 8) x 2 = 173 dp, about 178 with the tilt. The band at the smallest window is 304 wide: the sticker sits `space_s` in from one end and the coffee cup's 48 dp touch area is at the other: 8 + 178 + 48 = 234 of 304, 70 dp to spare. Side by side the side column is the same 304 or more. It is not tappable. Ordinary puzzles keep the green `STICKER` with the level alone.

### 11.8 Group flash

`CellEffect.Kind.GROUP` plays on each of the nine cells of a row, column or box that a placement just completed (ARCHITECTURE 17.5). It is a quick **inversion wave**: each cell's fill flips to ink and back, and its digit flips with it.

- **What one cell draws** (`BoardPainter.draw_effects`, on the layer above the board): a block the size of the cell's inside (the cell rect inset by half the cell line) filled in `outline` at alpha `0.9 x sin(pi x t)`, t going from 0 to 1 over `GROUP_FLASH`; over it the cell's digit, redrawn in its place and at its size in `cell_bg` while the alpha is above 0.45 and in its own color before that, scaled `1 + 0.08 x sin(pi x t)`. No stroke and no extra mark.
- **Why it reads on every fill.** The block is the skin's ink (`outline`: near black in the light skins, near white in Dark and Ocean) drawn over the cell, so it contrasts with each fill by construction: selected, peer, same digit, plain, hint target and hint reason. The checker holds `outline` at 4.5:1 or more on all seven cell fills in all five skins, and `cell_bg` on `outline` at 4.5:1 for the digit on it. It is a flip in lightness, not a hue, and the digit's change in size shows it again without color. No state of 2.6 or 2.7 is an inverted block, so it is never read as a state.
- **Timing.** `GROUP_FLASH` 140 ms per cell (SINE, IN_OUT, one arch). `GROUP_STAGGER` 14 ms per step. The wave starts at the placed digit and runs outward along the group: a cell's step is its distance from the placed cell in the group's own order (a row left to right, a column top to bottom, a box row by row), 0 to 8. A cell starts at `Motion.PLACE` plus step times `GROUP_STAGGER`. The placed cell therefore starts after its own PLACE effect has finished, so the digit has landed and the flash never fights its scale. The whole flash ends 140 + 8 x 14 + 140 = **392 ms** after the input, inside the 400 ms rule. Where one placement completes a row and a box, a cell in both plays one flash, the earlier start.
- **With the digit's own PLACE effect.** PLACE draws its digit scaled 0.6 to 1 with the ring fading out (section 6). GROUP does not start on that cell until PLACE ends, and the layer draws GROUP above PLACE. The same in lessons.
- **With completion.** A placement that also finishes the puzzle gives `COMPLETE` and no GROUP (ARCHITECTURE 17.6), so no flash runs under the wave.
- **Show candidates off, Light candidates and Auto Cross** change nothing here: a completed group has no ring.
- **Cost:** nine cells on the effect layer, no board redraw.

### 11.9 Light candidates

Bart, 2026-12-02: a Settings switch, off by default, that draws the candidate ring in a light grey so the given and placed digits stand out. It changes only color (ARCHITECTURE 17.10, `BoardDrawState.faint_ring`).

- **Four tokens** (section 1, `GameSkin`): `faint_candidate_open` (an open candidate, and one restored by hand), `faint_candidate_crossed` (the digit of a candidate crossed by hand or by Auto Cross), `faint_cross_mark_hand` and `faint_cross_mark_auto`. When `faint_ring` is true BoardPainter draws the ring with these in place of `candidate_open`, `candidate_crossed`, `cross_mark_hand` and `cross_mark_auto`. The whole ring recedes together.
- **Geometry, weight and size do not change.** Same font size, embolden (0.0), slot boxes, X span and stroke (`cross_mark_w`), slash, knockout outline and draw order (2.3 to 2.5 and 2.9). Open, crossed by hand and crossed by Auto Cross still differ by shape: a plain digit, a digit over two strokes, a digit under one falling stroke. Only the colors are lighter. The hand X stays warm and the slash cool, 0.2 or more apart in color (a checker rule), and the slash stays 1.2:1 or more against its own digit.
- **Unchanged under it:** given and placed digits, conflict colors and bars, the selection frames, hint brackets and ticks, every hint cross chip with its digit (a hint's candidates to cross keep their full hint look), the pad. Lessons never use it. With Show candidates off there is no ring to lighten.
- **Values** (11.1 has all five): Pop light open `#858585`, crossed `#9E9E9E`, X `#E0508F`, slash `#5C7BE0`; Pop dark `#8A8A8A`, `#747474`, `#C25A92`, `#7C93D6`; Mint and Grape as Pop light; Ocean `#7488A2`, `#70839A`, `#C25A92`, `#7C93D6`.
- **The floor and why it holds.** The light ring is an opt in, so it may sit below the 4.5:1 text rule, with its own floor: **at least 2:1 against every fill a ring can sit on** (plain, selected, peer, hint target, hint reason; same digit and conflict fill only cells that hold a digit, which show no ring), for the open digit, the crossed digit, the X and the slash. Measured on those fills in all five skins: open candidate 2.4 to 4.8:1 (the normal ring is 14 to 19:1), crossed digit 2.1 to 3.6, hand X 2.2 to 4.1, slash 2.9 to 5.6. The light ring's open digit must also be at most 5:1 on a plain cell and under half the normal ring's ratio, so it is clearly lighter than the givens (3.7:1 against the given digit's 18.9:1 in Light). These pairs are their own group in the checker (`LIGHT_RING_RULES`, 11.14), so the normal rules are not touched. Bart asked for "light grey" that stays "visible" and "not as obstructing"; 2:1 keeps a candidate legible at the 11 dp size floor and nothing below it is allowed.

### 11.10 Settings: the new row and five skins

```
│ [<]  SETTINGS                          │
│ ┌────────────────────────────────────┐ │
│ │ SOUND                      ON [  ■]│ │ unchanged
│ │ SHOW CANDIDATES            ON [  ■]│ │ unchanged
│ │ LIGHT CANDIDATES          OFF [■  ]│ │ new: the same switch row
│ │ Draws the candidate ring in light  │ │ BODY_MUTED, two lines
│ │ grey, so the big digits stand out. │ │
│ │ AUTO CROSS                OFF [■  ]│ │ unchanged
│ └────────────────────────────────────┘ │ (each row its own CARD)
│ SKIN                                   │ caption
│ ┌─────────────┐ ┌─────────────┐        │ SKIN_OPTIONs, two columns,
│ │ Light   (v) │ │ Dark        │        │ 120 tall, 8 apart
│ └─────────────┘ └─────────────┘        │
│ ┌─────────────┐ ┌─────────────┐        │
│ │ Mint        │ │ Grape       │        │
│ └─────────────┘ └─────────────┘        │
│ ┌─────────────┐                        │
│ │ Ocean       │                        │
│ └─────────────┘                        │
│ [ RESET STATS ] [ ABOUT ] coffee       │ as 7.11
```

- **Light candidates row.** Exactly the Show candidates row of 7.11: a `CARD` row, the name in `HEADING` ("Light candidates", 154 dp), the `SWITCH` with its ON or OFF caption at the right, one line of `BODY_MUTED` under it (the lead game designer's words; suggested "Draws the candidate ring in light grey, so the big digits stand out. Your marks stay.", 516 dp, so two lines at 272). It sits between Show candidates and Auto Cross. Off by default. The switch stays usable when Show candidates is off. Width at the smallest column: 154 + 12 + the switch and its caption (44 + 8 + 30 = 82) = 248 of 272, 24 dp to spare. Pairs held: `text` and `text_muted` on `surface_bg`, and the switch pairs of 7.11.
- **The skin picker, five previews.** The skin cards are `SKIN_OPTION`s in the order of `Skins.all()`, in a grid of **two columns** at every width: Light and Dark, Mint and Grape, then Ocean alone at the left. Each card is (300 - 8) / 2 = 146 dp wide (the column 304 less the 4 dp shadow room, one `space_s` gap) and 120 dp tall, rows `space_m` (12) apart: 3 x 120 + 2 x 12 = 384 dp for the picker, against 120 before. The touch area is the whole card, 146 by 120. The preview inside is the existing 3 by 3 corner of a board drawn in that skin's own colors (`SkinPreview`) on its page color, **centered and about 74 dp square** (84 does not fit above the name in the 120 dp card), with the display name in `HEADING`. **The selected card** sinks into its shadow and shows the 24 dp `CHECK` badge on a `sticker_bg` face at its top right, in that skin's own colors; the others stay raised, as in 7.11. The name and the check say which is selected, so it does not depend on color. Tapping a card applies the skin at once (`Skins.apply`).
- **Height.** The list was about 748 dp (7.11); the new row adds 92 + 12 and the two extra skin rows 2 x (120 + 12): about 1,116 dp. It scrolls (4.9) with the title row fixed, as at 7.11.
- **Side by side:** unchanged, one column `min(W, 600)`; the picker's two columns are at least (567 - 4 - 8) / 2 = 277 dp wide.

### 11.11 New icons

Added to `Icons.ALL` (ui-motion-artist), drawn from lines, polygons and arcs on the 24 dp grid (the icon rect is 24 by 24 units; stroke `STROKE` 0.14 of the side = 3.36 units, square ends, mitered corners; one color), in the `Icons.draw(canvas, icon, rect, color)` form:

| Name | Constant | Drawing on the 24 unit grid |
| --- | --- | --- |
| `trophy` | `TROPHY` | Cup filled: polygon (6, 3), (18, 3), (18, 8), (16, 12), (12, 14), (8, 12), (6, 8). Handles stroked, open: (6, 5), (2, 5), (2, 9), (6, 10) and (18, 5), (22, 5), (22, 9), (18, 10). Stem filled: rectangle (10.5, 14) to (13.5, 18). Base filled: rectangle (7, 18) to (17, 21.5). |
| `calendar` | `CALENDAR` | Page stroked, closed: rectangle (3, 5) to (21, 21). Header filled: rectangle (3, 5) to (21, 10). Two ring tabs stroked, open: (8, 2) to (8, 7) and (16, 2) to (16, 7). Three filled 2.5 unit squares at x 6, 10.75 and 15.5, y 13.5. At 12 dp the squares may be dropped. |
| `flame` | `FLAME` | Outline stroked, closed: (12, 2), (14.5, 6.5), (17.5, 9.5), (19, 14.5), (17.5, 19), (12, 22), (6.5, 19), (5, 14.5), (6.5, 10.5), (8.5, 12.5), (9, 8). Inner tongue filled: (12, 12.5), (14, 16), (13.5, 19), (12, 20), (10.5, 19), (10, 16.5). |
| `star` | `STAR` | Filled five point star, outer radius 10, inner radius 4.4, around (12, 12.6), tip up. |
| `medal` | `MEDAL` | Disc stroked, closed: circle radius 6 around (12, 15), 12 steps or more. Center dot filled: circle radius 2 around (12, 15). Ribbon stroked, open: (8, 2) to (11, 9.5) and (16, 2) to (13, 9.5). |
| `next` | `NEXT` | The `BACK` icon mirrored left to right (an arrow pointing right). The stepper and the month header use `BACK` as previous and `NEXT` as next. |

`check`, `lock`, `hint`, `play` and `back` exist and are used as they are. The bolt, the mortarboard, the rosette and the medals are drawn inside `Badges`, not in `Icons`. The set is 19 icons; the list in 4.1 is extended.

### 11.12 Theme styles

`ThemeFactory` (ui-motion-artist) adds these, in the form of section 5. Colors are tokens; sizes dp. Nothing else in the Theme changes.

Role `pad_count` (`ROLE_PAD_COUNT`): 11 dp, Heavy (0.9), no capitals, tracking 0, width 1.0, line height 1.0. NumberPad draws with it through `role_font`; it has no variation.

| Constant | Variation | Base | Look |
| --- | --- | --- | --- |
| `CELEBRATE_STICKER_LABEL` | "CelebrateStickerLabel" | Label | button role, `celebrate_text` (the daily level sticker, "And 2 more") |
| `TAB_BUTTON` | "TabButton" | Button (toggle) | as `MODE_BUTTON` with the button role label: normal `mode_toggle_bg` and `mode_toggle_text`, raised; pressed (the active tab) `mode_toggle_active_bg` and `mode_toggle_active_text`, sunk; disabled as 4.2; padding `space_xs` on every side |
| `BUTTON_HALF` | "ButtonHalf" | Button | as `BUTTON_SECONDARY` with side padding `space_s` (8) instead of `space_m`: the half width buttons of the main menu (11.2) |
| `BUTTON_HALF_PRIMARY` | "ButtonHalfPrimary" | Button | as `BUTTON_PRIMARY` with side padding `space_s` |
| `DAY_BUTTON` | "DayButton" | Button (toggle) | a calendar cell: face `surface_bg`, label `text` in the heading role, outline 1 dp in `line_cell`, square corners, no shadow; pressed (selected) face `mode_toggle_active_bg`, label `mode_toggle_active_text`, outline 3 dp in `outline`; disabled `button_disabled_bg`, `button_disabled_text` and the hatch, outline 1 dp in `button_disabled_outline`, no shadow |
| `DAY_BUTTON_DONE` | "DayButtonDone" | Button (toggle) | as `DAY_BUTTON` with face `sticker_bg` and label `sticker_text`; pressed as `DAY_BUTTON` pressed |
| `DAY_BUTTON_ALL` | "DayButtonAll" | Button (toggle) | as `DAY_BUTTON` with face `celebrate_bg` and label `celebrate_text`; pressed as `DAY_BUTTON` pressed |
| `CALENDAR_CARD` | "CalendarCard" | PanelContainer | as `CARD` with padding 2 dp at the sides and `space_m` at the top and bottom |
| `BADGE_BUTTON` | "BadgeButton" | Button | a flat trophy cell: no face, outline or shadow when normal; pressed a `surface_alt_bg` face with `radius_control`, no outline; its content (the badge and its CAPTION title) is the screen's; no focus box |
| `PAD_KEY_PLACE_DONE` | "PadKeyPlaceDone" | Button | as `PAD_KEY_PLACE` with face `pad_done_bg` and label `pad_done_text` |
| `PAD_KEY_CROSS_DONE` | "PadKeyCrossDone" | Button | as `PAD_KEY_CROSS` (the corner stripe in `pad_key_cross_mark` included) with face `pad_done_bg` and label `pad_done_text` |

**Ruling on flat cells (2026-12-03).** `DAY_BUTTON`, `DAY_BUTTON_DONE`, `DAY_BUTTON_ALL` and `BADGE_BUTTON` have **no hard shadow**, as the table says, and that is accepted: they are cells of a grid (as the 81 board cells are, and the calendar reads as one small board with 1 dp lines), not free standing buttons, and a 4 dp shadow on 47 dp cells would eat the gap and blur the lines. The rule of 4.1, every button has a hard shadow, is for buttons that stand alone. What they share with the rest: the outline, the pressed look and the disabled hatch. The badge inside a `BADGE_BUTTON` draws its own hard shadow (11.4), so a trophy still stands up.

Reused as they are: `CARD` for the stepper value and the list card, `DIALOG` for the trophy detail, `STICKER` and `CELEBRATE_STICKER` with `STICKER_LABEL`, `LIST_BUTTON` for the daily level rows, `ICON_BUTTON` for the steppers and month buttons, `STAT_BAR`, `RULE`, `HEADING`, `VALUE`, `BODY`, `BODY_SMALL`, `BODY_MUTED`, `CAPTION`, `TITLE`, `SWITCH`, `SKIN_OPTION`.

Also in src/design: `Badges`, `BadgeView` and `Confetti` of ARCHITECTURE 17.5, and `Badges.draw_medal` (11.15). `UiKit` (ui-systems-dev) builds the half rows, the tab row, the stepper and the day grid from these.

### 11.13 Motion

Added to the table of section 6 (`Motion` constants, times in ms):

| Constant | Time | Transition, ease | What moves |
| --- | --- | --- | --- |
| `GROUP_FLASH` | 140 | SINE, IN_OUT | One cell of a completed group inverts to ink and back, its digit scaled 1 to 1.08 and back (11.8) |
| `GROUP_STAGGER` | 14 | | Delay per step along the group from the placed cell, after `PLACE` (the flash ends 392 ms after the input) |
| `TROPHY_IN` | 200 | BACK, OUT | A new trophy sticker slams in from scale 1.5 to 1 and fades in on the completion screen |
| `TROPHY_STAGGER` | 120 | | Delay between trophy stickers, the first after `SCORE_COUNT` and `NEW_BEST_IN` |
| `CONFETTI` | 2200 | | The whole burst, first piece to last (11.6): launch, gravity and drag, a fade over the last 300 ms |

Everything else of 1.1 is instant: tab changes, day selection, the done key, the stepper, the light ring switching on. The "no single animation over 400 ms" rule of section 6 now has these exceptions: the completion score count (600 ms), the two loops (lesson mark pulse and rocking hero) and the confetti burst (2200 ms, once, and nothing waits for it). The group flash is under 400 ms (392 from the input).

### 11.14 Checks

`check_contrast.gd` covers five skins:

- Every pair of sections 1 and 2 (`SKIN_RULES`) for each of the five skin files, plus the 1.1 pairs: `medal_ink` on each medal 4.5:1; `pad_count_place`, `pad_count_cross` and `pad_done_text` 4.5:1 on their faces; `outline` 3:1 on `pad_done_bg`; for the group flash `outline` on every cell fill 4.5:1 and `cell_bg` on `outline` 4.5:1.
- The light ring: its own group (`LIGHT_RING_RULES`) with a 2:1 floor on every ring fill, the slash 1.2:1 on its digit, the hand X and slash 0.2 apart in color, and the open candidate at most 5:1 on a plain cell and under half the normal ring's ratio.
- The three medals are told apart (0.15 in color distance), and each has an edge of 3:1 against the card by its ink or by its own fill.
- The skin files are read as text, so a new token is checked before `GameSkin` has it. The tables of sections 1 and 11.1 must match every file in names, order, types and values.
- The sizes on the judged screen are the same in all five skins (a number that differs between skins fails).

```
timeout 300 godot --headless --path . --script res://tools/design/write_skins.gd
timeout 300 godot --headless --path . --script res://tools/design/check_contrast.gd
```

### 11.15 Where this changes ARCHITECTURE section 17

1. `Badges.draw_medal(canvas, place, rect, skin)` is new (the Top 10 and receipt medals, 11.4).
2. `Icons` gains `trophy`, `calendar`, `flame`, `star`, `medal` and `next` (17.5 lists the first five).
3. `ThemeFactory` gains the role and variations of 11.12; `Motion` gains the constants of 11.13.
4. `GameSkin` gains 12 color tokens (11.1), in the order of the section 1 table.
5. The Trophies grid is four columns at 304 dp (five columns from 380 dp wide): 17.4's "four rows of five" is the order of the ids only.
6. The 17.10 additions (`faint_candidates`, `faint_ring`, the Settings row) are as designed in 11.9 and 11.10; no change.

## 12. Version 1.2

Added 2026-12-05 for version 1.2 (CLAUDE.md, GDD sections 22 to 32; contract: ARCHITECTURE section 18), inside the approved Pop direction in all five skins: the same hard shadows, outlines, shapes and numbers, and no image, font or audio file. Everything is drawn in code from the skin and the Theme. Rules of 4.4 (touch targets), 4.5 (safe areas), 4.9 (every other screen) and 4.11 (window shapes) apply. Wording belongs to the GDD (32.9); this section says how it looks.

The windows every screen below is checked on: the smallest stacked window, content box 304 by 491 (a 320 by 507 window), the phone 320 by 568 with a notch and a gesture bar (content 304 by 496), the judged 360 by 800 (content 344 by 728), and the smallest side by side window, content 567 by 264. Text widths and line counts were measured with the real type roles by `tools/design/v12_fit.gd` (headless, `ThemeFactory.role_font`); they are dp.

### 12.1 Tokens and what was reused

Three new color tokens, in the rows of section 1 (after `faint_cross_mark_auto`, in a group "Version 1.2") and of the table in 11.1. `tools/design/write_skins.gd` has written them into all five `.tres` files; the files load today because `GameSkin` ignores a property it does not have yet (as in 1.1). `GameSkin` (grid-cell-artist) adds the three properties at the same place, in this order.

| Token | Type | Light | Dark | Mint | Grape | Ocean | Used for |
| --- | --- | --- | --- | --- | --- | --- | --- |
| `pad_key_held_bg` | Color | `#E5DDFF` | `#2E2552` | `#E5DDFF` | `#E5DDFF` | `#2B2A5C` | Face of a held Place key (12.2). Lilac like the Same digit cells, so the key and the cells it lights agree. |
| `mistake_mark` | Color | `#B34E00` | `#FFB04A` | `#B34E00` | `#B34E00` | `#FFB04A` | The corner mark of a Mistake cell, and the filled mistake mark in the band and on Puzzle over (12.3, 12.7). Burnt orange in the light skins, amber in the dark ones: not a hue the board already uses (conflict is crimson, hints green, placed digits blue, the hand X magenta). |
| `mistake_mark_ink` | Color | `#FFFFFF` | `#111111` | `#FFFFFF` | `#FFFFFF` | `#111111` | The X on a filled mistake mark. |

Everything else 1.2 draws reuses a token. Why no more tokens:

- **Held key outline:** `outline`. It is only heavier (3 dp, 12.2).
- **Filled star:** `medal_gold` with a `medal_ink` ring, as the medals are. **Empty star:** `button_disabled_bg` with `button_disabled_outline` and, when large, the disabled hatch in `button_disabled_hatch`: the look the game already uses for "not available, not earned" (4.2, the locked badge of 11.3). The two differ by shape (the hatch, the missing shadow) and in color; `medal_gold` and `button_disabled_bg` are at least 0.15 apart in color in every skin (a checker rule).
- **Chart line and dots:** `chart_bar` on `surface_alt_bg` (held at 3:1 already). Each level's own color cannot be used: the level sticker is `sticker_bg`, a light green that is 1.7:1 on white, so a line in it would fail. Each chart carries its level in a `STICKER`, as the stat cards do (7.10).
- **Saved day mark:** the `SHIELD` icon in the number color of the day cell's state (`text`, `sticker_text`, `celebrate_text`, `mode_toggle_active_text`), all pairs held.
- **Rank emblem:** `medal_bronze`, `medal_silver`, `medal_gold` and `medal_ink`, checked on `page_bg` too since 1.2 (the medal edge rule now covers `page_bg`, `surface_bg` and `surface_alt_bg`).
- **Code plate:** `surface_alt_bg` with `text`. **Code field:** `surface_bg`, `text`, hint in `text_muted`. **Copied:** `sticker_bg` with `sticker_text`. **Code screen message:** the existing `BOARD_MESSAGE` panel. **Puzzle over:** `page_bg`, `text`, the filled mistake marks.

Count: 120 tokens, 82 colors and 38 numbers. Contrast pairs added to the checker (12.16): all pass in all five skins.

### 12.2 Number pad: the held key, Redo and the tool row

**Today's pad** (`NumberPad`): digits 1 to 9 in a 3 by 3 block at the left, `group_gap` 20, and a right column of three rows aligned with the digit rows: PLACE, CROSS OUT (each the column's full width) and, in the third row, UNDO and ERASE side by side. At 320 by 568 the right column is 116 wide (`ACTION_MIN`), so UNDO and ERASE are 54 by 40 faces with 62 by 48 touch areas. 3.5 holds the arithmetic for every label.

**The problem with five controls.** Redo "the same size and touch area as Undo" would fill the third row with Undo and Redo and leave Erase nowhere. Three tools in the row need 3 faces of 40 and 2 gaps of 8: **136 dp**, with touch areas of 48 by 48. A digit key may not be narrower than **48** dp (the count's 4 dp clearance from the digit, 11.7: the digit's ink starts at (key - 15) / 2, the count ends at 12.4 dp, so a 47.8 dp key keeps the 4 dp). The column is `col` wide, the faces `col - 4`, the two gaps 16 and `group_gap` 20 leave `rest = col - 40`; keys are (`rest` - R) / 3 for a right column R.

| Column `col` | rest | R = 136 gives keys | So | Right column R, tool faces | Tool touch area |
| --- | --- | --- | --- | --- | --- |
| 304 (320 dp wide, the smallest) | 264 | 42.7 (too narrow) | **narrow rule** | **120**, keys 48; faces (120 - 16) / 3 = **34.7** by 40 | 42.7 by 48 |
| 320 | 280 | 48.0 | **wide rule** | **136**, keys 48; faces **40** | 48 by 48 |
| 328 (Fold cover, 344 dp wide) | 288 | 50.7 | wide rule | 136, keys 50.7 | 48 by 48 |
| 344 (360 dp wide, judged) | 304 | 56.0 | wide rule | 136, keys 56 by 64 | 48 by 48 |
| 395 (411 dp wide) | 355 | 73 | wide rule | 136 to 140, keys about 72 | 48 by 48 |
| 503 (tablet pad) | | | wide rule | 160, keys 102 | 48 by 48 or more |

**The rule (the Layout constants change together):** `ACTION_MIN` becomes **136**, with a new `ACTION_FLOOR` **116** and `KEY_W_MIN` **48**. The right column is `clamp(ACTION_RATIO x k, ACTION_MIN, ACTION_MAX)` as before; if that would leave a digit key under `KEY_W_MIN`, the column is `max(ACTION_FLOOR, rest - 3 x KEY_W_MIN)` instead. So every column from 320 dp up (a window from 336 dp wide: every phone, the Fold cover, a split screen half of an inner screen) gets full 48 by 48 touch areas for all five controls, and only the **narrow rule at 304 to 319** (the 320 dp phone and a narrow split screen) gets 34.7 dp faces.

**Decision for the narrow rule (a named exception to 4.4, Development Manager to confirm).** At 304 to 319 dp the three tool faces are 34.7 by 40 and their touch areas 42.7 by 48, the same exception as the day cells of 11.5 (41.7 by 48) and for the same reasons: neighbors are the same kind of control, and a wrong tap is harmless: Undo and Redo undo each other exactly, and Erase is one Undo. Why not 48: five 48 dp touch areas in 304 dp would need a digit key under 47 dp (the count and the digit would touch) or a column under 111 dp (CROSS OUT would not fit). The ways out, if Bart refuses any exception: icon only mode buttons (loses the words Place and Cross out, which Bart approved), or a fourth key row (costs 48 dp of board at 320 by 568, 245 to 197). Neither is recommended.

**The tool row.** Three faces of equal width, 8 dp apart, in the order **Undo, Redo, Erase**, under CROSS OUT and level with the bottom digit row. Icon only, 24 dp (the three have no room for a caption: UNDO needs 47). Each is a `PAD_ACTION` (the variation exists: outline, shadow, hatch when disabled, `button_bg`). Redo is the `Icons.REDO` icon, the mirror of `UNDO` left to right (as `NEXT` mirrors `BACK`), which reads clearly: an arrow curling the other way. Redo is disabled (hatched, 4.2) when nothing can be redone. The rest of the pad is unchanged.

```
Wide rule, 360 by 800: keys 56 by 64, right column 136        Narrow rule, 320 by 568: keys 48 by 40, right column 120
 [ 1 ][ 2 ][ 3 ]  20  [ PLACE         ]                      [ 1 ][ 2 ][ 3 ]  20  [ PLACE       ]
 [ 4 ][ 5 ][ 6 ]      [ CROSS OUT     ]                      [ 4 ][ 5 ][ 6 ]      [ CROSS OUT   ]
 [ 7 ][ 8 ][ 9 ]      [ undo][redo][er]  40 wide, touch 48   [ 7 ][ 8 ][ 9 ]      [un][re][er]  34.7 wide, touch 42.7
```

**Show candidates off.** The two mode buttons hide and the right column holds the tools in two tall faces, as 7.5 says today, now with three controls: **UNDO and REDO side by side on top, ERASE full width below**, each face 1.5 keys plus half a gap tall. The top faces are (R - 8) / 2 wide: 64 at R 136, 56 at R 120; both fit the icon over the caption (UNDO needs 47) and give touch areas of at least 64 by 72. ERASE keeps the icon left of its caption on one line. Nothing else moves.

**Side by side windows.** The pad is the same `NumberPad` in the side column (304 to 360 wide): the narrow rule from 304 to 319 and the wide rule above, as the table says. The inner top half (side column 306) gets the narrow rule, the inner bottom half (304) too; a 360 wide column the wide rule.

**Lessons.** The pad shows Redo disabled (hatched) in every lesson, because there is never anything to redo (GDD 24.5). As built (review 2026-12-05, accepted): the pad drops a tap on a disabled Redo exactly as it drops a disabled Undo, and the lesson player reads the tap from the control under the finger (GDD 15.4) and answers with the wrong tap text. The look is as designed, so the player sees no difference. (The first draft said the pad emits `redo_pressed` while disabled; it does not.)

**What changes in the numbers of 4.10 and 4.11.** Only widths: at 360 by 800 the digit keys are 56 by 64 (were 62.7) and the right column 136 (was 116); at 320 by 568 the keys are 48 by 40 (were 49.3) and the column 120 (was 116); the Fold inner full window's centered pad grows from 344 to 364 wide; boards, bands, info zones, gaps and every height are unchanged, so every breakpoint of 4.11 holds.

**The held key** (GDD 23.5). A held key must differ from a normal key, from a done key (count 0, 11.7: a quiet face and a check) and from a disabled key (4.2: no shadow, hatch), and not by color alone. A held key shows four cues together:

1. **Drawn in:** the face is sunk `shadow_offset` (4) right and down into its shadow, and stays there (the position cue of the active mode buttons). A disabled key stays in place with a hatch; a done key stays in place with a check.
2. **A heavier outline:** **3 dp** instead of `outline_w` (2), inside the face edge, in `outline`. The count and the check stay where they are (6 dp and 5 dp in), 3 dp clear of the heavy outline.
3. **An underline under the digit:** a bar **14 dp wide and 2.5 dp thick**, centered, its top edge 2.7 dp below the digit's ink (at a 40 dp key: from 32.0 to 34.5 dp, 2.5 dp above the inner edge of the outline). Drawn in the digit's own color (`pad_key_place_text`, `pad_key_cross_text` or `pad_done_text`), so no new pair. This cue is a shape and survives every skin and every key look.
4. **The Place face turns lilac** (`pad_key_held_bg`, 0.17 to 0.19 away from `pad_key_place_bg` in color) so it matches the lit cells; a Cross Out key keeps its ink face (the heavy outline is the same ink there, so on those keys the cues are 1, 3 and the stripe that is already there).

The four looks, as `PAD_KEY_PLACE_HELD`, `PAD_KEY_CROSS_HELD`, `PAD_KEY_PLACE_DONE_HELD` and `PAD_KEY_CROSS_DONE_HELD` (12.15):

```
Place, normal   Place, held     Cross Out, held   Done, normal   Done, held        Disabled
┌─────────┐     ╔═════════╗     ┌▓▓▓▓▓▓▓▓▓┐▓▓     ┌─────────┐    ╔═════════╗       ╱╱╱╱╱╱╱╱╱ (hatch, flat)
│ 6       │▓    ║ 6  lilac║     │ 6      ▓▓│       │ (v)     │▓   ║ (v)     ║
│    4    │▓    ║    4    ║     │    4     │       │    4    │▓   ║    4    ║
│         │▓    ║    ▔▔   ║     │    ▔▔    │       │         │▓   ║    ▔▔   ║
└─────────┘▓    ╚═════════╝     └──────────┘       └─────────┘▓   ╚═════════╝
raised, shadow  sunk, heavy,    sunk, bar, stripe  quiet face,    sunk, quiet face,
                bar, lilac                         check, raised  check, heavy, bar
```

- **Held and done** keeps the done face (`pad_done_bg`), the 8 dp check at the top left and the digit in `pad_done_text`; it adds cues 1, 2 and 3. So the player reads "count 0" from the check and "held" from the sunk face and the bar.
- **Cross Out and Place:** a mode switch keeps the hold and re-skins the key (Place held to Cross held). The stripe stays at the top right in the Cross Out looks; the underline bar is below the digit and does not meet it.
- **Colors, pairs held:** `pad_key_place_text` and `pad_count_place` on `pad_key_held_bg` (14.5:1 and 8.6:1 in Light), `outline` on `pad_key_held_bg` 3:1, `pad_key_cross_text` on `pad_key_cross_bg`, `pad_done_text` on `pad_done_bg`.
- **At the smallest key** (48 by 40 at 320): the digit's ink is 15 by 18.5, the bar 14 wide: the bar is as wide as the digit, 17.4 dp from each side edge. The count starts 6 dp in and sits 3 dp from the heavy outline. **As built (accepted):** the count digit measures 7.0 wide, not 6.4, so on keys 48 dp wide (the 320 and 336 dp wide windows) it sits **3.5 dp** from the digit's ink, not 4; from keys about 49 dp wide it is 4 as in 11.7. Still clear of the ink in every capture; `KEY_W_MIN` stays 48.
- **Press and release.** Tapping a digit key that holds it sinks the key with the usual `PRESS_DOWN` and does not spring back. Letting go (the same key tapped again, another digit, Undo or Redo, GDD 23.6) springs it back with `PRESS_UP` and takes the bar away at once. No new constant.
- The board's side: every cell that holds the digit shows the Same digit fill (`cell_same_digit_bg`), nothing else is lit (GDD 23.5). The held key and the lit cells share the lilac.

### 12.3 Strict mode: the mistake marks and the Mistake cell

**The three marks in the band** (GDD 25.3), a `MistakeMarks` control drawn in code. Each mark is **16 dp** across, the three **4 dp** apart: **56 dp** wide, 16 tall. Only in a strict puzzle; an ordinary puzzle shows nothing and the band is as in 7.5.

```
empty        filled        three marks: 1 mistake
 ◯ (ring)     ● with ✕      [ ● ][ ◯ ][ ◯ ]
```

- **Empty:** a ring, 2 dp `outline`, nothing inside. **Filled:** a solid disc in `mistake_mark` with a 2.2 dp X in `mistake_mark_ink` (arms 3.5 dp from the center, square ends). They differ in shape (a ring against a disc with an X) and in color, never by color alone. Marks fill left to right, one per mistake.
- **Where (stacked):** on the level sticker's row, `space_s` (8) to the right of the sticker's tilted right edge, the marks' vertical center on the sticker's face center. **Mirrored side by side:** to the left of the sticker (the band is mirrored, 4.11). Never tappable.
- **Measured budget of the band at 304 wide.** The cup's touch area is the last 48 dp (at 256 to 304). Sticker widths in the button role, measured: "Daily Beginner" 130 dp, "Own Beginner" 123, "Own Beyond" 108, "Daily Expert" 107, "Beginner" about 70. The longest sticker is the daily one: 130 + the 14 dp calendar icon + 4 + the padding (2 + 8) x 2 = 168, 173 with the tilt. So from the left end: `space_s` 8 + sticker 173 + gap 8 + marks 56 = **245 of the 256 dp before the cup, 11 dp to spare**. Side by side, mirrored: cup 48 + 8 + marks 56 + 8 + sticker 173 + 8 = 301 of 304 (3 spare; the side column is at least 304). The sticker and the cup keep their sizes; nothing shrinks. An own puzzle's sticker ("Own Beginner" with its pencil, 161 dp, 12.9) and every ordinary sticker are shorter, so the marks never move more than the sticker's width.
- **Colors:** `mistake_mark` on `page_bg` 4.4:1 in Light (3:1 held in all five), the ring `outline` on `page_bg` 3:1, `mistake_mark_ink` on `mistake_mark` 5.2:1.
- **Motion:** `MISTAKE_FILL` 240 ms: the ring is replaced by a disc that scales 0.4 to 1.15 to 1 (BACK, OUT) with the X, from the moment of the placement (12.14).

**The Mistake cell state** (GDD 25.3, a second look beside the conflict look). A cell that holds a counted wrong digit shows a **corner mark: a solid right triangle in the top right corner**, its right angle at the corner, inset **2 dp** from both edges, legs `clamp(0.26 x side, 7, 14)` dp (7.1 at the 27.2 dp cell of 320 by 568, 9.7 at the 37.4 dp judged cell, 11.2 at 43.2), in `mistake_mark`. It is an overlay, not a fill: it never changes the cell's fill, so it has no priority number in 2.6 and a cell can show it with any fill and with the conflict look.

- **Shape, not color, tells it from conflict.** Conflict is a fill, a darker digit and a **bar under the digit** at 0.84 of the cell (2.5). Mistake is a **triangle at the top right corner**. The two never touch: the bar is at the bottom, the triangle at the top. A cell with both shows the bar and the triangle.
- **It reads on every fill.** `mistake_mark` against the seven cell fills (plain, selected, peer, same digit, conflict, hint target, hint reason), the checker's `DIGIT_FILLS`: 3.5 to 5.2:1 in Light and Mint and Grape (the lowest, 3.51, on the conflict fill), 5.5 to 9.2 in Dark and Ocean. Told apart from `conflict_mark`, `digit_conflict`, `hint_target_mark` and `digit_placed` by at least 0.33 in color distance (a checker rule), so it never fuses with the marks near it.
- **Where it can sit and not collide.** The selection frame (3 dp centered on the edge) and the hint brackets (3 dp, arm 0.25 of the side, centered on the edge) cover only the first 1.5 dp inside the cell edge: the triangle starts at 2 dp. The digit's ink ends 8.5 dp from the right edge and starts about 7 dp from the top at the 27.2 dp cell, and the triangle's hypotenuse leaves that corner clear (at the digit's top right ink corner the triangle is 5 dp away). A given cell never has it.
- **Draw order:** after the digit and the conflict bar, before the selection frame and hint marks (which stay outermost). `BoardDrawState.mistakes` lists the cells (like `conflicts`).
- **Which skins:** all five, same shape, token colors only.
- **Show candidates off and the hint:** unchanged: a counted wrong digit shows the triangle with or without the ring, and a wrong digit hint's target cell shows its green brackets and the triangle together.
- **Motion: none (as built, accepted).** The triangle appears with the digit on the same frame. The digit and the filling mark in the band already carry the motion (`MISTAKE_FILL`), and a 160 ms grow of a 10 dp corner would not be seen next to them. There is no `MISTAKE_CELL_IN` constant: it was in the first draft and is deleted. The 1.2 motion constants are eight (`STAR_FILL`, `STAR_FIRST`, `STAR_STAGGER`, `RANK_IN`, `COPY_FLIP`, `COPIED_HOLD`, `MISTAKE_FILL`, `PUZZLE_OVER_WAIT`).

### 12.4 Stars

One glyph, drawn by `StarRow.draw_star(canvas, rect, filled, skin, large)` in src/design (ui-motion-artist), the same five point star as the `first_solve` badge (11.4: outer radius 0.50, inner 0.22, center (0.50, 0.53), tip up, mitered).

| | Large (completion) | Small (Top 10 and Daily rows, charts) | Menu and strip |
| --- | --- | --- | --- |
| Box | 40 dp | 12 dp | 16 dp |
| Filled | `medal_gold` face, **2.5 dp** `medal_ink` ring, hard shadow 3 dp in `shadow` | `medal_gold`, 1.5 dp `medal_ink` ring, no shadow | as small |
| Empty | `button_disabled_bg` face, 2.5 dp `button_disabled_outline` ring, **the disabled hatch** (`hatch_w`, `hatch_gap`, `button_disabled_hatch`, 45 degrees, clipped to the star), **no shadow** | `button_disabled_bg` face, 1 dp `button_disabled_outline` ring, no hatch (too small), no shadow | as small |

- **Filled against empty, without color.** Large: a hard shadow and a solid face against a flat hatched one, the same difference as an available button and a disabled one (4.2) or an earned and a locked badge (11.3). Small: the heavier dark ring and the gold face against a thin grey ring and a pale face. The pairs (all held in all five skins): `button_disabled_outline` on `page_bg` and `surface_bg` at 3:1, the hatch on `button_disabled_bg` at 1.15:1, `medal_gold` 0.15 or more away from `button_disabled_bg` in color. The star's edge: the medal rule (11.4), `medal_ink` or the gold itself 3:1 on `page_bg`, `surface_bg` and `surface_alt_bg`.
- **The small group** (Top 10 rows, Daily day card rows, and the stats): three 12 dp stars **2 dp apart: 40 dp wide, 12 tall**, filled from the left for the result.
- **The "{n} stars" text** on the main menu and the strip: a 16 dp filled star, 4 dp, then the count text in `BODY_SMALL` (measured: "1234 stars" 65 dp, "12000 stars" 72, "1 star" 36).
- **The completion stars row** (`StarRow`, 12.6): three 40 dp stars **12 dp apart: 144 dp wide, 43 tall with the shadow**, centered, the row 48 tall so the pop of a fill (scale 1.15) never touches its neighbors or the next line. A 1 star result shows one filled and two empty from the first frame; a 2 star result two filled and one empty. Only the filled ones animate: each fills in its turn, from left to right, with `STAR_FILL` 260 ms (BACK, OUT, scale 0.6 to 1, the hatch and flat look replaced by the gold face, the ring and the shadow growing from 0 to 3 dp), the first at `STAR_FIRST` 240 ms after the screen opens (after SOLVED! has slammed in), then every `STAR_STAGGER` 220 ms. The last of three finishes at 240 + 2 x 220 + 260 = 940 ms. The empty stars never move. After the fill the row stays; it does not replay after Buy me a coffee or a window shape change (GDD 32.4): the screen keeps a flag, and a rebuilt row is drawn finished.
- **Own puzzles** show no stars row (GDD 32.4).

### 12.5 Rank: the emblem, the menu row and the strip

**Decision: a small emblem, drawn in code, from one function.** Text only would work, but an emblem gives the ten ranks a visible climb and a place to celebrate on the Rank up line, for the price of one function and no new token. `Badges.draw_rank(canvas, rank_index, rect, skin)` (ui-motion-artist, next to `draw_medal`) draws all ten, `rank_index` 0 (Rookie) to 9 (Grandmaster), in a square `rect`, from the shield silhouette of 11.4:

- **Silhouette:** the `SHIELD` polygon of 11.4, filled with the metal of the rank's tier: ranks 0 to 2 (Rookie, Apprentice, Puzzler) `medal_bronze`, 3 to 5 (Solver, Adept, Specialist) `medal_silver`, 6 to 9 (Veteran, Master, Champion, Grandmaster) `medal_gold`. Outline in `medal_ink` for the light skins and `outline` for the dark ones, as the medals do: **1.5 dp** at 24 dp or less, 2 dp at 56. No shadow below 32 dp, 3 dp from 56.
- **Chevrons** in `medal_ink`, polylines (0.28, y + 0.12), (0.50, y), (0.72, y + 0.12) in shares of the silhouette box, stroke 0.09 of the box (at least 1.5 dp, square ends, mitered): the count is **(index mod 3) + 1** for ranks 0 to 8: one, two, three, one, two, three, one, two, three. Tip rows for a count c, from the top, at pitch 0.17: centered on 0.44, so c = 1 at y 0.38, c = 2 at 0.30 and 0.47, c = 3 at 0.21, 0.38 and 0.55.
- **Grandmaster (index 9):** gold, three chevrons at pitch 0.13 (tips at 0.46, 0.59, 0.72, the lowest wing at 0.84 inside the shield) and a `STAR` glyph (the five point shape, `medal_ink`, 0.30 of the box) at (0.50, 0.24).
- **What it must not do:** carry meaning in color alone. The title is always written beside the emblem (menu row, strip, Rank up line), so the emblem decorates and grows; the chevron count and the star are its shape cues within a tier.
- **Sizes:** 20 dp on the main menu row, 24 dp on the strip and on the Rank up sticker, 56 and 96 dp are possible later with the 11.4 outline and shadow rules. At 20 dp the chevron stroke is 1.7 dp and three chevrons sit 3.2 dp apart: readable. `medal_ink` on each metal is held at 4.5:1 (all five skins).

**The main menu row** (GDD 32.1): one line under the hero and above the buttons, centered, an `HFlowContainer` with two parts 12 dp apart: the rank part (the 20 dp emblem, 6 dp, "Rank:" in `BODY_MUTED`, 4 dp, the title in `RANK_TITLE`: the button role, `text`) and the stars part (the 16 dp filled star, 4 dp, "{n} stars" in `BODY_SMALL`). Measured: "Rank:" 36, "Grandmaster" 117, "1234 stars" 65: **20 + 6 + 36 + 4 + 117 = 183 and 16 + 4 + 65 = 85, together 183 + 12 + 85 = 280 dp**, against 304. The flow container wraps the stars part under the rank part (a 44 dp tall row) only when the half of a side by side window is narrower (271.5 dp at the smallest). Not tappable. Colors: `text` and `text_muted` on `page_bg`.

**Where the menu row takes its height from** (the 11.2 and 7.1 budget). At the smallest stacked window (content 304 by 491) 1.1 stacked wordmark 66, gap 16, hero, gap 16, then the Continue stack and the coffee button, 312 together (264 and a 48 dp touch area), so the hero got 81. Now: **wordmark 66, gap 12, hero, gap 8, rank row 20, gap 8, stack and coffee 312**:

| Content height | Hero before (7.1) | Hero now | Without Continue (1 row and 1 gap fewer, 68) |
| --- | --- | --- | --- |
| 491 (smallest stacked) | 81 | **65** (66 + 12 + 65 + 8 + 20 + 8 + 312 = 491) | 133 |
| 496 (320 by 568 with notch and gesture bar) | 86 | **70** | 138 |
| 728 (360 by 800) | 200 | **200** (302 available, capped) | 200 |

**As built (accepted 2026-12-05).** The wordmark measures **73** dp, not 66, so the first budget overlapped the buttons by 6 dp at 320 by 507. Built: wordmark 73, gap **8**, hero, gap **8**, rank row 20, gap **6**, stack and coffee 312: 73 + 8 + 64 + 8 + 20 + 6 + 312 = 491, so the **hero is exactly 64 at content height 491** (its minimum), 69 at 496, and 200 (capped) at 728. Captured at 320 by 507, 320 by 568 and 360 by 800 with no overlap. The table below is the first draft's.

So the row takes 16 dp from the hero (the two 16 dp gaps become 12 and 8, and the row's 20 is added) and the buttons keep their size: at the very smallest the hero is 65, one dp over its 64 minimum. Side by side (567 by 264): the left half holds wordmark 66, gap 12, hero, gap 8, row 20 (44 when wrapped), gap 8, coffee 48: hero **102** (82 when wrapped, still above 64); the right half's stack of 264 is unchanged.

**The strip on the Scores screen** (GDD 32.5): flat, no card, no outline, on `page_bg`, under the title row and above the tab row, on every tab. Two lines, 2 dp apart: line 1 is the menu row with a **24 dp emblem** (centered, left aligned to the column, the stars part at the right end); line 2 is "Rank points 21930. 18070 more for Specialist." in `BODY_SMALL`, `text_muted` (measured 284 dp: one line at 304; the longest, for a 150001 gap to Grandmaster, wraps to two lines at 272). **Height 24 + 2 + 17 = 43** (60 with a two line line 2). Stacked, the Scores screen's fixed part above the body grows from 112 to **163** (title row 48, 8, strip 43, 8, tab row 48, 8): at 304 by 491 the Top 10 list view is 253 - 51 = **202** (three rows and a part, was four), the Trophies grid view 272, the Stats scroll 328. At 360 by 800 the Top 10 card is 728 - 163 - 56 = 509, a list view of 443: seven rows of 56 show whole and part of the eighth (was 494, eight whole rows). **Side by side, where the tabs become a rail** (11.3, content 567 by 264): the strip sits **inside the title row, at its right**, right aligned, two lines of 43 in the row's 48: from the title's right end to the content's right edge there are 567 - 48 - 8 - 81 - 16 = 414 dp, enough for line 2 (284). So the rail and the body keep their heights (rail 160, body 208): the strip costs no height there, and it is still on every tab. Wide stacked windows (a 600 column) use the stacked strip.

**The "Rank up: {title}" line** (GDD 29.7): a `CELEBRATE_STICKER` panel, one line, 30 dp tall like a trophy sticker: the 24 dp emblem of the new rank at the left, 8 dp, "Rank up: Grandmaster" in `CELEBRATE_STICKER_LABEL` (button role, `celebrate_text`; measured 196 dp for the longest, so the sticker is 24 + 8 + 196 + 20 = 248 dp, inside the 272 dp column). Tilted `sticker_tilt` counterclockwise like the trophy stickers. Motion: `RANK_IN` 240 ms (alpha 0 to 1 and 8 dp up, SINE, OUT), starting when the last star has filled. Its space is reserved from the first frame. Pair held: `celebrate_text` on `celebrate_bg`.

### 12.6 Completion screen

**The order** (GDD 32.4), all in the scrolling area under the starburst, SOLVED! and the level sticker, which are as in 7.9: 1 the stars row, 2 the Rank up sticker (only when the rank rose), 3 the trophy stickers and "And N more", 4 the receipt (with the Mistakes line, then New best labels), 5 the Top 10 place, 6 the daily lines (both inside the receipt card, as in 11.6), 7 the code block. Fixed at the bottom and never scrolling: PLAY AGAIN and MENU (56 dp faces, 12 apart) and the small Buy me a coffee, as before.

```
│  [ ★ ][ ★ ][ ☆ ]                       │ stars row, 48 (40 stars, 12 apart, 144 wide)
│     ╔═[shield] Rank up: Solver ═╗      │ CELEBRATE_STICKER 30, tilted; only when it rose
│  ╔═[bolt] New trophy: Speedy ═╗         │ trophy stickers, as 11.6 (up to 4)
│ ┌────────────────────────────────────┐ │ receipt CARD
│ │ TIME                         22:30 │ │ rows 32 apart
│ │ POINTS AFTER HINTS             420 │ │
│ │ TIME BONUS                     175 │ │
│ │ ────────────────────────────────── │ │
│ │ SCORE                          595 │ │
│ │ HINTS USED                       2 │ │
│ │ MISTAKES                    1 of 3 │ │ strict puzzles only; HINTS USED's row style
│ │ ────────────────────────────────── │ │
│ │ TOP 10 PLACE              (3) 3 in Hard │ as 11.6
│ │ DAILY PUZZLE / DAILY STREAK        │ │ as 11.6
│ └────────────────────────────────────┘ │
│ PUZZLE CODE                            │ CAPTION
│ ┌────────────────────────────────────┐ │ code block (12.8)
│ │        K7Q2  -  9FXM               │ │
│ └────────────────────────────────────┘ │
│ A friend can play this same puzzle:    │ BODY_SMALL, `text_muted`
│ New puzzle, Enter a code.              │
│ [ COPY                               ] │ BUTTON_SECONDARY, 48
│ [ PLAY AGAIN        ] [ MENU         ] │ pinned
│          [ BUY ME A COFFEE ]           │ pinned
```

- **Mistakes line:** one more receipt row after HINTS USED, the caption "MISTAKES" and the value "1 of 3" in `VALUE`, 32 dp apart like the others; in a strict puzzle only. (The receipt is 354 dp in 11.6 with every other line; with this row it is **386**.) The three marks of 12.3 are not repeated here.
- **Stars row first, the Rank up sticker next, the trophy stickers before the receipt:** the headline, the rare news, the trophies. The fills, `STAR_FIRST` 240 ms, then `STAR_STAGGER` 220 ms apart, 940 ms for three; the Rank up sticker `RANK_IN` and the trophy stickers (`TROPHY_IN`, each `TROPHY_STAGGER` 120 ms after the one before) begin when the last star has filled, not when the screen opens (it was the screen's opening in 11.6): so the news arrives one thing at a time. All their room is reserved from the first frame, so nothing jumps.
- **Own puzzle (the short screen).** No stars row, no Rank up, no trophies, no Top 10, no daily lines, no code, no PLAY AGAIN. The starburst, the SOLVED! sticker (see the open question in the hand-back: GDD 32.4 names the title "Your own puzzle") and the level sticker ("Hard", "Beyond Expert"; it is a `STICKER` as for any level, widest "Beyond Expert" 126 + 20 = 146 dp) stay, with the confetti and the fanfare. The receipt card holds a heading "YOUR OWN PUZZLE" in `HEADING`, TIME and HINTS USED rows, a `RULE`, and the note of GDD 27.5 in `BODY_SMALL` `text_muted` (3 lines at 272 dp, 51 dp). It is about 180 dp tall. MENU is the one button: a full width `BUTTON_PRIMARY` (56 dp), with the small Buy me a coffee under it. At 320 by 568 everything fits the 284 dp scroll area with no scrolling.

**The height budget, with real numbers.** The scroll area (the column between the level sticker and the pinned buttons) is **516 dp at 360 by 800**, **284 at 320 by 568** and 279 at the smallest stacked window, the figures of 11.6 (the starburst shrinks first, then only the receipt scrolls). The parts: stars row 48 + 8 below = **56**; Rank up sticker 30 + 13 of tilt swing = 43, + 8 = **52**; four trophy stickers 132 + 13 swing + 8 = **153** (one sticker 38, two 72); receipt **354**, with the Mistakes row **386**; 8; code block caption 14, 4, plate 48, 8, the line 34 (two lines), 8 and the Copy button 48 + 4 shadow = **168**.

| Case | Sum | At 360 by 800 (516) | At 320 by 568 (284) |
| --- | --- | --- | --- |
| Most it can hold: stars, Rank up, 4 trophies, strict receipt, code | 56 + 52 + 153 + 386 + 8 + 168 = **823** | scrolls by 307; the stars, Rank up, the four stickers and the first 255 dp of the receipt show | scrolls by 539; the stars, Rank up and the four stickers show (261 dp), the receipt starts under them |
| Usual: 3 stars, no Rank up, no trophy, plain receipt, code | 56 + 354 + 8 + 168 = **586** | scrolls by 70: the code plate shows, the Copy button is one short scroll away | scrolls by 302; the stars and 228 dp of receipt (time, points, bonus, score, hints, the New best labels) show |
| With one trophy and Rank up | 56 + 52 + 38 + 354 + 8 + 168 = 676 | scrolls by 160 | scrolls by 392 |

**Does GDD 32.4's claim hold? Yes, and with room.** "At 320 by 568 dp, the stars row and, when shown, the Rank up line" need 56 + 52 = **108 of 284 dp** (176 spare, the four trophy stickers fit too: 261). "At 360 by 800 dp, the stars row, the Rank up line and the first stickers": 108 + 153 = **261 of 516**, so all four stickers and the first 255 dp of the receipt show. The first stars row also shows at the smallest stacked window (279). Everything under them scrolls, the code block last; the scroll bar shows, and a row cut by the fold is normal.

### 12.7 The Puzzle over screen

Covers the board as the completion screen does (a full screen overlay in `page_bg`, over the play screen, `SCREEN_IN`). **Calm, not a punishment:** no starburst, no confetti, no sticker, no tilt, no sound beyond the click of the placement, no red. A quiet, centered group in the safe area, top to bottom:

```
        ( ● ✕ )( ● ✕ )( ● ✕ )          three filled mistake marks, 28 dp, 8 apart
                                       24
            PUZZLE OVER                TITLE (24 dp), centered, 8 below
   You made three mistakes.            BODY, centered, two lines at 272
   This puzzle is over.                (the GDD line is 45 characters: 2 lines)
                                       24
 [ TRY AGAIN                         ]  BUTTON_PRIMARY, 56
 [ NEW PUZZLE                        ]  BUTTON_SECONDARY, 56, 12 apart
```

- **The marks** are the filled ones of 12.3 at 28 dp (disc, X, `mistake_mark`), a gentle reminder of the three lives, still. They are the only color on the screen. No Buy me a coffee (GDD 32.3).
- **Height:** marks 28, gap 24, title 26 (24 x 1.1), 8, the line 36 (two lines of 18), 24, buttons 56 + 12 + 56 + 4 = 128: **about 270**, inside 491. Side by side (content 264 tall): two halves as the completion and the pause menu: the marks, the title and the line at the left (about 120, centered), the two buttons (128) at the right, centered.
- **Try again is the main button** (it is what the player wants), New puzzle the second. Back opens the main menu (GDD 32.3), as everywhere else Back leaves a finished state.
- **Motion:** the screen arrives with `SCREEN_IN` 200 ms, starting 240 ms after the third mistake, so the wrong digit and the third filled mark (`MISTAKE_FILL`) are seen first. The board locks at once; only the screen waits. If a test needs the screen on the same frame, drop the wait: nothing else depends on it.

### 12.8 Codes: the code block, the code screen and the level select rows

**Code type.** A new role `code` (`ThemeFactory.ROLE_CODE`, 26 dp, Heavy 0.9, capitals, tracking 2, width 0.9, line height 1.0) for the big code, and the `value` role (20 dp) for the compact one. Measured with the value role scaled: four wide letters (WWWW) are 108 dp at 26 dp, a typical group about 75, so the longest two groups with the gap and padding need 260 of the 272 dp column. If a code is ever wider, `CodeLabel` steps the size down 2 dp at a time to 18 and never wraps. Group letters are shown as "K7Q2" and "9FXM" with the hyphen **drawn as a bar** (a 10 by 4 dp rounded bar in `text_muted`, 7 dp each side), so the two groups of four read out as two chunks.

**The code block** (`CodeBlock` in src/ui, built from `CODE_PLATE`, the code label, the copy button), used on the completion screen and in the pause menu:

```
 PUZZLE CODE                       CAPTION, `text_muted`
┌──────────────────────────────┐   CODE_PLATE: surface_alt_bg, 2 dp outline, radius_control, no shadow,
│        K7Q2  ▬  9FXM         │   padding 8 / 12, 48 tall, code role centered
└──────────────────────────────┘
 A friend can play this same
 puzzle: New puzzle, Enter a code.     BODY_SMALL, `text_muted`, completion only (2 lines at 272)
[ COPY ]  /  [ ✓ COPIED ]          BUTTON_SECONDARY / BUTTON_COPIED, 48 face, full width
```

- **The plate has no shadow and is not a button,** so it never looks tappable; the Copy button is the only control. `text` on `surface_alt_bg` is held.
- **Copy and Copied** are one button of one size: the label COPY (41 dp) or the check icon (20 dp), 4 dp, COPIED (58 dp). When tapped, the button flips: `COPY_FLIP` 180 ms, 90 ms to collapse (scale y 1 to 0, SINE, IN) and 90 ms to open again (0 to 1, OUT), and the face is swapped at the middle from `button_bg` to `sticker_bg` with `sticker_text` (`BUTTON_COPIED`). **Copied is told apart by the check, the word, the new face and the flip, not by color alone.** It holds for `COPIED_HOLD` 2000 ms and flips back the same way. A tap while it reads Copied copies again and restarts the two seconds, with no flip. Pair held: `sticker_text` on `sticker_bg`.
- **In the pause menu** (compact, 12.12) the plate and the button share one row: the plate takes the width the button leaves: the button is 110 dp (the check, 4, COPIED, padding 28), the plate 304 - 8 - 110 = 186 dp, and the code is in the 20 dp `value` role (worst case 182 dp). No line of text.
- **Completion:** the block as drawn, last in the scroll (168 dp).

**The code screen** (GDD 28.3, 32.2). Title row `UiKit.title_row("Enter a code")` (the title measures 150 dp), then a single column at the top (never centered vertically, so the keyboard never covers it):

```
│ [<]  ENTER A CODE                     │ title row 48
│                                       │ 12
│ ┌───────────────────────────────────┐ │ CODE_FIELD: LineEdit, 64 dp face, 4 dp shadow
│ │           K7Q2-9FXM               │ │ code role (26 dp), centered, capitals, hyphen after the 4th character
│ └───────────────────────────────────┘ │
│ ▌ A code has eight letters and digits.│ message: 4 dp bar in `conflict_mark` + BODY_SMALL, 2 lines reserved (34)
│ [ START                             ] │ BUTTON_PRIMARY, 56
```

- **The field** (`CODE_FIELD`, a LineEdit variation): face `surface_bg`, 2 dp `outline`, `radius_control`, the hard shadow, text `text` in the code role, centered; the hint "Eight letters and digits" in `BODY` (152 dp) in `text_muted` shows when it is empty; the caret `text_accent`; a selection `sticker_bg` with `sticker_text`; **focus** sinks the field into its shadow and draws the 3 dp `selection_frame_place` frame (blue in the light skins, light blue in the dark ones) as the Place selection does, so focus shows by position and a frame, not only color. **As built (2026-12-05):** the code screen leaves one `shadow_offset` (4 dp) of room at the right and bottom of the field, so the whole sunk frame shows at every window (it was cut at the right edge). A Godot LineEdit lays its text out with the normal style's margins only, so the text cannot follow the sunk face exactly; the normal margins are moved half the sink (2 dp), so the text is at most **2 dp** off the face's center in either look. Accepted. Typing shows capitals and inserts the hyphen after the fourth character as typed; the field takes eight characters, ignores spaces and hyphens in a paste, and shows no keyboard text on its own. Every pair held: `text` and `text_muted` on `surface_bg`.
- **In every skin** the field is a white (Light, Mint, Grape) or dark navy (Dark, Ocean) card with a heavy outline and a hard shadow, like every Pop control; only the tokens change.
- **The message** goes under the field, `conflict_mark` bar and `text` in `BODY_SMALL`, always two lines tall (34 dp) so Start never moves. Messages at 304: "A code has eight letters and digits." one line; "That code does not match a puzzle. Check it and try again." two. It goes at the next edit. Pairs held: `conflict_mark` and `text` on `page_bg`.
- **Height:** 48 + 12 + 68 + 8 + 34 + 12 + 60 = **242 dp** from the top. With the phone's keyboard up (the keyboard takes about 270 dp at 320 by 568, leaving about 266 dp of window under the status bar): the field, the message and Start (down to 242) all stay above it. The screen is a scroll container whose viewport follows the keyboard (`DisplayServer.virtual_keyboard_get_height`), and scrolls to keep the field and Start visible; the content is top aligned. Side by side with a keyboard (a landscape window) the phone shows its own full screen editor; nothing to design.
- **The message and Start while a puzzle is being made:** Start does nothing (GDD 28.3); the making a puzzle card of 7.14 shows as for any puzzle, with the level sticker left out until the code is read.

**The two rows on level select** (GDD 32.2): "Your own puzzle" and "Enter a code", under the five levels, **less prominent**: a 16 dp gap after the last level row, then two `BUTTON_SECONDARY` faces of **48 dp** (the levels are `LIST_BUTTON`s of 64 with pips and a caption), 8 apart, full width, the label left aligned in the button role (149 and 112 dp) and a 20 dp `NEXT` icon at the right end. No pips, no caption, no color. They open a screen, so the arrow says so.

**Height at 320 by 568** (content 304 by 496; the list scrolls under a fixed title row, 4.9): 5 x 64 + 4 x 12 = 368, 16, 52, 8, 52 = **496 dp** of list against 440 of view: **it scrolls by 56 dp** (61 at the smallest window, view 435). **As built (accepted): 64 dp** at 320 by 568 (the quiet rows are 48 plus their 4 dp shadow and the scroll area adds its own end padding); both rows still show whole at the top of the scroll in the capture, so nothing is hidden. The five levels, the 16 dp gap and "Your own puzzle" (432 dp) show whole and the first 8 dp of "Enter a code" peeks in as the cue that there is more; the scroll bar shows. At 360 by 800 (view 672) everything shows and nothing scrolls. The levels never shrink: a player picking a level must see all five.

### 12.9 The own puzzle entry screen

```
Stacked, 320 by 568:                          Side by side, 567 by 264:
│ [<]  YOUR OWN PUZZLE                  │     ┌────────────────┐ [<] YOUR OWN PUZZLE
│ Tap a cell, then a digit. Erase       │     │                │ Tap a cell, then a digit...
│ clears a cell.                        │     │     board      │ ▌ message (2 lines)
│ ┌───────────────────────────────────┐ │     │     257        │ [1][2][3]  [ ERASE ]
│ │         board 230, no ring        │ │     │                │ [4][5][6]  [ START ]
│ └───────────────────────────────────┘ │     │                │ [7][8][9]
│ ▌ message (two lines reserved)        │     └────────────────┘ note (scrolls)
│ [1][2][3]  [ ERASE ]                  │
│ [4][5][6]  [ START ]                  │
│ [7][8][9]                             │
│ Your own puzzles are for fun...       │ the note, 3 lines, under the fold at 320
```

- **Title:** `UiKit.title_row("Your own puzzle")` (the title measures 203 dp, 259 with the back button and its gap: it fits one line in 304). **The help line** under it in `BODY_SMALL` `text` (258 dp, one line at 304).
- **The board** is the play board with no ring and no counts: `BoardDrawState.show_ring = false`, every cell empty or a typed digit. **A typed digit looks like a given**: `digit_given` heavy, plain cell fill. The selection is the Place frame (solid blue). A clash shows the conflict look as it is typed (fill, `digit_conflict`, the bar), in every cell involved. There are no mistakes here, no hints, no Same digit highlight beyond the board's usual (GDD 27.2).
- **The pad** is `NumberPad` with only the digits and the right column holding **ERASE above START**, each a tall face of 1.5 keys plus half a gap (the layout of the pad with Show candidates off, 12.2, reused, so it needs almost no new code): ERASE a `PAD_ACTION` (icon left of the caption), START a `BUTTON_PRIMARY` 120 to 136 wide and 64 tall at the smallest. No mode buttons, no Undo, Redo or counts. All the keys are 48 dp or more in both directions.
- **As built (accepted 2026-12-05):** the message strip is **36** dp (two lines of 16.9 need 35, measured), not 34. The note sits **in the footer under the pad** at 360 by 800 and taller, and **under the fold** at 320 by 568 (the screen scrolls; the scroll bar is hidden at 320, so there is no cue, polish). At the smallest stacked window (320 by 507) the board is **218** dp, under the 220 lesson floor: accepted, because the floor protects the lesson's ring and this board shows no ring (cells 24.2 dp, a digit only). Side by side the pad's top edge sits 2 dp under the message (polish).
- **The message** (GDD 27.3) sits under the board, in the 12.8 style (`conflict_mark` bar, `text`, `BODY_SMALL`), two lines reserved (34, built 36), so the pad never moves. The longest messages are two lines at 304 ("Two equal digits share a row, column or box. Fix the marked cells."). It goes at the next tap or edit. Side by side the board takes the full height, so the message sits at the top of the right column under the help line instead.
- **The note** ("Your own puzzles are for fun. They give no points, stars or scores, because you can type in any digits.") in `BODY_SMALL`, `text_muted`, under the pad: 3 lines at 272 dp (51 dp) at 13 dp.
- **Height at 320 by 568** (content 304 by 496, 491 at the smallest): title row 48, 4, the help line 17, 4, the board, 8, the message 34, 8, the pad (keys 40) 136 = 259 + board: the board is **230 dp (225 at 491)**, cells 25.5, above the lesson floor (`LESSON_BOARD_FLOOR` 220). The note is under the pad: **the screen scrolls by 59 dp** to reach it; the board, the message, the pad and Start show without scrolling. At 360 by 800 (content 728): 259 + 59 = 318 plus the 344 dp width-bound board is 662, so nothing scrolls, and the 66 dp left grow the keys. Side by side (content 567 by 264): the board is 257 (H - 7) at the left; the right column holds, top to bottom, the back button and title (48), the help line (17), the message (34), the pad (136), 4 dp gaps: 251 of 264, the note below it scrolls by about 46.
- **"Checking your puzzle":** the card of 7.14 with no level sticker: the 64 dp hero rocking (`MAKING_LOOP`) and "Checking your puzzle" in `BODY`, over the `SCRIM`, in the `DIALOG`. Taps do nothing while it shows.
- **The level sticker of an own puzzle on the play screen:** a `STICKER` with a 14 dp pencil (`MODE_PLACE` icon) in `sticker_text`, 4 dp, then "Own Hard" or "Own Beyond" in `STICKER_LABEL`. The widest, "Own Beginner", is 123 + 18 + 20 = **161 dp** (166 tilted), narrower than "Daily Beginner" (173), so the band budget of 12.3 holds. Green like every level sticker, so it is not mistaken for a daily puzzle's pink. The pause menu says "Your own puzzle: Hard" in the sticker's place (12.12).

### 12.10 The progress chart

`ProgressChart` (src/design, ui-motion-artist): `set_times(times: PackedInt32Array)`, the last 20 final times in seconds, oldest first (GDD 30.2). On the Stats tab, under the stats of 7.10: the heading "Progress" in `HEADING` (83 dp), 12 below it, then five **chart cards**, Beginner to Expert, 12 dp apart. Each is a `CARD` (padding `space_m`):

```
┌────────────────────────────────────────┐
│ (EXPERT)                               │ the level's STICKER (as the stat cards), tilted, 34 with the tilt
│ ┌────────────────────────────────────┐ │
│ │      ●─────●                    ★  │ │ plot, 56 tall: surface_alt_bg, 1 dp line_cell, radius_control
│ │ ●───●        ╲   ●───●────●─●╱     │ │ dots 6 dp, line 2 dp, both chart_bar
│ │                ●                    │ │
│ └────────────────────────────────────┘ │
│ Last 20 solved. Fastest 14:55. Newest  │ BODY_SMALL, `text`, up to 2 lines
│ 1:02:05.                               │
└────────────────────────────────────────┘
```

- **Size.** The card is the column wide (304 at the smallest, 600 at most), the plot 272 dp wide at 304 (card inner width), **56 dp tall**. Height of a card with a chart: 14 (outline and padding) + 34 (sticker) + 6 + 56 + 6 + 34 (two caption lines) + 14 = **164** (+4 shadow). Without a chart: 14 + 34 + 6 + 17 + 14 = **85**. Five charts: 5 x 168 + 4 x 12 + the heading 28 + 12 = **about 930 dp** (all with charts), which scrolls with the rest of the Stats tab.
- **Plot geometry.** Inside the plot a margin so a dot or the star never touches the plot's edge. **As built (2026-12-05): the dot centers sit at least 15 dp from the plot border (8 dp plus half the 14 dp star), so the star at the newest dot clears the border by 8 dp.** With n results the dots are spread evenly from the left margin to the right margin: in the 272 dp plot a span of 242, so **12.7 dp apart at n = 20, 6 dp dots, 6.7 dp clear** (the first draft: 8 dp margin, 13.5 apart, 7.5 clear). 6.7 dp between 6 dp discs still reads as separate dots on the 2 dp line; at 304 dp the card's plot is the smallest we draw. A dot's height is the share of GDD 30.3: **0 at the bottom (the slowest), 1 at the top (the fastest)**, over the 40 dp between the margins. A line goes up when the player is getting faster.
- **Marks.** The line is 2 dp `chart_bar`, joins and ends round. Each dot is a 6 dp disc in `chart_bar` with a 1.5 dp ring in `surface_alt_bg`, so dots stay apart on the line. The **newest** dot (the right end) is **8 dp** with a 2 dp `outline` ring, so "newest" shows by size and a ring. **The fastest result is marked by shape: a 14 dp star** (12.4: `medal_gold` face, 1.5 dp `medal_ink` ring, no shadow) drawn over its dot. If the fastest time is tied, the star marks the **newest** of them (a recent best is the one to be proud of). When the newest dot is also the fastest the star replaces the big dot.
- **The cases of GDD 30.3, each drawn:**
  - **Many dots (2 to 20):** as above; caption "Last {n} solved. Fastest {time}. Newest {time}."
  - **All times equal:** the line is flat at the middle (height 0.5); the dots sit on it; the star marks the newest.
  - **One dot:** a single **8 dp** disc with the `outline` ring at the middle of the plot (x 50 percent, y 50 percent), no line, no star; caption "One solved puzzle: {time}."
  - **None:** no plot; the card is the sticker and the line "No solved puzzles yet." (the 85 dp card).
- **Colors, all pairs held in all five skins:** `chart_bar` on `surface_alt_bg` 3:1 (the plot), `text` on `surface_bg` (caption), `medal_ink` ring and gold on `surface_alt_bg` (the star's edge rule), `outline` on `surface_alt_bg` 3:1.
- **At 320 by 568.** Cards are 304 dp wide, no overlap, nothing is cut: the tab scrolls. Charts show their level in the sticker, not in color. Wider columns stretch the plot; the 6 dp dots, the 56 dp plot height and the 14 dp star do not change.

### 12.11 The streak saver and the daily screen

- **The saved day mark** (GDD 31.4): a new 12 dp `Icons.SHIELD` (12.13), drawn in the cell's number color, at the **bottom left** of the day cell, 4 dp from the left and bottom edges. The done check or the all five star stays at the bottom right (11.5, 12 dp, 4 dp from the edges). Both are 12 dp; in a 41.7 dp cell the two sit 9.7 dp apart. **Told apart by shape:** a shield (a pointed shield with a small diamond core) against a check against a five point star; none is a color. A day that was saved and then solved late shows **both** marks, the shield at the left and the check (or the star) at the right, and its face is the done face. A saved day that was not solved late shows the plain past face (`surface_bg`, `text`) with the shield only. The marks follow the number color of the face, `text`, `sticker_text`, `celebrate_text` or `mode_toggle_active_text` when selected, all held at 4.5:1. Today's ring and underline are not affected, and a future day never has a mark. In the state table of 11.5 the new row is: **Saved** | face of its state | its state's number color | the 12 dp shield at the bottom left; with Done, both marks.
- **The saver line in the streak card** (GDD 31.4): under "Streak" and "Best streak", 8 dp below them, one line in `BODY_SMALL` with a 14 dp `SHIELD` icon at its left (6 dp gap): `text_muted` for "Streak saver: ready" (121 dp) and "Streak saver: back after 5 more days" (228 dp), and `text` for "Yesterday was saved. Solve a puzzle today to keep your streak." (2 lines at 272, with the icon 2 lines at the 252 dp left). So the three texts differ by words, and the shield is the same small mark in all three. The card grows from 76 to **101** (one line) or **118** (two lines).
- **Stars on the solved rows of the day card** (GDD 32.7): the small group of 12.4 (40 dp wide), at the right end of the name line, 12 dp left of the level pips: BEGINNER 83 + the gap + 40 + 12 + the pips 66 = about 201 of 272. The row's caption line ("Solved: 1000 points, 1:02:05", 172 dp, 190 with its check icon) is unchanged, so no row gets longer. Unsolved and in progress rows show no stars. The row's height stays 64.
- **At 320 and 360:** the calendar is the one column of 11.5 with the same cell sizes; the saved mark needs the cell's 41.7 dp.

### 12.12 Settings, the play header, the pause menu and the lessons list

**Settings** (GDD 32.8). Two more `CARD` switch rows, in this order: Sound, Show candidates, Light candidates, Auto Cross, **Strict mode, Show timer**, Skin, Reset stats, About, Buy me a coffee. Each is the switch row of 11.10: the name in `HEADING` ("Strict mode" 107 dp, "Show timer" 103), the `SWITCH` with ON or OFF at the right, the line under it in `BODY_MUTED`, 12 dp between rows. The Strict mode line is 3 lines at 272 dp (55 dp) and the Show timer line 2 lines (36 dp), so the rows are about **123** and **104 dp**. The list was about 1,116 dp; it is now about **1,343 dp** and scrolls under the fixed title row (4.9) with the scroll bar, at every window. Where the rows sit (from the top of the list): Sound 0, Show candidates 76, Light candidates 180, Auto Cross 284, **Strict mode 388 to 511, Show timer 523 to 627**, the skin cards from 639. At 360 by 800 (view 672) both new rows show whole without scrolling; at 320 by 568 (view 440) the list shows down to the start of Strict mode and scrolls for the rest. Strict mode off by default, Show timer on. Pairs held. Side by side: unchanged, one column.

**The play screen's header** (GDD 26, 32.8). With **Show timer off** the time block is not drawn: it keeps its width and place (`PlayHud` hides it without removing it from the row: its alpha is 0 and it takes no input), so Hint, the score and Pause do not move. For **an own puzzle** the score place is empty the same way. The empty place is nothing, not a placeholder: at 320 dp the row is Hint 64, the empty time place 80, the score 61 and Pause 48, the same 301 dp. Both empty (an own puzzle with the timer off) leaves Hint and Pause with a gap between them; that is accepted, because the alternative moves Hint, and a Hint that moves is a Hint that is tapped by mistake (Phase 2 finding).

**The pause menu** (GDD 32.8), top to bottom in the safe area: PAUSED, the level sticker with the time beside it, the Mistakes line (strict only), the code block (ordinary, daily, code and Practice puzzles; none for an own puzzle), then the four buttons and the small Buy me a coffee. **As built (accepted):** the compact code plate uses **8 dp** side padding instead of 12, so the widest code fits the 304 dp column beside Copy. The own puzzle sticker wraps to two lines even for "Beginner" (the time takes the room beside it), not only for Beyond Expert (polish). The sticker and the time share a row (they were two rows): the sticker, 12 dp, the time in `VALUE`; with Show timer off the sticker is alone. An own puzzle shows "Your own puzzle: Hard" in the sticker's place: a `STICKER` whose label may wrap to two lines at 272 ("Your own puzzle: Beyond Expert" does); that row is 17 dp taller, and the group has no code block (66 dp less), so it still fits. The Mistakes line: "Mistakes: 1 of 3" in `BODY` (105 dp) with the three marks of 12.3 at 16 dp beside it, 22 dp tall.

```
 PAUSED                      DISPLAY 44 (TITLE 24 when short)
 (MEDIUM)   6:20             STICKER and VALUE on one row, 34
 Mistakes: 1 of 3  ●◯◯       strict only, 22
 PUZZLE CODE                 CAPTION 14, 4
 [ K7Q2-9FXM ] [ COPY    ]   plate 186 and Copy 110, 48, 8 apart
 [ RESUME ... SETTINGS ... MENU ... ABOUT ]   56 faces, 12 apart
          [ BUY ME A COFFEE ]
```

Height budget at 320 by 568 (content 304 by 496; the smallest window 491): the fixed block at the bottom is the four buttons (4 x 56 + 3 x 12 + 4 = 264), 8 and the coffee button 48 = **320**. The group above holds the most in a strict ordinary puzzle: PAUSED 44, 8, sticker row 34, 8, Mistakes 22, 8, code block 14 + 4 + 48 = 66, and `space_xl` 24 above the buttons: **214**, so 214 + 320 = **534** against 496 (491): 38 to 43 dp too much. What gives, in this order, each only while the group still does not fit: 1. PAUSED steps from `DISPLAY` 44 to `TITLE` 24 (26 tall): saves 18 (516); 2. the gap above the buttons goes from 24 to 12: saves 12 (504); 3. **the four buttons take 48 dp faces** (`UiSizes.BUTTON_DIALOG`, the faces dialogs use) instead of 56: saves 32 (472). At 496: 472 fits with 24 spare, and at 491 with 19. Nothing scrolls and nothing is cut. Without the strict row (30 dp less) step 1 is enough; for an own puzzle (no code block, 66 less) nothing is needed. At 360 by 640 (content 584) the 534 fits and no step is taken, and at 360 by 800 nothing shrinks. **Side by side** (content 567 by 264): the left half holds the title (`TITLE`), the sticker row, the Mistakes line, the code block and the coffee button: 26 + 8 + 34 + 8 + 22 + 8 + 66 + 8 + 48 = 228 of 264; the right half keeps the four buttons at 56 (264, exactly). Pairs held; no color is new.

**The lessons list** (GDD 22.2, 32.8). Eight rows, 1 to 8, in the row style of 7.12 (72 dp, the number on a 36 dp `STICKER`, the title, the subtitle, the check on a finished row). Rows 6 to 8 add, **once finished, a second line: a Practice button under the row**, 8 dp below it: a `BUTTON_SECONDARY` with a 40 dp face and a 48 dp touch area, **122 dp wide** (the 20 dp `PLAY` icon, 8, "PRACTICE" 74, padding 20), aligned with the title (44 dp in from the row's left edge, inside the column), left aligned. So a finished row 6 to 8 is 72 + 8 + 44 = **124 dp** (with the shadow) and the list is 5 x 72 + 3 x 124 + 7 x 12 = **816 dp** when all eight are done (660 with none), which scrolls at the smallest windows, and at 360 by 800 (view 672) once all three are done (4.9; the five row list was 464 and fit). Why under the row and not inside it: the row is one button, a button inside a button hides taps and the title would have 92 dp left beside a check and a 90 dp Practice button; below the row the button is a separate 48 dp touch area that never overlaps the row's. An unfinished row, and rows 1 to 5, have no button; Practice does nothing while a puzzle is being made.

**The last lesson screen of lessons 6 to 8** (GDD 22.2): the praise card as 7.13 holds today, but the one full width NEXT is **two buttons side by side in one row** (`BUTTON_HALF` and `BUTTON_HALF_PRIMARY`, 56 dp faces, 12 apart, 146 dp each at 304): **PRACTICE** at the left (secondary, with the `PLAY` icon: 20 + 8 + 74 + 20 = 122 of 142) and **NEXT** at the right (primary: the way on stays the main button). Lessons 1 to 5 keep the one full width NEXT. The card keeps its height.

### 12.13 New icons

Added to `Icons.ALL` (ui-motion-artist), on the 24 unit grid, one color, stroke 3.36 units, square ends, mitered corners (11.11):

| Name | Constant | Drawing |
| --- | --- | --- |
| `redo` | `REDO` | The `UNDO` icon mirrored left to right, exactly as `NEXT` mirrors `BACK`. |
| `shield` | `SHIELD` | Outline stroked, closed: (4, 3), (20, 3), (20, 12), (17, 17), (12, 21.5), (7, 17), (4, 12). Core filled: the diamond (12, 8.5), (15, 12), (12, 15.5), (9, 12). At 12 dp the core may be 2 units larger. Used for the saved day and the saver line. |

Drawn outside `Icons` (they carry fills, outlines or hatches, not one color): the star glyph (`StarRow.draw_star`, 12.4), the rank emblem (`Badges.draw_rank`, 12.5), the mistake marks (`MistakeMarks`, 12.3), the progress chart (`ProgressChart`, 12.10) and the code bar. The set is 21 icons.

### 12.14 Motion

Added to the table of section 6 (`Motion` constants, ms). Nothing waits for any of them, and none comes with a sound (GDD: no new sound).

| Constant | Time | Transition, ease | What moves |
| --- | --- | --- | --- |
| `STAR_FILL` | 260 | BACK, OUT | One star of the completion row: scale 0.6 to 1 (overshoot to about 1.15), the hatched flat look replaced by the gold face, the ring and the shadow growing from 0 to 3 dp |
| `STAR_FIRST` | 240 | | The first star starts this long after the screen opens (SOLVED! has landed, `SOLVED_IN` 220) |
| `STAR_STAGGER` | 220 | | Start to start between stars; three stars are done at 940 ms |
| `RANK_IN` | 240 | SINE, OUT | The Rank up sticker: alpha 0 to 1 and 8 dp up; starts when the last star has filled |
| `COPY_FLIP` | 180 | SINE, IN then OUT | The Copy button collapses (scale y 1 to 0, 90 ms), swaps its face and label, opens (0 to 1, 90 ms); the same back |
| `COPIED_HOLD` | 2000 | | How long the button reads Copied |
| `MISTAKE_FILL` | 240 | BACK, OUT | One mistake mark: ring to disc, scale 0.4 to 1 (overshoot 1.15) with the X, from the placement |
| `PUZZLE_OVER_WAIT` | 240 | | The Puzzle over screen arrives this long after the third mistake (then `SCREEN_IN`) |

The held key uses `PRESS_DOWN` and `PRESS_UP` (it sinks and stays, 12.2). Redo has no motion beyond a key's press. The 400 ms rule of section 6 holds: the longest new motion is 260 ms, and the run of three stars (940 ms) is three motions of 260 ms, not one. Everything else of 1.2 is instant: the Redo enable change, the chart, the saved mark, the Show timer switch.

### 12.15 Theme styles

`ThemeFactory` (ui-motion-artist) adds these, in the form of section 5 and 11.12. Colors are tokens; sizes dp.

| Constant | Variation | Base | Look |
| --- | --- | --- | --- |
| `PAD_KEY_PLACE_HELD` | "PadKeyPlaceHeld" | Button | `PAD_KEY_PLACE` drawn sunk (the pressed look held), outline 3 dp, face `pad_key_held_bg`, label `pad_key_place_text` |
| `PAD_KEY_CROSS_HELD` | "PadKeyCrossHeld" | Button | `PAD_KEY_CROSS` (with its stripe) drawn sunk, outline 3 dp |
| `PAD_KEY_PLACE_DONE_HELD` | "PadKeyPlaceDoneHeld" | Button | `PAD_KEY_PLACE_DONE` sunk with outline 3 dp |
| `PAD_KEY_CROSS_DONE_HELD` | "PadKeyCrossDoneHeld" | Button | `PAD_KEY_CROSS_DONE` sunk with outline 3 dp. The underline bar of the four is drawn by `NumberPad` on the overlay that draws the counts |
| `BUTTON_COPIED` | "ButtonCopied" | Button | as `BUTTON_SECONDARY` with face `sticker_bg` and label `sticker_text` (the Copied face) |
| `CODE_PLATE` | "CodePlate" | PanelContainer | face `surface_alt_bg`, outline 2 dp `outline`, `radius_control`, no shadow, padding 8 top and bottom and 12 at the sides |
| `CODE_FIELD` | "CodeField" | LineEdit | face `surface_bg`, outline 2 dp `outline`, hard shadow, `radius_control`; text `text` in the `code` role; caret `text_accent`; selection `sticker_bg` with `sticker_text`; hint `text_muted`; focus: sunk and a 3 dp `selection_frame_place` frame; content margins 12 and 8, face height 64 |
| `RANK_TITLE` | "RankTitle" | Label | the button role in `text` (the rank's name beside its emblem) |

New role `ROLE_CODE`: 26 dp, Heavy 0.9, capitals, tracking 2, width 0.9, line height 1.0 (`code`), measured in `v12_fit.gd`. Reused as they are: `PAD_ACTION` for Redo, `CELEBRATE_STICKER` and `CELEBRATE_STICKER_LABEL` for the Rank up line, `STICKER` and `STICKER_LABEL`, `CARD`, `BODY_SMALL`, `BODY_MUTED`, `CAPTION`, `BUTTON_HALF`, `BUTTON_HALF_PRIMARY`, `BUTTON_PRIMARY`, `BUTTON_SECONDARY`, `SWITCH`, `RULE`.

### 12.16 Checks

`check_contrast.gd` covers the new pairs in all five skins (the group marked "Version 1.2" in `SKIN_RULES`): the digit, count and outline on a held Place key; the held underline on a Cross Out and a done key; `mistake_mark` on the seven cell fills and on `page_bg`, `surface_bg` and `surface_alt_bg` at 3:1; `mistake_mark_ink` on `mistake_mark` 4.5:1; the empty star's outline on `page_bg` and `surface_bg` and its hatch; `chart_bar` on `surface_alt_bg`; `text` on the code plate; `text_muted` on `surface_bg` (the code hint); `sticker_text` on `sticker_bg` (Copied); `conflict_mark` and `text` on `page_bg` (the messages); the rank emblem's `medal_ink` on the three metals. Told apart: `mistake_mark` from `conflict_mark`, `digit_conflict`, `hint_target_mark` and `digit_placed` (0.3); the held Place face from the normal one (0.1); `medal_gold` from `button_disabled_bg` (0.15, the filled and the empty star). The medal edge rule covers `page_bg` as well as the cards. The tables of section 1 and 11.1 must match the five files (120 tokens).

`tools/design/v12_fit.gd` measures every text of this section (widths and line counts) with the real type roles; it exits 0.

```
timeout 300 godot --headless --path . --script res://tools/design/write_skins.gd
timeout 300 godot --headless --path . --script res://tools/design/check_contrast.gd
timeout 300 godot --headless --path . --script res://tools/design/v12_fit.gd
```

### 12.17 Where this changes ARCHITECTURE section 18

For the Development Manager to paste into the contract, by owner:

1. **GameSkin** (grid-cell-artist): three Color properties, `pad_key_held_bg`, `mistake_mark`, `mistake_mark_ink`, after `faint_cross_mark_auto` and before `line_cell_w`, in that order (the five skin files already hold them; `tests/skins/test_game_skin.gd` and the checker's token note go quiet when the class has them).
2. **BoardDrawState** (grid-cell-artist): `mistakes: PackedInt32Array` (cells that show the Mistake corner mark, like `conflicts`). `BoardPainter` draws the triangle of 12.3 after the digit and the conflict bar. A held digit needs no field: the cells that hold it are `same_digit` and nothing is `selected`.
3. **Icons** (ui-motion-artist): `REDO` and `SHIELD` (12.13), `Icons.ALL` 21 icons.
4. **Badges** (ui-motion-artist): `Badges.draw_rank(canvas, rank_index, rect, skin)` for ranks 0 to 9 (12.5); `BadgeView` may show it with a `rank_index` property.
5. **New controls in src/design** (ui-motion-artist): `StarRow` (a Control: `set_stars(filled: int, large: bool, animate: bool)`, a `finished` signal, and `static draw_star(canvas, rect, filled, skin, large)`; 12.4 and 12.6), `MistakeMarks` (`set_count(n: int, animate: bool)`, 56 by 16 dp, 12.3; a second size 28 dp for Puzzle over), `ProgressChart` (`set_times(times: PackedInt32Array)`, 12.10), and `CodeLabel` (the code text in the `code` role with the drawn hyphen, steps down to fit, 12.8).
6. **ThemeFactory** (ui-motion-artist): the variations and `ROLE_CODE` of 12.15.
7. **Motion** (ui-motion-artist): the constants of 12.14.
8. **Layout** (ui-motion-artist, with a matching change in `tools/design/layout_model.gd`, mine, in the same change because `tests/design/test_layout.gd` compares the two): `ACTION_MIN` 116 to **136**, new `ACTION_FLOOR` **116**, `KEY_W_MIN` **48**; the right column rule of 12.2 in `Layout.pad_faces_width` and in `NumberPad._layout`.
9. **NumberPad** (board-input-dev): `redo_pressed()` signal and `&"redo"` control (face and touch rect names), `set_redo_enabled(bool)`, the third row of three faces (Undo, Redo, Erase, icon only) and the hidden mode buttons layout with Undo and Redo on top (12.2), `set_held_digit(d: int)` (0 for none) with the four held variations and the underline bar on the overlay, and a held digit key that sinks and stays (`Motion.press` without the release). In a lesson Redo is disabled and still emits `redo_pressed`.
10. **PlayHud** (ui-systems-dev): `set_time_visible(bool)` and `set_score_visible(bool)` that keep the row's geometry (12.12); the band shows `MistakeMarks` beside the level sticker (12.3) and the own puzzle sticker with its pencil (12.9).
11. **UI screens** (ui-systems-dev): main menu rank row with `HFlowContainer` and the hero budget of 12.5; Scores strip (stacked above the tabs, inside the title row at the right when the tabs are a rail); completion order, Mistakes row, Rank up sticker, `StarRow`, code block and the short own puzzle screen (12.6); the Puzzle over screen (12.7); the code screen and `CODE_FIELD` (12.8); the level select rows and its scroll (12.8); the own puzzle entry screen (12.9); the chart cards on the Stats tab (12.10); the saved mark and the saver line (12.11); the two Settings rows, the pause menu group with its three compact steps and the code block (12.12); Practice buttons on the lessons list and the two button last lesson screen (lessons-dev, 12.12).
12. **Own puzzle in BoardController** (board-input-dev): entry mode is a board with `show_ring = false`, Erase and Start in the right column, no modes; typed digits draw as givens.


### 12.18 Review of the build (2026-12-05)

The 1.2 build (branch v1.2, commit 8b6bd1e) was checked against 12.1 to 12.17 in captures at 320 by 568, 320 by 507, 360 by 800, 690 by 829 (Fold inner), 690 by 400 and 600 by 300 (short side by side), in Light, with the play screen, completion and Stats charts also in Dark, Mint, Grape and Ocean. Captures: `tools/design/review_capture.gd` writes `build/v12/review/` (git ignored); the developers' captures are in `build/v12/` and `build/v12/b1/`. `check_contrast.gd` passes all 1805 pairs; `v12_fit.gd` exits 0.

**Accepted as built (the numbers above now say so):** main menu wordmark 73 with gaps 8, 8 and 6 and a hero of 64 at 491 (12.5); keys 48 wide put the count 3.5 dp from the digit (12.2); a disabled Redo is dropped by the pad and answered by the lesson player (12.2); entry message strip 36, the note under the pad or under the fold, the 320 by 507 board of 218 (12.9); level select scrolls by 64 (12.8); the compact code plate padding of 8 (12.12); no motion on the Mistake cell mark (12.3); the trophy stickers after the stars, the Grandmaster chevrons clipped to the shield and the star pop reaching 1.15 (12.4, 12.6).

**Stars and hints.** A real completion screen cannot show three stars beside hints: the stars are computed from the final score and the time (GDD 29.1), and three stars need no hint. The capture script's sample data was wrong; `tools/design/review_capture.gd` uses 2 stars for 2 hints.

**Findings A to I after the fixes (looked at in `build/v12/fix/`):**

- **A, code field focus: fixed.** The whole focused frame shows at 360 by 800 and 320 by 568. The text stays within 2 dp of the face center (12.8, accepted).
- **B, starburst: fixed.** Hidden when it would be shorter than the tilted sticker plus 40 dp, so no scraps; at 360 by 800 SOLVED! stands alone on the page, and at 690 by 829 the own puzzle's burst is full size.
- **C, lessons list: fixed.** A long title wraps to two lines and the row grows; nothing is cut (320 by 568).
- **D, Erase in entry mode: fixed.** Icon and caption on one centered line, 14 dp caption, 20 dp icon. The developer capture of the entry pad is a fixture (a stand-in message strip and no START), so the final entry screen is still to be seen whole.
- **E, chart margins: fixed**, with the numbers of 12.10 (15 dp from the border, 6.7 dp clear between dots at n = 20). No fix capture of the chart exists yet; the star clearance is by those numbers.
- **F, trophy stickers: fixed** with `space_s` (8 dp) between rows. "New trophy: Three in a row" still wraps to two lines at 320 wide, as in 1.1: accepted.
- **G, pause menu own sticker: fixed.** When the sticker fits alone but not beside the time, the time takes its own row under it; only Beyond Expert wraps. In the smallest side by side window it can still wrap: accepted.
- **H, entry message and the side by side gap: open.** The entry screen is moving onto a message strip in the board's PlayArea; there is no 690 by 400 entry capture yet. The hidden scroll bar at 320 by 568 stays accepted.
- **I, `MISTAKE_CELL_IN`: fixed.** Deleted from the code and from the 12.14 table.

None of the fix captures looks wrong to me.
