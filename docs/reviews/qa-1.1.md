# QA review: version 1.1 (overnight update)

Reviewer: functional reviewer (qa-reviewer). Date: 2026-12-03.
Reviewed: branch `v1.1-overnight`, commit 45043a4 ("Version 1.1: scoreboard, daily puzzles, trophies, three new skins"), Godot 4.7.2, statically typed GDScript.

## How this review was done, and one warning

The working copy changed while I worked. Other agents edited about 30 tracked files (completion.gd, daily_screen.gd, cal_date.gd, daily_log.gd, info_screen.gd, GDD.md, DESIGN_SYSTEM.md, window_check.gd and more) and added src/ui/daily_layout.gd. To get a stable subject I built an exact copy of commit 45043a4 under build/qa/headproj (tracked files restored with `git show HEAD:path`) and ran the suite and the windowed checks there. Every finding below is against the commit unless I say "working copy". Where the working copy already fixes something, I say so, so nobody fixes it twice.

Throwaway scripts, the copy and the screenshots were deleted at the end. They lived only in build/qa/.

## Summary of findings

| Severity | Count | Titles |
| --- | --- | --- |
| Critical | 0 | |
| High | 0 | |
| Medium | 2 | M1 window_check does not cover Daily, Top 10, Trophies or the trophy dialog. M2 New trophy stickers sit below the receipt, off screen on a small window (in flight) |
| Low | 7 | L1 A kill after the stats write loses the score, daily and trophy records. L2 Daily screen goes stale across midnight. L3 Expert daily puzzle repeats every 1000 days. L4 Shared test save folder makes parallel suite runs collide. L5 Daily log is slow at thousands of days. L6 Confetti size warning (working copy fixes it). L7 Trophies for a 1.0 player appear only at the next completion |
| Note | 6 | N1 to N6 below |

No Critical or High finding. The score formula, old saves, Reset stats, PLAY, and one puzzle in progress all behave as the contract says.

## Test run

Command: `timeout 900 godot --headless --path . --script res://tests/run_tests.gd`.

- Clean copy of commit 45043a4, second run: **Tests: 995, passed: 995, failed: 0**. window_check: 8080 checks, 0 failed.
- Clean copy, first run: 994 passed, 1 failed. The failure was `test_window_layout.gd :: test_every_screen_lays_out_on_every_window`, check "QA L6 window 700 x 420, main menu: New puzzle is the primary button", with 8089 checks instead of 8080. Another agent's suite run was going at the same moment. I re-ran window_check alone: 8080 checks, 0 failed. See L4.
- Working copy (taken mid-edit): 994 passed, 1 failed: `test_title_screens.gd :: test_info_text_is_gdd_15_5_word_for_word`. The GDD text for Info (the "check mark" wording under Counts, and the Stats location sentence) was edited while src/ui/info_screen.gd was still the old text. This is the in-flight GDD wording fix you told me to skip; it will pass once the Info text and the GDD agree. info_screen.gd in the working copy already carries the new words.
- `check_contrast.gd`: 1615 pairs, 0 failed, all five skins, including the light ring tokens.

Warnings and errors printed in a run (identical in every run):

| Line | Count | Source |
| --- | --- | --- |
| `Nodes with non-equal opposite anchors will have their size overridden after _ready()` | 24 | tests/ui/test_window_shapes.gd:80 (`_fit`, 22 times) and :309, :314 (once each). This is the window shape test helper setting a size on full rectangle controls. It is **not** the confetti, in the suite. In the real app the confetti does cause the same warning: src/ui/completion.gd:178 `confetti.size = size` at the commit. See L6. |
| `Unknown icon: no_such_icon` | 1 | tests/design/test_icons.gd:94, deliberate. |
| `SaveWriter: ... was not written; the older file stays` | 2 | tests/save, deliberate (size limit and bad convert tests). |

No script errors and no other warnings.

## Findings

### M1 (Medium) window_check does not cover the Daily screen, the Top 10 tab, the Trophies tab or the trophy dialog

- Where: tests/ui/window_check.gd. `_check_lists` (line 562) loops over LEVEL_SELECT, STATS, SETTINGS, INFO and ABOUT. STATS now redirects to the records screen on its Stats tab, so that is the only records content swept. There is no pass over AppService.DAILY, over the Top 10 or Trophies tabs, or over the trophy dialog. The only 1.1 screens swept are the main menu, the play screen, the pause menu, the completion screen and Settings.
- Expected: the task brief and GDD AT-100, AT-117 and AT-111 require Daily and Scores to fit and not overlap at 320 by 568 and in the foldable shapes. The tests that exist (test_daily_screen.gd:184 for the month buttons, test_records_screen.gd:342, test_trophies_tab.gd:96) check a few sizes at one window only.
- Actual: no check that the calendar, the day rows, the stepper, the list or the trophy grid stay inside the safe rectangle, keep 48 dp touch areas and stay one column wide in side by side shapes, at 320 by 568, 690 by 400, a tablet, or the Fold shapes.
- How I checked by other means: the screenshots in build/ui/daily and build/ui/records (320 by 568, 360 by 800, 690 by 400) and my own windowed captures of the commit at 1024 by 768, 600 by 1000 and 360 by 640 (Daily, Top 10, Trophies, seeded with 40 days, 14 scores, 9 trophies). All looked right: the calendar fits, the weekday row aligns, tabs turn into a left column when wide, the Top 10 rows and the medals are clean, trophy names wrap to two lines on 320. So the layout is probably fine; the gap is that no test would catch a regression.
- Owner: ui-systems-dev (tests/ui). Add Daily (both an empty and a full month), Top 10 (empty, ten rows), Trophies, and the open trophy dialog and the Daily confirm dialog to window_check.

### M2 (Medium) New trophy stickers come after the receipt, so they fall below the fold on a small window (in flight)

- Where: src/ui/completion.gd, `_add_trophy_stickers(body, s)` at the commit (line 134): the stickers are added after the receipt card inside the scrolling area.
- Expected: GDD 21.4 and AT-118 say the order is the receipt, the Top 10 place, the daily lines, the stickers, then the buttons, and the trophies are news the player should see.
- Actual: at 320 by 507 and 320 by 568 the receipt scrolls (window_check prints "the stacked receipt scrolls, 223 of 689 shown" for the 320 by 507 case). With a daily puzzle, a rank line, a streak line and several trophies, the stickers are at the end of the scroll and are not visible when the screen opens. A player can miss that they earned a trophy.
- Status: the designer already saw this (DESIGN_SYSTEM.md 11.6 now says "stickers first, above the receipt") and the working copy of completion.gd and window_check.gd are changing. Not yet agreed in the docs: GDD 19.3 (working copy) says "above the receipt" but GDD 21.4 and AT-118 still list the stickers after the receipt lines. Someone has to make the three GDD places say the same thing.
- Owner: ui-systems-dev (finish the move), lead-game-designer (21.4 and AT-118 wording).

### L1 (Low) A kill between the stats write and the end of completion loses the scoreboard entry, the daily record and the trophies for that puzzle

- Where: src/ui/app.gd `on_puzzle_completed()` (about lines 405 to 450 at the commit). It sets `repeat = stats.has_completed(id)`, then writes stats first (`_save_stats()`), then `_save_records()` (scores, daily, trophies), then removes the puzzle file.
- Expected: GDD 17.1: "the scoreboard and the Completed stat must always agree" and "a puzzle whose completion the game counted once is recorded once, even if the app was killed in the middle of completing it".
- Actual: if the process dies after stats.json is written but before the three record files are, the puzzle comes back on the next launch, is completed again, is seen as a repeat, and adds nothing. Completed counts it, the scoreboard does not, and a daily puzzle never marks its date done, so a streak day can be lost.
- Reproduce (I drove it): start a Beginner puzzle, solve it in the session, call `stats.record_completion(...)` and `_save_stats()` and `save_session()` (the state after the stats write), start a new App on the same folder, resume, solve, complete. Result: Beginner Completed 3 stays 3, scoreboard entries stay 5. The window is a few milliseconds of consecutive file writes, so this is rare. The 1.0 ordering was a smaller window; 1.1 made it four writes wide.
- Suggested: write the records before the stats and use a marker (for example the puzzle id already stored in scores) to detect "already recorded", or write one combined file. Owner: ui-systems-dev (app.gd) with core-logic-dev.

### L2 (Low) The Daily screen shows a stale "Today" and a stale streak after midnight or after the app comes back

- Where: src/ui/daily_screen.gd. It refreshes on `on_shown()`, on `records_changed` and on `session_changed`. Nothing listens for the app coming back to the front (app.gd line 168 only handles pause, focus out and close).
- Expected: GDD 21.3 "the streak card, the calendar and the day card are up to date"; AT-106 follows the date.
- Actual: leave the Daily screen open (or the phone asleep with the game on it) past midnight: the heading still reads "Today" for yesterday, the streak card is not recomputed, and the new day is not selectable until another screen change. Taps are still checked against the real date (`choose` and `select_date` re-read `app.today()`), so nothing wrong starts, but a puzzle of yesterday started by tapping "Today" is a late, not on time, solve.
- Reproduce: change the date source while the screen is open and do not trigger a refresh. test_daily_screen.gd:545 proves the refresh works once it is called; the missing part is the call.
- Owner: ui-systems-dev. Refresh on `NOTIFICATION_APPLICATION_FOCUS_IN` or `APPLICATION_RESUMED`.

### L3 (Low) The Expert daily puzzle repeats every 1000 days

- Where: src/puzzles/daily_puzzle.gd `seed_for`, Expert: `1 + (day_number % EXPERT_BANK_SIZE)`.
- Expected: GDD AT-96 "two different dates give different ones" and GDD 18.1.
- Actual: dates exactly 1000 days apart (for example 2026-12-02 and 2029-08-28) give the same Expert puzzle, id 1.4.833 (I checked 2026-12-02 against 1000 days later). Consecutive days give consecutive bank seeds (833, 834). A player on a long streak meets a repeat after about 2 years 9 months. Also, the ordinary Expert pick uses the same 1000 bank puzzles, so a daily can equal one the player already solved at random.
- This is a consequence of the approved bank size, not a bug in the code; the GDD sentence is too strong. Owner: lead-game-designer to soften AT-96 and 18.1, or puzzle-engine-dev if a different rule is wanted. The mapping is "forever" per the code comment, so decide before release.

### L4 (Low) Parallel suite runs share one save folder and collide

- Where: tests/ui/window_check.gd line 4 `SAVE_DIR := "user://window_check"` (and the other tests use user://test_scratch). Two Godot processes on the same project share the same user folder.
- Actual: my first run of the clean copy failed one window_check item ("New puzzle is the primary button", which depends on whether a puzzle is saved in progress) while another agent's run was going. It passed alone. 995 of 995 on the second, quiet run.
- Expected: a suite run does not depend on other runs.
- Owner: Development Manager (tests/run_tests.gd, tests/unit_test.gd) or ui-systems-dev. Give each run its own folder (for example with the process id or the tick count), or tell reviewers not to run the suite in parallel.

### L5 (Low) The daily log is slow with thousands of days, and rewrites on every pause

- Measured with a log of 4000 consecutive days, five levels each (debug build, desktop, loaded machine):

| Operation | At the commit | Working copy |
| --- | --- | --- |
| `current_streak(today)` | 310 to 395 ms | 62 ms |
| `best_streak()` | 115 to 160 ms | 89 ms |
| `has_full_month()` | 4 ms | 4 ms |
| `to_dict()` plus `JSON.stringify` | 158 to 175 ms (203,507 bytes, under the 262,144 cap) | 124 ms |
| parse plus `from_dict` | 410 to 528 ms | 201 ms |
| Open the Daily screen | 1.2 to 1.5 s | 0.75 s |
| One month arrow tap | 230 to 365 ms | 107 ms |

- Cause at the commit: `CalDate.from_day_number` looped years and months, and `_paint` calls both streak functions on every month step. The working copy already makes `from_day_number` constant time, which removed most of it.
- Practical size: a player who plays every day for a year has about 365 days, one eleventh of this, so around 70 ms to open at the commit. Only a log near the 4000 cap (about 11 years, or an edited file) is slow. `_save_records()` is called by `save_all()` on every app pause and writes scores, daily and trophies each time even when nothing changed.
- `Scoreboard.add` with full lists: 0.03 ms. `top_overall()`: 0.9 ms. Scoreboard save plus load: 2.5 ms. All fine.
- Owner: core-logic-dev (cache the best streak, or only compute it on change), ui-systems-dev (skip unchanged writes).

### L6 (Low) The confetti triggers a size warning on every completion screen (working copy fixes it)

- Where: src/ui/completion.gd:178 at the commit, `confetti.size = size`, on a control with full rectangle anchors. Godot prints `Nodes with non-equal opposite anchors will have their size overridden after _ready()`. In a windowed run of the commit the confetti itself works: size 360 by 800, 60 pieces from the top centre, running. So this is a log warning, no visible bug.
- The working copy now waits for the confetti's own layout size and bursts from `resized`. I did not review that new code in depth beyond reading it.
- Owner: ui-systems-dev. Done in the working copy, needs a commit.
- Related: in the headless test runner `is_inside_tree()` is false for screens, so the automatic throw never runs there; tests call `burst()` by hand (test_v11_screens.gd:340). The automatic throw is not covered by any test.

### L7 (Low) A player coming from 1.0 sees no trophies until the next completion

- Where: src/ui/app.gd `on_puzzle_completed()` and `record_lesson_finished()`; trophies are checked only at those two moments (GDD 19.3).
- Actual (I drove a 1.0 style save with 5 lessons done and one Medium completion): the first completion after the update (a Beginner puzzle, with one Medium already in the old stats) earned First solve, Beginner, Medium, Speedy and Graduate, announced together. Until then the Trophies tab shows Graduate (and every count trophy) as locked even though the condition holds. A lesson finish silently earns the stats trophies too, with no announcement.
- Expected by the contract, so not a code bug. It is a small surprise for existing players: someone with 60 solves sees "Fifty club" locked until they finish one more puzzle. Decide whether to run `TrophyRules.earned_now` once at load. Owner: Development Manager decision, then ui-systems-dev.

### Notes

- N1 Old save wording in code: src/ui/level_select.gd and src/ui/daily_screen.gd at the commit still read "You have a %s puzzle in progress." The GDD now says "Your {level} puzzle is in progress." This is the grammar fix you told me not to report. The working copy changes both strings already.
- N2 Light candidates comment: src/core/settings.gd line 16 reads "True draws crossed candidates faint instead of struck through". The feature draws the whole ring in light grey (ARCHITECTURE 17.10). Comment only. Owner: core-logic-dev.
- N3 Hostile trophies file: `Trophies.from_dict` keeps a known trophy id even when its value is the wrong type (`"graduate": 5` loads as earned with no date). It only affects the local player. Other rejections work (see probes). The security reviewer covers this.
- N4 The 4000 date cap is silent: the 4001st distinct date is ignored by `DailyLog.record`, the completion screen then shows no daily lines, and no message is given. It needs about 11 years of daily play, so it is far away.
- N5 Rough frame cost (windowed commit build, desktop GPU, vsync off, a test run going alongside): a full board redraw every frame with all nine candidates per empty cell took about 14 ms, 10.6 ms with the ring hidden, so the ring costs about 3.5 ms a redraw here. An idle board requests no redraw (test_board_view.gd:191). This is the already deferred "worst case board redraw time". Group flash and win wave redraw every frame for about 400 ms. I could not measure a phone.
- N6 Pad count and flash in lessons: lessons never call `set_show_counts` (counts hidden) and never get `completed` (level -1 sessions never complete), so no fanfare; the group chime and flash do play in lessons, as GDD 20.2 and 20.3 say.

## Regression results (task item 3)

I ran each of these with a throwaway script against App in a scratch folder.

| Check | Result |
| --- | --- |
| Score formula | Pass. src/core/scoring.gd is not in the commit. Worked examples reproduced: 210, 595, 420, 12, 400, 199. |
| 1.0 save set: settings without `faint_candidates` (with skin dark, sound off, Auto Cross on, last level Hard, Show candidates off), stats, lessons (5 finished), puzzle save without `daily` | Pass. Everything loaded with its old value, faint_candidates false, the puzzle resumed as an ordinary puzzle with its hint kept, the three new files default to empty. After `save_all()` and a second load all values were the same and the puzzle board was identical. |
| Old skin ids | Pass. pop_light and pop_dark load as saved. All five ids round trip. An unknown id ("pop_neon") and a text "true" for faint_candidates load as defaults. |
| Reset stats | Pass. Stats cleared, scoreboard and total cleared, trophies kept, lessons kept (5 of 5), daily log kept, Started stays 1 for a puzzle in progress, also for a daily in progress. |
| Title screen PLAY rule | Pass. title_screen.gd is untouched by the commit. A daily does not change `last_level` (checked: Medium stays Medium after starting and abandoning a Hard daily). Play again on a completion screen sets it (test_v11_screens.gd:346). |
| One puzzle in progress, including a daily | Pass. Daily row with another puzzle in progress opens the dialog (test_daily_screen.gd:365 to 456). My flow: start daily, abandon, start another; Started and Completed counts as the GDD says; abandon adds no scoreboard entry. |
| Package, permissions, network | Version 1.1, version code 2. No permissions added. No HTTPRequest, sockets or similar in src or scenes. No non code files added in the commit. |

## Probes of new features (task item 4)

Done with throwaway scripts. All items passed unless a finding above says otherwise.

Scoreboard
- Ties: three equal Medium entries (same score and time) keep their order after JSON save and load. Three equal entries on different levels keep the same overall order after a save and load.
- Eleventh score: twelve falling Beginner scores gave places 1 to 10, then 0 and 0; the list holds 10; the total included all twelve (870).
- Score 0 with 5 hints and a long time: accepted as a valid entry, place 1 in an empty list. This is fine by the contract (0 to twice the points).
- Same puzzle twice: the repeat guard works; a daily replayed on purpose counts (`record_start` clears the last completed id, test_app_daily.gd:140). The one hole is L1.
- Rank versus list: the rank is the place in the level list at the moment of adding; overall list is the top ten of the five lists. After 1000 more adds the overall list still had exactly 10 entries.
- Entry date uses today at completion, "" when the clock gives none. Completing with an empty clock works.

Daily
- Same date and level give the same puzzle on every call; id equals `DailyPuzzle.puzzle_id_for`. 11 dates times 5 levels (10 spread dates plus 2026-12-02): every puzzle has exactly one solution, grades at its level, and the 55 ids are distinct per level. Generation time in a debug build on a loaded desktop (not the device target in docs/GENERATION_TIMING.md): Beginner mean 23 ms (max 78), Easy 383 ms (max 863), Medium 174 ms (max 378), Hard 721 ms (max 1551), Expert from the bank 27 ms (max 108).
- Weekdays: 2026-01-01 is Thursday, 2026-12-01 Tuesday, 2026-12-02 Wednesday. Labels read "2 Dec 2026".
- Playable dates: "2025-12-31", "2026-02-30", "2026-1-5", "", a full width digit date and a date with a trailing space are all refused; 2026-01-01 and 2026-12-02 pass; 2026-12-03 and any date with today "" are refused.
- Streaks: across a year end (2027-12-30 to 2028-01-03) gives 5 and best 5. Leap day: 2028-02-29 valid, 2027-02-29 and 2100-02-29 invalid; add_days across both works. Month full: February 2028 with 29 days, one solved late, counts as a full month. Existing tests cover 2 / 3 / 6 / 7 / 29 / 30 boundaries.
- A solve of a past date marks it done and not on time (test_app_daily.gd:127).
- Phone date backward: a daily in progress for 2026-12-03 with today 2026-12-01 still resumes and completes for its own date, not first-solve counted, not on time. Streak counts only up to today. Date 2025-03-15: no daily starts, an ordinary puzzle still starts and completes, the game does not crash. Empty clock: completion works.
- Midnight (AT-105): started 2 Dec, killed at 2:00, resumed on 3 Dec, completed: completion result carries date 2026-12-02, streak 0, first solve true; 2 Dec is done but not on time; streaks 0 and 0; then the Beginner daily of 3 Dec gives streak 1 and best 1. Pass.
- 4000 cap: the 4001st date is ignored. See N4.
- Abandoning a daily: Started stays counted, no Completed, no entry. A hint on the Hard daily cost 140 (700 to 560).
- Replay: the better of two results is kept (test_daily_log.gd:33); the streak and done mark do not change.

Trophies (tests/core/test_trophies.gd)
- Boundaries covered by the existing tests: Speedy at 240 s and 241 s, Four digits at 999 and 1000, streaks at 2, 3, 6, 7, 29, 30, a month with 30 of 31 days (not full), count trophies at 10, 50, 100. Hard Speedy at 900 and 901 uses the same code path and is not tested separately.
- Together: the first puzzle ever earned First solve, Beginner, On my own and Speedy in IDS order.
- After Reset stats the trophies stay; a trophy already earned is not announced again (`award` returns false).
- Graduate: earned at the next completion for a 1.0 player with all lessons done. See L7.

Pad counts, flash, sounds, light candidates
- Covered by tests: counts after place, replace, erase, undo and changes the controller did not cause (tests/board/test_group_flash.gd:62 to 129); ten of a digit reads 0 (:113); hidden in lessons and hidden by default (test_pad_counts.gd:43); fit at 320 by 568, 360 by 800 and side by side (:165 to 193). A group with a repeat does not flash (test_v11_session.gd:82); erase, undo and cross list no group (:108); the solving placement waves and wins with no chime (test_group_flash.gd:321); Sound off gates both sounds in the service (test_chime_synth.gd:121).
- Light candidates: draw tokens change only for open and crossed candidates and marks, hint chips are unchanged (test_light_ring_and_group.gd:58 to 69); play screen applies on open and on change (test_v11_screens.gd:436); lessons never call it; Settings row and line text (:458); contrast of the light tokens passes in all five skins (check_contrast.gd). I could not listen to the sounds, see Not checked.
- Skins: every skin id loads (test_v11_session.gd:179), every id has a built in skin (test_app_records.gd:229), Settings has five cards (test_v11_screens.gd:499).

Hostile files (one or two probes, as asked). Scores file of 100,000 entries: over the size limit, ignored as a whole, board empty, other files loaded. Scores file with 12 entries: cut to the 10 best. Daily file with a duplicate day, a text row, 1e300, a negative day number, an impossible score and an impossible flag value: only the one valid day survived, no crash. Trophies file with a bad date ("2026-02-30"), an unknown id, an array and a number as values: unknown id dropped, the rest kept without a date (N3). All three files damaged at once did not stop the game and did not touch stats, settings or lessons.

## Text and prose (task item 7)

- Strings against GDD 21.7: all present in src (No scores yet..., Total score, All levels, Tap a trophy..., Earned, Not earned yet, Daily puzzles, Best streak, Not solved yet, Solved:, Keep playing, Start new, Top 10 place, Daily puzzle, Daily streak, New trophy:, And %d more, Daily %s, Light candidates and its line, Reset all stats and scores?, Mint, Grape, Ocean, "x of 20"). The Top 10 row builder gives "{level}, {time}, {n} hint(s), {date}" with the date and comma left out when empty (scores_top_body.gd:41 to 48). The theme upper cases captions on screen; that is a style, not a text change. The daily confirm dialog wording is N1.
- No em dash and no double hyphen in any prose added by the commit. The only hits were code comment divider rules (`# Dates ------`), table rules in docs and test strings that assert there is no em dash.

## Acceptance tests AT-90 to AT-125

Result key: Pass = the test or my script proves it; "Test" = an existing automated test; "Mine" = I drove the code with a throwaway script; "Doc" = read from code. None needed a phone except where listed under Not checked.

| AT | Result | Evidence |
| --- | --- | --- |
| AT-90 Scoreboard entries and places | Pass | Test: tests/core/test_scoreboard.gd:20, :36, :54. Mine: scores 210, 595, 420, 12, 400; places 1, 1, 1, 1, 2; totals 210, 805, 1225, 1237, 1637; overall 595, 420, 400, 210, 12. |
| AT-91 Order, ties, limit of ten | Pass | Test: test_scoreboard.gd:20, :36, :72. Mine: entry 6 place 2, entry 7 place 3, Medium list 420, 400 (1440 s), 400 (1440 s), 400 (1500 s), total 2437; the 12 point entry returns 0 and adds to the total; 0:01 Beginner scores 199, place 1, the 91 drops off, total keeps it. |
| AT-92 Abandon and lesson record nothing | Pass | Mine: abandon adds no entry. Doc: `record_lesson_finished` (app.gd) does not touch the scoreboard. No automated test for the lesson half. |
| AT-93 The Top 10 tab | Pass | Test: test_records_screen.gd:65, :139, :197, :228, :247. Screenshots 320 by 568 and 1024 by 768 checked: medals for 1 to 3, tag Daily, "Expert, 1:01:40, 3 hints", Total score row. |
| AT-94 Persistence and a damaged file | Pass | Test: test_app_records.gd:107, :131, :154; test_scoreboard.gd:178, :198, :213. Mine: oversize file ignored, 12 entries cut to 10, other files load. Total below the kept sum is raised (test_scoreboard.gd:213). |
| AT-95 Reset stats and the scoreboard | Pass | Test: test_app_records.gd:169; test_v11_screens.gd:537 (dialog text). Mine: stats, scores and total cleared; trophies, daily log and lessons kept; later completions do not re-announce. |
| AT-96 Same puzzles for a date | Pass, with L3 | Test: tests/puzzles/test_daily_puzzle.gd:14, :22, :29, :40, :48, :57, :65. Mine: 55 puzzles unique and at level. The "different dates differ" clause fails for Expert 1000 days apart (L3). |
| AT-97 Playable dates | Pass | Test: test_daily_puzzle.gd:75. Mine: all listed inputs. |
| AT-98 Streak examples | Pass | Test: test_daily_log.gd:74, :89, :103, :114, :126. |
| AT-99 Done dates and best result | Pass | Test: test_daily_log.gd:14, :33. |
| AT-100 The Daily screen | Pass for logic, layout not swept | Test: test_daily_screen.gd:64 to 272 (title, streak texts, month limits at January and December 2026, January starts under Thu, future days refused, captions). Screenshots checked. See M1. |
| AT-101 Starting a daily puzzle | Pass | Test: test_daily_screen.gd:324, :350, :365, :393, :410, :435, :469 (parts 1 to 4). The confirm text is N1. |
| AT-102 A daily is an ordinary puzzle | Pass | Mine: hint 700 to 560, `last_level` unchanged, abandon adds nothing, Hard Started counted once. Doc: pause menu uses the same sticker (pause_menu.gd `level_sticker`). |
| AT-103 Completing a daily | Pass | Test: test_app_daily.gd:96, :127; test_v11_screens.gd:203, :346. Mine: second level same day gives no extra streak day. |
| AT-104 Playing a solved daily again | Pass | Test: test_app_daily.gd:140 (two solves; two entries; Completed 2). Core: test_daily_log.gd:33. The "three in a row" case uses the same path. |
| AT-105 Daily survives a restart and midnight | Pass, no test | Not covered by a test. Mine: all steps, see Probes. |
| AT-106 When the phone's date changes | Pass | Test: test_daily_screen.gd:500, :519, :545, :561, :575, :590. Mine: app level (date back, date before 2026, empty date). |
| AT-107 The twenty trophies | Pass | Test: test_trophies.gd:35, :207. I compared the id, title and description table in src/core/trophies.gd with GDD 19.1 line by line: identical order and wording. |
| AT-108 When each trophy is earned | Pass | Test: test_trophies.gd:97, :112, :122, :133, :148, :163, :176, :185. |
| AT-109 Earned once, kept, announced | Pass | Test: test_app_records.gd:194; test_v11_screens.gd:264, :287; test_trophies_tab.gd:44 to 148; test_app_daily.gd:96. Mine: reload and reset keep trophies. Sticker placement is M2. |
| AT-110 Graduate | Pass | Test: test_app_records.gd:194. Mine: stays after Reset stats. See L7 for the 1.0 player. |
| AT-111 Pad counts | Pass | Test: test_v11_session.gd:22; tests/board/test_pad_counts.gd:43 to 193; test_group_flash.gd:62 to 142. |
| AT-112 Group flash | Pass | Test: test_v11_session.gd:42 to 134. |
| AT-113 Flash does not read the solution | Pass | Doc: `Board.is_group_complete` and `GameSession._groups_completed_by` read digits only (board.gd, game_session.gd). Test: test_v11_session.gd:42. |
| AT-114 Flash and chime in the game | Pass in tests, not heard | Test: test_group_flash.gd:169 to 358; test_chime_synth.gd:121. |
| AT-115 Sounds and confetti | Pass in tests | Test: test_v11_screens.gd:305, :326; test_chime_synth.gd. Windowed run: the confetti throws once, runs, and ends by itself. The automatic throw has no test (L6). Not heard on a speaker. |
| AT-116 The main menu | Pass | Test: test_v11_screens.gd:89, :110, :128; window_check.gd:331 to 357 (320 by 568, 690 by 400 and the other shapes). |
| AT-117 The Scores screen | Pass for logic, partial for layout | Test: test_records_screen.gd:65 to 342; test_trophies_tab.gd. Layout only swept for the Stats tab. See M1. Screenshots fine. |
| AT-118 The completion screen for 1.1 | Pass at the commit, order in flux | Test: test_v11_screens.gd:178, :203, :237, :264. window_check covers 320 by 507 to side by side. Sticker position see M2. |
| AT-119 Level sticker of a daily | Pass | Test: test_v11_screens.gd:381, :402; window_check.gd:231 (play, daily) and :417 (pause, daily). |
| AT-120 Settings for 1.1 | Pass | Test: test_v11_screens.gd:458, :499, :521; window_check.gd:592. |
| AT-121 The new texts, word for word | Pass | Mine: every string of 21.7 found in code. Test: test_daily_screen.gd:231, :272; test_records_screen.gd:92; test_trophies_tab.gd:44. Confirm dialog wording: N1. |
| AT-122 Info for 1.1 | Pass at the commit; fails in the working copy until edits finish | Test: test_title_screens.gd :: test_info_text_is_gdd_15_5_word_for_word (fails in the working copy only, see Test run). |
| AT-123 Light candidates row and default | Pass | Test: test_v11_screens.gd:458, :485; test_v11_session.gd:190 (missing, "true" and a list load as off). |
| AT-124 What Light candidates draws | Pass in tests, look not judged by eye in play | Test: tests/skins/test_light_ring_and_group.gd:44 to 69; check_contrast.gd (light tokens, 2.0 floor, all five skins pass; open candidate 2.9 to 4.8, crossed digit 2.1 to 3.6 against the cell colors). The grey is deliberately low, so on a phone in sunlight it may be too faint; that is a taste call for Bart. |
| AT-125 Light candidates changes only the drawing | Pass | Test: test_v11_screens.gd:436; test_app_records.gd:214; test_group_flash.gd:369, :383. Lessons never call `set_faint_candidates`. |

## Not checked, and why

- No phone is connected: no touch handling, no real frame rate on a phone (N5 is a desktop number), no real sound (only the synth tests: length, peak, start and end silence, determinism), no screen rotation lock, no foldable (Z Fold5 cover and inner), no split screen. The window shapes are only simulated by window_check and by my desktop captures.
- I did not check the phone clock actually crossing midnight; I moved the date source in code.
- Tiny screens: I looked at 320 by 568 and 360 by 640, and window_check covers the smaller foldable shapes for the screens it sweeps. Huge screens: only 1024 by 768 and 600 by 1000. Nothing larger.
- The Android export and the APK were not built or installed.
- I did not review the badge drawings (Badges) pixel by pixel; I looked at the 320 by 568 and 1024 by 768 screenshots of the grid only.
- The security reviewer covers hostile saves in depth; I did two probes per file.
- The confetti change and the sticker move in the uncommitted working copy were not reviewed in detail, only noted.
- `docs/GENERATION_TIMING.md` targets are for the device; my numbers are a desktop debug build, so I only report them, not judge them.

## Second pass, commit cd6a9d1

### Suite

`timeout 1500 godot --headless --path . --script res://tests/run_tests.gd` gave Tests: 1031, passed: 1030, failed: 1. The one failure is `test_snapshot_saving.gd :: test_main_thread_cost_at_2000_steps` ("well under a frame (2.365 ms)", limit 2.0 ms). It is a timing limit that I tripped by running other work next to the suite. Run alone it passes (4 of 4, 0.166 ms). See N2. The window checks inside the suite: window_check 8113 checks, 0 failed; window_check_v11 279457 checks, 0 failed. No size warning for the confetti in the suite log or in my own runs.

### Status of the earlier findings

| Finding | Status | Proof |
| --- | --- | --- |
| M1 window checks for Scores and Daily | Fixed | tests/ui/window_check_v11.gd is run by test_window_layout_v11.gd in a child process, which also fails on SCRIPT ERROR and Parse Error. I broke a scratch copy twice (build/qa, now deleted). First, the Daily one column rect made 60 dp too wide: 950 failures ("one column at most 600 wide", "inside the safe rect", Back, scroll). Second, DAY_H 48 to 30: "day cell (42.0, 30.0) is 48 tall and 41 wide or more" on every month at every window. It covers both columns, the switch at 640 and 700 dp with the dialog open, a selected past date, scroll positions, Back, all five skins on four windows. Gap left: see N1 (the old window_check.gd, not v11). |
| M2 stickers before the receipt | Fixed | GDD 19.3, 21.4 and AT-118 all say the stickers come before the receipt, with the same four or fewer, else three plus "And N more" rule. DESIGN_SYSTEM 11.6 agrees. Code: `_add_trophy_stickers` runs before the receipt in `build()`. In my probe (below) the stickers are inside the scroll view at rest in every case except 583 by 280 (N5). They start at `Motion.TROPHY_STAGGER * (i + 1)` = 0.12 s, 0.24 s and so on. |
| L1 kill in the middle of completion | Fixed | src/save/save_transaction.gd plus `_commit_completion`. The tests kill at every one of 12 stop points for an ordinary and a daily completion and check "all or nothing", "once after finishing again", no marker and no staged file. I drove it too: kill after the marker and one rename (stop 6), then start: stats, scores, daily and trophies all 1, 1, 1, 5, the folder holds only the real files and puzzle.json (the puzzle comes back as a repeat, as designed). Kill during recovery: I renamed one staged file by hand (a recovery that died after one rename, marker still there), then started: recovery finished it, counts 1, 1, 1, 5, marker gone. A file whose rename cannot happen (I put a directory where scores.json, stats.json, daily.json or trophies.json goes): the completion screen result is returned, the puzzle is gone, only that one file's data is not saved, the other three are fine, no staged file or marker is left, and nothing is doubled on the next start or after another save and restart. |
| L2 Daily screen after resume | Fixed | `app.app_resumed.connect(refresh)` in daily_screen.gd:96. Probe: wrong date, then `app_resumed` with a good date shows both columns and today selected; good date then wrong date shows the message; both ways at 640 and 700 dp. Test: test_daily_screen.gd:758. |
| L3 Expert repeats after 1000 days | Fixed (docs) | GDD 18.1 and AT-96 now say two dates exactly 1,000 days apart share the Expert puzzle and that is allowed, with the 2026-12-02 and 2029-08-28 example. Code unchanged and matches. |
| L4 shared save folder | Open | tests/ui/window_check.gd still uses `user://window_check`, window_check_v11.gd uses `user://window_check_v11`, other tests use `user://test_scratch` with a microsecond tag. Two suite runs at once still share the first two. Not a bug for a single run. |
| L5 daily log speed and rewrites | Fixed | With 4000 days of five levels (223,507 bytes, under the 262,144 cap), debug desktop: `current_streak` 42 ms (was 62 to 395), `best_streak` 53 to 56 ms (was 89 to 160), to_dict plus stringify 85 to 100 ms, parse plus from_dict 183 ms (was 201 to 528), `load_all` 342 ms, open Daily 456 ms (was 750 to 1500), refresh 97 ms. Records files are written only when the text changed (`_on_disk`, `_write_if_changed`); test_app_v11_writes.gd checks a pause with no change writes none of the three, and each changed store alone. |
| L6 confetti | Fixed | No "non-equal opposite anchors" warning in the suite log, in window_check run alone, or in my probe. The throw now waits for the confetti's own size. My probe at 320 by 568 and 583 by 280: `confetti.is_running()` is true after four frames, in the tree, with no manual `burst()`. The automatic throw is NOT covered by a working test, though: see N1. |
| L7 quiet award for a 1.0 save | Fixed | App `_award_met_trophies()` runs in `load_all`. I drove a 1.0 save (15 completions over Beginner, Easy, Medium, five lessons): first start on 2026-12-02 earned first_solve, solve_beginner, solve_easy, solve_medium, solved_10, graduate, all dated 2026-12-02 (matches AT-110 part 2). Second start on 12-03 changed nothing and kept the dates. Reset stats, save, restart on 12-09: same six, same dates, nothing re-awarded. A fresh folder: nothing earned and no files written at load. A Beginner completion after the reset announced only no_hints and speedy. With `today()` returning "": the six are earned with date "" (file shows `"first_solve":""`), a later start with a valid date keeps "" (no re-date). That matches GDD 19.3 ("no date when the phone gives none"). Nothing is announced at startup (the completion result is the only list). |

### Other checks asked for

- Completion screen, 0, 1, 4, 5 and 9 new trophies, with no tags and with both New best tags, at 320 by 507, 320 by 568, 360 by 800, 583 by 280 and 690 by 829 (my probe, rank and daily lines on, safe rect = the whole window, 100 cases): the three buttons are inside the window, never under the receipt scroll area, Play again and Menu do not overlap, Play again and Menu are at least 48 by 48. The sticker count is right in every case (0, 1, 4, 3 plus "And 2 more", 3 plus "And 6 more"). The stickers are all inside the receipt scroll view at rest, with scroll at 0, in every case except the 4th sticker or the "And N more" line at 583 by 280 (N5). One 360 by 800 reading of a button at x 194.8 to 360.8 was mid-slide at frame 4 and not a fault at rest. Taps: I could not deliver a real mouse click in a headless run (a synthetic click reached no button even at 1.9 s), so I could not test taps. What I checked instead: no Control that takes mouse input and is not a button sits over Play again or Menu inside the visible area. The only ones that overlap their rects are the page background (drawn underneath) and rules or separators inside the receipt scroll, outside its visible area (clipped). The confetti is mouse ignore (checked in test_v11_screens). The stickers are inside the scroll, so they cannot cover the buttons.
- Daily screen two column layout (probe at 700 and 640 dp): switch both ways with the wrong date message showing (message stays inside the safe rect, the scrolls are hidden both ways, one wide the other narrow), with a past date selected, with an open dialog (it stays open through both switches), scroll positions (checked in window_check_v11 `_check_switch`: both columns keep 60 and 40), Back (checked there, and my probe's Back left the screen). One small thing: N3.
- Reworded dialogs: the format string in level_select.gd:8 and daily_screen.gd:19 matches GDD 15.2 word for word. Tests pin Medium to Hard, Hard to Beginner, Expert to Easy. The other levels use the same format with `Levels.name_of`, so Beginner, Easy and Medium read the same way ("Your Easy puzzle is in progress. Start a new Expert puzzle? ..."). No "You have a" is left in src.
- Info text against GDD 15.5: I compared every string of 40 or more characters in info_screen.gd with the GDD (75 strings): all 75 appear word for word in GDD 15.5. The check mark wording and the Stats tab wording from the fix round are in both.
- Unfinished code in `git diff 45043a4 HEAD`: no TODO, FIXME, debug print or breakpoint outside tests. The two `has_method` guards for `set_show_counts` and `set_faint_candidates` in play_screen.gd are gone. The other `has_method` calls in app.gd (skins, `open`, `ensure_built`, `handle_back`, `show_pause`, `start`) were there before and are duck typing for screens, not left over. Test hook: see N6.
- Prose rule: no em dash, en dash or double hyphen in prose added by the fix round (docs, UI strings, comments). The only "--" hits are Markdown table rules and code comment divider lines.

### New findings

#### N1 (Medium) window_check.gd has a script error in every completion check, so part of its checks never run, and its wrapper does not notice

- Where: tests/ui/window_check.gd:536 to 537, `_check_completion_v11`. `items.append(screen.get(&"more_sticker"))` appends null when there is no "And N more" sticker (the four trophy case), then `(item as Control).get_node(^"Face")` runs on null.
- Reproduce: `timeout 900 godot --headless --path . --script res://tests/ui/window_check.gd 2>&1 | grep -c "SCRIPT ERROR"` prints 17: "Cannot call method 'get_node' on a null value" at window_check.gd:537, one per window.
- Actual: the function stops at that line for every window. Everything after the loop is skipped: the two line wrap limit for the trophy labels, "the confetti takes no tap", "the confetti is the last child", "the confetti covers the screen", "the confetti was thrown when the screen opened" (the only check of the automatic throw in a running tree), "the confetti ends by itself", and the final `apply_window` reflow. The summary still reads "8113 checks, 0 failed", because the wrapper tests/ui/test_window_layout.gd only looks at lines beginning with "FAIL " and the summary, not at "SCRIPT ERROR" (the v11 wrapper does). So the suite is green while these checks are dead. The behavior itself is fine: I verified by hand that the confetti runs and nothing is wrong on screen.
- Expected: no script error; a script error in the child fails the test.
- Owner: ui-systems-dev (tests/ui). Skip the null item (only append `more_sticker` when it is not null), and add the SCRIPT ERROR and Parse Error check to test_window_layout.gd as in test_window_layout_v11.gd.

#### New Low findings

- N2 (Low) `test_main_thread_cost_at_2000_steps` fails under load: the limit is 2.0 ms and it measured 2.365 ms next to other work (0.166 ms alone, to_dict 6.9 to 12.4 ms). A fixed millisecond limit makes the suite flaky on a busy machine. Compare to `before_ms` only, or use a looser limit. tests/save/test_snapshot_saving.gd:165. Owner: ui-systems-dev.
- N3 (Low) The Daily confirm dialog stays open when the phone date turns wrong or unreadable while it is open: the screen then shows only "The phone's date looks wrong...", with the dialog on top. Start new would then be ignored by `start_daily`, which checks `is_playable`. Steps: Daily, tap a level with a puzzle in progress, change the date source to 2025-01-01 and emit `app_resumed`. The dialog should close (as Keep playing) when the screen refreshes to the message. src/ui/daily_screen.gd `refresh()`. Owner: ui-systems-dev.
- N4 (Low) After a transaction that returns DONE, `_commit_completion` records the new text in `_on_disk` for every file in `texts`, including a file `SaveTransaction.run` left out because it was over the size cap. That file would then never be tried again by `_write_if_changed`. Not reachable with real data (the daily log is capped at 4000 days, 223,507 bytes, under the 262,144 cap), so only a defensive point. src/ui/app.gd:536 to 537. Owner: ui-systems-dev.
- N5 (Low) At 583 by 280 (side by side, a short window) the 4th sticker, or the "And N more" line with five or more trophies, is below the fold of the receipt scroll (view 144 dp tall, the 4th sticker ends at y 179). AT-118 says the stickers are visible without scrolling, which holds for the first three there and at every stacked size I tried. The player can scroll, and the "And N more" line is the least important line. Owner: ui-systems-dev for a fix, or lead-game-designer to limit the AT-118 sentence to windows that are not short.
- N6 (Low) `_kill_completion_after` (src/ui/app.gd:127, used at line 533) is a test hook in the shipped App, and `_commit_completion` returns true only for that hook (the name reads as "committed"). Nothing in src sets it, so a player cannot reach it. A comment at the call site (`on_puzzle_completed`, line 500) saying "true means the test hook stopped it" would help. Owner: ui-systems-dev.

### Not checked in the second pass

- Real taps and a real phone (no device, and synthetic clicks do not reach controls in a headless run), so "never blocks a tap in the first second" was checked by geometry and mouse filters only.
- Over-the-size-cap completion with real data: not reachable (see N4), so I used directory in the way for the "file cannot be written" cases, which gives the same failure for `rename_absolute` and `SaveStore.write`.
- Frame rate and the 1.1 draw cost on a device.
