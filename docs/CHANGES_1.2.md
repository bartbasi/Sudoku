# Sudoku 1.2: what changed and what Bart decides

Version 1.2 was started on 5 December 2026 on Bart's word: "Let's do your three top choices, the digit first input, redo, strict mode, hide the timer setting, progress chart, and streak saver. Also let's award points and stars for completed games." Asked what the last part should add, Bart chose "Stars plus a player rank".

Bart named the features. The detailed rules under them were written by the lead game designer and the Development Manager. Every such rule is listed below as a **choice**, and Bart may strike or change any of them.

Everything is on the branch `v1.2`. Nothing is merged into `main`, nothing is pushed, and nothing was uploaded anywhere.

## How to look at it

- On the phone: connect it and run `tools/build/install_debug.sh`. The debug build is `build/sudoku-debug.apk`. It installs over the 1.1 debug build and keeps the saved puzzle, stats, scores, trophies and lessons.
- On the PC: open the project in Godot 4.7.2 and press Play.
- Screenshots of the new screens are in `build/v12/` (local files, not in git).

## What is new for the player

| Feature | What it does |
| --- | --- |
| Lessons 6, 7 and 8 | Pointing, Claiming and Naked pair, the three techniques Medium puzzles need. Each ends with a Practice button that starts a Medium puzzle that needs that technique. A hint for one of these techniques now names its lesson. |
| Your own puzzle | New puzzle, then "Your own puzzle": type in a puzzle from a newspaper or book. The game checks it (no clash, at least 17 digits, exactly one solution), grades it Beginner to Expert or "Beyond Expert", and you solve it with the ring, conflict checks and free hints. It is timed but gives no points. |
| Puzzle codes | Every puzzle has a code of eight letters and digits, such as K7Q2-9FXM, shown on the completion screen and in the pause menu with a Copy button. A friend opens New puzzle, "Enter a code", types it, and plays the same puzzle. Nothing is sent anywhere. |
| Digit first input | Tap a number on the pad with no cell selected and it is held: every cell you tap then gets that digit placed, or crossed out in Cross Out mode. Tap the number again to let go. The old way, cell first, still works. |
| Redo | A Redo button next to Undo. |
| Strict mode | A Settings switch, off by default. A wrong digit is a mistake, and the third mistake ends the puzzle. Three marks on the play screen show the count. |
| Show timer | A Settings switch, on by default. Off, the running time is hidden while you play. The time still counts for the score. |
| Stars | Every solved puzzle earns 1 to 3 stars. They show on the completion screen, on each Top 10 row and on each solved daily row. |
| Rank | All the points and stars you ever earn raise a rank, from Rookie to Grandmaster in ten steps, shown with an emblem on the main menu and the Scores screen. |
| Progress chart | The Stats tab shows, for each level, a small chart of your last 20 solve times. |
| Streak saver | One missed day no longer breaks a daily streak. Six days in a row earn the saver back. |

## What did not change

- The score formula: level points minus hint costs, plus the time bonus.
- No network code, no permissions, no accounts, no ads, no analytics, no online leaderboard. A puzzle code is typed or pasted by hand; the game sends nothing. Copy writes one sentence to the phone's clipboard and the game never reads the clipboard.
- Nothing third party and no image, audio or font files. The stars, rank emblems, marks, chart and the new icons are drawn in code. There is no new sound.
- One puzzle in progress at a time, with the same confirm dialog, for own puzzles, code puzzles and Practice puzzles too.
- Mistakes show conflicts only, unless the player turns Strict mode on.
- A 1.1 save loads as it is.

## Choices Bart may strike or change

### How the features work

1. **Tapping the selected cell again unselects it.** Digit first input needs a way to have no cell selected, and this is the one that adds no button. It is the only change to how 1.1 behaved for a player who never uses digit first. Lessons keep the old behavior.
2. **Digit first has no setting.** A pad tap acts on the selected cell if there is one, and holds the digit if there is none.
3. **Redo is not saved.** It survives pause and leaving to the menu, but not closing the app. Undo history is still saved.
4. **A strict mistake is a digit that differs from the solution,** not just a clash. It tells the player a digit is wrong the moment it is placed, which is the point of the mode. The default mode still never checks against the solution.
5. **A puzzle keeps the mode it started with.** Turning Strict mode on or off changes only puzzles started afterwards.
6. **After the third mistake:** a "Puzzle over" screen with "Try again" (the same puzzle, from the start) and "New puzzle". The puzzle counts as started, not completed.
7. **Strict mode earns nothing extra.** No bonus points, trophy or mark on the scoreboard.
8. **With the timer hidden, the pause menu hides the time too.** The completion screen still shows it.
9. **Your own puzzles earn nothing:** no points, stars, scoreboard entry, stats, trophies or rank, because any digits can be typed in, including a nearly full board. The entry and completion screens say so in one line.
10. **Hints in your own puzzle are free.** For a puzzle beyond Expert, when the game finds no step it says so rather than giving away a digit.
11. **A half typed puzzle is kept until the app closes,** not saved to storage.
12. **A code puzzle is an ordinary puzzle:** it scores and counts like any other. A daily puzzle's code gives the same board as an ordinary puzzle, with no daily credit.
13. **An Expert code works only for the puzzles in the built in bank.** A made up Expert code is refused, so it cannot make the phone build an Expert puzzle for half a minute.
14. **How well codes catch typing mistakes:** one wrong character is always caught. Two neighboring characters swapped are caught about 30 times in 31. Two or more wrong characters slip through about 1 time in 32, and then a different puzzle starts.
15. **Practice puzzles come from a built in list** of 320 Medium puzzles per technique, made by our own generator, because finding one on the phone could take several seconds. It is the same idea as the Expert bank Bart approved.
16. **Lessons 6 to 8 are open from the start,** like lessons 1 to 5.
17. **The Graduate trophy still means lessons 1 to 5,** so nobody loses it. Lessons 6 to 8 earn no trophy.

### Stars, rank, chart and saver

18. **Stars:** 3 for no hints and a time of at most three quarters of the level's par time; 2 for at most two hints; 1 for three or more hints.
19. **Rank points are lifetime points plus 50 for each star.** The ten ranks start at 0, 500, 2,000, 5,000, 10,000, 20,000, 40,000, 80,000, 150,000 and 300,000: Rookie, Apprentice, Puzzler, Solver, Adept, Specialist, Veteran, Master, Champion, Grandmaster. Grandmaster is about 600 average Medium solves.
20. **Reset stats keeps the rank,** the lifetime points and the lifetime stars, as it keeps trophies. It clears the progress charts.
21. **A player coming from 1.1** starts with lifetime points equal to their scoreboard total and 0 lifetime stars. Their Top 10 rows and daily results show stars at once, because stars are worked out from the time and hints already saved.
22. **The progress chart keeps only the time** of the last 20 solves per level. A line going up means getting faster. A 1.1 player starts with empty charts.
23. **Streak saver:** one missed day is forgiven and does not count toward the streak number. Two missed days in a row end the streak. After a save, six solved days in a row bring the saver back. A streak from 1.1 that ended yesterday by one missed day comes back, and an old best streak may rise, which can quietly earn a streak trophy at the first start.

### Screens

24. **The completion screen now leads with the stars,** then "Rank up" when it applies, then new trophies, the receipt, the Top 10 place, the daily lines and the puzzle code.
25. **On the smallest phone only (320 dp wide), Undo, Redo and Erase have touch areas of about 43 by 48 dp** instead of 48 by 48. Five 48 dp controls do not fit that row. From 336 dp wide every touch area is full size. On those two smallest widths the count on a pad key also sits 3.5 dp from the digit instead of 4.
26. **Settings has two more rows,** Strict mode and Show timer, between Auto Cross and Skin.
27. **Version 1.2, version code 3.**

## Suggestions that were not built

None of these is built. Each needs Bart's yes.

- A "Flawless" trophy for a strict puzzle solved with no mistakes, or a strict mark on scoreboard entries.
- An Erase that works while a digit is held.
- A count of digits typed so far on the own puzzle entry screen.
- A cap on rank points from replaying the same daily or the same code, since each replay adds points and stars.
- In lessons, letting the player cross out the marked cells in any order. Today the lesson asks for them in a fixed order.
- Lessons for the Hard techniques.
- The four suggestions left from 1.1: a mark on the Daily button, announcing Graduate on the last lesson screen, the daily date in the pause menu, skin tinted medals.

## Before 1.2 is released

- **Privacy page.** 1.2 keeps three more things on the phone: the lifetime points and stars, the times for the progress chart, and the digits of an own puzzle while it is in progress. The page on gh-pages must name them before 1.2 goes live. It is not changed yet.
- **A phone check.** The code screen uses the phone's keyboard, which cannot be tested on the PC: check that the field and Start stay visible above it. Check the feel of digit first input and the three small tool keys on the cover screen.

## How it was checked

To be filled in when the build is finished.
