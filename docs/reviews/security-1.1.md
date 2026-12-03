# Security review, version 1.1

Reviewer: Security Reviewer. Branch v1.1-overnight, commit 45043a4, Godot 4.7.2. Date: 2026-12-03.
Scope: everything the 1.1 commit added or changed (scoreboard, daily puzzles, trophies, skins, light candidates, new screens and sounds), plus the whole repo for secrets, network code, permissions and third party files.

## Summary

| Severity | Count |
| --- | --- |
| Critical | 0 |
| High | 0 |
| Medium | 0 |
| Low | 2 (Low 2 fixed in the second pass) |
| Informational | 4 |

No release blocker. The new save files are loaded as carefully as the old ones.

## Findings

### Low 1: the published privacy policy does not list the three new save files

- What: the page at https://bartbasi.github.io/Sudoku/privacy/ (branch gh-pages, privacy/index.html, line 24) lists settings, stats and the puzzle in progress. It says nothing about the scoreboard, the daily log (dates and results) or trophies, which 1.1 saves. The statement that nothing leaves the phone stays true. docs/release.md line 13 and the Data safety text in docs/store/listing.md already name the new files, so the three documents disagree.
- Reproduce: `git show gh-pages:privacy/index.html | grep -n -i "score\|daily\|troph"` finds only "best scores" inside the stats line.
- Risk: the policy is the document Google Play links to. A policy that omits stored data is a store compliance problem, not a code risk.
- Fix: before 1.1 goes live, add "your scoreboard (best scores with dates), the days you finished daily puzzles, and your trophies" to the list, in the gh-pages branch. Owner: Development Manager (the Pages content is outside the ownership table; platform-dev if Bart prefers).

### Low 2 (FIXED, confirmed in the second pass): a full daily log costs about half a second of main thread time at startup on a desktop

- What: `DailyLog.from_dict` calls `CalDate.from_day_number` for every entry. That function steps year by year and month by month and builds strings, so it is slow for what it does. src/core/daily_log.gd line 220 and src/core/cal_date.gd lines 62 to 77.
- Measured (desktop, headless, Godot 4.7.2): loading a 4,000 day file took 440 ms. A phone can be several times slower, so a worst case file could freeze startup for 1 to 3 seconds. Only a tampered file or a player who moved the clock forward across 4,000 days and solved a puzzle on each could reach it. Parsing the whole file is not the problem: a 20,000 entry file is cut off at 4,000 and loaded in the same time.
- Risk: a short freeze, never a crash, never a loop without end. Nothing else is affected.
- Fix: compute the date from the day number with one pass (cumulative year table or a civil from days formula), or load the days lazily. Owner: core-logic-dev.

### Informational 1: the device clock is trusted, as expected for an offline game

- `App._system_date()` (src/ui/app.gd lines 310 to 312) reads `Time.get_date_dict_from_system()` only and passes it through `CalDate.make`, which rejects years outside 2000 to 2199. `today()` returns "" for anything else. A clock set to 1970 or 2300 gives "" and the Daily screen shows its wrong date message. A clock moved inside the range lets the player open past or "future" days and earn streaks and trophies. That is not a security matter offline. The date is never read from the network.
- A valid date typed into a save file can likewise mark a day done. Same reasoning.

### Informational 2: the daily log stops recording new dates after 4,000

- `DailyLog.record` returns false for a new date once 4,000 dates are stored (src/core/daily_log.gd line 38). The score and trophies still work, but the streak and calendar stop growing. That is about eleven years of daily play. Documented, harmless.

### Informational 3: the scoreboard total accepts any value up to 2^53 - 1

- A hand edited scores.json with `"total": 9007199254740991` loads (clamped, no overflow, `add()` uses `mini`). It only changes the displayed total. No other 1.1 integer can overflow: packed daily values are at most 2 * points * 100000 + 99999, far below the 64 bit range, and the daily seed is `day_number * 8 + level` with day_number at most 73,048.

### Informational 4: housekeeping

- build_qa_run.txt (5 KB, from the QA run) sits untracked in the repo root and is not git ignored. It holds no secrets (checked), but it could be committed by accident. Owner of .gitignore: platform-dev; or delete the file.
- The 1.0 PNGs under docs/design/ and docs/store/graphics/ are tracked, are from before 1.1, and are outside the app because the export filter excludes docs/. No PNG was added by the 1.1 commit.
- Write failures of the new files (full disk) are silent: the old file stays and the game goes on. Fine for the data involved.

## Hostile file probes (what was run)

A throwaway script (deleted, it lived under build/sec/) fed these to `Scoreboard.from_dict`, `ScoreEntry.from_dict`, `DailyLog.from_dict`, `Trophies.from_dict` and `Settings.from_dict`, and the loaded results were passed through `to_dict`, `top_overall`, `current_streak`, `best_streak` and `has_full_month`. Every case ended cleanly, with defaults or the bad part dropped and the rest kept:

- null, numbers, strings, empty arrays and dictionaries at the top, wrong types at every level, arrays holding null, numbers, strings and dictionaries.
- NaN, infinity, 1e308, -0.0, 2^53 - 1, -1, 3.5 and "3" where ints are expected (score, level, seconds, hints, day number, flags, packed value, total, last_level).
- Dates "2026-02-30", "0000-00-00", a StringName, and a 1,000,000 character string; trophy ids that are unknown, numeric, or 100,000 characters long; trophy dates that are invalid (the trophy is kept without a date).
- Duplicate day numbers, day numbers -1, 73,048 and 73,049 (the first valid day is 0 and the last is 2199-12-31 at 73,048), flags 2 and 63 with too few or too many packed values.
- Unknown extra keys (ignored).
- Skin ids "../../x", a number, a StringName: only the five known ids are accepted, anything else gives pop_light.
- `CalDate.from_day_number` with -1 and 2^63 - 1 returns ""; `add_days` with 2^63 - 1 and -2^63 returns "". Every day number from 0 to 73,048 round trips through `from_day_number` and `day_number` (0 failures).
- Nesting: through `SaveStore.read`, 100,000 nested arrays are refused in 23 ms (Godot's JSON depth limit), and 300 nested arrays parse and then fail validation without harm. Files over 256 KiB are refused before they are read.
- A scores file of 8,000 entries keeps at most 50 (loaded in 2 ms). A daily file of 20,000 days keeps 4,000.

Determinism: loaders have no clock, random or global state; the same input gives the same result.

## Worst case file sizes (cap for scores, daily, trophies, settings: 262,144 bytes)

| File | Worst case | Share of cap |
| --- | --- | --- |
| scores.json (50 entries, every field at its maximum) | 3,067 bytes | 1% |
| daily.json (4,000 days, all five levels, maximum score and seconds) | 229,030 bytes | 87% |
| trophies.json (all twenty, with dates) | 552 bytes | 0.2% |

The daily file therefore cannot exceed the cap with the current rules, and `SaveStore.write` refuses to write over the cap anyway (so the older file stays). The margin is about 33 KB. If the packed format or the day limit ever grows, raise `MAX_BYTES_OTHER` for that file or the cap would silently stop saves.

## Checked and found clean

1. Save loading: all three new files and the changed ones go through `SaveStore.read` (JSON class only, size cap, NUL byte check, format check) and then `from_dict` with `DataCheck` type and range checks. app.gd lines 185 to 190 load each file separately, so a bad file only resets itself. Saves are only under user:// and end in .json (`is_allowed_path`). Writes are atomic (temp file, flush, rename) and capped. The puzzle save's new `daily` field must be a String that is "" or a valid date, else the whole puzzle save is rejected (src/core/game_session.gd lines 400 to 405). Nothing from a file becomes a path, node path, script, format string or resource path; the only dynamic `load()` uses `res://src/skins/%s.tres` with a key that is checked against the five built in skin ids (app.gd line 622).
2. Date source: engine local clock only. See Informational 1.
3. No network and no process code: grep of src/ and scenes/ finds none of HTTPRequest, HTTPClient, StreamPeer, WebSocket, PacketPeer, ENet, TCPServer, UDPServer, MultiplayerAPI, TLSOptions, OS.execute, OS.create_process, JavaScriptBridge, Engine.get_singleton, JNI, str_to_var, bytes_to_var, Expression, GDScript.new. `shell_open` appears once, as `link_opener` in src/ui/app.gd line 92, called with the fixed constant https://buymeacoffee.com/playinc (line 69). `FileAccess` and `DirAccess` outside src/save/ appear only in the lesson library and the About notice reader, both reading fixed res:// paths (unchanged since 1.0). Dynamic `load()` and `ResourceLoader` uses are all on fixed scene or skin paths.
4. Permissions and version: export_presets.cfg has no `permissions/...=true` line in either preset; both presets are version/code=2 and version/name="1.1"; project.godot config/version is "1.1"; keystore fields are empty.
5. Third party and assets: the 1.1 commit added 47 .gd, 45 .uid, 3 .tres and 2 .tscn files and edited docs; no image, audio, font, binary, archive or keystore. The three new skins hold only token values and one ext_resource, the existing GameSkin script. The new sounds are synthesized in src/audio/chime_synth.gd. The capture scripts write PNGs only under build/, which is ignored. `.gitignore` still ignores build/, *.apk, *.aab, *.keystore, *.jks, export_credentials.cfg and *-password.txt. A search of the history for passwords, keystores, tokens, secrets and API keys finds only the .gitignore lines, the licence text and the `manage_app_tokens=false` permission line.
6. Export filters: both presets still exclude tests/*, tools/*, docs/*, build/* and android/*, and include only src/lessons/data/*.json, COPYING and NOTICE.
7. Store text and README: the 1.1 claims in docs/store/listing.md and README.md (nothing collected or sent, scores and daily results kept on the phone, daily puzzles made on the device from the date, no online leaderboard) are true of the code. `DailyPuzzle` has no clock or network and uses the generator and the built in Expert bank. See Low 1 for the one gap, the published privacy page.
8. Display of file data: dates reach the screen only after `CalDate.is_valid`, through fixed format strings; the new screens do not use RichTextLabel or BBCode. Month navigation on the Daily screen is clamped between 2026-01 and the current month.
9. Loops: `current_streak` and `best_streak` are bounded by the stored days (at most 4,000); calculation took 10 ms for 4,000 days. No endless loop was found.

## What I could not check tonight

- No device is connected and no 1.1 APK or AAB exists, so the merged manifest was not read (aapt2 dump permissions) and I could not confirm on a phone that the app requests no permissions, nor measure the real startup time of a large daily file (Low 2 is a desktop number).
- The behaviour of the Android file system under a power cut during a save (Godot has no fsync call) was not tested; the code already documents this.
- I did not run the full test suite (995 tests were reported passing by the commit message) and did not review audio quality, drawing code or layout, only their file and network use.
- The gh-pages privacy page was read from git, not from the live site (no network use by me).


## Second pass, after the fix round

Scope: src/save/save_transaction.gd, its use in src/ui/app.gd (load_all, _award_met_trophies, on_puzzle_completed, _commit_completion), and the constant time from_day_number in src/core/cal_date.gd. Result: 0 Critical, 0 High, 0 Medium, 2 Low, 2 Informational.

Earlier Low 2 (full daily log slow at startup): fixed. from_day_number is constant time now. I checked all 73,049 day numbers from 0 to LAST_DAY_NUMBER: each gives a date and day_number maps it back to the same number; -1 and 73049 give "". The 2100 non leap case and the cycle edges are right.

### Low 3: a failed rename in a completion is ignored and the staged data is then thrown away
src/save/save_transaction.gd line 69 (and line 72). run() ignores the result of DirAccess.rename_absolute and then deletes the marker. If one rename fails (disk full is unlikely for a rename, but a locked file or a directory in the way can do it), the marker is gone, the staged file is still there, and the next start's recover() sees no marker and discards the staged file. The completion is then missing from that file (for example a trophy or score entry), while stats.json may already show it. It is a loss of one result, never a crash, and needs a failing file system. Fix: if a rename does not return OK, leave the marker in place and return FAILED or a new code, so recover() retries on the next start.

### Low 4: a marker whose rename can never succeed stays forever and its staged files are never cleaned
src/save/save_transaction.gd lines 92 to 95. recover() keeps the marker and skips _discard when any rename fails. Reproduced: a directory named stats.json in the save folder, a valid marker listing stats.json. recover() leaves completion.json and pending_stats.json on every start, harmlessly, and nothing else breaks. It heals once the obstacle is gone (I removed the directory and the next recover finished it). Only a hostile or broken local file system can cause it, and the game does not freeze or crash. Fix, optional: count failed attempts is overkill; it is enough to document it, or after a failed rename delete that one staged file and the marker so the start state is clean.

### Informational 5: a damaged completion.json is left on disk
When the marker is present but not valid (junk, 10 MB, wrong shape), recover() treats it as no marker, discards the staged files and leaves the bad completion.json in place. SaveStore.read rejects it by length without reading it, so it costs nothing, and the next real completion overwrites it atomically. No action needed.

### Informational 6: a marker with a missing or wrong "files" value is accepted and removed
A valid envelope with no "files" list ends with the marker deleted and the staged files discarded. Correct and safe, noted only because it is the intended behavior.

### What I checked and found clean
1. Paths from the marker. Every name goes through `FILES.has(item as String)` before staged_path or path_join is built, so only the four exact names stats.json, scores.json, daily.json, trophies.json reach a path. Unknown, non string, nested array, duplicate, "../victim.json", "/x.json", "C:/a.json", "user://victim.json", "pending_stats.json", "completion.json" itself, and a 100,000 character name were probed in one marker: only stats.json was renamed (the duplicate was a no-op), and a decoy victim.json and pending_x.json in the parent folder and a sibling folder were untouched. SaveStore.is_allowed_path is a second guard under every read, write and remove.
2. Hostile sizes and types. A marker of junk text, of 10 MB, with "files" as a string, as an object, or missing: all end without a crash, in 8 to 55 ms, with staged files removed and nothing written elsewhere. Recovery run twice gives the same folder.
3. Hostile pending_ files. Their content is never read by recover(), only renamed. After the rename the real loaders read them under the normal 256 KiB cap and field validation (load_all, lines 200 to 208). A pending file that is a directory is skipped (file_exists is false) and cannot be deleted by SaveStore.remove. Leftover pending_ files and their .tmp files with no marker are deleted at the next start and never read.
4. Idempotence. Every step order was reasoned and the repeat run probed: killed after some renames, the marker remains and the remaining renames finish; killed after the last rename, nothing is staged and the marker is removed; killed after the marker removal, only the discard remains and it is safe to repeat. Killed before the marker write, the old files stay and the staged files are discarded. The stats' last completed id guards the puzzle that returns.
5. _kill_completion_after. Declared at src/ui/app.gd line 127 and read only at line 533. Nothing in src, project.godot or any save loader sets it; there is no command line, environment or intent handling that touches it, and the only dynamic set() calls in src/ui write fixed property names. Default -1 runs a normal completion. It is a plain integer test hook, not reachable from a file or from outside the process.
6. Quiet trophy award. _award_met_trophies (line 348) runs after the loaders, so it reads only the validated in memory stats, daily log and lesson count, passes null for the completion, and writes trophies.json only when something was added.
7. Records written only when changed: the _on_disk text compare is built from the validated in memory objects, not from file text.
8. No network code (grep for HTTPRequest, HTTPClient, StreamPeer, PacketPeer, WebSocket, ENet, multiplayer, TCPServer, UDPServer: none; the only shell_open is the existing coffee link opener), no str_to_var, bytes_to_var or ResourceSaver, and FileAccess or DirAccess use outside src/save/ is only the existing lesson library and About license reading of res:// files. No new file types in the working tree (new files are .gd, .uid and .md only).
9. tests/save: 42 run, 42 passed.

### What I could not check in this pass
Real Android rename and kill behavior (no device). On Windows, Godot's rename over an existing file is not guaranteed atomic, so the all or nothing promise is only as strong as the phone's file system; Android's rename is atomic.

Probe script was under build/sec/ and is deleted. It used its own folder user://sec_probe, removed afterwards.
