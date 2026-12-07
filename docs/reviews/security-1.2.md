# Security review, version 1.2

Reviewer: Security Reviewer. Branch v1.2, commit 8b6bd1e, Godot 4.7.2. Date: 2026-12-05.
Scope: `git diff f1baa11..8b6bd1e` (231 files) plus the whole tree for network code, permissions, secrets and third party files. The working tree also holds an uncommitted edit to docs/ARCHITECTURE.md and an untracked tools/design/review_capture.gd (other agents at work); I did not review those.

## Summary

Critical 0, High 0, Medium 0, Low 4, Info 8.

No release blocker. Every new input (the code field, the typed puzzle, the new save keys, career.json, history.json, the saved own puzzle) is checked for type, range and length before use, and every hostile case I tried ended with a default or a refusal. The public privacy page is out of date and must be changed before 1.2 goes out (Low 1).

## Findings

### Low 1: the privacy page does not list what 1.2 stores, and one sentence is probably wrong

- What: the live page (gh-pages, privacy/index.html, dated December 3, 2026) lists the 1.1 files. 1.2 adds career.json, history.json, a typed in puzzle inside the puzzle file, two settings and strict mode data. Details are in "What 1.2 stores" below. The nothing is collected and nothing is sent statements stay true.
- Sentences that become incomplete: "the puzzle in progress, with your digits, crossed candidates and timer" (a puzzle you typed in yourself, strict mistakes, a code copy); "your stats for each level" (add lifetime points, stars and rank, and the last 20 solve times per level); the settings list in parentheses (add Strict mode and Show timer); "You can reset your stats and scoreboard at any time" (Reset stats clears the solve times too, but keeps lifetime points, stars, rank, trophies and lesson progress; say so or leave it vague). "The game never sends them anywhere" needs one sentence for the Copy button (see Info 4).
- Sentence that is probably untrue: "If you move to a new phone with Android's own phone transfer, Android may copy them across for you." Both presets set `user_data_backup/allow=false` (export_presets.cfg lines 61 and 278), which turns Android backup and device transfer off for the app. Either the page or the preset is wrong. The error is in the safe direction (the page promises more than happens).
- In game text: the About paragraph (src/ui/about_screen.gd line 33, "it collects no data. Everything you do stays on this device") and the Info text are still true. The Info text on Top 10 (src/ui/info_screen.gd line 139) says "Everything stays on your phone", true. The copied sentence leaves the app on the player's tap only (Info 4).
- Risk: Google Play links to this page. An incomplete list is a compliance risk, not a code risk.
- Fix: edit the gh-pages page as in the lists below. Owner: Development Manager.

### Low 2: a 16 MiB puzzle file can use hundreds of MB of memory while loading (older than 1.2, still open)

- What: `SaveStore.read` accepts a puzzle file up to `MAX_BYTES_PUZZLE` (16,777,216 bytes, src/save/save_store.gd line 19) and parses all of it with `JSON.parse` before any validation. A file full of small objects costs far more memory than its size.
- Reproduce: a throwaway script wrote `{"format":1,"data":{"puzzle_id":"1.0.1","undo":[{},{},...]}}` with one million `{}` (3.0 MB) and called `SaveStore.read`. It took 291 ms and +146 MB of static memory; `GameSession.from_dict` then refused it in 1 ms. Scaled to the 16 MiB cap that is about 800 MB and 1.5 s on this PC, likely an out of memory kill on a phone, and it would repeat on every start until the player clears the app data.
- Risk: only the owner of the phone can plant such a file (Android backup is off, so no restore can bring one in). It is a crash on start, not code execution. It is not new in 1.2 (the cap is unchanged and the 1.1 review did not cover it), but the brief for this review asks that a damaged file can never crash the game.
- Fix: cap the puzzle file read at a realistic size (a real puzzle with thousands of moves is well under 2 MiB; write the cap check in `SaveStore.write` with the same number), or refuse early by length. Owner: ui-systems-dev (src/save/).

### Low 3: a puzzle code makes replaying a solved puzzle for points one tap

- What: a code starts an ordinary counted puzzle (src/ui/app.gd `start_code`, lines 579 to 585). The only guard against counting one puzzle twice is `Stats.has_completed`, which compares with the LAST completed id only (src/core/stats.gd lines 85 and 86). Solve X, solve Y, start X by its code, solve it again: it counts again, with a known solution, so the player can reach 3 stars and a fast time bonus each time and raise lifetime points, the rank, the Top 10 and the progress chart.
- Risk: no security effect and offline only. It undermines the meaning of rank and scoreboard. The same was already possible with a daily puzzle, but the code makes it easy and shareable. A local save can be edited by its owner anyway (accepted in earlier reviews), so this is a design question, not a defect.
- Fix, if wanted: remember the last N completed ids (stats.json) or score a puzzle id only the first time. Owner: lead-game-designer for the rule, core-logic-dev for code.

### Low 4: a code can choose a slow seed, and the player cannot back out while it is made

- What: `PuzzleGenerator.generate_with_stats` loops `while true` over attempts with no cap (src/puzzles/puzzle_generator.gd line 48). For Beginner to Hard the seed comes from the code, so a hostile code can name a slow seed. Expert is safe: the bank rule holds (`PuzzleCode._is_valid_puzzle`, src/puzzles/puzzle_code.gd lines 111 to 114, accepts only seeds 1 to 1000). Back does nothing while a puzzle is made (src/ui/app.gd `go_back` line 1253).
- Estimate, from docs/GENERATION_TIMING.md hit rates (not measured by me): among 4 billion seeds the slowest Hard seed needs about 140 attempts, roughly 15 s on a phone; the slowest Easy about 350 attempts, roughly 8 s. It always ends because each attempt is an independent random try, and it runs off the main thread, so the app does not freeze. The card shows "making your puzzle" the whole time. Levels 5 to 7 and a bad check are refused (puzzle_code.gd line 100). Normal play already meets such seeds with probability about 1 in a billion.
- Risk: a friend could send a code that makes the phone wait about 10 to 15 s. Annoyance only.
- Fix, optional: an attempt cap in the generator (give up and take the next seed), or let Back cancel the card. Owner: puzzle-engine-dev.

### Info 1: pasting the shared sentence into the code field fails

- src/ui/code_screen.gd line 68 sets `field.max_length = MenuSizes.CODE_FIELD_MAX` (40, src/ui/menu_sizes.gd line 26). The sentence the game copies, "Try this Medium Sudoku puzzle. Play it with code K7Q2-9FXM." (src/ui/share_text.gd), is 56 characters. A paste is cut to 40 characters, so the code at the end is lost and Start answers "A code has eight letters and digits." Typing the code or pasting only the code works. Not a security matter; tell QA and the designer. Owner: ui-systems-dev.

### Info 2: the system keyboard

- The field is a plain LineEdit (code_screen.gd lines 63 to 73). It does not set `virtual_keyboard_type`, `secret` or any flag, so Android keyboards may show suggestions and may learn the typed text. A code is not a secret and not personal, so I rate this Info. If the DM wants the keyboard to stay out of it: `virtual_keyboard_type = LineEdit.KEYBOARD_TYPE_PASSWORD` turns off suggestions on most keyboards (it also changes how the field looks, so QA should check), and `KEYBOARD_TYPE_DEFAULT` is what it uses now.
- Nothing used here changes the Android manifest. LineEdit and the virtual keyboard need no permission, the export presets have no `permissions/...=true` line (only `permissions/custom_permissions=PackedStringArray()`), and `tools/build/build_release.sh` lines 131 to 145 stop the build if aapt2 finds any permission in the APK or `uses-permission` in the AAB.
- Paste: the game code never calls clipboard_get or clipboard_has (searched src, scenes, tools, tests, project.godot: none). The LineEdit's own context menu and the system keyboard paste read the clipboard only when the player asks. Android 12 and later may show its own "pasted from clipboard" notice then. The comment at the top of code_screen.gd says this correctly.

### Info 3: closing the app waits for a running job

- `App._exit_tree` and the focus-out path call `_join_thread` (src/ui/app.gd lines 1014 to 1017), which waits for a check, proof or generation in progress. Worst case is the 200,000 node cap (measured about 1 s here, 3 to 4 s on a phone) twice (count and solve) plus grading, or the generator tail of Low 4. Data is saved before the wait. On a slow phone Android could show a not responding dialog. Low chance, no data loss. Owner: ui-systems-dev.
- Also: if `Thread.start` fails, the check or proof runs on the main thread (app.gd lines 648 to 650 and 352 to 355). Rare.

### Info 4: the clipboard

- The game writes the clipboard in one place: `App.copy_text` (src/ui/app.gd lines 737 to 739, `DisplayServer.clipboard_set` bound at line 116), called only from `CopyButton.press_copy` (src/ui/copy_button.gd line 53) after a tap.
- The sentence is one of two fixed formats from src/ui/share_text.gd: "I scored %d on this %s Sudoku puzzle. Play the same puzzle with code %s." (completion screen) or "Try this %s Sudoku puzzle. Play it with code %s." (pause menu). The values are the final score (an int), a level name from `Levels.name_of` (one of five fixed words) and the code from `PuzzleCode.encode` (eight alphabet characters and a hyphen). Nothing else reaches it.
- The player's own typed puzzle cannot: `PuzzleCode.encode("c...")` fails `PuzzleId.parse` and returns "" (puzzle_code.gd lines 45 to 47). The completion screen builds the code block only when `not result.own and result.code != ""` (src/ui/completion.gd line 162), and the pause menu's `_copy_sentence` returns "" for an empty code, which makes the button do nothing. Own puzzles also have no level name in the sentence (`result.level` is -1 for them).
- Any app that can read the clipboard (Android 10 and later limits this to the focused app or a keyboard) can read that sentence. It holds nothing personal. The privacy page should say one sentence about it.

### Info 5: look alike and control characters in the code field

- Non ASCII input (full width digits, Cyrillic look alikes, Arabic digits, zero width characters, tabs, newlines, NUL) is refused by `check_code` (src/ui/app.gd lines 591 to 605: only ASCII letters, digits, space and hyphen count) and again by `PuzzleCode.decode` (puzzle_code.gd line 77, any code point above 127 returns ""). The screen shows "A code has eight letters and digits." for them, which is confusing for an invisible character but harmless. I and L read as 1, O reads as 0, U is not in the alphabet and gives "does not match". Length is capped at 32 before any loop (check_code line 592, decode line 70) and the field itself stops at 40. Decode has one pass of at most 32 characters and the xor shift undo loop runs at most 3 times. It cannot loop or crash.

### Info 6: where the clock and a local save are trusted

- As accepted in earlier reviews: a player who edits their own save can set their points, rank, streak, scoreboard, trophies, mistakes and hints, change the saved solution of an ordinary puzzle, or complete a puzzle with a doctored file. That affects only that player's own phone. In 1.2 the editable extras are career.json (points up to 10^12, stars up to 10^9, so any rank), history.json (times only), settings and strict mode. Nothing in a save can reach other players, because nothing is sent.
- Not editable into an own puzzle with points: an own puzzle never counts (`counts_for_records` is false for any id starting with "c", src/core/game_session.gd lines 154 to 156). Turning a saved own puzzle into an ordinary one needs a valid ordinary id and then needs only the same editing as before.

### Info 7: no 1.2 build exists to read the manifest

- build/ holds only 1.0 files (sudoku.apk, sudoku.aab of November 6, sudoku-debug.apk of December 3). `aapt2 dump permissions` on build/sudoku.apk lists no permission, but that is the 1.0 build. I did not build an APK as told. The release preset and the build script guard are what protect 1.2.

### Info 8: housekeeping

- build/ is ignored (.gitignore line 7); no keystore, password or credential is in the tree or in the 52 commits of history (file name and content search across all refs: only code that handles a password file path, and the .gitignore lines). Both presets have empty `keystore/...` fields.
- No new binary, image, audio or font file in the 1.2 diff: new files are .gd, .uid, .md, .tscn, .tres and .json (lessons 6 to 8, plain JSON). The PNGs in docs/design and docs/store/graphics are from earlier versions and are excluded from the export (`exclude_filter="tests/*, tools/*, docs/*, build/*, android/*"` in both presets, with `include_filter="src/lessons/data/*.json, COPYING, NOTICE"`).
- If the DM wants the working tree tidy: tools/design/review_capture.gd is untracked and docs/ARCHITECTURE.md has local edits.

## What I checked and found clean

1. Fixed decisions. A search of src, scenes, tools, tests and project.godot for HTTPRequest, HTTPClient, WebSocket, StreamPeer, PacketPeer, ENet, TCPServer, UDPServer, MultiplayerAPI, JavaScriptBridge, OS.execute, OS.create_process, Engine.get_singleton, str_to_var, bytes_to_var, clipboard_get and clipboard_has finds none. `shell_open` appears once, as `link_opener` (src/ui/app.gd line 129) used once at line 1293 with `SUPPORT_URL`. `str_to_var` appears only in tools/design/check_contrast.gd line 466 (a dev tool that is not exported, reading a repo file). `ResourceLoader.exists` is only on fixed paths. The one dynamic `load()` (app.gd line 1138) is built from a skin id checked against the built in list. `FileAccess` and `DirAccess` in src are only in src/save, the lesson loader and the notice reader.
2. The code path. `check_code` and `decode` have length caps first, ASCII only and one pass. A code decodes to level 0 to 4 and a 32 bit seed (or an Expert bank seed 1 to 1000) and `start_code` starts a normal `PuzzleSource.get_puzzle`. It can start nothing else: not an own puzzle, not a lesson, not a daily. Tests exist (tests/puzzles/test_puzzle_code.gd). I also ran: 1e999, -1e999, NaN, wrong types, huge ints against Career and SolveHistory (below).
3. The typed puzzle. `CustomPuzzle.check` runs conflict check, a minimum of 17 givens, then `Solver.count_solutions_capped(givens, 2, 200000)`. The cap is counted on entry to each node, unwinding is immediate after the abort (src/puzzles/solver.gd lines 99 to 104 and 153), and the recursion depth is at most 81 (one level per empty cell). Each node costs one fixed scan of at most 81 cells, so a grid cannot make a node expensive. After a uniqueness proof the work left is `Solver.solve` (at most the same tree) and `TechniqueSolver.grade`. I measured: Inkala's puzzle 198 ms, Golden Nugget 107 ms, 150 random wrong grids with 17 to 22 givens 325 ms at worst; the documented cap case is 0.96 s. It runs on a worker (`start_own`, app.gd lines 635 to 652). Tapping Start again does nothing while a check is running: `OwnEntryScreen.start` returns on `is_generating()` (own_entry_screen.gd line 144), `start_own` returns on it too (app.gd line 636), and `is_generating()` is true as soon as the Thread object exists. Both the code screen and the entry screen check this. `start_checked_own` also re-checks and needs `_checked_own`. A confirm dialog guards a puzzle in progress.
4. Save loading of the new data (all through `SaveStore.read` with the size cap, the NUL check and the JSON class only). Probed with real JSON text through `JSON.parse`:
   - career.json: 1e999, -1e999 and NaN (parse error), 1.5, "5", missing "stars", extra keys, an array, 9223372036854775807 and 1e12 with 1e9 stars: all end in the fallback total or in the cap (10^12 points, 10^9 stars). Never negative, never a wrap.
   - history.json: not five lists, an object, 1e999, -1, 1.5, strings and nulls inside lists, a number above the seconds cap: bad values are dropped, the list is cut to its last 20 valid values in one pass from the end.
   - Settings: `strict_mode` and `show_timer` are taken only when they are bool (src/core/settings.gd), else the default.
   - Puzzle file, 13 hostile variants built from a good own puzzle: `hints_bought` 999 loads, 1000 and 1e308 refuse; `mistakes` 3 refuses, 2.0 loads (a float without fraction is allowed by `DataCheck.int_in`), mistakes above 0 without strict refuses; `strict` as a string refuses; own level 5 loads (then the proof decides), 6 refuses; an id that does not match the board's givens refuses; the keys strict and mistakes missing (a 1.1 save) loads as not strict; `elapsed` 1e9 loads and above it refuses.
   - `DataCheck.is_int` computes `absi` of an int; for the single value -2^63 that overflows and passes the first test, but every range check after it has a lower bound of -1 or more, so it is refused. JSON never produces an int that large from file text anyway (numbers come back as floats).
5. The proof of a saved own puzzle. `load_all` calls `_start_proof` (app.gd lines 299 to 301, 342 to 356), which runs `CustomPuzzle.from_id(id)` on a worker (same node cap, so the same time bound as a check: measured about 0.3 s for hard grids, 1 s at the cap on this PC, estimate 4 s on a phone, doubled in the worst case for the extra `solve`). While it runs `is_generating()` is true, so PLAY, Continue, New puzzle, Daily, Lessons start, code and own start do nothing (checked at app.gd lines 551, 563, 580, 612, 636, 675, 699, 747, and in the screens). No play screen can open, so nothing can be solved or completed meanwhile. `save_session` and the queued save skip the puzzle while `_proving` is set (lines 387 and 412), so focus loss cannot write it back. `_finish_proof` keeps the puzzle only when the proof gives the same solution and the same grade (line 369); otherwise it removes only the puzzle file (`_writer.remove(path_of(PUZZLE_FILE))`, line 372) and sets the session to null. Stats, scores and the other files are not touched. An id with no solution, many solutions, over the node cap, or a letter or conflict makes `from_id` return null, so the puzzle is dropped. I confirmed `from_id` returns null for the all zero id, the all ones id, a short id, a letter inside, an Arabic digit and a too long id, each in 0 ms.
6. The six file completion (src/save/save_transaction.gd). `FILES` now has six names; the marker's names must be in it (line 111 and `run` line 60), so no other path can be named. Staged files are written first, the marker second, then renames, then the marker is removed. A failed rename now discards the staged files and the marker and returns FAILED (lines 88 to 94), after which `_commit_completion` (app.gd lines 928 to 930) writes stats and every records file from memory, so no staged file is left to overwrite later and the earlier Low 3 and Low 4 are gone. `recover` runs before any load (app.gd line 260): with a valid marker it finishes the renames, a rename that fails drops that staged file, then the marker and any staged leftovers go; with no marker or a damaged one it discards. A kill at any step leaves either the old files (all staged files discarded) or a complete set (the marker was written, renames repeat safely). A completion that comes back after a kill is not counted twice because `stats.has_completed` knows the last id. Leftover `pending_*.json` files are never read as data.
7. Own puzzle records. `on_puzzle_completed` returns early for `not session.counts_for_records()` (app.gd lines 834 to 845) before any stats, scoreboard, daily, career, history or trophy call. `start_checked_own` does not count Started (`_open_session`, lines 968 to 971).
8. Denial of service by data. Largest history: 5 lists of 20 numbers. Largest daily log: 4,000 days, the format and cap are unchanged (about 229 KB, 87 percent of the cap, per the 1.1 review). I built a 4,000 day log in three patterns (every day, every second day, every third day) and measured: load 43 to 58 ms, streak, best streak, saver state and 12,000 `is_saved_day` calls together 170 to 331 ms, with the results cached on a version counter. The new walk touches only the sorted on time days and each gap once (src/core/daily_log.gd lines 190 to 270), so its cost does not depend on the dates. A scoreboard is capped at 50 entries and is unchanged. A puzzle file at its cap: see Low 2; with a custom id the board and id are compared in one pass over 81 characters before anything else is read, and a mismatch refuses it.
9. Practice and tools. Practice seeds are 320 per technique inside src/puzzles/practice_puzzle.gd, read with `posmod` so any `start` value is safe; an unknown technique gives an empty table and `start_practice` returns. tools/puzzles/build_practice_seeds.gd reads and rewrites only `res://src/puzzles/practice_puzzle.gd` (its TARGET) and prints; the capture and check tools (tests/ui/capture_v12_*.gd, tests/design/v12_sheet.gd, tests/ui/window_check_v12_*.gd, tools/design/v12_fit.gd) write only under res://build/ (git ignored) and user:// folders they wipe first, and call no process or network API. tests/* and tools/* are excluded from both export presets.
10. Display of file data and input: the new screens use Labels and fixed format strings; no RichTextLabel or BBCode in the new code. The code the player typed is cleared on leaving the screen (`_exit_tree`). The typed puzzle is held only in memory (`App.own_entry`) until a puzzle starts or the app closes; it is not written anywhere except as the id of a started own puzzle.

## What 1.2 stores (for the privacy page)

All files are JSON in the app's private folder (user://), under the same size caps as before. Nothing is sent.

New files:

1. career.json (new): `points` (lifetime points, whole number, at most 10^12) and `stars` (lifetime stars, at most 10^9). The rank is worked out from them. Reset stats does NOT clear this file. First written at the first 1.2 start from the 1.1 scoreboard total.
2. history.json (new): `levels`, five lists (Beginner to Expert) of the last 20 final solve times in seconds for finished puzzles of that level. No dates or other data. Reset stats clears it.

Changed files:

3. The puzzle in progress (the puzzle file) gains: `strict` (true or false), `mistakes` (0 to 2), and a typed in puzzle: `puzzle_id` can be "c" followed by the 81 digits the player typed in (their own puzzle), with `level` holding its grade 0 to 5, `solution`, and `hints_bought` up to 999. Redo steps are kept only in memory. A puzzle that ends at the third mistake is deleted from disk.
4. settings.json gains `strict_mode` and `show_timer` (both true or false).
5. lessons.json: the finished lessons list can now name lesson_06, lesson_07 and lesson_08.
6. Nothing new in stats.json, scores.json, daily.json or trophies.json. (The streak saver is worked out from the daily log and is not stored.) No new trophy ids were added.

Not stored: the codes the player types, puzzles the player abandons from the entry screen, the clipboard, anything about the keyboard.

Leaves the app only when the player taps it: Copy puts one sentence (score, level name and puzzle code, or level name and puzzle code) on the Android clipboard; Buy me a coffee opens the browser (unchanged).

Page sentences to change (privacy/index.html on gh-pages): the stored items list (add: your typed in puzzles while in progress; your lifetime points, stars and rank; your last 20 solve times per level; Strict mode and Show timer in the settings list); the reset sentence (what Reset stats keeps); the phone transfer sentence (Low 1); and one sentence for the Copy button and the clipboard. The About screen and Info text need no change.

## What I could not check

- No 1.2 APK or AAB exists, so the merged manifest and the exported file list were not read from a build (Info 7). I did not build one.
- No device: Android keyboard behavior, the real time of the proof, the generator tail and the memory of Low 2 on a phone are estimates from desktop numbers. The slow seed estimate in Low 4 comes from the hit rates in docs/GENERATION_TIMING.md, not from a search of seeds.
- I did not run the whole test suite (a QA reviewer was using the machine) and did not review drawing, layout, audio or the lesson text, only their file, input and network use. The three new lesson JSON files were checked only as data files in the export list; their board validity is covered by tests/lessons.
- The live site was not fetched; the privacy page was read from `origin/gh-pages`.
- Probe scripts lived under build/sec/ and are deleted; a probe file written to user:// was removed by the script.
