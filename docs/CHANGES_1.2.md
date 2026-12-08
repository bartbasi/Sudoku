# Sudoku 1.2: what changed and what Bart decides

Version 1.2 was started on 5 December 2026 on Bart's word: "Let's do your three top choices, the digit first input, redo, strict mode, hide the timer setting, progress chart, and streak saver. Also let's award points and stars for completed games." Asked what the last part should add, Bart chose "Stars plus a player rank".

Bart named the features. The detailed rules under them were written by the lead game designer and the Development Manager. Every such rule is listed below as a **choice**.

**Approved by Bart on 7 December 2026:** after playing the build on his phone, "New one is perfect", then yes to the privacy page update and "Yes, merge and push". That covers every choice below as built. On his word the signed release was built (`build/sudoku.aab`, version 1.2, code 3), the privacy page was updated, and the work was merged into `main` and pushed. Nothing was uploaded to Google Play; Bart does that himself.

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

## The choices, all approved by Bart on 7 December 2026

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
25. **In a window 320 dp wide, the narrowest the game supports, Undo, Redo and Erase have touch areas of about 43 by 48 dp** instead of 48 by 48, because the row now holds three tool keys. In every window 336 dp wide or wider all touch areas are full size. Separately, in windows 320 and 336 dp wide the small count on a pad key sits 3.5 dp from the digit instead of 4.
26. **Settings has two more rows,** Strict mode and Show timer, between Auto Cross and Skin.
27. **Version 1.2, version code 3.**

## Suggestions that were not built

None of these is built. Each still needs Bart's yes.

- A "Flawless" trophy for a strict puzzle solved with no mistakes, or a strict mark on scoreboard entries.
- An Erase that works while a digit is held.
- A count of digits typed so far on the own puzzle entry screen.
- A cap on points from replaying a puzzle. Today a puzzle solved again (a replayed daily, or the same code entered again later) scores and counts again, so points, stars and rank can be farmed. The security review calls it a design question, not a defect. The lead game designer recommends that a repeat of a puzzle already solved adds no new lifetime points or stars, while the Top 10 and best times still update. That needs a small list of puzzle ids already credited, kept on the phone.
- Reading a code out of a pasted sentence. Today the code field takes a code only; pasting the whole copied sentence gives "A code has eight letters and digits." The lead game designer recommends building this, since pasting a friend's whole message is how the feature will mostly be used.
- In lessons, letting the player cross out the marked cells in any order. Today the lesson asks for them in a fixed order.
- Lessons for the Hard techniques.
- The four suggestions left from 1.1: a mark on the Daily button, announcing Graduate on the last lesson screen, the daily date in the pause menu, skin tinted medals.

## Before 1.2 is released

- **Privacy page: done.** On Bart's word of 7 December the published privacy policy (the gh-pages branch) carries the new effective date and now says:
  - In the list of what is kept on the phone: a puzzle you typed in yourself while it is in progress, whether the puzzle in progress is strict and its mistake count, lifetime points and stars (which set the rank), the last 20 solve times per level, the Strict mode and Show timer settings, and eight lessons.
  - What Reset stats clears (stats, scoreboard, solve times) and what it keeps (lifetime points, stars and rank, trophies, daily results, finished lessons).
  - A new section on puzzle codes and the Copy button: a code names only the puzzle, the game keeps no list of typed codes and sends nothing, Copy puts one sentence on the clipboard on a tap, and the game never reads the clipboard.
  - The phone transfer sentence was not removed. The security review thought it untrue because the game turns Android backup off. Android's own documentation says that for apps like this one, on some manufacturers' phones, turning backup off stops cloud backup but not a direct phone to phone transfer. The page now says: "Sudoku asks Android not to back them up to the cloud. If you move to a new phone with Android's own phone transfer, some phones may still copy them across."
- **A phone check.** The code screen uses the phone's keyboard, which cannot be tested on the PC: check that the field and Start stay visible above it. Check the feel of digit first input and the three small tool keys on the cover screen.

## How it was checked

- **Tests.** All 1,520 automated tests pass on the final tree, run one folder at a time: integration 16, audio 24, core 326, design 161, lessons 77, save 72, skins 50, puzzles 171, board 230, ui 393. The 1.1 change summary recorded 1,033.
- **Window shapes.** The layout checks lay out the screens in the window shapes the game supports, from 320 by 507 dp up to the Fold's inner screen and split screen: 8,267 checks for the 1.0 screens, 315,636 for 1.1, 429,991 for the 1.2 menus and 44,488 for the 1.2 play screens. None failed.
- **Contrast.** The design contrast checker passes all 1,805 checks over the five skins, including the three new color tokens.
- **Design review.** The senior graphic designer reviewed screenshots of every new screen (DESIGN_SYSTEM 12.18). Nine findings: eight fixed and one left open as polish (a 2 dp gap between the message line and the pad on the own puzzle entry screen in the side by side layout).
- **QA review** (`docs/reviews/qa-1.2.md`). No Critical or High finding. Every acceptance test AT-126 to AT-164 and the 14 older ones that 1.2 edited pass, and all 27 choices above match the code. One Medium: the privacy page, listed above. Of six Low findings, three were fixed (an own puzzle now opens paused if the app lost focus while it was checked; PLAY and Continue now wait for the check of a saved own puzzle instead of being ignored; a stale line in CLAUDE.md), one is choice 25, and two are suggestions above (replays, pasting a sentence). Measured on the PC: the own puzzle check takes at most 0.6 s, app start 0.1 s.
- **Security review** (`docs/reviews/security-1.2.md`). No Critical, High or Medium finding. No network code, no permissions, nothing third party, no secrets. Four Low: the privacy page; the save file read limit, now lowered from 16 MiB to 2 MiB; replays, a suggestion above; and one left as it is: a code made up on purpose could make a phone spend an estimated 10 to 15 seconds building a Hard puzzle before it starts. It harms nothing and only the person typing the code waits.
- **On the phone.** The debug build, version 1.2 code 3, installs over 1.1 on the Galaxy Z Fold5 and starts with no errors in the log. The three phone checks under "Before 1.2 is released" are Bart's to make.
