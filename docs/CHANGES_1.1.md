# Sudoku 1.1: what changed and what Bart decides

Version 1.1 was built overnight on 2 and 3 December 2026 on Bart's go ahead: "make this game better, add some new features, new graphics, scoreboard where we calculate a score based on solve time and difficulty". Bart could not be asked while it was built. Every choice below that is marked **DM choice** was made by the Development Manager under that go ahead, and Bart may strike or change any of them.

Everything is on the branch `v1.1-overnight`. Nothing is merged into `main`, nothing is pushed, and nothing was uploaded anywhere.

## How to look at it

- On the phone: connect it and run `tools/build/install_debug.sh`. The debug build is `build/sudoku-debug.apk`. It installs over 1.0 and keeps the saved puzzle, stats and lessons.
- On the PC: open the project in Godot 4.7.2 and press Play.
- Screenshots of every new screen are listed at the end of this file.

## What is new for the player

| Feature | What it does |
| --- | --- |
| Scoreboard | The ten best scores of each level and the ten best overall, with the time, hints and date of each. Gold, silver and bronze medals for the top three. A total score. Kept on the phone only. |
| Daily puzzles | Five puzzles every day, one per level, the same for everyone on that date. A calendar shows the days done, a star marks a day with all five, and a streak counts days in a row. |
| Trophies | Twenty badges drawn in code, earned by playing: first solve, one per level, all levels, no hints, speed, a high score, 10, 50 and 100 solved, daily streaks of 3, 7 and 30, a whole month, and the lessons. |
| Digit counts | Each number pad key shows how many of that digit are still missing. A digit that is on the board nine times gets a check mark and a quiet look. |
| Group flash | A row, column or box that fills with nine different digits flashes, with a short chime. |
| Win | A solved puzzle plays a short fanfare and the completion screen throws confetti. |
| Three more skins | Mint and Grape (light) and Ocean (dark) join Light and Dark. |
| Light candidates | Bart's request of 2 December: a Settings switch that draws the small candidate digits in light grey, so they get in the way less. Off by default. |
| Main menu | Continue, then New puzzle and Daily, Lessons and Scores, Settings and About, then the coffee button. |
| Scores screen | One screen with three tabs: Top 10, Stats and Trophies. The Stats tab is the old stats screen. |
| Completion screen | Also shows the Top 10 place, the daily date and streak, and any new trophies. |

## What did not change

- The score formula: level points minus hint costs, plus the time bonus. The scoreboard ranks the same score the game always gave.
- No network code, no permissions, no accounts, no ads, no analytics, no online leaderboard. Scores never leave the phone.
- Nothing third party and no image, audio or font files. The badges, medals, icons, confetti and both new sounds are made in code.
- One puzzle in progress at a time. A daily puzzle follows the same rule and the same confirm dialog.
- Lessons: no counts on the pad, the ring always at full strength.
- A 1.0 save loads as it is. Stats, lessons and the puzzle in progress are kept.

## Choices Bart may strike or change

Each is a **DM choice** unless it says otherwise.

1. **Five daily puzzles, one per level,** rather than one a day. A player of any level can keep a streak. A day counts for the streak when at least one of its five is solved on that date.
2. **A past day can be played** from the calendar, back to 1 January 2026. It is marked done but does not repair a streak.
3. **The scoreboard is a top ten per level plus a top ten overall.** The overall list favors the harder levels, since they are worth more points. That is the "score from time and difficulty" Bart asked for, with the formula he already approved.
4. **Twenty trophies,** with the names and conditions in GDD section 19. Reset stats keeps trophies.
5. **Reset stats also clears the scoreboard.** The dialog now reads "Reset all stats and scores? This cannot be undone." Lessons, trophies and the daily calendar are kept.
6. **Three new skins.** This goes past the Hard Stop 1 line "v1 ships Pop light and Pop dark only". Their names (Mint, Grape, Ocean) and colors are the senior graphic designer's.
7. **The main menu pairs New puzzle with Daily and Lessons with Scores,** to keep the menu the same height. Stats moved inside Scores.
8. **Digit counts are always on** outside lessons. There is no setting for them.
9. **The group flash, chime, fanfare and confetti** have no setting of their own. The sounds follow the Sound setting.
10. **Version 1.1, version code 2.**
11. **Light candidates is off by default** (Bart asked for an option). The grey was picked to stay readable on every cell color in all five skins.

## Suggestions that were not built

These came up during the work. None is built; each needs Bart's yes.

- Show the Daily calendar and the day's five puzzles side by side on wide windows such as the Fold's inner screen.
- A small mark on the main menu's Daily button while today's puzzle is not done.
- Announce the Graduate trophy on the last lesson screen. Today it shows on the Trophies tab only.
- Show the daily date in the pause menu.
- Skin tinted medals. Today gold, silver and bronze are the same in every skin.

## For the store

`docs/store/listing.md` has a new section at the end with the "What's new" text and a proposed full description for 1.1. The live 1.0 texts are untouched. The store screenshots were not remade. The Data safety answers do not change: the game still collects nothing.
