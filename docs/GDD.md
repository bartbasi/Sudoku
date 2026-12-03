# Sudoku: Game Design Document

Owner: lead-game-designer. Approved by Bart at Hard Stop 1, 2026-10-11. Where this document disagrees with docs/BRIEF.md, the brief wins, unless Bart decided otherwise (CLAUDE.md, "Decisions from Bart after the brief").

Change log: 2026-10-11, Phase 2: updated for Bart's Hard Stop 1 decisions (his answers to the three questions, the New best rule in 12.1 with AT-67, a hand-crossed digit drawn on top of its X, ring layout A, the Pop light and Pop dark skins, the screen sizes in AT-66), and corrected the example scores in section 13 and AT-53 to match the score formula. Later in Phase 2: added the Settings line for Auto Cross (5.2), and the rule that taps after a lesson step's answer are ignored until Next (15.4, AT-63). 2026-10-12, Phase 3: updated for Bart's Hard Stop 2 decisions: a givens floor for Beginner and Easy (11.4, AT-68) and the hint highlight of candidates to cross (2.3, 10.2, AT-69). 2026-10-12, Phase 6: window shapes for foldables and split screen, with Hint at the far end in side by side (2.4), the too small message and what it does to the puzzle (8, 8.1, 14), and AT-70 and AT-71. 2026-10-14: Bart's title screen. Every app start opens it, with PLAY, INFO and ABOUT (15.0); the lesson 1 offer moved from app start to the first PLAY (15.3); the main menu (15.1); the last level started is saved (14, 15.2); the exact Info screen text (15.5) and About screen text (15.6); Continue became PLAY in 7.3 and in the restart tests; AT-72 to AT-78. 2026-10-14, later: Bart's Show candidates switch (4.5), with the matching lines in 1, 2.1, 3.1, 4.2, 5.1, 7.1, 10.2, 14, 15.4, 15.5 and 16, and AT-79 to AT-85. Bart's MENU button on the title screen (1, 15.0, 15.1, 15.5 Getting around, AT-72, AT-76). 2026-10-17: Bart's Buy me a coffee button on the title screen and the About screen, and the new About card: credit, Play, Inc. copyright, contact and privacy lines; the rule against "github" retired (1, 15.0, 15.5 Getting around, 15.6, AT-72, AT-78, AT-86). 2026-10-18: Bart's GPL v3 license: the copyright line without "All rights reserved.", the license line on the About card, and the game's NOTICE and COPYING first in the open source notices (1, 15.6, AT-78). 2026-10-22: Bart's Buy me a coffee on more screens (the main menu, the pause menu, Settings, the completion screen, and a coffee cup in the play screen's band, under Pause, that pauses first) and About reachable from the main menu, the pause menu and Settings, with Back returning to where it was opened (1, 2.4, 3.1, 8, 8.1, 12, 15.0, 15.1, 15.5 Getting around and Timer and pause, 15.6, new 15.7, AT-70, AT-76, AT-79, AT-86, new AT-87 to AT-89). 2026-12-02, version 1.1, the overnight update: the Development Manager's choices under Bart's go ahead of that day, for Bart to review, except Light candidates, which is Bart's own request. New sections 17 (Scoreboard), 18 (Daily puzzles), 19 (Trophies), 20 (Pad counts, group flash and sounds), 21 (Screens and text for 1.1) and 4.6 (Light candidates). Updated: 1 (Version 1.1 block and two Settings lines), 3.1, 3.4 (sound), 4.5 (Settings rows), 8 (screens list), 12 (completion order and screen), 13 (Reset stats), 14 (persistence), 15.0, 15.1, 15.2 (starting a daily), 15.4 (lessons), 15.5 (Info text, now eighteen headings), 15.7 (main menu layout and examples), and the tests AT-55, AT-58, AT-70, AT-76, AT-77, AT-79, AT-87, with new tests AT-90 to AT-125.

## 1. Summary for Bart

Each line is one decision. The number in brackets is the section with the reason and worked examples.

### Three recommendations, decided

Bart approved all three at Hard Stop 1 on 2026-10-11.

- **Mistakes. Decided:** show conflicts only. When two equal digits share a row, column or box, both are marked. It never reveals the solution and costs no points. [6]
  - Not chosen: no checking until the board is full (purest, but a full wrong board gives no clue where the error is), or checking each digit against the solution (kindest to beginners, but it rewards guessing and gives answers away).
- **Score. Decided:** level points minus hint costs during play, plus a time bonus at completion. The HUD score never ticks down with time. [9]
  - Not chosen: a score that counts down with time (more pressure, and a slow player can run out of points for hints), or level points only (simplest, but time stops mattering).
- **Hints. Decided:** a hint never fills anything in. If a placed digit is wrong, it points to it. Otherwise it marks the next logical step, explains it in one or two sentences and names its lesson. Cost is one fifth of the level's points, so five hints use up any puzzle's points. [10]
  - Not chosen: fill in one correct digit (quick, but teaches nothing), or a flat cost (simpler, but nearly free on Expert and scarce on Beginner, where hints matter most).

### Decisions

Board and input
- Selecting a cell also highlights every other cell holding the same digit. [2]
- The selected cell shows which mode is on, Place or Cross Out. [2]
- A new puzzle starts with no cell selected, in Place mode. A resumed puzzle comes back with the same cell selected and the same mode. [3]
- Taps that cannot apply do nothing (no change, no sound, no undo step): any digit or Erase on a given, Cross Out on a cell holding a digit, Erase on an empty cell, placing the digit a cell already holds. [3]
- Switching modes keeps the selected cell and is not an undo step. [3]

Candidate ring and Auto Cross
- Each candidate is open, crossed by hand, restored by hand, or crossed by Auto Cross. Restored by hand looks like open. A digit crossed by hand is drawn on top of its X, so it stays readable. [4]
- Any candidate can be crossed, all nine included. The game never judges the ring. [4]
- Erasing a digit brings the ring back with every hand mark exactly as the player left it. With Auto Cross on, its own marks match the board as it is now. [4, 5]
- Auto Cross does not change the score. [5]
- An Auto Cross X looks different from a hand X, by more than color. The senior graphic designer designs it. [5]
- Auto Cross changes are part of the undo step of the action that caused them. Turning Auto Cross on or off is not an undo step. [5]
- Show candidates (Bart, 2026-10-14): a Settings switch, on by default. Off hides every ring on the play screen and the mode toggle, so every digit tap places. A puzzle in Cross Out switches to Place, which is not an undo step. Marks are kept, Auto Cross keeps working out of sight, and a hint still shows the candidates it says to cross. Lessons always show the ring. [4.5]
- Light candidates (Bart, 2026-12-02): a Settings switch, off by default, that draws the candidate ring in light grey on the play screen, so the placed digits stand out. Only the drawing changes. A hint's candidates to cross keep their full look. Lessons always draw the ring at full strength. [4.6]
- The Settings rows are Sound, Show candidates, Light candidates, Auto Cross, Skin, Reset stats. The Show candidates row sits right after Sound. Its line reads "Shows the candidate ring in empty cells. Off, every tap places a digit. Your marks stay." The Auto Cross row stays usable while candidates are hidden. Undo works the same while they are hidden. Hints find the same step, an elimination included, with the same text and cost. [4.5]

Play
- Undo: one step per place, replace, erase, cross or restore, with no limit, back to the start of the puzzle. Undo selects the cell it changes. The history survives closing the app. [7]
- A full board with a clash does not complete. A short message says so and the timer keeps running. [6]
- The timer runs only while the board is on screen. The pause menu hides the board. Coming back from the background opens the pause menu. [8]
- Window shapes (Bart, Phase 6): the game lays out stacked or side by side to fit the window. Side by side puts Hint at the far end from the board. Changing shape changes only the layout. [2.4]
- A window too small for a readable board shows "This window is too small. Make it bigger to play." and takes every tap. On the play screen the timer stops and the pause menu opens under the message; when the window grows, the player is on the pause menu with nothing lost. [8.1]
- Points: Beginner 100, Easy 200, Medium 400, Hard 700, Expert 1000. Hint cost: 20, 40, 80, 140, 200. [9, 10]
- Five levels: Beginner, Easy, Medium, Hard, Expert, all open from the start. [11]
- Beginner puzzles have at least 36 givens and Easy at least 32, so they look gentler. Givens still never decide the level. No symmetric givens in v1. [11]
- A hint that crosses candidates also highlights, in each target cell, the candidates to cross that still show open. [10]
- Beginner and Easy need only last empty cell, hidden single and naked single, which is what the lesson plan teaches. [11]
- No lessons for Medium and harder techniques in v1, as Bart confirmed: v1 has lessons 1 to 5. Hints explain those techniques. [11]
- Completion locks the board and shows level, time, and the score with its parts, plus a New best label when the result beats the level's previous best. [12]
- Stats are exactly the brief's list. [13]
- Every app start opens the title screen: PLAY, MENU, INFO and ABOUT (Bart, 2026-10-14), then a less prominent Buy me a coffee (Bart, 2026-10-17). MENU opens the main menu. PLAY resumes the puzzle in progress, or starts a new one at the level of the last puzzle started (Easy the first time). Back on the main menu opens the title screen. [15.0]
- Buy me a coffee hands https://buymeacoffee.com/playinc to the phone's web browser. It is the only thing in the game that opens anything outside it. The game itself never uses the network. [15.0, 15.6]
- Buy me a coffee everywhere (Bart, 2026-10-22): the same small button also comes last on the main menu, the pause menu, Settings and the completion screen. On the play screen a coffee cup in the band, on Pause's side, pauses the game first, then opens the browser; coming back shows the pause menu. Not in lessons. Every coffee button does nothing while a puzzle is being made. [15.7]
- About everywhere (Bart, 2026-10-22): the main menu, the pause menu and Settings get an About button, before Buy me a coffee. Back on About returns to the screen it was opened from. Over a paused puzzle, the puzzle stays paused the whole time. [15.7]
- About (Bart, 2026-10-17): copyright is held by Play, Inc. The card credits Bart Basi as designer and writer and gives bartbasi@gmail.com for questions, feedback and notices. [15.6]
- License (Bart, 2026-10-18): Sudoku is free software under the GNU General Public License, version 3, with section 7 additional terms. The copyright line drops "All rights reserved." The About card says so and gives the source address; the notices show the game's NOTICE and COPYING before the engine's. The credit and copyright lines always show in full. [15.6]
- Starting a puzzle while one is in progress asks once for confirmation. The first PLAY offers lesson 1, once. [15]
- In lessons Auto Cross is off and there is no timer, score or hint. Any tap that is not the step's answer, selecting another cell included, changes nothing and gets a short explanation. Once the answer is complete, other taps are ignored until Next. [15]

### Version 1.1

Bart asked overnight for a better game with new features, new graphics and a scoreboard, and could not be asked about the details. Each line below is the Development Manager's choice under that go ahead, for Bart to review and strike if he wants. The one exception is Light candidates, in the list above, which is Bart's own. Sections 17 to 21 hold the rules.

- Scoreboard: every completed puzzle that counts for stats goes on it, never an abandoned one. Ten best per level, ten best overall, and a total score. The score formula of section 9 does not change. Reset stats clears it. [17]
- Daily puzzles: five a day, one per level, the same for everyone because they come from the date. Any date from 1 January 2026 to today. A streak counts the days whose first solve happened on that very day. A daily is an ordinary puzzle in every other way. [18]
- Trophies: twenty, earned once and kept for good. Reset stats keeps them. A new one is announced on the completion screen when that completion earns it. A player who updates from 1.0 gets the trophies already earned quietly at the first start, with no announcement. [19]
- Pad counts: each digit key shows how many of that digit are still missing from the board. Play screen only. [20.1]
- Group flash: completing a row, column or box with nine different digits flashes it and plays a chime. It never reads the solution. [20.2]
- Sounds and confetti: a group chime, a win fanfare and confetti on the completion screen. Sound off silences all of it. [20.3, 20.4]
- Screens: the main menu is Continue; New puzzle and Daily; Lessons and Scores; Settings and About; Buy me a coffee. Scores has the tabs Top 10, Stats and Trophies. Five skins: Light (still the default), Dark, Mint, Grape and Ocean. [21]

### Bart's answers to the Hard Stop 1 questions

1. Reset Stats keeps lesson progress, so "lessons completed" survives a reset. [13]
2. The erase reading is confirmed: erasing a digit brings back every hand mark exactly as the player left it, and, only when Auto Cross is on, the Auto Cross marks update to match the board as it is now. [4, 5, example AC-8]
3. The "New best time" and "New best score" labels are approved and are now a rule. A label shows only when the result strictly beats the level's previous best. A tie and a level's first completion show none. [12.1, AT-67]

### Heads up

Expert puzzles (Swordfish, XYZ-Wing) may be slow to generate. Phase 2 timing is measuring it now, and the result goes to Bart at Hard Stop 2. If they are slow, the choice is a pre-built bank or fewer levels.

## Terms

- Cells: rXcY is row X (1 to 9, top to bottom) and column Y (1 to 9, left to right). Boxes are numbered 1 to 9 in reading order: box 1 top left, box 5 center, box 9 bottom right.
- Group: a row, a column or a box. There are 27.
- Peer: another cell in the same row, column or box. Every cell has 20.
- Digit: a given or a placed digit. An empty cell holds no digit.
- Ruled out: candidate d of cell C is ruled out when a peer of C holds d. A cell never rules out its own candidates.
- Ring: the nine candidate slots of a cell. The ring is the player's notes. The technique solver keeps its own candidates (section 11) and never reads the ring, except where section 10 says so.
- Reading order: r1c1, r1c2 and on to r1c9, then r2c1, and so on to r9c9.
- Nothing happens: no change on the board, no sound, no undo step.

## 2. Board, selection and highlighting

### 2.1 Board

- Standard 9 by 9 board with nine 3 by 3 boxes. Box borders read clearly heavier than cell borders.
- Givens are locked and look different from placed digits. Both show large in the center of the cell.
- Every empty cell shows its ring (section 4), unless Show candidates is off (4.5). A cell holding a digit hides its ring.

### 2.2 Selection

- Tapping any cell selects it: empty, placed or given. At most one cell is selected.
- Tapping the selected cell again keeps it selected. Tapping outside the board does not change the selection.
- The selected cell's row, column and box are highlighted.

### 2.3 Highlight states

Described by meaning. The senior graphic designer decides the look.

| State | Meaning | Shown on |
| --- | --- | --- |
| Selected | The cell the pad acts on. Also shows the mode. | The selected cell |
| Peer | Shares a group with the selected cell | Its row, column and box |
| Same digit | Holds the same digit as the selected cell | Every other cell with that digit, only when the selected cell holds a digit |
| Conflict | Holds a digit that another cell in one of its groups also holds | Every such cell, givens included (section 6) |
| Hint target | Where the hint says to place a digit or cross candidates | Section 10 |
| Hint reason | The cells that make the pattern behind the hint | Section 10 |
| Hint cross | A candidate the hint says to cross that still shows open | Ring slots of hint target cells (section 10.2) |

A cell can be in several states at once. Selected, conflict and the two hint states must stay recognizable in every combination, and never by color alone.

Decision: other cells holding the same digit as the selected cell are highlighted. This applies to cells holding the digit, not to ring slots.
- Reason: it makes scanning for hidden singles, the first technique a beginner learns, much easier.
- Example: in the hidden single example of section 11.3 (5s at r1c7, r2c5, r4c1 and r7c2), selecting r1c7 highlights the other three 5s, and the one free spot in box 1, r3c3, stands out. Selecting an empty cell shows no same-digit highlight.

Decision: the selected cell shows the current mode, so Place and Cross Out look different on the board itself, not by color alone.
- Reason: the player watches the board, not the pad. A missed mode switch places a digit where they meant to cross one.
- Example: the player selects r4c4 in Place mode and switches to Cross Out. The pad toggle and r4c4 itself both change to the Cross Out look.

### 2.4 Window shapes

Bart, Phase 6: split screen is allowed, and the game must lay out well in any window a foldable gives it (Galaxy Z Fold5 cover and inner screens, split screen on either), wide and short windows included. The device stays portrait (AT-65); only the window's shape varies.

- The game picks one of three arrangements from the window's size, by the rule and the numbers in docs/DESIGN_SYSTEM.md section 4.11. Every screen uses the same rule, so the play screen, the lessons and the menus always agree.
  - **Stacked:** the info zone (header row and band), the board, then the pad, top to bottom. This is the layout of every earlier phase.
  - **Side by side:** the board at the left; at the right a side column holding the header row, the band and the pad, top to bottom.
  - **Too small:** a message instead of the game (section 8.1).
- The game rules do not depend on the arrangement. Every control is there in both, does the same thing and has a touch area of at least 48 by 48 dp. Cells are the one exception, as in DESIGN_SYSTEM 4.4. Nothing overlaps, and no hint text, panel or message ever covers a cell.
- The 320 by 568 dp promise of Hard Stop 1 still holds: that screen is stacked (AT-66).

Decision: side by side, the header row is mirrored. Pause sits at the end next to the board, the time and score in the middle, and Hint at the far end, away from the board. The coffee cup sits in the band, at Pause's end (15.7).
- Reason: Hint must never sit next to the board, where a finger slipping off a cell would buy a hint. That is why Hint moved away from the board in Phase 2. A slip onto Pause only pauses, which costs nothing.
- Example: Fold5 inner screen, game in the top half of a split screen (690 by 400 dp). The board is 345 dp at the left. The side column is 306 dp wide, 16 dp to the right of the board. Its header row reads, left to right: Pause, the time, the score, Hint. Under it, the band has the coffee cup at the left, under Pause, and the level sticker at the right. The hint panel, when shown, covers the side column's header row and band, never the board.

Decision: changing the window's shape during play changes only the layout. The digits, the ring, the selection, the mode, a hint on screen, the score and the undo history stay exactly as they were. The change itself never stops or resets the timer; the timer stops only where section 8 says, for example when the game loses focus to the other app in split screen, or when the window becomes too small (8.1).
- Reason: a fold or a dragged divider is not a player action, so it must not cost anything or change the puzzle.
- Example: a Hard puzzle at 3:10 on the full inner screen (stacked), r4c4 selected, Cross Out on, a Pointing hint on screen. The player opens a second app and the game becomes the top half (side by side). r4c4 is still selected, Cross Out is still on, and the same hint shows in the side column with the same highlighted candidates. If the second app took focus, the pause menu is showing at 3:10 and the timer waits for Resume (section 8).

## 3. Input model

### 3.1 Controls

Number pad 1 to 9, a mode toggle with Place and Cross Out (it always shows which is on), Erase and Undo. The Hint button is in the HUD (section 10), and so are Pause and, in the band below it, the coffee cup (15.7). Erase and Undo do the same thing in both modes. With Show candidates off, the mode toggle is hidden and Place is always on (4.5). On the play screen each digit key also shows how many of that digit are still missing from the board (20.1).

### 3.2 Every action

| Action | Empty cell | Cell with a placed digit | Given | No cell selected |
| --- | --- | --- | --- | --- |
| Place mode, tap d | Places d. Ring hides. Undo step, sound. | Different digit: replaces it with d. Undo step, sound. Same digit: nothing happens. | Nothing happens | Nothing happens |
| Cross Out mode, tap d | Crosses candidate d, or restores it if it is crossed (section 4). Undo step, sound. | Nothing happens | Nothing happens | Nothing happens |
| Erase | Nothing happens | Removes the digit. The ring shows again (section 4). Undo step, no sound. | Nothing happens | Nothing happens |

- Undo: reverses the latest undo step wherever it was and selects that cell (section 7). No sound. Disabled when there is nothing to undo.
- Mode toggle: switches mode. The selection stays and nothing on the board changes. Not an undo step. No sound.
- Tapping a cell: selects it (section 2.2). No sound.

### 3.3 Decisions

Decision: Place and Cross Out on a given do nothing.
- Reason: givens are locked.

Decision: placing the digit a cell already holds does nothing.
- Reason: a double tap must never erase. Erase is the only way to clear a digit.

Decision: Cross Out on a cell holding a placed digit does nothing.
- Reason: its ring is hidden, and changing marks the player cannot see is confusing. Erase the digit first.

Decision: Erase on an empty cell or a given does nothing.
- Reason: the brief makes Erase clear a placed digit. Crosses are removed one at a time in Cross Out mode, so no single tap can wipe a ring.

Decision: switching modes keeps the selected cell, changes nothing on the board and is not an undo step. Undo never switches modes.

Decision: a new puzzle starts with no cell selected and Place mode on. A resumed puzzle comes back with the cell that was selected and the mode that was on when it was saved.
- Reason: a new board starts clean. A resumed board should feel as if the player never left.

Example, starting in Place mode with r2c3 empty and its ring all open:
1. Tap r2c3, tap 4: r2c3 shows 4 and the ring hides.
2. Tap 4 again: nothing happens.
3. Tap 7: r2c3 shows 7. That is one undo step.
4. Switch to Cross Out: r2c3 stays selected. Tap 1: nothing happens, because the cell holds a digit.
5. Erase: the 7 goes and the ring shows again, exactly as before step 1.
6. Tap 1: candidate 1 of r2c3 is crossed by hand.

### 3.4 Sound

The click plays when the player places or replaces a digit and when the player crosses or restores a candidate, as brief section 8 says. It does not play for erase, undo, mode switches, selection, Auto Cross changes, or when nothing happens. With sound off it never plays.

Version 1.1 adds two more sounds and leaves the click rules exactly as they are (20.3):
- The group chime plays when a placement or replacement makes a row, column or box hold nine different digits when it did not before (20.2), unless that placement also finishes the puzzle. It plays right after the click, once, however many groups the placement completed. It is not played for erase, undo, crossing, restoring or Auto Cross changes. It also plays in lessons.
- The win fanfare plays once, at the placement that finishes the puzzle, in place of the group chime. The click for that placement still plays.
- With Sound off, none of the four sounds ever plays.

## 4. The candidate ring

### 4.1 Layout

Nine slots around the inside edge of the cell, center open. Each digit sits in the same slot in every cell. Bart picked layout A, reading rows, at Hard Stop 1: 1, 2, 3 and 4 across the top, 5 on the left and 6 on the right, 7, 8 and 9 across the bottom. The senior graphic designer owns the exact slot positions.

### 4.2 Candidate states

| State | Looks like | Set by |
| --- | --- | --- |
| Open | The digit, no X | Start of the puzzle, or Auto Cross reopening a slot it crossed |
| Crossed by hand | The digit on top of the hand X, with a thin outline | The player, in Cross Out mode |
| Restored by hand | Exactly like open | The player, in Cross Out mode |
| Crossed by Auto Cross | The digit with the Auto Cross X | Auto Cross (section 5) |

While the ring shows, a crossed digit always stays visible and readable (with Show candidates off the ring is hidden, 4.5). A digit crossed by hand is drawn on top of its X with a thin outline, so the digit reads clearly and the X still shows around it. Bart approved this at Hard Stop 1, and it replaces the brief's "X drawn over it". How the Auto Cross X differs from the hand X is in section 5.2. The senior graphic designer owns the exact drawing of both.

### 4.3 Rules

- At the start of a puzzle every slot of every empty cell is open.
- A Cross Out tap on digit d of the selected empty cell: open or restored by hand becomes crossed by hand. Crossed by hand or crossed by Auto Cross becomes restored by hand.
- The player can cross or restore any candidate: one that is ruled out, one that is not, the right answer, even all nine. The game never checks the ring.
- The player can place a digit whose candidate is crossed.
- Placing a digit hides the ring. The ring is kept underneath, and nothing the player does changes it while it is hidden.
- Erasing the digit shows the ring again. With Auto Cross off it is exactly as the player left it. With Auto Cross on, every hand mark is exactly as left and the Auto Cross marks match the board as it is now (section 5, example AC-8).

### 4.4 Worked example: Bart's example

Position B. Only these digits are on the board: r5c1 = 9 and r5c8 = 3 (row 5); r1c5 = 4 and r8c5 = 6 (column 5); r4c4 = 2, r4c6 = 4 and r6c6 = 3 (box 5). Cell X is r5c5. No digit repeats in any row, column or box.

- Row 5 rules out 9 and 3. Column 5 rules out 4 and 6. Box 5 rules out 2, 4 and 3.
- Together that is 2, 3, 4, 6 and 9. The 3 and the 4 are each ruled out twice, which changes nothing.
- The player selects X, switches to Cross Out and taps 2, 3, 4, 6 and 9. Those five show crossed by hand. 1, 5, 7 and 8 stay open. All nine digits are still visible.
- The player switches to Place and taps 8: X shows 8 and the ring hides. Erase: the ring comes back with 2, 3, 4, 6 and 9 crossed and 1, 5, 7 and 8 open.

This is acceptance test AT-14.

### 4.5 Show candidates

Bart, 2026-10-14. These are his rules; the designer decisions follow them.

- Settings has a switch, Show candidates, on by default. It is global, saved with the settings (section 14), and takes effect at once, including on a puzzle in progress. Like every setting, it is reached from the main menu and from the pause menu.
- Off, the play screen draws no candidate and no X in any empty cell, so each empty cell looks empty. The one exception is a hint's candidates to cross (below). Everything else looks exactly as it does with the switch on: givens and placed digits, the selected cell with its Place look, the peer and same digit highlights, conflicts, and the hint target and reason cells.
- Off also hides the mode toggle (Place and Cross Out). Place is the only mode, so every digit tap places, exactly as the Place mode row of 3.2 says. Erase and Undo work as usual.
- Turning it off while the puzzle in progress is in Cross Out switches that puzzle to Place, whether Settings was opened from the pause menu or from the main menu. Like any mode switch (3.3, 7.1), this keeps the selected cell, changes nothing on the board, is not an undo step and is saved (section 14). Turning Show candidates on again does not switch back: the toggle shows again with Place on.
- The ring is never cleared. Every mark of every cell stays as it is and is saved, whether the switch is on or off. Auto Cross, when it is on, keeps applying its rules out of sight (5.1). Turning Show candidates on shows every ring exactly as it is at that moment: the hand marks as the player left them, and the Auto Cross marks as Auto Cross has kept them, including changes it made while they were hidden.
- While candidates are hidden, the player cannot cross or restore anything, since Cross Out is out of reach. A hidden mark can change only through Auto Cross, or through Undo reversing an earlier cross or restore (decision below).
- Hints find the same step and cost the same, whether the switch is on or off (10.1, 10.3). When the step crosses candidates, each candidate it says to cross that still shows open (open or restored by hand) is drawn in its target cell, in its ring slot, in the hint cross look of 10.2. No other part of any ring shows. These candidates show only while the hint is on screen. A placement hint, a wrong digit hint and the fallback show no candidate.
- Turning the switch on or off while a hint is on screen keeps the hint, with no new charge. With it on, the hint shows as in 10.2; with it off, as above.
- The switch never changes the score, the timer, the stats, the undo history or completion. Turning it on or off is not an undo step and is never undone.
- Lessons always show the ring and the mode toggle, whatever the setting (15.4).

Decision: on the Settings screen the row's name is "Show candidates", and the line under its switch reads exactly: "Shows the candidate ring in empty cells. Off, every tap places a digit. Your marks stay."
- Reason: it follows the Auto Cross row: the setting's name on the switch, then one short line that says what it does and ends with a promise about the player's own work. It names the one thing that changes for the hands (taps only place) and promises that turning it off loses nothing.
- Example: a player who solves in their head turns it off, reads that their marks stay, and knows that turning it back on later brings the crosses they made earlier.

Decision: the Settings rows are, top to bottom: Sound, Show candidates, Light candidates (4.6), Auto Cross, Skin, Reset stats.
- Reason: Auto Cross acts on the ring, so the two switches that change how the ring shows (Show candidates, then Light candidates) sit right above it. Sound stays first, as before.
- Example: a player looking for Auto Cross sees Show candidates just above it and can tell the two apart from their lines.

Decision: the Auto Cross row stays usable while candidates are hidden, and it works exactly as in section 5.
- Reason: Auto Cross changes the marks the player sees when they turn candidates back on, so they may want to set it first. Greying it out would also hide a setting that is still saved and still applied.
- Example: SC-1 below.

Decision: Undo works the same while candidates are hidden. It reverses the latest step, a cross or restore included, and selects that step's cell (7.2). Only the selection shows the change; the mark itself shows when candidates are on again.
- Reason: undo reverses steps in order (7.2). Skipping cross steps while they are hidden would make the history depend on a display setting, and the same Undo press would mean different things with the switch on and off.
- Example: SC-2 below.

Decision: while candidates are hidden, a hint finds its step exactly as in 10.1, with the same text and the same cost. When the next step is an elimination, the hint shows that elimination, as Bart's rule says, even though the player cannot cross it on the hidden ring. The player keeps it in mind, or turns Show candidates on and crosses it.
- Reason: the hint stays a true logical step, the next thing the player can work out, and its text stays true. The other way, skipping eliminations silently and pointing at the next placement, would need placement texts that rest on crosses the player never saw ("every digit but 4 is ruled out here" would be false), so in practice it would say "This cell is 4", which is the fill-in hint Bart turned down at Hard Stop 1. It would also leave Bart's rule about showing the candidates to cross with nothing to do.
- Cost of this choice: a player who never crosses and asks again before anything changes gets the same step again, at full cost. That is already true with candidates showing (10.1, AT-47), and the hint stays on screen until the player closes it, so there is no need to buy it twice.
- Example: SC-3 below. A Medium player with candidates hidden pays 80 for "In this box, 7 can only go in one row. So cross 7 out in the rest of that row." and sees the 7s in that row highlighted. They keep in mind that 7 cannot go in those cells and carry on from there. Closing it and asking again before changing anything would cost another 80 and show the same step.

Decision: turning Show candidates on again leaves Place on. It does not bring back Cross Out.
- Reason: the switch to Place was a real mode switch, saved like any other. The mode toggle shows again, so Cross Out is one tap away.
- Example: in SC-1 the toggle comes back showing Place.

Worked examples. Each starts from Position B (4.4), with X = r5c5 and Y = r5c3, Show candidates on and Auto Cross off.

SC-1. Hidden marks and Auto Cross out of sight.
1. The player selects X, switches to Cross Out and crosses 2, 3, 4, 6 and 9 by hand, as in Bart's example.
2. Pause, Settings, Show candidates off, back, Resume. Every empty cell looks empty, X is still selected and shows the Place look, and the mode toggle is gone. The undo history has not grown.
3. The player taps 8: X shows 8 and the click plays. Erase: X looks empty again.
4. Pause, Settings, Auto Cross on, back, Resume. Nothing shows on the empty cells, but out of sight Auto Cross crosses every ruled out open candidate, for example 2, 3, 4 and 9 in r5c4. X's 2, 3, 4, 6 and 9 are crossed by hand, so they do not change (rule 3).
5. The player places 7 in r5c2. Out of sight, X's open 7 becomes crossed by Auto Cross.
6. Pause, Settings, Show candidates on, back, Resume. X shows 2, 3, 4, 6 and 9 crossed by hand, 7 crossed by Auto Cross, and 1, 5 and 8 open. The toggle shows again with Place on.

SC-2. Undo while hidden. In Cross Out the player crosses 1 in X, then selects Y and crosses 5 in Y. Show candidates off: the puzzle is in Place mode, no undo step added.
- Undo: Y is selected and its 5 is open again. Nothing else shows, since the rings are hidden.
- Undo: X is selected and its 1 is open again. Undo is now disabled.
- Show candidates on: every candidate of X and Y is open, and the mode is Place.

SC-3. A hint while hidden. Take the Pointing example of 10.2: the hint says to cross 7 in r5c4 to r5c9, r5c5 and r5c7 hold digits, the 7 is open in r5c4, r5c6 and r5c8 and crossed by hand in r5c9. With Show candidates off, the only small digits on the board are the 7s in r5c4, r5c6 and r5c8, in the hint cross look. r5c9 shows nothing. The hint text, the target and reason cells and the charge are the same as with the switch on. The player turns Show candidates on from the pause menu: every ring shows, the three 7s are highlighted, r5c9 shows its hand X, and the score is not charged again. If the player instead places a digit, the hint closes and the three 7s disappear.

### 4.6 Light candidates

Bart, 2026-12-02: "for the tiny numbers on the edges of the box, let's give the player an option to make them a light grey so while they are visible they are not as obstructing as they are now." The decisions below follow his rule.

- Settings has a switch, Light candidates, off by default. It is global, saved with the settings (section 14), and takes effect at once, including on a puzzle in progress and with a hint on screen. Like every setting, it is reached from the main menu and from the pause menu.
- On, the play screen draws every ring in light grey: the open candidates, the crossed candidates and the X or slash on them. The senior graphic designer sets the grey and the look (DESIGN_SYSTEM section 11).
- It changes only how the ring is drawn. Marks, Auto Cross, hints, undo, the score, the timer, stats, completion and saving are untouched. Turning it on or off is not an undo step, costs nothing and closes nothing.
- A hint's candidates to cross keep their full hint look (10.2), so they stand out from the light ring.
- Lessons always draw the ring at full strength, whatever the setting (15.4). The setting is kept as it is and applies again on the play screen.
- With Show candidates off there is no ring to lighten. The switch stays usable, and applies when the ring shows again.

Decision: the line under the switch reads exactly: "Draws the candidate ring in light grey, so the big digits stand out. Your marks stay."
- Reason: it follows the other two rows: what the switch does, then a promise that nothing the player made is lost. "Big digits" says why a player would want it.
- Example: a player finds the ring too busy, turns the switch on, and reads that the marks stay.

Decision: light does not mean unreadable. In the light ring the four states of 4.2 still differ by shape, not by grey alone: an open candidate is a plain digit, a hand cross is a digit with a drawn X, a restored candidate looks open, and an Auto Cross mark keeps its different shape from a hand X.
- Reason: 2.3 and 4.2 forbid telling states apart by color alone, and a lighter color makes that rule matter more.
- Example: Bart's example on Position B (4.4), light on. X = r5c5 shows 2, 3, 4, 6 and 9 with the hand cross and 1, 5, 7 and 8 plain, all in light grey. A placed 8 in the next cell is drawn as before, so it stands out from the ring.

Decision: the switch is off by default, so a player who never opens Settings sees the ring as it always looked.
- Reason: Bart asked for an option, not a new look for everyone.
- Example: a fresh install shows the full strength ring. After the player turns Light candidates on, kills the app and reopens it, the ring is still light.

Decision: a hint's candidates to cross stay at full strength even though the rest of the ring is light, and with Show candidates off they still show alone in the hint cross look (4.5).
- Reason: a hint says where to look. A hint chip drawn as grey as the ring would not be seen.
- Example: Light candidates on, the Pointing hint of 10.2 on screen. The 7s in r5c4, r5c6 and r5c8 show in the hint cross look at full strength. Every other candidate is light grey.

## 5. Auto Cross

### 5.1 The rule

- A setting, off by default, in Settings, which opens from the main menu and from the pause menu. It is global and takes effect at once, including on a puzzle in progress.
- While it is on, the game keeps these three rules true for every candidate of every cell that is not a given, including rings hidden under a placed digit:
  1. An open candidate that is ruled out becomes crossed by Auto Cross.
  2. A candidate crossed by Auto Cross that is no longer ruled out becomes open.
  3. Crossed by hand and restored by hand never change.
- It applies the rules when it is turned on, after every board change and after every undo.
- It only uses the digits on the board, right or wrong. It never uses the solution and never applies any technique beyond "ruled out".
- While it is off, nothing is crossed or reopened automatically. Turning it off changes nothing on the board: its Xs stay and keep their look.
- It works the same with Show candidates off. Its marks are then out of sight until the player turns Show candidates on again (4.5).
- Rule 3 is the brief's "never changes a candidate the player crossed or restored by hand". Rule 2 is the brief's "restores only the candidates it crossed itself that nothing else on the board still rules out".

### 5.2 Decisions

Decision: Auto Cross does not change the score.
- Reason: there are no leaderboards, so the only rival is the player's own record. Auto Cross does bookkeeping the player could do by hand, and the players who need it most (small screens, tired eyes) should not pay for it.
- Alternative: halve the time bonus for any puzzle where Auto Cross was ever on. That needs one more saved flag and one more rule to explain.
- Example: the Hard example in section 9.3 scores 595 whether Auto Cross was on, off, or switched during play.

Decision: an Auto Cross X looks different from a hand X. The difference must not rely on color alone, and both must meet the 3:1 contrast rule. The senior graphic designer designs how. Restored by hand looks exactly like open.
- Reason: the player can tell their own deductions from the game's bookkeeping. That matters when they turn Auto Cross off, or tap an Auto Cross X to restore it.
- Example: after AC-1 below, X shows 1 and 9 with the hand X and 2, 3 and 4 with the Auto Cross X.

Decision: Auto Cross changes are part of the undo step of the action that caused them. Turning Auto Cross on or off is not an undo step. See 5.4.

Decision: on the Settings screen, the line under the Auto Cross switch reads exactly: "Crosses out ring digits the board rules out. Your marks stay."
- Reason: it says what rules 1 and 2 of 5.1 do, and promises rule 3, so a player can turn it on mid-puzzle without worrying about their own work. "Ring" and "rule out" are words the lessons teach.
- Example: in AC-1 the player turns it on with 1 and 9 crossed by hand and 6 restored by hand in X. All three stay exactly as they were.

### 5.3 Worked examples

Start from Position B (section 4.4) with Auto Cross off. X = r5c5, Y = r5c3, Z = r1c2. Each example continues from the one before, except AC-8.

AC-1. Turning it on mid-puzzle with hand marks. In X the player crosses 9 and 1 by hand, then crosses 6 and restores it. Then the player turns Auto Cross on.
- X: 1 and 9 stay crossed by hand. 1 is not even ruled out; that was the player's call. 2, 3 and 4 become crossed by Auto Cross. 6 stays open because it was restored by hand, even though r8c5 rules it out. 5, 7 and 8 stay open.
- Every other empty cell gets its ruled-out candidates crossed by Auto Cross. For example r5c4 gets 2, 3, 4 and 9.

AC-2. Placing a digit. The player places 7 in r5c2.
- Every open 7 in row 5, column 2 and box 4 becomes crossed by Auto Cross, including in X, Y and Z.
- No hand mark changes. The placement and all of these crosses are one undo step.

AC-3. Replacing a digit. The player replaces the 7 in r5c2 with 8.
- No 7 is left on the board, so the 7s Auto Cross crossed in X, Y and Z become open.
- 8 is now ruled out in X, Y and Z, so their open 8s become crossed by Auto Cross.
- All of this is one undo step.

AC-4. Erasing while another digit still rules the candidate out. The player places 8 in r2c5. That is in column 5, so it also rules out 8 in X. Then the player erases the 8 in r5c2.
- X: 8 stays crossed by Auto Cross, because r2c5 still rules it out.
- Y and Z: 8 becomes open, because nothing else rules it out there.

AC-5. A candidate restored by hand. X's 2 is crossed by Auto Cross, because r4c4 rules it out. The player taps 2 in Cross Out mode, so it becomes restored by hand and shows open. Then the player places 2 in r5c9, which rules it out a second time.
- X: 2 stays open. Auto Cross never crosses it again. Only the player can, with another tap.

AC-6. A candidate crossed by hand. X's 5 is open. The player crosses it by hand, then places 5 in r9c5 and erases it again.
- X: 5 stays crossed by hand the whole time. Auto Cross does not reopen it after the erase.

AC-7. Turning it off and on again. The player turns Auto Cross off. Nothing on the board changes, and the Auto Cross Xs keep their look. Then the player erases the 8 in r2c5.
- X: 8 stays crossed by Auto Cross, because nothing reopens candidates while Auto Cross is off.
- The player turns Auto Cross on again. No 8 is left on the board, so X's 8 becomes open. X's 2 (restored by hand) and 5 (crossed by hand) do not change.

AC-8. A ring hidden under a digit. Start again from Position B, with Auto Cross on from the start, so X shows 2, 3, 4, 6 and 9 crossed by Auto Cross. The player crosses 1 by hand, places 5 in X, places 7 in r5c2, then erases the 5 in X.
- X's ring: 1 crossed by hand, exactly as left. 2, 3, 4, 6 and 9 crossed by Auto Cross, as before. 7 now crossed by Auto Cross, because r5c2 holds 7. 5 and 8 open.
- The same steps with Auto Cross off throughout: the ring comes back exactly as left, with 1 crossed by hand and every other digit open, 7 included.

Wrong digits. Auto Cross trusts every digit. A wrong 7 crosses the 7s around it, possibly the right one too. Erasing it reopens them unless another digit still rules them out.

### 5.4 Auto Cross and undo

- An undo step records the digit change and every candidate the action changed, including Auto Cross changes.
- Undo puts all of them back exactly, even if Auto Cross was turned off since. Then, if Auto Cross is on, rules 1 and 2 run again.
- Turning Auto Cross on or off is not an undo step and is never undone. The crosses made by turning it on belong to no undo step.

Examples, each starting from Position B:
- U-1. Auto Cross on. Place 7 in r5c2, so the 7s in X, Y and Z are crossed by Auto Cross. One undo: r5c2 is empty and those 7s are open again.
- U-2. Auto Cross on. Place 7 in r5c2. Turn Auto Cross off. Undo: r5c2 is empty and the 7s in X, Y and Z are open again, because undo reverses everything that placement did.
- U-3. Auto Cross off. Place 7 in r5c2. Turn Auto Cross on, so the 7s in X, Y and Z are crossed by Auto Cross. Undo: r5c2 is empty, then Auto Cross runs and those 7s become open.
- U-4. Auto Cross off. Place 7 in r5c2. Turn Auto Cross on, then off. Undo: r5c2 is empty, but the 7s in X, Y and Z stay crossed by Auto Cross. Turning it on made them, not the placement, and Auto Cross is off now. Turning it on again opens them.
- U-5. Auto Cross on. X's 2 is crossed by Auto Cross. The player taps it, so it is restored by hand. Undo: X's 2 is crossed by Auto Cross again.

## 6. Mistakes

Decision (approved by Bart at Hard Stop 1): show conflicts only.

### 6.1 What the player sees

- A conflict is two or more cells in one row, column or box holding the same digit. Every one of those cells shows the conflict state, givens included.
- Placing a clashing digit is allowed. The conflict shows at once and clears as soon as the clash is gone, by erase, replace or undo.
- During play the game never compares a digit with the solution (hints aside, section 10). A wrong digit that clashes with nothing looks like any other placed digit.
- Conflicts never cost points.
- Example: r1c3 holds a given 5. The player places 5 in r1c8, and both show the conflict state. The player also places 5 in r2c2. It clashes with r1c3 in box 1, so r1c3, r1c8 and r2c2 all show it. Erasing r1c8 clears r1c8 only. r1c3 and r2c2 still clash.

### 6.2 Why

| Option | For | Against |
| --- | --- | --- |
| No checking until full | Purest. The player owns every step. | A full wrong board gives no clue where the error is. One early slip can waste a long puzzle. |
| Conflicts only (chosen) | Catches typos and clashes the player could have seen. Never reveals the solution. Fits a game about ruling things out. | A wrong digit that clashes with nothing can stay hidden for a long time. |
| Check against the solution | Kindest to beginners | Invites trying digits until one is not marked. Gives answers away for free. Needs a penalty to stay fair. |

### 6.3 A full board that is wrong

- Every puzzle has exactly one solution, so a full board with no conflict is always that solution. A full wrong board therefore always shows at least one conflict.
- When a placement fills the last empty cell and a conflict exists: the puzzle does not complete, the timer keeps running, and a short message says "The board is full, but some digits clash. Fix the marked cells." The message closes at the player's next action.
- The puzzle completes the moment the board is full with no conflict (section 12).

## 7. Undo

### 7.1 What one undo step is

One of these player actions, together with every Auto Cross change it caused (section 5.4):
- placing a digit in an empty cell
- replacing a digit
- erasing a digit
- crossing a candidate
- restoring a candidate

Not undo steps: selecting a cell, switching modes (including the switch to Place when Show candidates is turned off, 4.5), taps where nothing happens, buying a hint, turning Auto Cross or Show candidates on or off, pausing.

### 7.2 Behavior

- Undo reverses the latest step exactly. Pressing it again goes further back, all the way to the start of the puzzle. There is no limit and no redo.
- Undo selects the cell whose action it reverses, so the player sees what changed. It never changes the mode.
- Undo closes a hint that is on screen. It never refunds a hint and never changes the timer.
- The Undo button is disabled when there is nothing to undo.
- Only a placement or a replacement can complete a puzzle. Undo cannot, because every full board without a clash completed the moment it was reached.

Example across mode switches, with empty cells E, F and G. Place mode: place 5 in E. Switch to Cross Out: cross 2 in F. Switch to Place: place 7 in G. Then:
- Undo: G is empty and selected. Mode stays Place.
- Undo: F's 2 is open and F is selected. Mode stays Place.
- Undo: E is empty and selected. Undo is now disabled.

### 7.3 Undo after closing the app

Decision: undo history survives closing the app. It is saved with the puzzle in progress and deleted when the puzzle is completed or abandoned.
- Reason: Android can close the app at any time, for a phone call or low memory. Losing undo after an interruption the player did not choose would feel like a bug. The history is small.
- Example: the player places 5 in E and crosses 2 in F, then a phone call pushes the game out and Android closes it. The player reopens the app and taps PLAY on the title screen. Undo restores F's 2, then empties E.

## 8. Timer and pause

- The timer starts at 0:00 when a new puzzle's board first appears. Time spent generating the puzzle is not counted.
- It runs only while the puzzle screen is showing with nothing over the board. The hint panel and the full board message do not stop it.
- It pauses while the pause menu is open (including Settings and About opened from it, and About opened from that Settings; 15.7), while the app is in the background or has lost focus, while the window is too small (8.1), and while the player is on any other screen (title, Info, About, main menu, lessons, Scores, Daily) with a puzzle in progress.
- When the app comes back from the background during a puzzle, the pause menu is showing. The timer resumes when the player taps Resume. The coffee cup in the band pauses the same way before it opens the browser (15.7). If the player left from Settings or About opened from the pause menu, that screen shows as left, over the still paused puzzle.
- Android Back on the puzzle screen opens the pause menu. Back in the pause menu resumes, except while the window is too small (8.1).
- It stops for good at completion.
- It counts whole seconds, shown as m:ss, or h:mm:ss from one hour. The final time t is the whole seconds at completion.
- It is saved with the puzzle. After a restart it continues from the saved value. Time while the app is closed never counts.

Decision: the pause menu covers the board.
- Reason: paused time should not be thinking time.
- Example: at 4:12 the player opens the pause menu, studies nothing because the board is hidden, and resumes at 4:12.

### 8.1 A window that is too small

Decision: when the window is too small for a readable board, the game shows a message instead of squeezing the board. DESIGN_SYSTEM 4.11 gives the exact test: the window's content box is under 264 dp tall, or the largest board it allows, stacked or side by side, is under 240 dp. The message reads exactly:

"This window is too small. Make it bigger to play."

- Reason: a board under 240 dp has candidates too small to read or tap. A short message that says what to do is better than a board nobody can use. The wording is plain, names the problem and the fix, and fits every screen, not only the play screen.
- Windows that are too small on the Fold5 (DESIGN_SYSTEM 4.11 table): the top or bottom half of the cover screen (344 by 430 dp), the inner screen one third wide (230 by 829 dp), and the inner screen's bottom third (690 by 276 dp).

Rules:
- The message covers every screen, full screen, and takes every tap. Nothing on it can be tapped, and a tap on it changes nothing underneath and plays no sound.
- On the play screen, the moment the window becomes too small: the timer stops and the pause menu opens under the message, exactly as when the app loses focus (section 8). The puzzle is saved, as on focus loss.
- Nothing is lost. Every digit, every ring mark, the selection, the mode, a hint on screen, the score, the undo history and the timer's value stay as they were. On other screens the state underneath stays too: a lesson stays on its step, a dialog stays open with nothing chosen, Settings keeps what was set.
- When the window grows back to stacked or side by side, the message goes and the screen underneath shows as it was left. On the play screen that is the pause menu (or Settings or About, if the player had opened it from the pause menu before the window shrank), so the puzzle comes back paused. The timer runs again only when the player taps Resume.
- A puzzle that is being made when the window becomes too small opens paused, with the timer at 0:00, as when the app loses focus while a puzzle is made. Its level's Started goes up when its board first appears, under the pause menu, as usual (section 13).
- Android Back while the message shows: in the pause menu it does nothing. Everywhere else it does what it does on the screen underneath.
- Reason for the Back rule: Back in the pause menu resumes play. Under the message that would start the clock on a board the player cannot see, and the player would come back to a running timer instead of the pause menu.
- The message and the arrangement are never saved. They come from the window each time the game lays out.

Example: a Medium puzzle at 6:20 on the full cover screen. The player opens split screen with the game in the top half of the cover screen (344 by 430 dp). The message shows and the timer stops at 6:20. The player taps the message three times and presses Back: nothing changes. Two minutes later the player drags the divider down until the game has the whole cover screen again. The message is gone, the pause menu is showing at 6:20, and after Resume the timer runs on from 6:20 with the board exactly as it was.

## 9. Score

Decision (approved by Bart at Hard Stop 1): the score is the level's points minus hint costs, shown live in the HUD, plus a time bonus added at completion.

### 9.1 Numbers

| Level | Points B | Par time P | Hint cost H (B divided by 5) |
| --- | --- | --- | --- |
| Beginner | 100 | 8:00 (480 s) | 20 |
| Easy | 200 | 12:00 (720 s) | 40 |
| Medium | 400 | 20:00 (1200 s) | 80 |
| Hard | 700 | 30:00 (1800 s) | 140 |
| Expert | 1000 | 45:00 (2700 s) | 200 |

The par times are a first guess. Phase 4 play should tune them.

### 9.2 Formula

- During play the HUD shows S = B minus H times n, where n is the number of hints bought. S does not change with time.
- S never goes below zero, because a hint can only be bought when S is at least H (section 10).
- At completion, with final time t in whole seconds, the time bonus is T = floor(B times (P minus t) divided by P) when t is less than P, and 0 otherwise.
- The final score is F = S + T. It becomes final at completion and never changes after that. An abandoned puzzle has no final score.
- Conflicts never cost points. Auto Cross never changes the score.

### 9.3 Worked examples

| Puzzle | Time | Hints | S | T | Final F |
| --- | --- | --- | --- | --- | --- |
| Easy | 9:00 (540 s) | 1 | 200 minus 40 = 160 | floor(200 times 180 / 720) = 50 | 210 |
| Medium | 25:00 (1500 s) | 0 | 400 | over par, 0 | 400 |
| Medium | 15:00 (900 s) | 1 | 400 minus 80 = 320 | floor(400 times 300 / 1200) = 100 | 420 |
| Hard | 22:30 (1350 s) | 2 | 700 minus 280 = 420 | floor(700 times 450 / 1800) = 175 | 595 |
| Beginner | 7:00 (420 s) | 5 | 100 minus 100 = 0 | floor(100 times 60 / 480) = floor(12.5) = 12 | 12 |

### 9.4 Why

- Level points reward harder puzzles.
- The HUD score only moves when the player buys a hint, so it reads as a hint budget and adds no clock pressure to a calm game.
- The time bonus rewards speed without ever eating into the hint budget.
- Alternatives: a score that counts down with time adds pressure, and a slow player, who needs hints most, runs out of points for them. Level points only is simplest, but then time does not matter at all.

## 10. Hints

Decision (approved by Bart at Hard Stop 1): a hint never changes the board. It points out a wrong digit if there is one; otherwise it shows the next logical step.

### 10.1 What a hint finds

When the player taps Hint:
1. Wrong digit. If any placed digit differs from the solution, the hint marks the first such cell in reading order as the target and says "This {d} is not right. Erase it and look again."
2. Next step. Otherwise every digit on the board is correct. The technique solver (section 11) starts from those digits with its own candidates and works step by step in its fixed order. The hint is the first step that changes something the player has not done yet:
   - a placement, which is always new because the cell is empty, or
   - an elimination where at least one candidate it removes still shows open (or restored by hand) on the player's ring.
   Steps whose eliminations are all crossed on the ring already are applied silently, and the search goes on.
3. Fallback. If the solver finds no step, which should never happen for a graded puzzle, the hint marks the first empty cell in reading order and says "This cell is {d}."

The solver reads the ring only for the "already done" check in step 2. Wrong crosses on the ring never mislead a hint.

### 10.2 What the player sees

- Target cells: the cell to fill, or the cells where a candidate should be crossed and still shows open. Reason cells: the cells that make the pattern (table below).
- One or two plain sentences, the technique name, and for Beginner and Easy techniques the lesson title, for example "Lesson: Hidden single".
- The hint never changes the board, the selection or the mode. It is not an undo step.
- It stays on screen until the player closes it, places, replaces or erases a digit, or uses undo. Crossing and restoring do not close it, so the player can carry out an elimination.
- While a hint is on screen the Hint button is disabled. A hint that was closed and asked for again costs again.
- A hint on screen is saved with the puzzle and shows again on resume, with no new charge.

Candidates to cross (Bart, Hard Stop 2):
- When the step crosses candidates, the board also highlights, in each target cell, every candidate the step says to cross that still shows open (open or restored by hand). For a hidden pair or triple these are the other digits in the target cells.
- A candidate the step crosses that is already crossed, by hand or by Auto Cross, is drawn as usual.
- The highlight follows the ring while the hint is on screen: crossing a highlighted candidate removes its highlight, and restoring it brings the highlight back.
- A placement step, a wrong digit hint and the fallback highlight no candidate.
- The highlight goes away when the hint closes, and shows again with the hint on resume.
- With Show candidates off, the highlighted candidates are the only part of any ring that shows, and only while the hint is on screen (4.5, example SC-3).
- The senior graphic designer decides the look.
- Example: a Pointing hint says to cross 7 in row 5 outside box 4, that is r5c4 to r5c9. r5c5 and r5c7 hold other digits. The 7 is open in r5c4, r5c6 and r5c8, and the player crossed it by hand in r5c9. The targets are r5c4, r5c6 and r5c8, and the 7 is highlighted in each. r5c9 shows its hand X as usual. The player crosses 7 in r5c4: that highlight goes, the hint stays, and 7 stays highlighted in r5c6 and r5c8.

In the texts below, {group} is "row", "column" or "box", and the reason or target cells show which one.

| Technique | Reason cells | Target cells | Text |
| --- | --- | --- | --- |
| Wrong digit | None | The wrong cell | This {d} is not right. Erase it and look again. |
| Last empty cell | The other cells of the group | The empty cell | This {group} has one empty cell left. It must be {d}. |
| Hidden single | The cells holding {d} that rule out the group's other empty cells | The cell | In this {group}, {d} fits in only one cell. It goes here. |
| Naked single | None | The cell | Every digit but {d} is ruled out here, so this cell is {d}. |
| Pointing | The box cells where {d} can go | Cells to cross | In this box, {d} can only go in one {row or column}. So cross {d} out in the rest of that {row or column}. |
| Claiming | The row or column cells where {d} can go | Cells to cross | In this {row or column}, {d} can only go in one box. So cross {d} out in the rest of that box. |
| Naked pair | The two cells | Cells to cross | These two cells can only hold {a} and {b}. So cross {a} and {b} out in the rest of this {group}. |
| Hidden pair | None | The two cells | In this {group}, {a} and {b} can only go in these two cells. So cross out every other digit in them. |
| Naked triple | The three cells | Cells to cross | These three cells can only hold {a}, {b} and {c}. So cross those digits out in the rest of this {group}. |
| Hidden triple | None | The three cells | In this {group}, {a}, {b} and {c} can only go in these three cells. So cross out every other digit in them. |
| X-Wing | The four cells | Cells to cross | In these two rows, {d} can only go in the same two columns. So cross {d} out in the rest of those columns. (Swap rows and columns as needed.) |
| Y-Wing | The pivot and two wings | Cells to cross | The middle cell is {x} or {y}, so one of the other two marked cells must be {z}. Cross {z} out in cells that see both. |
| Swordfish | The pattern cells | Cells to cross | In these three rows, {d} can only go in the same three columns. So cross {d} out in the rest of those columns. (Swap rows and columns as needed.) |
| XYZ-Wing | The pivot and two wings | Cells to cross | One of these three cells must be {z}. So cross {z} out in cells that see all three. |

### 10.3 Cost

Decision: the cost is scaled to the level: one fifth of the level's points (table in 9.1).
- Reason: five hints use up the points at any level, so a hint costs the same share of the reward everywhere. A flat cost of 50 would buy 20 hints on Expert and only 2 on Beginner, the opposite of where help is needed.
- Easy example: the HUD shows 200. One hint costs 40, and the HUD shows 160.
- Medium example: the HUD shows 400. Two hints cost 160, and the HUD shows 240.
- Hard example: the HUD shows 700. One hint costs 140, and the HUD shows 560.

### 10.4 When the Hint button is disabled

- When the score is below the hint cost. The score only changes by whole hints, so this happens exactly when the score is 0, after five hints.
- While a hint is on screen.
- When the puzzle is complete. Lessons have no Hint button.

A disabled Hint button looks disabled. Tapping it does nothing: no charge, no hint, no sound. The score stays where it is.

### 10.5 Alternatives

- Fill in one correct digit: one tap, but it teaches nothing and skips the reasoning the game is built around.
- Show the step and also apply it: saves taps, but the player watches instead of doing.

## 11. Levels and techniques

### 11.1 Grading

- The technique solver starts from the givens. Its candidates for an empty cell are the digits not ruled out, minus any it has eliminated. It never reads the player's ring.
- It repeats: try each technique in the order of 11.3, apply the first step found, then start again from the first technique.
- A step is one placement, or one pattern with all the eliminations it allows. An elimination step only counts if it removes at least one candidate.
- A placement fills the cell and removes that digit from its peers' candidates.
- If the solver fills the board, the puzzle's level is the level that introduces the hardest technique it used. If it gets stuck, the puzzle has no level and is never offered.
- The number of givens is never part of grading.
- The search order is fixed, so the same board always gives the same steps and the same hint. Default order: groups as boxes 1 to 9, then rows 1 to 9, then columns 1 to 9; cells in reading order; digits 1 to 9; for X-Wing and Swordfish, rows before columns. The puzzle engine developer may refine the order inside a technique but must keep it fixed and documented.

### 11.2 Levels

| Level | Needs at least one of | Also allows | Lessons |
| --- | --- | --- | --- |
| Beginner | Hidden single | Last empty cell | Lesson: Last empty cell; Lesson: Hidden single |
| Easy | Naked single | All Beginner techniques | Lesson: Naked single, plus the Beginner lessons |
| Medium | Pointing, Claiming, Naked pair | All Easy techniques | None in v1 |
| Hard | Hidden pair, Naked triple, Hidden triple, X-Wing, Y-Wing | All Medium techniques | None in v1 |
| Expert | Swordfish, XYZ-Wing | All Hard techniques | None in v1 |

A puzzle at a level uses at least one technique from "Needs at least one of", and nothing from a higher level. Last empty cell is allowed everywhere and needed nowhere. All five levels are open from the start.

Decision: five levels, named Beginner, Easy, Medium, Hard and Expert.
- Reason: Beginner and Easy split the three singles, so a new player gets two gentle steps, each backed by lessons. Medium, Hard and Expert follow the usual order of human techniques. Five keeps each step noticeable without thin levels.
- Example: a puzzle the solver finishes with hidden singles only is Beginner. If it ever needs a naked single, it is Easy. If it ever needs pointing, it is Medium.

Decision: hidden single is a Beginner technique and naked single an Easy one.
- Reason: a hidden single is found by scanning one box for one digit, with no notes. It is the classic first technique. A naked single needs every digit checked for one cell, which is where the candidate ring earns its place, so it marks the step up to Easy.
- Example: see techniques 2 and 3 below.

Decision: no lessons for Medium and harder techniques in v1. Bart confirmed this at Hard Stop 1: v1 ships lessons 1 to 5 only, and the Medium lessons that docs/LESSONS.md section 5 suggests are not in v1.
- Reason: lessons are for beginners, the brief requires only the techniques of the two easiest levels, and the hint explains each harder technique in place when the player meets it. Lessons for the Medium techniques are a good candidate for a later version.
- Example: a Medium player who asks for a hint on a pointing step sees "In this box, 7 can only go in one row. So cross 7 out in the rest of that row." with the technique name Pointing and no lesson title.

The lesson titles above are the ones LESSONS.md must use, so hints and levels can name them.

### 11.3 Techniques

In order from easiest. "Candidate" here means the solver's candidate. Every example board below was checked by hand: no digit repeats in any row, column or box.

1. **Last empty cell** (Beginner)
   - Pattern: a group with exactly one empty cell.
   - Conclusion: place the one digit the group is missing.
   - Example: row 3 holds 1, 2, 3, 4, 5, 6, 8 and 9, and r3c7 is empty. r3c7 is 7.
2. **Hidden single** (Beginner)
   - Pattern: a group and a digit d not yet in it, where exactly one empty cell of the group has d as a candidate.
   - Conclusion: place d in that cell.
   - Example: 5s at r1c7, r2c5, r4c1 and r7c2, and box 1 empty. Rows 1 and 2 rule out 5 in the top two rows of box 1. Columns 1 and 2 rule out r3c1 and r3c2. Only r3c3 is left, so r3c3 is 5.
3. **Naked single** (Easy)
   - Pattern: an empty cell with exactly one candidate.
   - Conclusion: place that digit.
   - Example: Position B plus r5c9 = 1, r2c5 = 5 and r9c5 = 7. X (r5c5) has 1, 2, 3, 4, 5, 6, 7 and 9 ruled out, so X is 8.
4. **Pointing** (Medium)
   - Pattern: in a box, every cell with candidate d lies in one row (or one column), and d is still a candidate in that row (column) outside the box.
   - Conclusion: remove d from those cells outside the box.
   - Example: box 4 holds 1, 2 and 3 in r4c1 to r4c3 and 4, 5 and 6 in r6c1 to r6c3. Its 7 must go in r5c1, r5c2 or r5c3, all in row 5. So 7 is removed from r5c4 to r5c9.
5. **Claiming** (Medium)
   - Pattern: in a row (or column), every cell with candidate d lies in one box, and d is still a candidate in that box outside the row (column).
   - Conclusion: remove d from those cells of the box.
   - Example: row 1 holds 1, 2, 4, 5, 6 and 7 in r1c4 to r1c9. Its 3 must go in r1c1, r1c2 or r1c3, all in box 1. So 3 is removed from rows 2 and 3 of box 1.
6. **Naked pair** (Medium)
   - Pattern: two empty cells in one group whose candidates are exactly the same two digits a and b.
   - Conclusion: remove a and b from every other cell of every group both cells share.
   - Example: r9c1 and r9c2 both have only 2 and 9. Remove 2 and 9 from the rest of row 9 and the rest of box 7.
7. **Hidden pair** (Hard)
   - Pattern: in one group, two digits a and b, neither yet in the group, that are candidates in exactly the same two cells of the group and in no other cell of it.
   - Conclusion: remove every other candidate from those two cells.
   - Example: in column 4, 1 and 8 appear only in r2c4 (1, 3, 8) and r7c4 (1, 5, 8, 9). Remove 3 from r2c4, and 5 and 9 from r7c4.
8. **Naked triple** (Hard)
   - Pattern: three empty cells in one group whose candidates together are exactly three digits a, b and c. Each cell has two or three of them.
   - Conclusion: remove a, b and c from every other cell of every group all three cells share.
   - Example: in row 2, r2c1 has 4 and 6, r2c5 has 6 and 9, r2c8 has 4 and 9. Remove 4, 6 and 9 from the rest of row 2.
9. **Hidden triple** (Hard)
   - Pattern: in one group, three digits a, b and c, none yet in the group, whose candidate cells in the group are exactly three cells together.
   - Conclusion: remove every other candidate from those three cells.
   - Example: in box 9, 2, 5 and 7 appear only in r7c7 (2, 5, 6), r8c9 (1, 5, 7) and r9c8 (2, 4, 7). Remove 6 from r7c7, 1 from r8c9 and 4 from r9c8.
10. **X-Wing** (Hard)
    - Pattern: a digit d and two rows in which d is a candidate in exactly two cells each, and those four cells lie in the same two columns. Or the same with rows and columns swapped.
    - Conclusion: remove d from every other cell of those two columns (or rows).
    - Why it works: each row's d is in one of the two columns, and the two rows cannot use the same column, so both columns get their d from these two rows.
    - Example: in rows 2 and 7, 4 is a candidate only in r2c3, r2c8, r7c3 and r7c8. Remove 4 from the rest of columns 3 and 8.
11. **Y-Wing** (Hard)
    - Pattern: a pivot cell with exactly two candidates x and y. Two wing cells that each share a group with the pivot: one with exactly x and z, the other with exactly y and z, where z is a third digit.
    - Conclusion: remove z from every cell, other than the wings, that shares a group with both wings.
    - Why it works: if the pivot is x, the first wing is z. If the pivot is y, the second wing is z.
    - Example: pivot r5c5 (2, 7), wings r5c1 (2, 5) and r2c5 (5, 7). Only r2c1 sees both wings, through column 1 and row 2. Remove 5 from r2c1.
12. **Swordfish** (Expert)
    - Pattern: a digit d and three rows in which d is a candidate in two or three cells each, and all those cells lie in the same three columns. Or the same with rows and columns swapped.
    - Conclusion: remove d from every other cell of those three columns (or rows).
    - Example: in rows 1, 4 and 8, 6 is a candidate only in r1c2, r1c9, r4c2, r4c5, r8c5 and r8c9, which are columns 2, 5 and 9. Remove 6 from the rest of columns 2, 5 and 9.
13. **XYZ-Wing** (Expert)
    - Pattern: a pivot cell with exactly three candidates x, y and z. Two wing cells that each share a group with the pivot: one with exactly x and z, the other with exactly y and z.
    - Conclusion: remove z from every cell, other than these three, that shares a group with the pivot and with both wings.
    - Why it works: whatever the pivot is, the pivot or one of the wings is z.
    - Example: pivot r5c5 (2, 5, 7), wings r5c4 (2, 5) and r2c5 (5, 7). Only r4c5 and r6c5 see all three. Remove 5 from both.

### 11.4 Number of givens

Decision (Bart, Hard Stop 2): a generated Beginner puzzle has at least 36 givens and a generated Easy puzzle at least 32. Medium, Hard and Expert have no floor.
- Reason: more digits make the two easiest levels look gentler, without changing what the player needs to know.
- How: the generator stops removing givens once the puzzle is down to its level's floor. Everything else stays: the puzzle has exactly one solution and grades at exactly its level (11.1, 11.2), so a Beginner puzzle still needs a hidden single and an Easy puzzle still needs a naked single. An attempt that misses its level is dropped and the next one starts, as before.
- The number of givens is still never part of grading. The floor only limits how far removal goes.
- No symmetric pattern of givens in v1.
- Lesson boards are hand made (docs/LESSONS.md) and have no floor.
- Why these numbers: today every level averages about 25 givens (docs/GENERATION_TIMING.md). 36 and 32 give clear steps of about 4 and 7 givens above the harder levels. With 45 empty cells, last empty cell alone almost never finishes a board, so nearly every Beginner attempt still needs a hidden single and Beginner keeps its hit rate of about 100%. More givens leave more hidden singles, so fewer Easy attempts need a naked single and Easy's hit rate (46% today) will fall. At about 25 ms per attempt on the laptop, even 1 hit in 10 means about a quarter second per puzzle, well inside the Beginner to Hard waits Bart accepted.
- Example: a Beginner attempt removes givens in random order until 36 are left and stops. The solver finishes it with last empty cells and hidden singles, using at least one hidden single, so it is kept. An Easy attempt stops at 32 givens; if the solver finishes it without ever needing a naked single, it grades Beginner, so it is dropped.

## 12. Completion

- The puzzle completes the moment a placement or replacement leaves every cell filled with no conflict.
- At that moment, in this order: the win fanfare plays with the placement's click (20.3); the timer stops; the board locks (no input, Undo and Hint disabled, any hint closes); the final score is computed (section 9); the New best labels are decided (12.1); stats update (section 13); the score goes on the scoreboard and its place is decided (17); for a daily puzzle the daily log and the streak update (18); the trophies are checked (19.3); everything is saved; the saved puzzle and its undo history are deleted; the completion screen shows (21.4) and throws its confetti once (20.4).
- The completion screen shows the level, the final time, the final score with its parts (points after hints, time bonus, total), the number of hints used, any New best label (12.1), and the lines and stickers of 21.4: the Top 10 place, the daily lines for a daily puzzle and a sticker for each new trophy. Buttons: Play again (a new ordinary puzzle at the same level, with no dialog, since nothing is in progress) and Menu, then under them the small Buy me a coffee button (Bart, 2026-10-22; 15.7).
- Example: the Hard example in 9.3 shows "Hard, 22:30, points 420, time bonus 175, score 595, 2 hints", plus any label 12.1 gives it, and, if it made the board, "Top 10 place".

### 12.1 New best labels

Rule, approved by Bart at Hard Stop 1:
- "New best time" shows when the final time t, in whole seconds, is lower than the level's best time.
- "New best score" shows when the final score F is higher than the level's best score.
- The best time and best score here are the level's stats as they stood just before this completion updated them (section 13). The labels read only these two stats, which the game already keeps. They add no stat and no saved data.
- Each label is checked on its own, so a result shows neither, one or both. Each label shows with the value it names. The senior graphic designer decides the look.

Decision: a tie is not a new best. A final time equal to the level's best time shows no "New best time", and a final score equal to its best score shows no "New best score".
- Reason: Bart's rule says the result must beat the previous best. A tie leaves the best unchanged, so a label always matches a change the player can see on the stats screen.
- Example: rows 3 and 6 of the table below.

Decision: the first completion of a level shows no label. That includes the first completion after Reset Stats, because Reset Stats clears the bests.
- Reason: with no previous best there is nothing to beat. A label on every first try would carry no news and would soon mean nothing. The stats screen still shows the result as the level's best.
- Example: row 1 of the table below.

Example: Easy (points 200, par 720 s, hint cost 40), starting with no Easy completions. Each row is one completed Easy puzzle, in order. Rows 1 and 2 are the stats example of section 13.

| # | Time | Hints | Score, S + T = F | Best time and best score before | Labels |
| --- | --- | --- | --- | --- | --- |
| 1 | 5:00 (300 s) | 1 | 160 + 116 = 276 | None yet | None: first completion |
| 2 | 6:41 (401 s) | 2 | 120 + 88 = 208 | 5:00, 276 | None |
| 3 | 5:00 (300 s) | 0 | 200 + 116 = 316 | 5:00, 276 | New best score. The time ties, so no New best time. |
| 4 | 4:50 (290 s) | 3 | 80 + 119 = 199 | 5:00, 316 | New best time |
| 5 | 4:00 (240 s) | 0 | 200 + 133 = 333 | 4:50, 316 | New best time and New best score |
| 6 | 4:01 (241 s) | 0 | 200 + 133 = 333 | 4:00, 333 | None: the score ties and the time is slower |

After row 6, if the player resets stats, the next Easy completion shows no label, whatever its time and score.

This is acceptance test AT-67.

## 13. Stats

Decision: the stats are exactly the brief's list, with no additions. The New best labels on the completion screen (12.1) only read the best time and best score kept here.
- Reason: the brief's list answers "how am I doing" per level without clutter.
- Example: after the two Easy completions of the average example below, the Easy row reads: started 2, completed 2, best time 5:00, average time 5:51, best score 276.

### 13.1 Definitions

| Stat | Definition | Empty value |
| --- | --- | --- |
| Started (per level) | Puzzles of this level whose board appeared. Includes abandoned and in-progress puzzles. | 0 |
| Completed (per level) | Puzzles of this level completed | 0 |
| Best time (per level) | Lowest final time among completed puzzles of this level | Shown as "-" until the first completion |
| Average time (per level) | Sum of the final times of completed puzzles divided by Completed, rounded to the nearest second, halves rounded up | Shown as "-" until the first completion |
| Best score (per level) | Highest final score among completed puzzles of this level. 0 is a valid best. | Shown as "-" until the first completion |
| Lessons completed (overall) | Number of different lessons finished at least once, shown as "N of M" where M is the number of lessons, 5 in v1 | 0 of M |

Stored per level: started, completed, best time, total time of completed puzzles, best score. Times show as m:ss, or h:mm:ss from one hour. All stats stay on the device.

### 13.2 When they change

| Event | Change |
| --- | --- |
| A new puzzle's board first appears | Started +1 for its level |
| A puzzle is resumed | Nothing |
| A puzzle is completed | Completed +1; total time + t; best time and best score updated if beaten. The New best labels are decided first, from the bests as they were (12.1). |
| A puzzle is abandoned | Nothing. It already counted as started. |
| A lesson is finished for the first time | Lessons completed +1 |
| Reset Stats, after confirmation | Every level's started, completed, best time, total time and best score cleared. If a puzzle is in progress, its level's Started becomes 1, so Completed never exceeds Started. Lesson progress is kept (Bart, Hard Stop 1). The next completion at each level counts as a first completion and shows no New best label (12.1). Version 1.1: the scoreboard (17) is cleared too. Trophies (19), the daily log (18) and lesson progress are kept. |

Reset Stats is a button in Settings. It asks "Reset all stats and scores? This cannot be undone." with Cancel and Reset. Cancel changes nothing. The stats list above does not change in version 1.1. Reset clears the stats and the scoreboard, and keeps the trophies, the daily puzzles (which dates are solved, the streaks) and lesson progress.

Average example: Easy completions in 300 s with 1 hint (score 160 + 116 = 276) and 401 s with 2 hints (score 120 + 88 = 208). Total 701 s, divided by 2 is 350.5 s, rounded up to 351 s, shown as 5:51.

## 14. Persistence

| What | Contents | Saved | Deleted |
| --- | --- | --- | --- |
| Puzzle in progress | Puzzle ID (reproduces the givens and the solution) and level; every placed digit; the state of every candidate of every non-given cell (the four states of 4.2); timer; score and hints bought; mode; selected cell; undo history; the hint on screen, if any; the date of the daily puzzle, if it is a daily (18) | When the board first appears; after every board change and undo; after a mode switch, a hint bought or closed, and an Auto Cross change; when the app pauses, goes to the background or leaves the puzzle screen | At completion or abandon |
| Settings | Sound (default on), skin (one of the five built-in skins: Light, Dark, Mint, Grape, Ocean; default Light), Auto Cross (default off), Show candidates (default on; 4.5), Light candidates (default off; 4.6), last level started (default Easy; 15.0) | When changed; the last level when a new puzzle starts being made (15.2) | Never. Reset Stats does not change them. A missing or unreadable value falls back to its default; an unknown skin falls back to Light. |
| Stats | Section 13 | At puzzle start, completion and Reset Stats | Cleared by Reset Stats |
| Scoreboard | The entries of the ten best scores of each level (score, level, time, hints, date, daily or not) and the total score (17) | At completion and Reset Stats | Cleared by Reset Stats |
| Daily log | For each daily date and level that was solved: the best score and best time, and whether the date's first solve happened on that date (18) | When a daily puzzle is completed | Never. Reset Stats keeps it. |
| Trophies | Which of the twenty are earned, and the date each was earned (19) | When one is earned | Never. Reset Stats keeps them. |
| Lesson progress | Which lessons were finished | When a lesson is finished the first time | Never |
| First launch | Whether the lesson 1 offer was answered (15.3) | When answered | Never |

- Not saved: a lesson in progress (it restarts from its first screen), which screen was showing (every app start opens the title screen, 15.0), the Scores tab and level shown, the Daily screen's month and selected date, the full board message, and the window arrangement and too small message (2.4, 8.1), which come from the window each time.
- If the app dies without warning, no board change is lost, because each one is saved at once. At most the timer seconds since the last save are lost.
- If saved data cannot be read or fails validation, that part falls back to its default (for the puzzle: none in progress), the other parts load normally, and the game does not crash.

## 15. Title screen, new puzzle, first launch and lessons

### 15.0 Title screen

Bart, 2026-10-14. These are his rules, not designer decisions.

- Every app start opens the title screen: the wordmark and the hero, then five buttons, top to bottom PLAY, MENU, INFO, ABOUT and Buy me a coffee (MENU added by Bart later on 2026-10-14, Buy me a coffee on 2026-10-17). Buy me a coffee is less prominent than the other four; the design system sets its look. An app start means the app was not running, whether the player closed it or Android did. Coming back from the background while the app is still running is not an app start: the player is back where they left, and during a puzzle the pause menu is showing (section 8).
- The title screen opens on every start, with or without a puzzle in progress and on first launch too. It has no Continue button; PLAY does that job.
- Android Back on the title screen closes the app. Everything is already saved (section 14).
- PLAY does the first of these that applies:
  1. If the lesson 1 offer has not been answered, it shows the offer (15.3).
  2. Else, if a puzzle is in progress, it opens that puzzle exactly as Continue does (15.1): the saved cell selected, the saved mode on, the timer running on from its saved value. No dialog, and stats do not change.
  3. Else it starts a new puzzle at the level of the last puzzle started, or Easy if no puzzle was ever started. The making a puzzle card shows while it is made, as for every new puzzle (DESIGN_SYSTEM 7.14), and the puzzle starts exactly as 15.2 describes: its board appears with the timer at 0:00, and its level's Started goes up by 1.
- A tap on PLAY while a puzzle is being made does nothing, so one tap never starts two puzzles.
- The last level started is the level of the last new puzzle the game began to make, from level select, from Play again or from PLAY itself. It is saved with the settings (section 14). Abandoning, completing, lessons and Reset Stats do not change it. If the saved value is missing or unreadable it is Easy.
- MENU opens the main menu (15.1). Android Back on the main menu returns to the title screen. MENU never shows the lesson 1 offer, starts or resumes a puzzle, or changes stats or the timer; the offer stays on the first PLAY (15.3).
- INFO opens the Info screen (15.5) and ABOUT opens the About screen (15.6), each over the title screen. Back on either returns to the title screen. (About also opens from the main menu, the pause menu and Settings, and Back then returns there; 15.7.) That means Android Back, and also the screen's own back button if the design gives it one, as other pushed screens such as Settings have.
- Buy me a coffee (Bart, 2026-10-17) hands the address https://buymeacoffee.com/playinc to the phone's web browser, which opens it. The game sends nothing itself: it does not check the network, fetch the page or add anything to the address. Nothing else happens in the game: no screen changes, no puzzle starts or resumes, stats, settings and the puzzle in progress do not change, and the lesson 1 offer stays on the first PLAY. The browser takes the screen, so the game goes to the background as it does when the player switches apps. Coming back to the game shows the title screen, as left. If Android closed the game while it was in the background, coming back is an app start and the title screen shows anyway.
- With no network, for example in airplane mode, the button works the same: it opens the browser, and the browser shows its own offline page. The game shows no message of its own. If the phone has no app that can open a web page, nothing happens.
- While a puzzle is being made, a tap on any title button, Buy me a coffee included, does nothing.
- Example: with an Easy puzzle in progress at 2:00, the player taps Buy me a coffee. The browser opens https://buymeacoffee.com/playinc. The player switches back to Sudoku: the title screen shows, and PLAY resumes the Easy puzzle at 2:00, with Easy Started unchanged.
- The main menu (15.1) is reached from MENU on the title screen, and from the pause menu's Menu and the completion screen's Menu, as before. Android Back on the main menu opens the title screen. This replaces the Phase 6 rule that Back on the main menu closes the app.
- Example, a new player: install, open the app, and the title screen shows. Tap PLAY: the lesson 1 offer shows. Tap Skip: a new Easy puzzle starts at 0:00 with a score of 200. Play two minutes, then tap Pause, then Menu: the main menu shows Continue. Press Back: the title screen. Tap PLAY: the same Easy puzzle, same cell and mode, timer at 2:00 and running.
- Example, MENU: with an Easy puzzle in progress at 2:00, the player launches the app and taps MENU. The main menu shows Continue, New puzzle, Daily, Lessons, Scores, Settings, About and Buy me a coffee. The player opens Scores, presses Back twice and is on the title screen again. PLAY then resumes the Easy puzzle at 2:00.
- Example, the last level: the player completes a Hard puzzle, taps Menu on the completion screen and presses Back. On the title screen PLAY starts a new Hard puzzle. If instead the player had started a Beginner puzzle from level select and then abandoned it for a Medium one, PLAY after completing the Medium puzzle starts Medium.

### 15.1 App start and the main menu

- The app starts on the title screen (15.0), never on the main menu.
- The main menu is reached from MENU on the title screen (15.0), from the pause menu's Menu and from the completion screen's Menu. Its buttons: Continue first, only when a puzzle is in progress, then New puzzle, Daily, Lessons, Scores, Settings and About, then the small Buy me a coffee button last (Bart, 2026-10-22; 15.7). Version 1.1 (21.1): Continue is full width; New puzzle and Daily, Lessons and Scores, then Settings and About, are three rows of two. Stats is no longer a button: it is a tab of Scores.
- Continue opens the puzzle in progress with the saved cell selected, the saved mode on and the timer running.
- Android Back on the main menu opens the title screen (15.0).

### 15.2 Starting a new puzzle

- New puzzle opens level select: five levels, all open.
- Every new puzzle, from level select, Play again or PLAY, becomes the last level started (15.0) when it starts being made.
- With no puzzle in progress, the chosen level starts at once, after generation.
- With a puzzle in progress, a dialog asks: "Your {level} puzzle is in progress. Start a new {chosen level} puzzle? The current one will count as started, not completed." Buttons: Keep playing and Start new.
- Decision: the dialog opens with "Your {level} puzzle is in progress." instead of "You have a {level} puzzle in progress." Reason: "a" is wrong before Easy and Expert, and "Your" needs no article or rule. "Start a new {chosen level} puzzle" is fine for all five levels, because "new" sits between the article and the level. Example: with an Easy puzzle in progress and Expert chosen, the dialog reads "Your Easy puzzle is in progress. Start a new Expert puzzle? The current one will count as started, not completed."
- The exact first sentences for the five levels, for the test (the rest of the dialog is as above): "Your Beginner puzzle is in progress." "Your Easy puzzle is in progress." "Your Medium puzzle is in progress." "Your Hard puzzle is in progress." "Your Expert puzzle is in progress." The second sentence is "Start a new Beginner puzzle?", "Start a new Easy puzzle?", "Start a new Medium puzzle?", "Start a new Hard puzzle?" or "Start a new Expert puzzle?". The daily dialog (below) is "Your {level} puzzle is in progress. Start the {chosen level} daily puzzle for {date}? The current one will count as started, not completed."
- Keep playing returns to the puzzle in progress with nothing changed.
- Start new abandons the old puzzle: it and its undo history are deleted and stats do not change. Then the new puzzle is generated, and when its board appears its level's Started goes up by 1.
- Play again on the completion screen starts a new puzzle at the same level with no dialog. It is always an ordinary puzzle, also after a daily puzzle, so it is a different board and it becomes the last level started.
- A daily puzzle (18) starts from the Daily screen and follows the same rules, with these differences. The new puzzle is the one the date and level give, not a random one. It does not change the last level started. The confirm dialog, when another puzzle is in progress, reads: "Your {level} puzzle is in progress. Start the {chosen level} daily puzzle for {date}? The current one will count as started, not completed." {date} is the date as "2 Dec 2026". The buttons are Keep playing and Start new, and Back or a tap outside means Keep playing, as before.
- Example: Medium was the last level started, and a Hard puzzle is in progress. On the Daily screen the player taps Beginner for 2 Dec 2026. The dialog reads "Your Hard puzzle is in progress. Start the Beginner daily puzzle for 2 Dec 2026? The current one will count as started, not completed." Start new abandons the Hard puzzle and starts the daily Beginner puzzle. Later, with nothing in progress, PLAY starts a Medium puzzle, because the daily did not change the last level.

### 15.3 First launch

- The offer no longer shows at app start. It shows the first time the player taps PLAY on the title screen (15.0): "New to Sudoku? Lesson 1 shows you how to play." Buttons: Start lesson and Skip.
- Start lesson opens lesson 1, as before: the lesson opens over the main menu, so leaving the lesson shows the main menu.
- Skip goes straight into a puzzle, exactly like PLAY with the offer answered: the puzzle in progress if there is one, else a new puzzle at the last level started (Easy the first time).
- Either answer is final, and the offer never shows again. If the app closes before the player answers, the next PLAY shows it again.
- Decision: Android Back on the offer returns to the title screen and does not answer it, so the next PLAY shows it again.
  - Reason: this matches Bart's Phase 6 rule for the "Start a new puzzle?" dialog, where Back means no choice was made, and the rule above that an unanswered offer shows again.
  - Example: fresh install, PLAY, then Back: the title screen. PLAY again: the offer shows again.
- Lesson 1 is always available from the Lessons screen.

### 15.4 Lessons and the game rules

LESSONS.md holds the lesson content. These rules apply to every lesson:
- Lessons use the same board, selection, Place and Cross Out modes and Erase as puzzles.
- Auto Cross is always off in lessons, whatever the setting, because lessons teach crossing by hand.
- Lessons always show the ring and the mode toggle, whatever the Show candidates setting (Bart, 2026-10-14). The setting is kept as it is and applies again on the play screen.
- Lessons always draw the ring at full strength, whatever the Light candidates setting (Bart, 2026-12-02; 4.6). The setting is kept as it is and applies again on the play screen.
- Lessons show no counts on the digit keys (20.1). The group flash and the group chime work in lessons as they do in puzzles (20.2).
- No timer, score, hints or puzzle stats in lessons. A puzzle in progress stays saved and untouched, and its timer does not run.
- Until the step's answer is complete, every tap that is not part of it, as LESSONS.md defines it, is a wrong tap. That includes selecting a different cell. A wrong tap changes nothing (board, ring, selection and mode stay as they were), the lesson's short explanation shows, and the player tries again. The player cannot fail.
- Reason: lessons are scripted around one cell, so this keeps the player on the taught cell and makes every tap teach.
- Once the step's answer is complete, the praise line and Next show. Every other tap on the board, the pad and the controls is ignored, with no text, until the player taps Next.
- Reason: a wrong tap text is written for the step in progress. After the answer it would be out of date, for example "Pick the cell first" once the digit is already placed.
- A lesson counts as finished when the player completes its last step. Leaving early does not count.
- Example: in the candidate ring lesson, on Bart's example, the player in Cross Out mode taps 5. 5 stays open, a short note explains that nothing in the row, column or box holds a 5, and the step waits for the right taps.

### 15.5 Info screen text

The Info screen (INFO on the title screen) shows exactly the text below, in this order. Each heading in bold is a heading on screen. Each paragraph shows as written, and each line starting with a dash shows as its own line in a list. The text scrolls when it does not fit. Every fact in it matches the section named in brackets after each heading; those brackets are for the team and do not show on screen. If one of those sections changes, this text changes with it.

**How to play** [2, 6.3, 11]

Fill the board so that every row, every column and every box holds the digits 1 to 9, each exactly once. A box is one of the nine 3 by 3 squares with the heavier borders.

Every puzzle has exactly one answer, and you can always reach it by reasoning. You never need to guess.

Tap PLAY to start. It brings back the puzzle you were playing, or starts a new one at the level you last started. The very first time, that is Easy.

**Getting around** [15.0, 15.1, 15.7]

The title screen has PLAY, MENU, INFO, ABOUT and Buy me a coffee. Back on the title screen closes the game. Your puzzle is saved.

MENU on the title screen opens the main menu. During a puzzle, tap the Pause button, then Menu. You also get there from Menu when you finish a puzzle. The main menu has Continue (when a puzzle is in progress), New puzzle, Daily, Lessons, Scores, Settings, About and Buy me a coffee. Back on the main menu takes you to the title screen.

About shows the game's version, who made it, its license, how to get in touch, the privacy policy and the open source notices. Open it from ABOUT on the title screen, or from About on the main menu, the pause menu or Settings. Back takes you to where you opened it. If you open it while a puzzle is paused, the puzzle stays paused.

Buy me a coffee opens a page in your web browser where you can support the game if you want to. You find it on the title screen, the main menu, the pause menu, Settings, About and the finish screen. During a puzzle, the coffee cup under the Pause button pauses the game first, so the timer stops while you are away. Buy me a coffee is the only thing in the game that opens anything. The game itself never uses the internet.

**The board** [2.1 to 2.3]

Some digits are there from the start. They are called givens. They look different from the digits you place, and they cannot be changed.

Tap any cell to select it. Its row, column and box light up. If the cell holds a digit, every other cell with that digit lights up too, so you can see where that digit already is.

**The candidate ring** [4]

Every empty cell shows the digits 1 to 9 around its inside edge: 1, 2, 3 and 4 across the top, 5 on the left, 6 on the right, and 7, 8 and 9 across the bottom. These are the candidates: the digits that might still go in that cell.

A digit is ruled out for a cell when the cell's row, column or box already holds it. Cross out the digits you rule out. A crossed digit stays readable, so you always see what you crossed. When you have crossed out all but one digit correctly, that last digit goes in the cell.

Example: a cell's row holds 9 and 3, its column holds 4 and 6, and its box holds 2, 3 and 4. Cross out 2, 3, 4, 6 and 9. That leaves 1, 5, 7 and 8 open.

The game never checks your crosses. You can cross out any digit, even all nine, and bring it back later.

If you would rather keep the candidates in your head, turn off Show candidates in Settings. The rings are hidden, and your crosses are kept for when you turn it back on.

If the small digits get in your way, turn on Light candidates in Settings. The ring is drawn in light grey, so the big digits stand out. Your crosses stay as they are. Lessons always show the ring at full strength.

**Place and Cross out** [3]

The pad has the digits 1 to 9 and a switch with two modes, Place and Cross out. The switch and the selected cell both show which mode is on.

Place: tap a digit to put it in the selected cell. Tap a different digit to replace it. While a cell holds a digit, its ring is hidden.

Cross out: tap a digit to cross it out in the selected cell's ring. Tap it again to bring it back. Cross out works only on empty cells.

Switching modes keeps your selected cell. You can place a digit even if you crossed it out.

With Show candidates off, the switch is hidden and every digit you tap is placed.

**Erase and Undo** [3, 4.3, 7]

Erase removes a digit you placed in the selected cell. Givens cannot be erased. When the digit goes, the ring comes back with your crosses exactly as you left them.

Erase does not clear crosses. To bring back a crossed digit, tap it again in Cross out mode.

Undo takes back your last change: a digit placed, replaced or erased, or a candidate crossed out or brought back. Tap it again to go further back, all the way to the start of the puzzle. Undo selects the cell it changed. Your undo history is kept when you close the game. Undo never gives back the cost of a hint.

**Counts, flash and sounds** [20]

Each digit key shows a small number: how many of that digit are still missing from the board. A digit that is on the board nine times shows a check mark instead of the number. The key then looks done, and it still works. The count only reads the digits on the board, right or wrong, so it never tells you whether a digit is right. Lessons show no numbers.

When a row, column or box holds nine different digits for the first time, it flashes and a soft chime plays. The game only looks at that one row, column or box. It does not check the answer, so a flash does not mean the digits are right for the solution.

Sounds, with Sound on: a click when you place a digit, cross a candidate out or bring it back, a chime when a row, column or box flashes, and a short fanfare when you finish a puzzle. The finish screen throws confetti once. With Sound off, nothing plays.

**Auto Cross** [5]

Auto Cross is a setting, and it is off unless you turn it on. Crossing out by hand is how you learn to see the board.

While it is on, the game crosses out every candidate that a digit in the same row, column or box rules out. When that digit goes and nothing else rules the candidate out, Auto Cross brings it back. Its X looks different from yours. It never changes a digit you crossed out or brought back yourself. When you erase a digit, your own crosses come back exactly as you left them, and Auto Cross updates its crosses to match the board.

Auto Cross trusts every digit on the board, even a wrong one. A wrong digit makes it cross out candidates that should stay open.

Turning it off leaves its crosses where they are. Turning it on again updates them. Auto Cross does not change your score. It is always off in lessons.

**Mistakes** [6]

If the same digit is in a row, column or box more than once, every cell involved is marked. That is the only check while you play. A wrong digit that clashes with nothing is not marked. A hint will point it out, at the usual cost.

Marks cost no points. They go away as soon as the clash is fixed.

If the board is full but some digits clash, the puzzle is not finished. Fix the marked cells. A full board with no clash is always the right answer.

**Timer and pause** [8, 8.1, 15.7]

The timer starts when the board appears. The time it takes to make the puzzle does not count. The timer runs only while you can see the board.

Tap the Pause button, or press Back, to open the pause menu. It hides the board and stops the timer. It has Resume, Settings, Menu, About and Buy me a coffee.

When you leave the game, or another app takes over the screen, the game pauses too, and the pause menu is waiting when you come back. Time while the game is closed never counts.

If the game's window gets too small to play in, a message says so and the game pauses until the window is bigger again.

**Score** [9]

Each puzzle starts with points for its level. The score shows them while you play. It goes down only when you buy a hint, and never below zero. Time does not lower it.

Finish faster than the level's par time, a target time for the level, and you also get a time bonus. The bonus is the level's points times the part of the par time you had left, rounded down. At the par time or slower there is no bonus. Your final score is your points after hints plus the time bonus.

- Beginner: 100 points, a hint costs 20, par time 8:00
- Easy: 200 points, a hint costs 40, par time 12:00
- Medium: 400 points, a hint costs 80, par time 20:00
- Hard: 700 points, a hint costs 140, par time 30:00
- Expert: 1000 points, a hint costs 200, par time 45:00

A hint costs a fifth of the level's points, so five hints use them all up.

Example: you finish an Easy puzzle in 9:00 with one hint. Your points are 200 minus 40 for the hint, which is 160. The par time is 12:00, so you had 3:00 left, a quarter of it. The time bonus is a quarter of 200, which is 50. Your score is 160 plus 50, which is 210.

**Hints** [10]

Stuck? Tap the Hint button. A hint never fills anything in.

If a digit you placed is wrong, the hint points to it so you can erase it. Otherwise the hint shows the next step you can work out. It marks the cells involved, highlights any candidates to cross out, explains the step in a sentence or two and names the technique. A technique is a way of reasoning that finds a digit or rules candidates out. For the techniques the lessons teach, the hint also names the lesson.

The hint stays on screen until you close it, place, replace or erase a digit, or tap Undo. You can cross out candidates while it shows. If you close a hint and ask again, the new hint costs again.

With Show candidates off, a hint that says to cross out candidates shows just those candidates while it is on screen.

The Hint button is off while a hint is showing, once the puzzle is finished, and when your score is lower than a hint costs. That happens after five hints, when your score is 0.

**Levels** [11]

There are five levels: Beginner, Easy, Medium, Hard and Expert, all open from the start. To pick one, open the main menu and tap New puzzle. If a puzzle is in progress, the game asks first. The old puzzle then counts as started, not completed.

A level is set by the hardest technique the puzzle needs, not by how many digits it starts with.

- Beginner: last empty cell, a row, column or box with one empty cell left, and hidden single, a digit that fits in only one cell of a row, column or box
- Easy: also naked single, a cell where every digit but one is ruled out
- Medium, Hard and Expert: patterns across several cells. A hint names and explains each one when you need it.

**Finishing and stats** [12, 13]

A puzzle is finished the moment the board is full with no clash. The timer stops, and you see the level, your time, your points after hints, your time bonus, your score and the number of hints you used. If your score made the Top 10, it says which place. If you earned a trophy, a sticker says so. Then choose Play again for another puzzle at the same level, or Menu.

Stats are under the Stats tab of the Scores screen, which you open from Scores on the main menu. They show for each level: Started (puzzles whose board appeared, including ones you left unfinished), Completed, Best time, Average time (of completed puzzles) and Best score. They also show how many of the five lessons you have finished.

When a result beats your best at that level, the finish screen says New best time or New best score, or both. A tie is not a new best. The first puzzle you finish at a level shows neither, because there is nothing to beat yet.

**Daily puzzles** [18]

Every date has five daily puzzles, one for each level. Everyone gets the same five on the same date. Open Daily on the main menu, pick a date on the calendar, and tap a level.

You can play any date from 1 January 2026 up to today, never a date in the future. A date is done when you solve at least one of its five puzzles.

Your streak counts days in a row. A day counts only if you first solved a puzzle on that very day. Playing an old date later marks it done, but it does not mend a streak. The current streak ends today, or yesterday if you have not played today yet, so it only breaks after a whole day with no solve. Best streak is your longest one.

A daily puzzle is an ordinary puzzle. It counts in your stats and in the Top 10, hints cost the same, and only one puzzle can be in progress, so the game asks before it drops another one. If you solve a daily puzzle again, the date keeps your better result. Starting a daily puzzle does not change the level that PLAY starts. The game trusts the date on your phone.

**Scores and trophies** [17, 19]

Scores, on the main menu, has three tabs: Top 10, Stats and Trophies.

Top 10 lists your best scores, for all levels or for one level. A higher score comes first. A tie goes to the shorter time, and then to the older one. Below the list is your total score, which adds up the score of every puzzle you finished. Puzzles you left unfinished never count. Everything stays on your phone, and the way a score is worked out has not changed.

There are twenty trophies. Tap one to see what it takes. A trophy you earned is yours for good, even if you reset your stats.

**Lessons** [15.3, 15.4]

Five short lessons teach the basics: 1 How Sudoku works, 2 The ring and Cross Out, 3 Last empty cell, 4 Hidden single, 5 Naked single. Open them from Lessons on the main menu. The first time you tap PLAY, the game offers lesson 1.

In a lesson, a tap that is not the answer changes nothing and a short note tells you why, so you cannot fail. Lessons have no timer, score or hints, and Auto Cross is always off. Your puzzle in progress waits, with its timer stopped.

**Settings** [4.5, 4.6, 5, 13.2, 14, 20.3, 21.6]

Settings opens from the main menu and from the pause menu.

- Sound: a click when you place a digit, or cross out a candidate or bring it back, a chime when a row, column or box flashes, and a fanfare when you finish a puzzle. On at first.
- Show candidates: shows the candidate ring in empty cells. Turn it off to hide every ring and the Place and Cross out switch, so every tap places a digit. Your crosses are kept, and Auto Cross keeps working, so turning it back on shows the rings as they are now. Lessons always show the ring. On at first.
- Light candidates: draws the candidate ring in light grey, so the big digits stand out. Your crosses stay as they are. Lessons always show the ring at full strength. Off at first.
- Auto Cross: see above. Off at first. You can change it while candidates are hidden.
- Skin: Light, the first choice, Dark, Mint, Grape or Ocean. They only change the colors.
- Reset stats: clears the stats of every level and your Top 10 scores after you confirm. Your trophies, your daily puzzles and your lesson progress stay. This cannot be undone.

Decision: the Info screen also has a "Getting around" section, beyond the list in Bart's request.
- Reason: Lessons, Scores, Daily, Settings and New puzzle live on the main menu, not on the title screen, so a player needs to be told the three ways there: MENU on the title screen, the pause menu's Menu and the completion screen's Menu (15.0).
- Example: a player on the title screen who wants lesson 3 reads "MENU on the title screen opens the main menu", taps MENU, then taps Lessons.

### 15.6 About screen text

The About screen (ABOUT on the title screen, and About on the main menu, the pause menu and Settings; 15.7) shows exactly this, in this order, wherever it is opened from:

1. The title line: "Sudoku".
2. "Version {version}", where {version} is the app's version as the project settings give it at run time (ARCHITECTURE section 11).
3. "Designed and written by Bart Basi."
4. "Copyright 2026 Play, Inc."
5. This paragraph: "Sudoku is free. It works offline, with no ads and no accounts, and it collects no data. Everything you do stays on this device."
6. "Sudoku is free software under the GNU General Public License, version 3, with additional terms. It comes with no warranty. The license and its terms are below. Source code: github.com/bartbasi/Sudoku"
7. "If you enjoy it and want to support the game, you can buy me a coffee." Then the Buy me a coffee button, which works exactly as the one on the title screen (15.0): it hands https://buymeacoffee.com/playinc to the phone's web browser.
8. "Questions, feedback and notices: bartbasi@gmail.com"
9. "Privacy policy: bartbasi.github.io/Sudoku/privacy"
10. "Made with the Godot Engine." This is the last line of the card.
11. The heading "Open source notices", with no lead sentence under it.
12. Under the heading, in this order:
   - The caption "Sudoku", then the text of the game's NOTICE file.
   - The caption "GNU General Public License, version 3", then the text of the game's COPYING file.
   - A rule (a thin line across the text column) that separates the game's own license from the engine's notices.
   - The caption "Godot Engine", then the Godot Engine's license.
   - The heading "Third party components", then the notices for the third party code that ships inside the engine.
   - The heading "Licenses", then the license texts those components use.

   The screen reads all of these at run time: NOTICE and COPYING from the game's own copies of the files at the root of the repo, and the engine's notices from the engine. No notice or license text is copied into the game's code, the game's other files or this document. Every one is shown word for word as the file or the engine gives it, including any web addresses inside it. The only change allowed is joining the line breaks inside a paragraph so the text wraps to the screen. A paragraph is a run of lines between blank lines.

- Items 1 to 10 are the game's own text (the card). The email address in item 8, the privacy address in item 9 and the source address in item 6 are plain text, not links: tapping them does nothing.
- Items 3 and 4 are attributions the license's additional terms require (NOTICE, section 7(b)). They always show in full, on every screen size and window shape: never cut off, shortened or hidden.
- Bart, 2026-10-17: the copyright is held by Play, Inc. The card credits Bart Basi as designer and writer, and the contact address is bartbasi@gmail.com. The repo is now public and the privacy page lives at bartbasi.github.io/Sudoku/privacy/, so the earlier rule that nothing on the screen contains "github" is retired.
- Bart, 2026-10-18: Sudoku is free software under the GNU General Public License, version 3, with additional terms under its section 7 (NOTICE; the full license is COPYING). "All rights reserved." is removed from the copyright line, because it contradicts the license. The card gains the license line (item 6), and the open source notices now start with the game's own NOTICE and COPYING, before the engine's notices.
- The only things on the screen that can be tapped are Back and the Buy me a coffee button. The open source notices are unchanged and cannot be tapped, web addresses inside them included.
- Only the Buy me a coffee button opens anything, and it opens the browser. The game itself never uses the network, and the screen works in airplane mode; the button then just opens the browser, which shows its own offline page.
- After the browser, coming back to the game shows the About screen. If Android closed the game in the meantime, coming back is an app start and shows the title screen (15.0).
- The text scrolls when it does not fit. Back returns to the screen About was opened from: the title screen (15.0), the main menu, the pause menu or Settings (15.7).

### 15.7 Buy me a coffee and About on more screens

Bart, 2026-10-22: "make it simple for someone to donate", and About available from more screens. These are his rules; the designer decisions follow them.

Buy me a coffee:
- The main menu, the pause menu, the Settings screen and the completion screen each get the same small Buy me a coffee button as the title screen (15.0), after the screen's own buttons and less prominent than them. On the completion screen it sits under Play again and Menu. The design system sets its look.
- The play screen gets a small icon button with a coffee cup, drawn in code, in the band (the row under the header row that holds the level sticker), at the end away from the sticker: under Pause when stacked, and on Pause's side, under Pause, when side by side. It has the size and touch area of Pause. (Bart, later on 2026-10-22: the header row has no room for it, about 304 dp where Hint, time, score, cup and Pause would need 357.)
- Every one of them works exactly like the title screen's button (15.0): it hands https://buymeacoffee.com/playinc to the phone's web browser, the game sends nothing and adds nothing to the address, and with no network the browser shows its own offline page and the game shows no message. If the phone has no app that can open a web page, nothing happens beyond what this section says. Apart from the coffee cup's pause, nothing else changes in the game: no screen changes, no puzzle starts or resumes, stats, settings and the puzzle in progress stay as they are, and the lesson 1 offer stays on the first PLAY.
- Coming back to the game shows the screen the button was on, as left. If that screen sits over a paused puzzle (the pause menu, or Settings or About opened from it), the puzzle is still paused and its timer has not moved. If Android closed the game in the meantime, coming back is an app start and the title screen shows (15.0).
- The coffee cup first does exactly what Pause does: the timer stops, the board hides, the pause menu opens and the puzzle is saved (sections 8 and 14). Then it hands the address to the browser. Coming back shows the pause menu, and the timer runs again only after Resume. It is not an undo step. The board, the ring, the selection, the mode, the score and the undo history do not change.
- The coffee cup shows, and is covered, exactly when Pause is: the hint panel and the full board message cover it as they cover Pause (DESIGN_SYSTEM 7.6), and the too small message covers it with everything else (8.1). Show candidates and Auto Cross do not change it.
- Not in lessons: the lesson player has no header row, and its band holds the lesson card, so it has neither Pause nor the coffee cup.
- While a puzzle is being made, every coffee button, the coffee cup included, does nothing: the browser does not open and nothing pauses.

About:
- The main menu, the pause menu and the Settings screen each get a button "About". It opens the About screen of 15.6, the same screen as ABOUT on the title screen.
- Back on About, Android Back or the screen's own back button, returns to the screen it was opened from, as left. Settings keeps its own Back: from About opened in Settings, Back returns to Settings, and Back again returns to where Settings was opened from (the main menu or the pause menu).
- Opened from the pause menu, or from Settings opened from the pause menu, the puzzle stays paused the whole time. The timer does not run while About shows, Back returns to the pause menu (or Settings) still paused, and the timer runs again only after Resume.
- Opening About changes nothing else: no puzzle starts or resumes, and stats, settings and the lesson 1 offer stay as they are.
- Coming back from the background to About shows About as left (15.6). If the window becomes too small while About shows, the message covers it, and when the window grows About shows as left (8.1).

Decision: on the main menu, the pause menu and Settings, About comes right after the screen's own buttons, and Buy me a coffee comes after About, last. On Settings both come under the setting rows, after Reset stats.
- Reason: About is a normal button of each screen, as ABOUT is on the title screen, and Bart's coffee button is the small last button everywhere, as on the title screen. The same order on every screen means the player always finds them in the same place.
- Example: the pause menu reads Resume, Settings, Menu, About, then the small Buy me a coffee. The main menu with a puzzle in progress reads Continue, New puzzle, Daily, Lessons, Scores, Settings, About, then Buy me a coffee, laid out as the main menu rule below says. Settings reads Sound, Show candidates, Light candidates, Auto Cross, Skin, Reset stats, then About, then Buy me a coffee.

Main menu layout (Bart, later on 2026-10-22, as built; changed in version 1.1, see 21.1): Continue (only when a puzzle is in progress) full width, then New puzzle and Daily as a row of two, then Lessons and Scores as a row of two, then Settings and About as a row of two, then the small Buy me a coffee button last. The reading order, left to right and top to bottom, is Continue, New puzzle, Daily, Lessons, Scores, Settings, About, Buy me a coffee.

Coffee cup position (Bart, later on 2026-10-22; this replaces the designer's earlier choice of the header row): the header row stays as 2.4 and DESIGN_SYSTEM 7.5 have it, Hint, time, score, Pause (mirrored side by side). The coffee cup sits in the band, at the end away from the level sticker, under Pause.
- Reason (Bart's): the header row has no room for a fifth 48 dp control at 320 dp wide or in the side column. Under Pause, the cup sits with the button it acts like, and Hint keeps the far end with nothing tappable near it.
- Example: stacked at 360 by 800 dp, the header row reads Hint, time, score, Pause, left to right, and the band under it has the level sticker at the left and the coffee cup at the right, under Pause. Side by side in the 690 by 400 dp window of 2.4, the header row reads Pause, time, score, Hint, left to right, and the band has the coffee cup at the left, under Pause, and the sticker at the right.

Examples:
- The coffee cup: a Medium puzzle at 6:20 with r4c4 selected and Cross Out on. The player taps the coffee cup. The timer stops at 6:20, the pause menu shows, and the browser opens https://buymeacoffee.com/playinc. Two minutes later the player switches back: the pause menu shows at 6:20. After Resume the timer runs on from 6:20, r4c4 is selected, Cross Out is on, and one undo reverses the last change made before the tap.
- About over a paused puzzle: a Hard puzzle at 10:05. The player taps Pause, then Settings, then About, reads for a minute, taps Buy me a coffee there and switches back after the browser: About shows. Back shows Settings, Back again shows the pause menu at 10:05, and after Resume the timer runs on from 10:05.
- About from the main menu: the player taps MENU on the title screen, then Settings, then About. Back shows Settings, Back again shows the main menu, and Back once more shows the title screen.
- The completion screen: the player completes an Easy puzzle and taps Buy me a coffee. Coming back shows the same completion screen with the same time, score and labels. Stats counted the completion once. Play again then starts a new Easy puzzle as usual.

## 16. Acceptance tests

How to read them:
- Core: a unit test on the stated position, in tests/core or tests/puzzles. App: checked by hand in the running game.
- Unless a test says otherwise: settings at their defaults (sound on, Light skin, Auto Cross off, Show candidates on, Light candidates off) and a new Beginner puzzle.
- E, F, G and H are empty cells the tester picks. Position B, X, Y and Z are defined in sections 4.4 and 5.3. AC-n and U-n are the examples in section 5.

### Board and input

**AT-01 New puzzle start state** (App)
- Steps: Start a new Beginner puzzle. Before selecting anything, tap 5 on the pad, then Erase, then Undo.
- Expected: every empty cell shows all nine candidates open. Givens look different from placed digits. No cell is selected and Place mode is on. The timer starts at 0:00 and runs. The HUD score is 100. Undo is disabled and Hint is enabled. The three taps do nothing.

**AT-02 Selection and peer highlight** (App)
- Steps: Tap E. Tap a given. Tap E twice. Tap outside the board.
- Expected: each tapped cell becomes the only selected cell, with its row, column and box highlighted. Tapping E twice keeps it selected. Tapping outside the board keeps the selection.

**AT-03 Same digit highlight** (App)
- Steps: Select a given holding d. Select E. Place a digit d2 in E.
- Expected: with the given selected, every other cell holding d shows the same digit state, and no ring slot does. With empty E selected, no cell shows it. After placing d2, every other cell holding d2 shows it.

**AT-04 Givens are locked** (App)
- Steps: Select a given. In Place mode tap 1 to 9, then Erase. Switch to Cross Out and tap 1 to 9.
- Expected: nothing happens each time. The given is unchanged, no click plays and Undo stays disabled.

**AT-05 Place** (App)
- Steps: Select E and tap 4.
- Expected: E shows 4 large in the center, in the placed style. Its ring is hidden. The click plays. Undo is enabled.

**AT-06 Replace** (App)
- Steps: E holds 4. Tap 7. Undo once.
- Expected: E shows 7 and the click plays. After one undo E shows 4.

**AT-07 Same digit again** (App)
- Steps: Select E. Tap 5, tap 5 again, then Undo once.
- Expected: the second tap does nothing and plays no click. After one undo E is empty, which shows the second tap made no undo step.

**AT-08 Erase** (App)
- Steps: E holds 5: tap Erase. Tap Erase again on the now empty E. Select a given and tap Erase. Repeat all of it in Cross Out mode.
- Expected: the first erase removes the 5 and shows E's ring as it was. Every later erase does nothing. Both modes behave the same. Erase never plays the click.

**AT-09 Cross and restore** (App)
- Steps: Cross Out mode. Select E. Tap 3. Tap 3 again. Undo twice.
- Expected: first tap: 3 shows the hand X and the digit stays visible; the click plays. Second tap: 3 is open again; the click plays. First undo: 3 crossed again. Second undo: 3 open.

**AT-10 Cross Out on a cell holding a digit** (App)
- Steps: E holds 6. Switch to Cross Out and tap 1 to 9. Erase the 6.
- Expected: the nine taps do nothing. After the erase, E's ring is exactly as it was before the 6 was placed.

**AT-11 Mode toggle** (App)
- Steps: With no undo steps yet, select E. Switch to Cross Out, then back to Place. Tap Undo.
- Expected: E stays selected the whole time and the board does not change. The toggle and the selected cell both show the current mode, and the modes can be told apart without color. Undo stays disabled.

**AT-12 Cross out all nine** (App, Core)
- Steps: Cross Out mode. Select E. Tap 1 to 9. Tap 4. Switch to Place, tap 2. Erase.
- Expected: after nine taps all nine show crossed by hand and stay visible, with no message or error. Tapping 4 restores only 4. Placing 2 works. After the erase the ring shows 1, 2, 3, 5, 6, 7, 8 and 9 crossed and 4 open.

**AT-13 A restore is remembered** (App, Core)
- Steps: Pick E and a digit d already in E's row. Cross d in E, then restore it. Turn Auto Cross on.
- Expected: after the restore, d looks exactly like a never crossed candidate. After Auto Cross is turned on, d in E stays open (restored by hand), while E's other ruled out candidates are crossed by Auto Cross.

**AT-14 Bart's example** (Core, App)
- Steps (Core): set up Position B. Ask which of X's candidates are ruled out. Cross 2, 3, 4, 6 and 9 in X. Place 8 in X, then erase it. Then, on a fresh Position B, turn Auto Cross on.
- Steps (App): open the candidate ring lesson (lesson 2 in the current outline) and do its Bart's example step in Cross Out mode.
- Expected: ruled out is exactly 2, 3, 4, 6 and 9. After crossing, those five are crossed by hand and 1, 5, 7 and 8 are open, with all nine visible. After the place and erase the ring is the same. With Auto Cross on, exactly 2, 3, 4, 6 and 9 in X are crossed by Auto Cross and 1, 5, 7 and 8 are open. In the lesson, crossing 2, 3, 4, 6 and 9 gives that ring and the lesson accepts it.

**AT-15 Erase brings the ring back unchanged** (App, Core)
- Steps: In E cross 1, 4 and 9, then restore 4. Place 6 in E. Place 3 in F, a peer of E where 3 clashes with nothing. Erase E's 6.
- Expected: E's ring shows 1 and 9 crossed by hand and every other digit open, 3 and 4 included, exactly as before the 6 was placed.

**AT-16 Place over a crossed candidate** (App)
- Steps: In E cross 7. Switch to Place and tap 7. Erase.
- Expected: E shows 7. After the erase the ring shows 7 crossed by hand.

**AT-17 Click sound** (App)
- Steps: Place, replace, cross, restore, erase, undo, switch mode, select a cell, and tap a digit on a given. Then turn sound off in Settings and place a digit.
- Expected: the click plays for place, replace, cross and restore only. After sound is off it never plays.

### Undo

**AT-18 Undo across mode switches** (App, Core)
- Steps: Place mode: place 5 in E. Switch to Cross Out: cross 2 in F. Switch to Place: place 7 in G. Undo three times.
- Expected: first undo: G empty and selected, mode Place. Second: F's 2 open, F selected, mode Place. Third: E empty and selected. Undo is now disabled. The mode never changed during the undos.

**AT-19 Undo of replace, erase, cross and restore** (Core, App)
- Steps: In E place 4, replace it with 7, erase. In F cross 3, restore 3. Undo five times.
- Expected, one line per undo: F's 3 crossed by hand; F's 3 open; E shows 7; E shows 4; E empty.

**AT-20 What is not an undo step** (App)
- Steps: Place 5 in E. Then select other cells, switch mode twice, buy a hint and close it, pause and resume, and tap a digit on a given. Undo once.
- Expected: the one undo removes the 5 from E. The score stays reduced by the hint cost.

### Auto Cross

**AT-21 Off by default** (App)
- Steps: Fresh install. Open Settings. Start a puzzle and play a few digits.
- Expected: Auto Cross is off. No candidate is crossed except by the player's own taps.

**AT-22 Turning it on mid-puzzle next to hand marks** (Core, App)
- Steps (Core): run AC-1.
- Steps (App): Pick E and note the set R of digits in its row, column and box. In E cross one digit of R by hand, cross one digit not in R by hand, and cross and restore another digit of R. Turn Auto Cross on from the pause menu's Settings and resume.
- Expected (Core): X as AC-1 states. Expected (App): in E the two hand crosses are unchanged and keep the hand look. The restored digit stays open. Every other digit of R is crossed with the Auto Cross look. Every other digit is open. Other empty cells have their ruled out candidates crossed by Auto Cross.

**AT-23 Placing with Auto Cross on** (Core, App)
- Steps (Core): run AC-2. Steps (App): Auto Cross on. Pick E and a digit d that is open in some of E's peers. Place d in E. Undo once.
- Expected: every open d in E's row, column and box is crossed by Auto Cross. Hand marks do not change. One undo removes d and reopens all of those.

**AT-24 Replacing with Auto Cross on** (Core)
- Steps: run AC-1, AC-2 and AC-3.
- Expected: as AC-3 states, done as one undo step.

**AT-25 Erasing with Auto Cross on** (Core, App)
- Steps (Core): run AC-1 to AC-4.
- Steps (App): Auto Cross on. Place d in E. Place d in F, which shares no group with E. Pick G, empty, a peer of both E and F. Pick H, empty, a peer of E but not of F, whose d was open before E got its d. Erase E's d.
- Expected (Core): as AC-4. Expected (App): G's d stays crossed by Auto Cross, because F still rules it out. H's d is open again.

**AT-26 A hand restore is never re-crossed** (Core, App)
- Steps (Core): run AC-1 to AC-5.
- Steps (App): Auto Cross on. In E, tap a candidate d that is crossed by Auto Cross. Then place d in an empty peer of E where it clashes with nothing.
- Expected: E's d shows open after the tap and stays open after the placement.

**AT-27 A hand cross outlives its digit** (Core)
- Steps: run AC-1 to AC-6.
- Expected: as AC-6. X's 5 stays crossed by hand after the 5 in r9c5 is erased.

**AT-28 Turning it off and on again** (Core, App)
- Steps (Core): run AC-1 to AC-7.
- Steps (App): Auto Cross on. Place d in E. Note G, a peer of E whose d was just crossed by Auto Cross and that no other d rules out. Turn Auto Cross off. Erase E's d. Turn Auto Cross on.
- Expected: turning it off changes nothing on the board, and the Auto Cross Xs keep their look. After the erase, G's d stays crossed by Auto Cross. After turning it on again, G's d is open. Hand marks never change.

**AT-29 A ring hidden under a digit** (Core)
- Steps: run AC-8, both with Auto Cross on and with it off.
- Expected: as AC-8 states for each case.

**AT-30 Auto Cross and undo** (Core)
- Steps: run U-1 to U-5.
- Expected: as each example states.

**AT-31 Auto Cross trusts wrong digits** (Core)
- Steps: take a puzzle with its solution. Auto Cross on. Place in E a digit d that is wrong but clashes with nothing. Then erase it.
- Expected: every open d in E's peers is crossed by Auto Cross, including in the cell whose answer is d. After the erase they reopen, except where another d still rules them out. The solution is never read.

**AT-32 Auto Cross X and hand X look different** (App)
- Steps: on one board, show candidates crossed by hand, candidates crossed by Auto Cross, and one cell with all nine crossed by hand. Do it in every skin (Light, Dark, Mint, Grape and Ocean), with the board at its size on a 360 dp wide screen (as AT-66). Run the contrast script.
- Expected: the two Xs can be told apart without color. Both pass 3:1. Every digit crossed by hand is drawn on top of its X with a thin outline and reads clearly, in the cell with all nine crossed too. Every digit crossed by Auto Cross stays visible. Restored by hand looks exactly like open.

**AT-33 Auto Cross does not change the score** (Core)
- Steps: compute the final score for the same level, time and hints with Auto Cross on, off, and switched during play.
- Expected: the three scores are equal and match section 9.2.

### Mistakes

**AT-34 Conflicts shown and cleared** (App, Core)
- Steps: Pick a given d. Place d in an empty cell E in the given's row but outside its box. Place d in an empty cell F in the given's box but outside its row. Erase E's d.
- Expected: after the first placement the given and E show the conflict state. After the second, F shows it too. After the erase, E clears and the given and F still show it. Score unchanged throughout.

**AT-35 No check against the solution** (Core)
- Steps: take a puzzle with its solution. Place a wrong digit that clashes with nothing.
- Expected: no conflict state and no other sign on the board. Score unchanged.

**AT-36 Full board with a clash** (Core, App)
- Steps (Core): fill every empty cell with its solution digit except the last one in reading order, which gets a wrong digit. Then replace it with the right digit.
- Steps (App): solve a Beginner puzzle but put a wrong digit in the last empty cell. Then replace it with the right one.
- Expected: with the wrong digit, the clash shows, the puzzle does not complete, the full board message appears and the timer keeps running. The message closes at the next action. After the fix the puzzle completes.

### Timer

**AT-37 Timer runs and pauses** (App)
- Steps: start a Hard puzzle and note how long generation takes. Play 10 s. Open the pause menu for 30 s, then Settings from it, then resume. Send the app to the background for 30 s and come back. Go to the main menu for 30 s and tap Continue.
- Expected: the timer starts at 0:00 when the board appears, not before. It stops in the pause menu, in Settings, in the background and on the main menu. On return from the background the pause menu is showing and the timer waits for Resume. In the end it shows only the time spent on the board, within one second.

**AT-38 Pause menu and Back** (App)
- Steps: during a puzzle press Android Back. Press Back again.
- Expected: the first Back opens the pause menu and the board is hidden. The second resumes play.

### Score

**AT-39 Score formula** (Core)
- Steps: compute the five examples of section 9.3. Also try t = P, t greater than P, and five hints.
- Expected: exactly the final scores in the table. T is 0 when t is P or more. S is never below 0.

**AT-40 HUD score** (App)
- Steps: start a Medium puzzle. Wait one minute. Buy a hint.
- Expected: the HUD shows 400, still 400 after the minute, and 320 after the hint.

### Hints

**AT-41 Hint points at a wrong digit** (App, Core)
- Steps (App): new Beginner puzzle. In an empty cell, place a digit that clashes with a given in its row, so it is surely wrong. Tap Hint.
- Steps (Core): place two wrong digits and ask for a hint.
- Expected: the placed cell is the hint target, the text is "This {d} is not right. Erase it and look again.", the score drops from 100 to 80 and the board does not change. In the core test the hint picks the wrong digit that comes first in reading order.

**AT-42 Hint shows the next step** (App)
- Steps: new Beginner puzzle, nothing placed. Tap Hint.
- Expected: a Last empty cell or Hidden single step, with its target and reason cells marked, one or two sentences, the technique name and the lesson title (Lesson: Last empty cell or Lesson: Hidden single). The score is 80. The board, the selection and the mode do not change, and Undo stays disabled.

**AT-43 Hint skips steps already done** (Core)
- Steps: take a Medium position where the first step the solver finds is an elimination. Ask for a hint and note its targets. Cross all of them by hand. Ask again. Then cross the solution digit of some empty cell by hand and ask once more.
- Expected: the second hint is a different step. The wrong cross does not change what the third hint finds.

**AT-44 Hint stays and closes** (App)
- Steps: buy a hint. Select other cells, cross a candidate and restore it. Then place a digit. Repeat with erase, replace, undo and the close button in place of the placement. Then buy a hint, close it and tap Hint again.
- Expected: the hint stays through selecting, crossing and restoring. Each of place, erase, replace, undo and close closes it. While it shows, Hint is disabled. Asking again after closing costs again.

**AT-45 Hint at zero score** (App)
- Steps: new Beginner puzzle. Buy five hints, closing each one. Tap Hint again. Then finish the puzzle.
- Expected: the score goes 100, 80, 60, 40, 20, 0. After the fifth hint the Hint button looks disabled, and tapping it does nothing: no charge, no hint, no sound. The score stays 0, never below. The puzzle can still be completed, and the final score equals the time bonus alone.

**AT-46 Hint cost per level** (Core)
- Steps: check the hint cost and affordability for each level.
- Expected: cost 20, 40, 80, 140 and 200 for Beginner to Expert. A hint can be bought exactly when the score is at least the cost.

**AT-47 Hints are repeatable** (Core)
- Steps: ask for a hint twice on the same position with the same ring.
- Expected: the same technique, cells and text both times.

**AT-48 A hint on screen survives a restart** (App)
- Steps: buy a hint. Kill the app. Reopen and tap PLAY on the title screen.
- Expected: the same hint is on screen and the score was charged once.

**AT-69 Hint highlights the candidates to cross** (Core, App)
- Steps (Core): take the Medium position from AT-43, where the first step is an elimination. Cross by hand one of the candidates that step removes. Ask for a hint. Then ask for a hint on a position whose next step is a placement, and on one with a wrong digit.
- Expected (Core): the elimination hint lists every candidate the step crosses in Hint.eliminations, and the board draw state's hint_crosses equals that list. Its targets are only the cells where at least one of those candidates still shows open. The placement hint and the wrong digit hint have empty eliminations.
- Steps (App): start a Medium puzzle with Auto Cross on. Place digits by hand until a hint names Pointing, Claiming or Naked pair (place the digit of any placement hint and close it). Note the highlighted candidates. Cross one of them, then restore it. Close the hint.
- Expected (App): in each target cell, exactly the open candidates the hint text says to cross are highlighted, and nothing else on the ring is. Crossing one removes its highlight and keeps the hint; restoring it brings the highlight back. Closing the hint removes every highlight. A placement hint highlights no candidate.

### Levels

**AT-49 Grading** (Core)
- Steps: generate a sample of puzzles per level from fixed seeds. Generate one seed twice.
- Expected: each puzzle has exactly one solution. The technique solver finishes it using only techniques the level allows and at least one it needs. The same seed gives the same puzzle and ID.

**AT-50 Techniques** (Core)
- Steps: for each of the 13 techniques in 11.3, build a board containing its example pattern. Also build boards without each pattern.
- Expected: the solver reports the technique with the stated conclusion where the pattern is, and never reports it where it is not.

**AT-68 Givens floor** (Core)
- Steps: generate 200 Beginner and 200 Easy puzzles from seeds 1 to 200. Count the givens in each.
- Expected: every Beginner puzzle has at least 36 givens and every Easy puzzle at least 32. Each one still passes AT-49: exactly one solution, and it grades at its level (a Beginner puzzle uses at least one hidden single, an Easy puzzle at least one naked single).

### Completion and stats

**AT-51 Completion** (App)
- Steps: complete a Beginner puzzle. Then tap Play again.
- Expected: at the last placement the timer stops and the board locks (no input, Undo and Hint disabled). The completion screen shows the level, the time, the score with points after hints, time bonus and total, and the hints used. The main menu shows no Continue. Play again starts a new Beginner puzzle with no dialog.

**AT-52 Stats when a puzzle starts** (App)
- Steps: note Easy's Started. Start an Easy puzzle. Check Stats. Leave, tap Continue, check again. Kill the app, reopen, tap PLAY, check again.
- Expected: Started is 1 higher right after the start, and does not change on any resume.

**AT-53 Stats on completion** (Core, App)
- Steps (Core): record two Easy completions, 300 s with score 276 and 401 s with score 208.
- Steps (App): complete a puzzle and check its level's stats.
- Expected (Core): completed 2, best time 5:00, average time 5:51, best score 276. Expected (App): Completed +1, and best time, average time and best score match the result.

**AT-54 Abandon** (App)
- Steps: start a Medium puzzle and play a little. New puzzle, choose Easy, tap Start new.
- Expected: Medium Started stays 1 higher than before, and Medium Completed, times and score are unchanged. Easy Started goes up by 1. The Medium puzzle and its undo history are gone.

**AT-55 Reset Stats** (App)
- Steps: have stats on several levels, one finished lesson and a Medium puzzle in progress. Settings, Reset Stats, Cancel. Then Reset Stats, Reset. Then complete the Medium puzzle.
- Expected: Cancel changes nothing. After Reset every level shows 0 started, 0 completed and "-" for times and score, except Medium Started, which is 1. Lessons completed is unchanged. The puzzle in progress continues. After completing it, Medium shows 1 started and 1 completed. The dialog reads "Reset all stats and scores? This cannot be undone." and, after Reset, the Top 10 is empty and its total score is 0. Trophies and daily puzzles are kept (AT-95).

**AT-56 Lessons completed** (App)
- Steps: finish a lesson. Finish it again. Leave another lesson halfway.
- Expected: Lessons completed goes up by 1 the first time only. Leaving halfway changes nothing.

### Persistence

**AT-57 Resume after the app is killed** (App)
- Steps: Auto Cross on. Mid puzzle, have placed digits, hand crosses, hand restores, Auto Cross crosses, one hint bought and closed, Cross Out mode on, a cell selected, about 3 minutes on the timer, and several undo steps. Send the app to the background and swipe it away (or force-stop it). Reopen and tap PLAY on the title screen. Then undo step by step. Repeat once with a force-stop right after an action, without going to the background first.
- Expected: every digit, every candidate with its exact state and look, the score, the mode and the selected cell are as they were. The timer is within one second of its value when the app went to the background. Undo works back to the start of the puzzle. After the force-stop variant, the last action is there.

**AT-58 Settings persist** (App)
- Steps: fresh install. Open Settings and look at the skin picker. Turn sound off, pick Dark, turn Auto Cross on and Light candidates on. Kill the app and reopen. Then pick Ocean, kill the app and reopen.
- Expected: the skin picker offers exactly five skins, Light, Dark, Mint, Grape and Ocean, with Light selected on the fresh install. After the first reopening, all four settings are as set and the game shows the Dark skin. After the second, it shows Ocean.

**AT-59 Stats and lesson progress persist** (App)
- Steps: after AT-53 and AT-56, kill the app and reopen.
- Expected: stats and lessons completed are unchanged.

**AT-60 Damaged save** (Core, App)
- Steps: replace the saved puzzle with unreadable data. Then with readable data holding impossible values (a digit 12, a cell index 99, a negative timer). Start the game each time.
- Expected: the game starts without crashing on the title screen, and there is no puzzle in progress: PLAY starts a new puzzle at the last level started instead of resuming one. Settings, stats and lesson progress load normally.

### Flow and lessons

**AT-61 New puzzle while one is in progress** (App)
- Steps: with a puzzle in progress, tap New puzzle and choose Hard. Tap Keep playing. Do it again and tap Start new. Then, with no puzzle in progress, tap New puzzle and choose Easy.
- Expected: level select shows five levels, all open. The dialog reads "Your {old level} puzzle is in progress. Start a new Hard puzzle? The current one will count as started, not completed." (15.2 lists the strings for all five levels). Keep playing returns to the old puzzle unchanged. Start new abandons it as AT-54 describes and starts a Hard puzzle. With nothing in progress, Easy starts with no dialog.

**AT-62 First launch** (App)
- Steps: fresh install. Launch and tap PLAY. Kill the app before answering. Launch again, tap PLAY and tap Skip. Kill and launch again, and tap PLAY. Tap Pause, then Menu, and open the Lessons screen. Then fresh install again, launch, tap PLAY and tap Start lesson. Leave the lesson.
- Expected: each launch opens the title screen, never the offer. The offer shows on the first PLAY and again on the first PLAY after the kill. Skip goes straight into a new Easy puzzle. After the next launch, PLAY resumes that puzzle and the offer never shows again. Lesson 1 is in the Lessons screen. Start lesson opens lesson 1, and leaving it shows the main menu. The full title screen flow is AT-72 to AT-76.

**AT-63 Lesson wrong answers** (App)
- Steps: in a lesson step, do each of these wrong taps in turn: select a different cell; with the taught cell selected, tap a wrong digit; in a Cross Out step, cross a candidate that should stay open; tap the mode toggle when switching is not part of the answer. Then do the right taps.
- Expected: each wrong tap changes nothing: the board, the ring, the selection and the mode stay as they were. The lesson's short explanation shows and the step stays. Selecting another cell leaves the taught cell selected. There is no way to fail. The right taps move the lesson on, and finishing the last step's answer counts the lesson as finished.
- Steps, part 2: complete a step's answer, and before tapping Next, tap a different cell, a digit, the mode toggle, Erase and Undo.
- Expected, part 2: the praise line and Next stay. Nothing changes on the board, the ring, the selection or the mode, and no explanation shows. Tapping Next moves on.

**AT-64 Lessons and the puzzle in progress** (App)
- Steps: Auto Cross on and a puzzle in progress at 2:00. Open a lesson that has empty cells next to digits and spend a minute in it. Leave and tap Continue.
- Expected: no candidate in the lesson is crossed by Auto Cross. The lesson shows no timer, score or Hint button. The puzzle in progress is unchanged and its timer still shows 2:00.

**AT-65 Rotation lock** (App, on a phone)
- Steps: with auto-rotate on, turn the phone to landscape on the title screen, on the main menu, during a puzzle, in a lesson and with a dialog open.
- Expected: the screen stays portrait. Nothing moves or changes, and the timer is unaffected.

**AT-66 Tiny and huge screens** (App)
- Steps: run in portrait at three sizes, each with safe area insets for a notch and a gesture bar: 320 by 568 dp; 360 dp wide on a screen tall enough that the width sets the board's size (for example 360 by 800 dp); and 1024 by 1366 dp. At each size play a few moves and open every screen. At 360 dp wide, also run the contrast script and measure the candidate digits.
- Expected: at all three sizes the whole board, the HUD and the pad show without scrolling. Cells are square. Nothing overlaps, is cut off, or sits under the notch or gesture bar. Input works. 320 by 568 dp is the smallest screen the game must fit and work on; candidate size and contrast are not judged there. Readability, meaning candidate size and contrast, is judged at 360 dp wide: the contrast script passes, and the candidate digits are no smaller than the minimum in docs/DESIGN_SYSTEM.md.

### Completion labels

**AT-67 New best labels** (Core, App)
- Steps (Core): start with no Easy stats. Record the six Easy completions of the table in 12.1, in order, and note the labels each one gets. Then Reset Stats and record one more Easy completion: 6:41 (401 s), 2 hints, score 208.
- Steps (App): start with no Beginner completions (fresh install, or after Reset Stats). Complete a Beginner puzzle using one hint. Complete a second Beginner puzzle faster than the first, using no hints. Complete a third Beginner puzzle more slowly than the second, using one hint.
- Expected (Core): the labels are, in order: none; none; New best score only; New best time only; both; none. Before the reset the Easy row shows best time 4:00 and best score 333. The completion after the reset gets no label.
- Expected (App): the first completion screen shows no label. The second shows both "New best time" and "New best score", because it is faster and its score is at least 20 higher (no hint cost, and a time bonus at least as large). The third shows no label. The Beginner stats then show the second puzzle's time and score as the bests.

### Window shapes

These run on a Galaxy Z Fold5, or in the editor with the window set to each size in dp and the stated insets. "Status bar" is a 32 dp inset at the top, "gesture bar" a 24 dp inset at the bottom, "taskbar" a 48 dp inset at the bottom in place of the gesture bar. Measure sizes on a screenshot, converting pixels to dp by the screen density (2.625 on the Fold5).

**AT-70 Window shapes** (App)
- Steps: run the game in each window below. In each, start or continue a Medium puzzle, select a cell, place a digit, cross a candidate, buy a hint and leave it on screen, then open the pause menu, Settings, the main menu, the title screen, the Info screen, the About screen, level select, the Scores screen with its three tabs, the Daily screen, the lessons list, a lesson, and the "Start a new puzzle?" dialog. Complete a Beginner puzzle in at least one stacked window and one side by side window to see the completion screen. Then, mid puzzle with a hint on screen, change the window from the inner full screen to the inner top half and back.

| Window (dp) | Insets | Expected arrangement |
| --- | --- | --- |
| 320 by 568 | status bar, gesture bar | Stacked |
| Cover, full, 344 by 882 | status bar, gesture bar | Stacked |
| Cover, top two thirds, 344 by 588 | status bar | Stacked |
| Inner, full, 690 by 829 | status bar, gesture bar | Stacked |
| Inner, full, 690 by 829 | status bar, taskbar | Stacked |
| Inner, left or right half, 345 by 829 | status bar, gesture bar | Stacked |
| Inner, two thirds wide, 460 by 829 | status bar, gesture bar | Stacked |
| Inner, top half, 690 by 400 | status bar | Side by side |
| Inner, bottom half, 690 by 400 | gesture bar | Side by side |
| Inner, top two thirds, 690 by 553 | status bar | Side by side |
| 700 by 420 | none | Side by side |

- Expected: each window shows the arrangement in the table, and the board sizes match the table in docs/DESIGN_SYSTEM.md section 4.11 within 1 dp. Stacked: header row and band, board, pad, top to bottom. Side by side: the board at the left, and at the right the header row, the band with the level sticker, and the pad; the header row reads Pause, time, score, Hint from the board outward, with the coffee cup in the band under Pause, so Hint is at the far end and never next to the board. In every window and on every screen: the board's cells are square; every control other than a cell has a touch area of at least 48 by 48 dp; nothing overlaps, is cut off, or sits under an inset; the hint panel never covers a cell; every input works as in a stacked window. Changing the window shape mid puzzle keeps every digit, ring mark, the selection, the mode, the hint on screen with its highlights, the score and the undo history; the timer is not reset, and it stops only if the game lost focus, in which case the pause menu is showing.

**AT-71 Too small window** (App)
- Steps, part 1: on the inner full screen, start a Medium puzzle, place a digit, cross a candidate, buy a hint and leave it on screen, and play until the timer shows about 1:00. Change the window to the cover screen's top half (344 by 430 dp, status bar). Wait 30 s. Tap the middle of the message, tap where the pad was, and press Back. Grow the window back to the inner full screen. Note the timer, then tap Resume and undo twice.
- Expected, part 1: the moment the window shrinks, a full screen message reads exactly "This window is too small. Make it bigger to play." and the timer stops. The taps and Back change nothing, play no sound and do not resume. After the window grows, the message is gone and the pause menu is showing, with the same time as when the window shrank. After Resume the board shows the same digit, the same crossed candidate and the same hint, the timer runs on from that time, the score was charged for one hint only, and the two undos reverse the cross and then the placement.
- Steps, part 2: repeat the shrink and grow with each other too small window: the cover screen's bottom half (344 by 430 dp, gesture bar), the inner screen one third wide (230 by 829 dp, status bar and gesture bar) and the inner screen's bottom third (690 by 276 dp, gesture bar). Do it once on the main menu, once in a lesson in the middle of a step, once with the "Start a new puzzle?" dialog open, and once while a Hard puzzle is being made.
- Expected, part 2: each of those windows shows the message, and every tap on it does nothing. When the window grows, the main menu, the lesson on the same step, and the dialog with nothing chosen are back exactly as left. The Hard puzzle opens behind the pause menu with the timer at 0:00, and the timer starts only after Resume.

### Title screen

**AT-72 Title screen on every start** (App)
- Steps: fresh install and launch. Kill the app and launch again. Start a puzzle, play a little, kill the app and launch again. Then, mid puzzle, send the app to the background without killing it and come back. Last, on the title screen, press Android Back.
- Expected: every launch opens the title screen: the wordmark, the hero, then PLAY, MENU, INFO, ABOUT and Buy me a coffee, top to bottom, with Buy me a coffee less prominent than the other four, no Continue button and no lesson offer. Coming back from the background without a kill shows the puzzle with the pause menu open, not the title screen. Back on the title screen closes the app, and on the next launch the puzzle is still in progress (PLAY resumes it).

**AT-73 The first PLAY offers lesson 1** (App)
- Steps: fresh install, launch, tap PLAY. Press Android Back. Tap PLAY again. Kill the app, launch, tap PLAY. Tap Skip. Note the level, score and timer. Kill the app, launch, tap PLAY. Then fresh install again, launch, tap PLAY, tap Start lesson, leave the lesson, press Back on the main menu, and tap PLAY.
- Expected: the offer reads "New to Sudoku? Lesson 1 shows you how to play." with Start lesson and Skip. Back returns to the title screen without answering, and the offer shows on the next PLAY and again after the kill. Skip goes straight into a new Easy puzzle (score 200, timer from 0:00), with no main menu in between, and Easy Started goes up by 1. After the next launch PLAY resumes that puzzle and the offer never shows again. On the second install, Start lesson opens lesson 1, leaving it shows the main menu, Back shows the title screen, and PLAY starts a new Easy puzzle with no offer.

**AT-74 PLAY resumes the puzzle in progress** (App)
- Steps: in a puzzle, select a cell, switch to Cross Out, and play until the timer shows 2:00. Note Started for its level. Tap Pause, then Menu, then press Back. On the title screen wait 30 s, open INFO for 30 s, go back, open ABOUT, go back. Tap PLAY. Then tap Pause, Menu, Back again, kill the app, launch it and tap PLAY.
- Expected: both times PLAY opens the same puzzle with no dialog and no making a puzzle card: every digit and ring mark as left, the same cell selected, Cross Out on, and the timer running on from the time it showed when the player tapped Pause (2:00 the first time), never counting the time on the title, Info or About screens. Started is unchanged.

**AT-75 PLAY starts a new puzzle at the last level started** (Core, App)
- Steps (Core): save settings with the last level Hard and load them. Then load settings where the last level is missing, is 7, is -1 and is the text "Hard". Then Reset Stats with the last level Medium.
- Expected (Core): Hard loads as Hard. Each of the four damaged values loads as Easy, and the other settings load normally. Reset Stats leaves Medium.
- Steps (App): with the lesson offer answered and a puzzle in progress, tap Pause, Menu, New puzzle, choose Beginner and tap Start new. Complete the Beginner puzzle. Kill the app on the completion screen. Launch, note Beginner Started, and tap PLAY twice quickly. Then tap Pause, Menu, New puzzle, choose Medium and tap Start new. Tap Pause, Menu, Back, and PLAY.
- Expected (App): after the relaunch PLAY starts one new Beginner puzzle (score 100, timer from 0:00), the making a puzzle card shows if making it takes a moment, and Beginner Started goes up by exactly 1, so the second tap started nothing. The last PLAY resumes the Medium puzzle.

**AT-76 Main menu and Back** (App)
- Steps: with a puzzle in progress at a time T, tap Pause, then Menu. Open Scores, then its Stats tab, and press Back. Press Back on the main menu. On the title screen tap MENU, note the level's Started on the Stats tab, go back, wait 30 s on the main menu and press Back. Tap PLAY and complete the puzzle. On the completion screen tap Menu, then press Back. Tap MENU.
- Expected: the main menu shows Continue full width, then New puzzle and Daily as a row of two, Lessons and Scores as a row of two, and Settings and About as a row of two, then the small Buy me a coffee, whether reached by Pause and Menu or by MENU. Back on Scores returns to the main menu. Back on the main menu opens the title screen every time and never closes the app. MENU starts no puzzle and leaves Started unchanged. PLAY resumes the puzzle at T, not counting the time on the main menu. After the completion, the main menu reached by MENU has no Continue.
- Steps, part 2: fresh install, launch, tap MENU, press Back, tap PLAY.
- Expected, part 2: MENU opens the main menu with no lesson offer and no Continue. The offer shows on the PLAY that follows.

**AT-77 Info screen** (App)
- Steps: on the title screen tap INFO. Read the whole screen, scrolling to the end, at 320 by 568 dp and at 360 by 800 dp. Press Back. Then check the 15.5 text against the GDD: the levels' points, hint costs and par times against 9.1; the Easy example with the formula in 9.2; the skin names against the Settings skin picker; the lesson titles against the Lessons screen.
- Expected: the Info screen opens over the title screen and shows the text of 15.5 word for word, with its eighteen headings in order, from How to play to Settings (the three added in version 1.1 are Counts, flash and sounds, Daily puzzles, and Scores and trophies), and none of the bracketed section numbers. Every line can be reached by scrolling and nothing is cut off. Back returns to the title screen. The numbers match 9.1 exactly, the example gives 160 plus 50, which is 210, as in 9.3, and the skin names and lesson titles match the screens. The text has no em dash and no double hyphen.

**AT-78 About screen** (Core, App)
- Steps (App): turn on airplane mode. On the title screen tap ABOUT. Read the whole screen, scrolling to the end. Tap the email address, the privacy address, the source address, the card's other lines, and every web address in the notices. Press Back. Repeat the reading in a 320 by 568 dp window and in the 690 by 400 dp window of AT-70. (The Buy me a coffee button is AT-86. About from other screens is AT-89.)
- Steps (Core): build the About screen's text and compare it with the NOTICE and COPYING files at the root of the repo, with what the engine returns at run time and with the project's version setting.
- Expected: in order: "Sudoku"; "Version" followed by the version in the project settings; "Designed and written by Bart Basi."; "Copyright 2026 Play, Inc." with nothing after it; the paragraph of 15.6 word for word; "Sudoku is free software under the GNU General Public License, version 3, with additional terms. It comes with no warranty. The license and its terms are below. Source code: github.com/bartbasi/Sudoku"; "If you enjoy it and want to support the game, you can buy me a coffee." followed by the Buy me a coffee button; "Questions, feedback and notices: bartbasi@gmail.com"; "Privacy policy: bartbasi.github.io/Sudoku/privacy"; "Made with the Godot Engine." as the last line of the card; the heading "Open source notices" with no sentence under it; the caption "Sudoku" and the text of NOTICE; the caption "GNU General Public License, version 3" and the text of COPYING; a rule; the caption "Godot Engine" and the engine's license; the heading "Third party components" and the component notices; the heading "Licenses" and the license texts. "All rights reserved" appears nowhere on the screen. "Designed and written by Bart Basi." and "Copyright 2026 Play, Inc." show in full at every size tried, never cut off, shortened or hidden. The NOTICE and COPYING texts match the files word for word, and the engine's notices are not empty, list the third party components the engine reports and match what the engine returns word for word, all including their own web addresses; the only difference allowed is that line breaks inside a paragraph are joined. The card (from "Sudoku" to "Made with the Godot Engine.") contains no "http" and no "www", and the coffee address is not shown as text. The email, privacy and source addresses are plain text: tapping them, any other line of the card, or anywhere in the notices, including on every web address there, opens nothing and does nothing. The only things that react to a tap are Back and the Buy me a coffee button. The screen works in airplane mode. Back returns to the title screen. A search of the repo for the first line of the engine's license text, as the screen shows it, finds nothing.

**AT-86 Buy me a coffee** (App)
- Steps, part 1: fresh install. Tap MENU, New puzzle, Easy, so the lesson offer is not yet answered. Select a cell, switch to Cross Out and play until the timer shows 2:00. Go to the title screen (Pause, Menu, Back). Note Easy Started. With the phone online and `adb logcat` running, tap Buy me a coffee. Read the browser's address bar and the intent line in the log. Switch back to Sudoku with the recent apps button. Then tap ABOUT, scroll to the button, tap it, and switch back to Sudoku the same way. Press Back, then tap PLAY.
- Expected, part 1: each tap opens the phone's web browser on exactly https://buymeacoffee.com/playinc, with nothing added to the address, and the log shows one view intent with that address per tap. Nothing else happens in the game. Switching back shows the title screen the first time and the About screen the second time, as left, with no dialog and no lesson offer. PLAY then shows the lesson 1 offer, so the coffee taps did not answer it. After Skip, the Easy puzzle is as left: every digit and mark, the same cell selected, Cross Out on, the timer running on from 2:00 and never counting the time in the browser. Easy Started is unchanged, and Settings and Stats are as before.
- Steps, part 2: turn on airplane mode. Tap Buy me a coffee on the title screen, switch back, then tap it on the About screen and switch back.
- Expected, part 2: each tap opens the browser, which shows its own offline page. The game shows no message and no error, and switching back shows the screen as left.
- Steps, part 3: with no puzzle in progress, on the title screen tap PLAY and at once tap Buy me a coffee, several times, while the making a puzzle card shows.
- Expected, part 3: the browser does not open. The new puzzle starts as AT-75 describes, and its level's Started goes up by exactly 1.
- The coffee buttons on the other screens are AT-87, and the play screen's coffee cup is AT-88.

**AT-87 Buy me a coffee on the main menu, pause menu, Settings and completion screen** (App)
- Steps, part 1: with the lesson offer answered, start an Easy puzzle, select a cell, switch to Cross Out and play until the timer shows 2:00. Note Easy Started and the stats. With the phone online and `adb logcat` running, tap Pause. On the pause menu tap Buy me a coffee, then switch back to Sudoku with the recent apps button. Tap Settings, tap Buy me a coffee there and switch back. Tap About, tap its Buy me a coffee and switch back. Press Back twice. Tap Menu. On the main menu tap Buy me a coffee and switch back. Tap Settings, tap Buy me a coffee and switch back. Press Back, then tap Continue.
- Expected, part 1: on each screen the button comes after the screen's own buttons and is less prominent than them: the pause menu reads Resume, Settings, Menu, About, Buy me a coffee; the main menu reads as AT-76 states; Settings reads as AT-79 states. Each tap opens the phone's web browser on exactly https://buymeacoffee.com/playinc, and the log shows one view intent with that address per tap. Each switch back shows the screen the button was on, as left, with no dialog. Every time the pause menu shows, its time reads 2:00. After Continue the puzzle is as left: every digit and mark, the same cell selected, Cross Out on, and the timer running on from 2:00, never counting the time in the browser or on the other screens. Easy Started, the other stats and every setting are unchanged.
- Steps, part 2: complete the Easy puzzle. On the completion screen tap Buy me a coffee and switch back. Open the Stats tab from the main menu (Menu, Scores, Stats).
- Expected, part 2: the button sits under Play again and Menu and is less prominent than them. The tap opens the browser as in part 1. Switching back shows the same completion screen, with the same level, time, score parts, hints and labels. Stats show the completion counted once: Easy Completed went up by exactly 1.
- Steps, part 3: turn on airplane mode. Tap Buy me a coffee once on the pause menu of a new puzzle, once on Settings and once on the main menu, switching back each time.
- Expected, part 3: each tap opens the browser, which shows its own offline page. The game shows no message and no error, and switching back shows the screen as left.
- Steps, part 4: complete a Beginner puzzle. On the completion screen tap Play again and at once tap where Buy me a coffee was, several times, while the making a puzzle card shows. Then do the same after choosing Medium in level select from the main menu (with no puzzle in progress), tapping the main menu's Buy me a coffee position.
- Expected, part 4: the browser never opens. Each new puzzle starts with the timer at 0:00, not paused, and its level's Started goes up by exactly 1.

**AT-88 The coffee cup pauses first** (App)
- Steps, part 1: start a Medium puzzle. Select a cell, switch to Cross Out, cross a candidate, and play until the timer shows about 1:00. Note the score. With `adb logcat` running, tap the coffee cup in the band under Pause and note the time it showed. Stay in the browser for 30 s, then switch back to Sudoku with the recent apps button. Wait 30 s on the pause menu. Tap Resume. Undo once.
- Expected, part 1: the tap stops the timer, hides the board and opens the pause menu, and the browser opens on exactly https://buymeacoffee.com/playinc, with one view intent in the log. Switching back shows the pause menu with the time noted at the tap, and it does not change while the pause menu shows. After Resume the timer runs on from that time, the same cell is selected, Cross Out is on, and the score is unchanged. The one undo reverses the cross, so the tap made no undo step.
- Steps, part 2: tap the coffee cup, then, from the browser, open recent apps and swipe Sudoku away. Launch Sudoku and tap PLAY.
- Expected, part 2: the launch opens the title screen. PLAY resumes the puzzle with the timer within one second of the time it showed at the tap.
- Steps, part 3: look at the header row and the band in a 320 by 568 dp window, a 360 by 800 dp window and the 690 by 400 dp window of AT-70. Buy a hint and look again; press Back, then Resume. Close the hint. Turn Show candidates off and look again. Open a lesson from the Lessons screen.
- Expected, part 3: the header row has no coffee cup. Stacked, it reads Hint, time, score, Pause, left to right, and the band under it has the level sticker at the left and the coffee cup at the right, under Pause. Side by side, the header row reads Pause, time, score, Hint from the board outward, and the band has the coffee cup at the board end, under Pause, and the sticker at the other end. The coffee cup has the size and 48 by 48 dp touch area of Pause, and nothing overlaps or is cut off. While the hint shows, the hint panel covers the coffee cup together with Pause, and Back still opens the pause menu. With Show candidates off the coffee cup is still there. The lesson shows no coffee cup and no Pause.
- Steps, part 4: with the lesson offer answered and no puzzle in progress, tap PLAY on the title screen and, while the making a puzzle card shows, tap where the coffee cup sits, several times.
- Expected, part 4: the browser does not open and nothing pauses. The puzzle's board appears with the timer at 0:00 and running, and no pause menu shows.

**AT-89 About from the main menu, pause menu and Settings** (App)
- Steps, part 1: start a Hard puzzle and play until the timer shows about 3:00. Tap Pause and note the time T. Tap About, scroll to the end, wait 60 s and press Back. Tap Settings, tap About, wait 30 s, press Back, then Back again. Tap About once more, send the app to the background for 30 s, come back, and press Back. Tap About again, shrink the window to 344 by 430 dp (as in AT-71), grow it back, and press Back. Tap Resume.
- Expected, part 1: every About is the screen of 15.6, exactly as AT-78 describes. The first Back returns to the pause menu; from About opened in Settings, Back returns to Settings and Back again to the pause menu. Coming back from the background shows About as left, and Back then returns to the pause menu. When the window grows back, About shows as left, and Back returns to the pause menu. Every time the pause menu shows, its time reads T. After Resume the timer runs on from T and never counted the time on About or Settings.
- Steps, part 2: tap Pause, then Menu. On the main menu tap About, then press Back. Tap Settings, tap About, press Back, then Back again, then Back once more. On the title screen tap ABOUT and press Back. Tap PLAY.
- Expected, part 2: the main menu shows About next to Settings, in the row of two above Buy me a coffee. Back on About returns to the main menu; from About opened in Settings, Back returns to Settings, Back again to the main menu, and Back once more to the title screen. ABOUT on the title screen still returns to the title screen. PLAY resumes the Hard puzzle at the time it showed when Pause was tapped in part 2. No puzzle started, and the level's Started, the other stats and every setting are unchanged.

### Show candidates

**AT-79 The Settings row and its default** (App, Core)
- Steps (App): fresh install. Open Settings from the main menu. Read the rows top to bottom. Turn Show candidates off, kill the app, launch it and open Settings again. Turn it on, kill, launch, open Settings.
- Expected (App): the rows are Sound, Show candidates, Light candidates, Auto Cross, Skin, Reset stats, followed by the About button and then the small Buy me a coffee button (15.7). The row's name is "Show candidates", its switch is on, and the line under it reads exactly "Shows the candidate ring in empty cells. Off, every tap places a digit. Your marks stay." After each relaunch the switch is as it was set. No other setting changed.
- Steps (Core): save settings with Show candidates off and load them. Then load settings where Show candidates is missing, is the text "false", and is an empty list.
- Expected (Core): off loads as off. Each damaged value loads as on, and the other settings load normally.

**AT-80 What hiding shows and hides** (App)
- Steps: Auto Cross on. In a Beginner puzzle, cross two candidates by hand in E, restore one candidate in F that Auto Cross had crossed, place a digit d in G, and place a digit in H that clashes with a given, so a conflict shows. Select G. Take a screenshot. Open the pause menu, Settings, turn Show candidates off, go back and Resume. Take a second screenshot. Tap a digit in a fresh empty cell, then tap Erase.
- Expected: in the second screenshot no empty cell shows any small digit or any X. The givens, the placed digits, G's selection, its row, column and box, the same digit highlight on every other d, and the conflict marks look exactly as in the first screenshot. The mode toggle is gone and the pad's other controls still work. Every control left has a touch area of at least 48 by 48 dp and nothing overlaps. The digit tap places the digit with the click, and Erase removes it. The score and the timer are not affected.

**AT-81 Turning it off in Cross Out** (App, Core)
- Steps (App): select E, switch to Cross Out and cross 3 in E. Open the pause menu, Settings, turn Show candidates off, go back and Resume. Tap 6. Tap Undo twice. Turn Show candidates on. Then switch to Cross Out again, open the main menu (Pause, Menu), open Settings there, turn Show candidates off, go back and tap Continue. Kill the app, launch it and tap PLAY.
- Expected (App): after the first Resume, E is still selected with the Place look and the toggle is hidden. Tapping 6 places 6 in E. The first undo empties E, and the second undo reverses the cross of 3 (E stays selected, nothing else shows), so the mode switch made no undo step. After turning it on, the toggle shows Place and E's ring is all open. After Continue the puzzle is in Place mode, and it is still in Place after the relaunch.
- Steps (Core): a session in Cross Out with two undo steps. Call App.set_show_candidates(false). Then call App.set_show_candidates(true).
- Expected (Core): after the first call the session's mode is Place, the undo history still has two steps, and the saved puzzle has mode Place. After the second call the mode is still Place.

**AT-82 Marks are kept and Auto Cross works out of sight** (App)
- Steps: run SC-1 of section 4.5 on Position B, or in a real puzzle: in E cross by hand one digit ruled out in E and one that is not, then turn Show candidates off. Turn Auto Cross on from the pause menu's Settings. Place a digit d in an empty peer of E where d clashes with nothing and is open in E. Turn Show candidates on.
- Expected: with SC-1, X's ring is exactly as SC-1 step 6 states. In the real puzzle, E's two hand crosses are unchanged and keep the hand look, E's d is crossed by Auto Cross, and every other ruled out candidate of E and of every other empty cell is crossed by Auto Cross. Nothing else changed on any ring. While candidates were hidden, the Auto Cross switch could be turned on and off.

**AT-83 Undo while hidden** (App)
- Steps: run SC-2 of section 4.5 on a new puzzle with no undo steps yet: in Cross Out cross 1 in E, select F and cross 5 in F. Turn Show candidates off. Tap Undo twice, then turn Show candidates on.
- Expected: the first undo selects F and nothing else visible changes; the second selects E. Undo is then disabled. After turning it on, E's 1 and F's 5 are open and the mode is Place.

**AT-84 A hint while hidden** (App)
- Steps: Show candidates off and Auto Cross off. Start a Medium puzzle. Tap Hint until a hint names Pointing, Claiming or Naked pair, placing the digit of each placement hint (which closes it) and noting the score after each hint. With the elimination hint on screen, take a screenshot. Turn Show candidates on from the pause menu's Settings and Resume. Turn it off again and Resume. Close the hint. Then, in an empty cell, place a digit that clashes with a given in its row, so it is surely wrong (as AT-41), and tap Hint.
- Expected: every hint costs 80, the same as with the switch on. While a placement hint is on screen, no small digit shows anywhere. With the elimination hint on screen, the only small digits on the board are, in each target cell, the candidates the hint text says to cross, in the hint cross look; the target and reason cells are marked as usual. Turning the switch on shows every ring with the same highlights and no new charge; turning it off again shows only those candidates again. Closing the hint leaves no small digit anywhere. The wrong digit hint shows no small digit.

**AT-85 Lessons always show the ring** (App)
- Steps: with a puzzle in progress, turn Show candidates off. Open lesson 2 (the candidate ring) from the Lessons screen and play it through. Leave and tap Continue.
- Expected: in the lesson every empty cell shows its ring and the mode toggle shows. Crossing in Cross Out works and the lesson accepts Bart's example as AT-14 says. Back in the puzzle the rings are hidden, the toggle is hidden, and Settings still shows Show candidates off.

### Version 1.1: scoreboard

Unless a test says otherwise, these use the defaults of section 16 and a phone whose date is 2 Dec 2026. Core tests give the code a date instead of using the clock.

**AT-90 Scoreboard entries and places** (Core)
- Steps: with an empty scoreboard, add these completions in order, each with its final score from section 9: (1) Easy, 9:00 (540 s), 1 hint; (2) Hard, 22:30 (1350 s), 2 hints; (3) Medium, 15:00 (900 s), 1 hint; (4) Beginner, 7:00 (420 s), 5 hints; (5) Medium, 25:00 (1500 s), 0 hints. After each, note the place returned and the total score.
- Expected: the scores are 210, 595, 420, 12 and 400. The places are 1, 1, 1, 1 and 2 (each is the first entry of its level, except the last, which is below the 420). The totals are 210, 805, 1225, 1237 and 1637. The overall top ten reads 595 (Hard), 420 (Medium), 400 (Medium), 210 (Easy), 12 (Beginner). The Medium list reads 420, 400. Each entry keeps its score, level, seconds, hints, date and daily flag.

**AT-91 Order, ties and the limit of ten** (Core)
- Steps, part 1: continue AT-90 with (6) Medium, 24:00 (1440 s), 0 hints, then (7) the same again: Medium, 24:00, 0 hints.
- Expected, part 1: both have score 400 (over par, so no time bonus). Entry 6 gets place 2 (400 in 1440 s beats 400 in 1500 s) and entry 5 moves to place 3. Entry 7 gets place 3, below entry 6, because with an equal score and an equal time the older entry stays above, and above entry 5. The Medium list is 420, 400 (1440 s, entry 6), 400 (1440 s, entry 7), 400 (1500 s). The total is 2437.
- Steps, part 2: fill the Beginner list with ten entries scoring from 100 down to 91, one point apart. Then add Beginner, 7:00, 5 hints (score 12). Then add Beginner, 0:01, 0 hints.
- Expected, part 2: the first add returns 0 and the list is unchanged, but the total score goes up by 12. The second scores 100 plus a bonus of 99 (floor(100 times 479 / 480)), which is 199, gets place 1, and the entry that was tenth (91) falls off the list. The total still includes the 91.
- Steps, part 3: add entries so that more than ten overall are in the five lists, with some equal scores.
- Expected, part 3: the overall list has exactly ten entries, ordered by the same rule.

**AT-92 Nothing is recorded for an abandoned puzzle or a lesson** (App)
- Steps: note the Top 10 and the total score. Start a Medium puzzle, play a little, then New puzzle, Easy, Start new. Finish a lesson. Then complete the Easy puzzle.
- Expected: after the abandon and the lesson, the Top 10 and the total score are unchanged. After the Easy completion there is exactly one new entry, and the total went up by its score.

**AT-93 The Top 10 tab** (App)
- Steps: on a fresh install, open Scores. Look at the Top 10 tab. Then complete a Beginner puzzle with one hint, and an Easy puzzle with none. Open Scores again and step through the levels with the arrows. Check the rows against the completion screens. Complete a daily puzzle and look again.
- Expected: the fresh tab shows the stepper on "All levels", the text "No scores yet. Solve a puzzle to get on the board." and "Total score" with 0. After the two completions, All levels lists both, the higher score first, and the total is their sum. Each row shows its place, its score, and a second line with the level, the time as m:ss, "1 hint" or "0 hints", and the date as "2 Dec 2026". The left arrow is off on All levels and the right arrow is off on Expert. Beginner shows one row, Medium shows the empty text, and the total line is the same in every view. The daily puzzle's row carries the tag "Daily". The tab opens on All levels every time.

**AT-94 The scoreboard persists, and a damaged file** (Core, App)
- Steps (App): after AT-93, kill the app and reopen it, and look at the Top 10. Then replace the saved scoreboard with unreadable data, and with readable data holding an entry with score 99999 for a Beginner puzzle, a level 9, and a date "2026-13-45", and start the game each time.
- Expected (App): after the reopen the rows and the total score are as before. Unreadable data gives an empty board with total 0. In the second file the three impossible entries are dropped, the valid ones are kept, and a total below the sum of the kept entries is raised to it. The game does not crash, and the stats, trophies and daily log load normally.
- Steps (Core): load a scoreboard file with twelve valid Easy entries in the wrong order.
- Expected (Core): the list holds the ten best, in order.

**AT-95 Reset stats and the scoreboard** (App)
- Steps: have stats, Top 10 entries, an earned trophy, a solved daily date with a streak and one finished lesson. Open Settings, Reset stats, and read the dialog. Tap Cancel. Then Reset stats again and tap Reset. Look at Scores, the Daily screen and Lessons. Complete a puzzle.
- Expected: the dialog reads "Reset all stats and scores? This cannot be undone." with Cancel and Reset. Cancel changes nothing. After Reset the stats are cleared as AT-55 says, the Top 10 is empty and the total is 0, but the trophies are all still earned, the Daily screen shows the same solved dates and the same streaks, and the lesson is still finished. The next completion gets place 1, its level's first completion shows no New best label, and a trophy that was already earned is not announced again.

### Version 1.1: daily puzzles

**AT-96 The same puzzles for a date** (Core)
- Steps: for the dates 2026-01-01, 2026-12-02 and 2027-03-15 and each level, ask for the puzzle id twice. Build the puzzle from each id on a second run of the program. Compare with the fixed copy of the ids in tests/puzzles. Check that each puzzle has exactly one solution and grades at its level (AT-49).
- Expected: the same date and level always give the same id and the same givens, on every run. The five levels of a date give five different puzzles, and neighboring dates (for example 2026-12-02 and 2026-12-03) give different puzzles at every level. Two dates exactly 1,000 days apart (2026-12-02 and 2029-08-28) give the same Expert puzzle, and that is allowed. The Expert id always comes from the bank (seed 1 to the bank size). The ids match the fixed copy. Every puzzle passes AT-49. An invalid date or level gives no puzzle.

**AT-97 Playable dates** (Core)
- Steps: with today 2026-12-02, ask whether these are playable: 2025-12-31, 2026-01-01, 2026-06-15, 2026-12-02, 2026-12-03, 2027-01-01, "2026-02-30", "2026-1-5", "" and the number 20260101. Repeat with today "".
- Expected: only 2026-01-01, 2026-06-15 and 2026-12-02 are playable. With today "" nothing is.

**AT-98 The streak examples** (Core)
- Steps: with an empty daily log, run example S-1 of 18.4: record a solve on each of 2026-11-28, 2026-11-29, 2026-11-30 and 2026-12-01, each with today equal to that date. Ask for the streaks with today 2026-12-02. Record a solve on 2026-12-02 with today 2026-12-02, then a second level on the same date.
- Expected: before today's solve the current streak is 4 and the best is 4. After the first solve of 12-02 the call returns true, the current streak is 5 and the best is 5. The second level returns false and changes no streak.
- Steps, part 2 (a skipped day): with an empty log, record on-time solves on 11-24, 11-25, 11-26, 11-27, then 11-29, 11-30 and 12-01 (each with today equal to its date). Ask with today 12-02. Record 12-02 on time.
- Expected, part 2: with today 12-02 the current streak is 3 and the best is 4. After 12-02 the current streak is 4 and the best is 4. With the 12-02 solve left out and today 12-03, the current streak is 0 and the best is 4.
- Steps, part 3 (an old day played late): in the part 2 log without 12-02, record a solve for 11-28 with today 2026-12-02.
- Expected, part 3: the call returns true (the first solve of that date). 11-28 is done and not on time. With today 12-02 the current streak is still 3 and the best is still 4, because 11-28 does not join the runs. Then record 12-02 on time: the current streak is 4, the best 4.

**AT-99 Done dates and the best result** (Core)
- Steps: record 2026-12-02 level Hard with score 595 and 1350 s, today 2026-12-02. Record the same date and level with score 933 and 1200 s. Record it again with score 500 and 900 s. Record it with score 933 and 1100 s. Record Easy for the same date.
- Expected: the date is done after the first. The best for Hard becomes 933 and 1200 s, stays after the 500, then becomes 933 and 1100 s (the same score, the shorter time). The Easy record returns false (the date's first solve was the Hard one), levels_done is 2, and is_level_done is true for Hard and Easy only.

**AT-100 The Daily screen** (App)
- Steps: with today 2 Dec 2026 and no daily solved, open Daily from the main menu. Look at everything, then tap the arrows through every month. Select 1 Dec, then 2 Dec, then tap 3 Dec. Solve the Beginner daily of 2 Dec. Come back to the Daily screen.
- Expected: the title is "Daily puzzles". The streak card shows "Streak" and "Best streak", both "0 days". The calendar shows "December 2026", weeks start on Monday, the 1st is under Tue, today is marked and selected, and the day card's heading is "Today" over five rows Beginner to Expert, each reading "Not solved yet". The left arrow is off in January 2026 and the right arrow is off in December 2026; January 2026 starts under Thu. Selecting 1 Dec makes the heading "1 Dec 2026". Tapping 3 Dec, and every later day, does nothing: it cannot be selected and nothing starts. After the solve, 2 Dec shows its done mark, the Beginner row reads "Solved: " followed by the points and the time as the completion screen showed them (for example "Solved: 156 points, 3:30"), the streak card shows "1 day" for both, and the other four rows still read "Not solved yet".

**AT-101 Starting a daily puzzle** (App)
- Steps, part 1: with no puzzle in progress, tap the Hard row of today. Note the level sticker and the stats. Then, with that puzzle in progress, tap Pause, Menu, Daily, and tap the Hard row of today again.
- Expected, part 1: the puzzle starts after the making a puzzle card, at 0:00, and its level's Started goes up by 1. The sticker reads "Daily Hard". The second tap resumes the same puzzle exactly as Continue does (the same cells, marks, time), with no dialog and Started unchanged, and the row read "In progress" before it was tapped.
- Steps, part 2: with the daily Hard puzzle in progress, tap the Easy row of today. Read the dialog. Tap Keep playing, then Back. Do it again and tap Start new.
- Expected, part 2: the dialog reads exactly "Your Hard puzzle is in progress. Start the Easy daily puzzle for 2 Dec 2026? The current one will count as started, not completed." with Keep playing and Start new. Keep playing returns to the Hard puzzle, unchanged. Back or a tap outside does the same. Start new abandons the Hard puzzle (its Started stays counted, nothing else changes) and starts the daily Easy puzzle.
- Steps, part 3: with the daily Easy puzzle in progress, go to New puzzle and choose Medium, and read the dialog.
- Expected, part 3: the dialog is the old one of 15.2, reading "Your Easy puzzle is in progress. Start a new Medium puzzle? The current one will count as started, not completed."
- Steps, part 4: tap a daily row, and while the making a puzzle card shows, tap another row several times.
- Expected, part 4: only one puzzle starts and its level's Started goes up by exactly 1.

**AT-102 A daily puzzle is an ordinary puzzle** (App)
- Steps: start an ordinary Medium puzzle from New puzzle, so the last level started is Medium. Start the Hard daily of 2 Dec from the Daily screen and tap Start new on the dialog. Buy one hint and note the cost and the score. Tap Pause, Menu, and look at the Top 10 and Stats. Then abandon the daily: Pause, Menu, New puzzle, Easy, Start new. Then tap Pause, Menu, Back and PLAY.
- Expected: the hint costs 140, as any Hard hint, and the score goes from 700 to 560. The sticker reads "Daily Hard" on the play screen and in the pause menu. Hard Started went up by 1 when the daily's board appeared, and the abandon added no Completed and no Top 10 entry. The daily did not change the last level started: after only the Medium puzzle and the daily, PLAY (with nothing in progress) would start Medium. In this run the Easy puzzle started from New puzzle becomes the last level, so the final PLAY resumes that Easy puzzle.

**AT-103 Completing a daily puzzle** (App)
- Steps: on 2 Dec 2026, with no daily solved yet, solve the Beginner daily of 2 Dec in 3:30 with no hint (score 156). Read the completion screen. Then solve the Easy daily of 2 Dec. Then solve the Beginner daily of 1 Dec (not solved before). Look at the Daily screen, Top 10 and Stats after each.
- Expected: Beginner and Easy Completed go up by 1 each, and both results are on the Top 10 with the tag "Daily". The first completion screen shows "Daily puzzle" with "2 Dec 2026" and "Daily streak" with "1 day", plus the trophy stickers of AT-109. The Easy one shows "Daily streak" "1 day" (a second level the same day does not add a day). The 1 Dec solve shows "Daily puzzle" "1 Dec 2026" and "Daily streak" "1 day" (1 Dec is done but not on time, so today still counts alone). On the Daily screen 1 Dec shows its done mark, and the streak card still shows "1 day" and "1 day".
- Play again on a daily completion screen starts an ordinary puzzle of the same level and sets the last level started.

**AT-104 Playing a solved daily again** (Core, App)
- Steps (Core): record the Hard daily of 2026-12-02 with 595 points in 1350 s. Then record 933 points in 1200 s, then 500 points in 900 s. Compute the second result from section 9: Hard, 20:00, no hints.
- Expected (Core): the second result is 700 plus floor(700 times 600 / 1800) = 233, which is 933. The kept best goes 595, then 933, and stays 933 after the 500.
- Steps (App): solve the Hard daily of 2 Dec. Start the same Hard row again from the Daily screen and solve it more slowly with more hints. Look at the Top 10, Stats, the Daily screen and the completion screen. Do it once more straight after, without finishing any other puzzle between them.
- Expected (App): each replay starts a fresh puzzle on the same board (no marks from the first), counts in Started and Completed, and has its own entry on the Top 10 with the tag "Daily". The Hard row keeps the better result: "Solved: " the better score and its time. The streak and the date's done mark do not change. Each replay shows a place if it earned one, and a replay straight after another counts too: Completed went up by 1 for every one of the three solves.

**AT-105 A daily puzzle in progress survives a restart, and midnight** (App)
- Steps: on a fresh install on 2 Dec 2026, start the Medium daily of 2 Dec, play to 2:00 and kill the app. Launch and tap PLAY. Then change the phone's date to 3 Dec 2026 and finish the puzzle. Read the completion screen and the Daily screen. Then solve the Beginner daily of 3 Dec.
- Expected: PLAY resumes the daily at 2:00. The completion screen shows "Daily puzzle" "2 Dec 2026" and no "Daily streak" line (the streak is 0). 2 Dec is done, but because the first solve was made on 3 Dec it is not on time, so the streak card shows "0 days" and "0 days". 3 Dec is not done and its rows read "Not solved yet". The Beginner daily of 3 Dec completes with "Daily puzzle" "3 Dec 2026" and "Daily streak" "1 day", and the streak card shows "1 day" and "1 day".

**AT-106 When the phone's date changes** (App)
- Steps: with a phone date of 2 Dec 2026 and the dailies of 1 Dec and 2 Dec each solved on their own date (a streak of 2), set the phone's date to 5 Dec 2026. Open Daily. Set it back to 2 Dec, open Daily. Set it to 15 Mar 2025, open Daily and tap the rows. Set it to 2 Dec 2026 again.
- Expected: on 5 Dec the dates 3, 4 and 5 are open, 5 Dec is today, and the streak card shows "0 days" for Streak (3 and 4 Dec were missed) and "2 days" for Best streak. Back on 2 Dec the days after the 2nd cannot be selected, and nothing that was solved is lost. On 15 Mar 2025 the Daily screen shows "The phone's date looks wrong. Daily puzzles need a date from 1 Jan 2026 or later.", no row can start a puzzle, and the rest of the game works. After setting 2 Dec 2026 again everything shows as it did. Nothing crashes at any step.

### Version 1.1: trophies

**AT-107 The twenty trophies** (Core)
- Steps: read every trophy's id, title and description.
- Expected: there are exactly twenty, in the order and with the titles and descriptions of the table in 19.1. Every description is a single sentence of at most about 60 characters, with no em dash and no double hyphen. An unknown id has no title.

**AT-108 When each trophy is earned** (Core)
- Steps: run each case with a fresh trophy case and the stats as they stand after the completion.
  1. The first puzzle ever: Beginner, 3:30 (210 s), no hint, score 156.
  2. An Expert puzzle, 40:00 (2400 s), no hint, score 1111.
  3. A Beginner puzzle in exactly 4:00 (240 s), then in 4:01 (241 s).
  4. A Hard puzzle in exactly 15:00 (900 s), then 15:01.
  5. Scores of 999 and 1000. 
  6. Tenth, fiftieth and hundredth puzzles solved in all.
  7. A puzzle at each of the five levels.
  8. A daily date done; best streaks of 2, 3, 7 and 30; the 31 days of one month done, one of them late.
  9. All five lessons finished.
- Expected: 1 earns First solve, Beginner, On my own and Speedy (210 is under half of 480), in that order. 2 earns First solve, Expert, On my own, Sharp mind and Four digits (the score is 1000 or more), in that order, and no Speedy (2400 s is over half of 2700). 3: 240 s earns Speedy and 241 s does not. 4: 900 s earns Speedy and 901 s does not. 5: 999 does not earn Four digits and 1000 does. 6: Ten down, Fifty club and Century at 10, 50 and 100 solved. 7: Full set when the fifth level is solved. 8: Daily player after the first done date, Three in a row, Full week and Thirty days at the best streak of 3, 7 and 30 (and the best streak counts, so a trophy stays earned after the streak breaks), and Whole month when the last day of the month is done, a late solve included. 9: Graduate when the fifth lesson is finished. A puzzle that used a hint never earns On my own or Sharp mind.

**AT-109 Earned once, kept, and announced** (App)
- Steps: on a fresh install, complete a Beginner puzzle in under 4:00 with no hint. Read the completion screen. Complete a second puzzle in the same way. Open Scores, Trophies. Tap one earned and one locked trophy. Kill the app and reopen. Reset stats. Complete another puzzle.
- Expected: the first completion screen shows one sticker per new trophy, in trophy order, each reading "New trophy: " and the title: "New trophy: First solve", "New trophy: Beginner", "New trophy: On my own", "New trophy: Speedy". The second shows no trophy sticker, because First solve, Beginner, On my own and Speedy are earned already. The Trophies tab shows the earned ones in color with their titles and the others in the locked look. Tapping a trophy opens a dialog with its badge, title and description, and for an earned one also "Earned " and the date, as "Earned 2 Dec 2026", or "Not earned yet" for a locked one. Under the grid the count reads "7 of 20" (the number earned) and the line under it reads "Tap a trophy to see how to earn it." After the reopen and after Reset stats the earned trophies are still earned. After the reset the next completion announces no trophy that was earned before.

**AT-110 Graduate, and trophies for a player from 1.0** (App)
- Steps: finish lessons 1 to 4, check Trophies, finish lesson 5, check Trophies. Reset stats.
- Expected: Graduate is locked after four lessons and earned after the fifth, with no message at that moment. It is still earned after Reset stats. Finishing a lesson again earns and announces nothing.
- Steps, part 2 (a player from 1.0): prepare saved files as 1.0 left them (no trophies file): stats with 12 puzzles completed, 5 Beginner, 4 Easy and 3 Medium, including some very fast best times, and all five lessons finished. Start the game on 2 Dec 2026 and open Scores, Trophies before playing anything. Then kill the app, start it again on 3 Dec 2026, and open Trophies. Then complete a Beginner puzzle in 3:30 with no hint.
- Expected, part 2: at the first start no sticker, sound or message appears, and the Trophies tab already shows exactly First solve, Beginner, Easy, Medium, Ten down and Graduate as earned, each "Earned 2 Dec 2026", and "6 of 20". Speedy, On my own, Full set and the rest show the locked look, since a stored best time does not earn Speedy. The second start on 3 Dec changes nothing and keeps the 2 Dec dates. The completion announces only "New trophy: On my own" and "New trophy: Speedy", and nothing already earned. On a fresh install the first start earns nothing.

### Version 1.1: pad counts, flash and sounds

**AT-111 Pad counts** (Core, App)
- Steps (Core): on an empty board, then with the digit 5 in four cells, then in ten cells (clashes allowed), ask for the digit counts.
- Expected (Core): 9 on the empty board for every digit, 5 with four 5s (9 minus 4), and 0 (never negative) with ten.
- Steps (App): in a puzzle where a digit d is among the givens k times, read d's key. Place d in an empty cell where it clashes with a given. Erase it. Place it again and tap Undo. Place d in cells until the key reads 0, and then tap d once more on another empty cell. Turn Show candidates off and look. Open a lesson. Start a puzzle again.
- Expected (App): the key reads 9 minus k, goes down by 1 for each placed d (the clash included, because the game never checks the answer), goes back up by 1 for the erase and for the undo, and the count is 0 and never below. At 0 the key looks done, shows a check mark in place of the number, and still places d in Place mode and crosses it in Cross Out mode. With Show candidates off the counts still show. No lesson shows any number on its keys. Every key's touch area is at least 48 by 48 dp and nothing overlaps at 320 by 568 dp.

**AT-112 Group flash** (Core)
- Steps: on a board with row 1 holding 5 3 4 6 7 8 9 1 in columns 1 to 8 and r1c9 empty, place 2 in r1c9. Then replace it with 4. Then erase it. Then place 2 again, and undo. Then build a board where one placement completes a row and a box at once, and place it. Then build a row with nine cells filled and one repeated digit, and place its last cell. Then place the last digit of a full valid board.
- Expected: the first placement completes row 1: the result lists that group, and no other. The replace, the erase and the undo list no group. The second placement of 2 lists it again. The double placement lists both the row and the box. The filled row with a repeat lists nothing. The last placement of the board lists its groups and completes the puzzle. Groups already complete when the puzzle starts list nothing. The same holds for a lesson session.

**AT-113 The flash does not read the solution** (Core)
- Steps: take a puzzle whose solution has r1c8 = 2 and r1c9 = 1, and fill r1c8 with 1 and r1c9 with 2 in a row whose other cells are filled with different digits, so the row holds nine different digits.
- Expected: the row is listed as completed even though two digits differ from the solution. No part of the flash rule reads the solution: running the rule on a copy of the puzzle with another solution gives the same answer.

**AT-114 Flash and chime in the game** (App)
- Steps: in a puzzle place the last missing digit of a row. Then the last missing digit that completes a column and a box together. Then place a digit that fills a row but repeats a digit. Then erase and undo. Do it with Sound on and Sound off.
- Expected: the first two flash every cell of the completed groups, after the placed digit's own effect, and each plays the click and then one chime (the column and box together make one chime). The row with a repeat flashes nothing and plays only the click. Erase and undo flash nothing and play nothing. With Sound off the flash still shows and no sound plays. The flash never hides a digit, a conflict mark or a selection for longer than its short run.

**AT-115 Sounds and confetti** (App)
- Steps: complete a puzzle with Sound on. Then complete another with Sound off. Note when the sound plays and when the confetti shows. Return to the completion screen after Buy me a coffee. Turn the window shape from stacked to side by side on the completion screen.
- Expected: with Sound on the last placement plays the click and then the win fanfare, and not the group chime. The completion screen opens with confetti once, which ends by itself, never blocks a tap and does not change any text or button. With Sound off nothing plays, and the confetti still shows. Coming back from the browser, or changing the window shape, shows the completion screen without a second burst. A lesson never plays the fanfare or throws confetti.

### Version 1.1: screens and text

**AT-116 The main menu for 1.1** (App)
- Steps: open the main menu with a puzzle in progress and with none. Read it at 320 by 568 dp and in the 690 by 400 dp window of AT-70. Tap each button.
- Expected: Continue (only with a puzzle in progress) is full width, then New puzzle and Daily as a row of two, Lessons and Scores as a row of two, Settings and About as a row of two, then the small Buy me a coffee. The button names are exactly "Continue", "New puzzle", "Daily", "Lessons", "Scores", "Settings", "About" and "Buy me a coffee". There is no Stats button. Daily opens the Daily screen and Scores opens the Scores screen on its Top 10 tab. Back on either returns to the main menu. Nothing is cut off and each button's touch area is at least 48 by 48 dp.

**AT-117 The Scores screen** (App)
- Steps: open Scores. Tap each tab. Check the Stats tab against AT-53 and AT-55. Open Trophies. Look at all three tabs at 320 by 568 dp.
- Expected: the title is "Scores", with the tabs "Top 10", "Stats" and "Trophies" in that order, and the screen opens on Top 10. The Stats tab shows exactly the stats of 13.1, with "-" where there is no result. The Trophies tab shows twenty badges in four rows of five, each with its title. Everything fits or scrolls and nothing overlaps.

**AT-118 The completion screen for 1.1** (App)
- Steps: complete (1) an ordinary Hard puzzle that makes the Top 10 as place 3, (2) a puzzle that does not make it, (3) a daily puzzle on its own date with a streak of 4, (4) a puzzle that earns two trophies, (5) a puzzle that earns five trophies at once, (6) a puzzle that earns four. Read each screen at 320 by 568 dp.
- Expected: (1) shows "Top 10 place" with "3 in Hard" after the New best lines, with a medal drawn beside it (places 1 to 3 have a medal, place 3 here). (2) shows no Top 10 place line. (3) shows "Daily puzzle" with the date (for example "2 Dec 2026") and "Daily streak" with "4 days". (4) shows two stickers, "New trophy: " and each title. (5) shows three stickers for the first three trophies, then the line "And 2 more". (6) shows four stickers, every name, and no "And N more" line. The order is the stickers (and any "And N more" line), the receipt, the Top 10 place, the daily lines, then Play again, Menu and Buy me a coffee. The stickers are the first thing in the scrolling area, so at 320 by 568 dp and at 360 by 800 dp they show without scrolling. In a window too short to show them all, such as 583 by 280 dp side by side, the first stickers show and the rest are reached by scrolling. The buttons never move and the receipt scrolls when it does not fit.

**AT-119 The level sticker of a daily puzzle** (App)
- Steps: start an ordinary Expert puzzle and look at the sticker, then start the Expert daily and look at the play screen and the pause menu at 320 by 568 dp.
- Expected: the ordinary puzzle's sticker reads "Expert", the daily's reads "Daily Expert", on both screens. It fits in its place and does not touch the coffee cup.

**AT-120 Settings for 1.1** (App)
- Steps: open Settings. Read the rows. Open the skin picker. Pick each skin and look at the board, the pad, the menus and the completion screen.
- Expected: the rows are Sound, Show candidates, Light candidates, Auto Cross, Skin, Reset stats, About, Buy me a coffee. The picker offers Light, Dark, Mint, Grape and Ocean, with Light selected on a fresh install. Each skin changes only colors: the layout, the rules and every text are the same. Every skin keeps the board readable at 360 dp wide. Choosing a skin takes effect at once.

**AT-121 The new texts, word for word** (App)
- Steps: find every text in 21.7 on its screen and compare it with the table.
- Expected: each appears exactly as written, in the stated place, with "1 day" and "1 hint" and "1 point" in the singular and "0 days", "2 hints" in the plural. None contains an em dash or a double hyphen.

**AT-122 Info for 1.1** (App)
- Steps: open INFO and read the whole screen. Compare the new headings with 15.5 and the new rules.
- Expected: the headings Counts, flash and sounds, Daily puzzles, and Scores and trophies show in the order of 15.5, with the text word for word. The text under The candidate ring mentions Light candidates, and the Settings list has Light candidates, five skins and the new Reset stats text. Every fact matches the sections named: the Top 10 order, the streak rule, that Reset stats keeps trophies, daily puzzles and lessons, and that counts read only the board.

### Version 1.1: Light candidates

**AT-123 The Light candidates row and its default** (App, Core)
- Steps (App): fresh install. Open Settings and read the row. Turn it on, kill the app, launch and open Settings. Turn it off, kill, launch, open Settings.
- Expected (App): the row is third, after Show candidates, and named "Light candidates". Its switch is off at first, and the line under it reads exactly "Draws the candidate ring in light grey, so the big digits stand out. Your marks stay." After each relaunch the switch is as set. No other setting changed.
- Steps (Core): save settings with it on and load them. Then load settings where it is missing, is the text "true" and is an empty list.
- Expected (Core): on loads as on. Each damaged value loads as off, and the other settings load normally.

**AT-124 What Light candidates draws** (App)
- Steps: Position B (4.4) or a real puzzle with Auto Cross on. In E cross 2, 3 and 4 by hand, restore one Auto Cross candidate by hand, and place a digit d in G. Take a screenshot with the switch off. Turn it on from the pause menu's Settings and Resume. Take a second screenshot. Select G and check the highlights and a conflict (place a digit that clashes with a given).
- Expected: in the second screenshot every open candidate, every crossed candidate and its X or slash is light grey, and nothing else changed: the givens, the placed digits, the selection and highlights, and the conflict marks look as in the first. The four candidate states can still be told apart by shape, not by grey alone. The ring is still readable at 360 dp wide, and a crossed digit is still readable under its mark.

**AT-125 Light candidates changes only the drawing** (App, Core)
- Steps: with a hint on screen that crosses candidates (as AT-84 finds one), turn Light candidates on and off from the pause menu. Do it with Show candidates off too. Open a lesson that shows the ring. Check the score, the timer, Undo and the stats around each change.
- Expected: the hint's candidates to cross keep their full hint look and are easy to tell from the light ring. The switch costs nothing, adds no undo step, closes nothing and changes no mark, no score and no stat. With Show candidates off the switch can still be turned, and the ring comes back light when Show candidates is turned on. The lesson draws the ring at full strength, and after leaving it the puzzle's ring is light again. A saved puzzle comes back with the ring light after a restart.

## 17. Scoreboard

Version 1.1. The Development Manager's choice under Bart's go ahead of 2026-12-02 ("a scoreboard where we calculate a score based on solve time and difficulty"), for Bart to review.

The score formula of section 9 does not change. The final score F already comes from the level's points (the difficulty) and the time bonus (the solve time), less the hints. The scoreboard only records F. It adds no new way to score.

### 17.1 What is recorded

Decision: every completed puzzle that counts for stats goes on the scoreboard, at the moment it is completed. A puzzle that is abandoned never does, and neither does a lesson.
- Reason: the scoreboard and the Completed stat must always agree, and an abandoned puzzle has no final score (9.2). A puzzle whose completion the game counted once is recorded once, even if the app was killed in the middle of completing it.
- Example: a Hard puzzle is completed in 22:30 with 2 hints: it adds one entry with score 595. A Medium puzzle that is abandoned adds nothing.

Each entry keeps:
- the final score F (section 9);
- the level;
- the final time in whole seconds;
- the number of hints bought;
- the date it was completed, from the phone's date, or none when the phone gives no readable date;
- whether it was a daily puzzle (18).

An entry carries no name. The scoreboard is the player's own list on this phone.

### 17.2 Order, and ten per level

Decision: the order is higher score first. When scores are equal, the shorter time first. When the score and the time are both equal, the older entry stays above the newer one.
- Reason: score is the goal. Time is the natural tie breaker, since the score already rewards speed. A newer entry that only equals an old one has not beaten it, as with the New best labels (12.1).
- Example: two Medium entries both score 400, one in 24:00 and one in 25:00. The 24:00 one is above. A third with 400 in 24:00 goes below the first 24:00 entry and above the 25:00 one.

Decision: each of the five levels keeps its ten best entries, and there is also an overall list of the ten best entries of any level, in the same order.
- Reason: a level list lets a Beginner player see progress that Expert scores would bury. The overall list shows the best of all.
- The overall list is made from the five level lists. An entry that does not make its level's ten cannot be in the overall ten either, because ten entries of its own level are already above it.
- An entry that falls off its level's list stays out for good. Entries are never brought back.

### 17.3 Total score

Decision: the game also keeps a total score: the sum of the final scores of every puzzle recorded since the last Reset stats, including entries that have fallen off the lists.
- Reason: it gives a number that only grows with play, so every puzzle matters, even one that did not make the ten.
- Example: with the five entries of the first example below, the total is 1637.

### 17.4 Place

Decision: "place" on the completion screen is the place of the new entry in its own level's list, from 1 (the top) to 10, counted after the entry is added and ties are settled by the rule of 17.2. It is not the place on the overall list. When the entry does not make its level's ten, there is no place and the completion screen shows no Top 10 line.
- Reason: the level is already on the receipt, so "3 in Hard" says exactly which list.
- Example: a Hard puzzle scoring 595 when the Hard list holds 700, 640 and 410 gets place 3: the list is then 700, 640, 595, 410.

### 17.5 Worked examples

Scores come from section 9. Start with an empty scoreboard and complete these in order:

| # | Puzzle | Hints | Final score (S + T) | Place in its level | Total after |
| --- | --- | --- | --- | --- | --- |
| 1 | Easy, 9:00 (540 s) | 1 | 160 + 50 = 210 | 1 | 210 |
| 2 | Hard, 22:30 (1350 s) | 2 | 420 + 175 = 595 | 1 | 805 |
| 3 | Medium, 15:00 (900 s) | 1 | 320 + 100 = 420 | 1 | 1225 |
| 4 | Beginner, 7:00 (420 s) | 5 | 0 + 12 = 12 | 1 | 1237 |
| 5 | Medium, 25:00 (1500 s) | 0 | 400 + 0 = 400 | 2 | 1637 |

The overall Top 10 now reads 595 (Hard), 420 (Medium), 400 (Medium), 210 (Easy), 12 (Beginner). The Medium list reads 420, 400.

Ties. Then complete a Medium puzzle in 24:00 (1440 s) with no hints: it is over par, so its score is 400, equal to entry 5. Its time is shorter, so it takes place 2 and entry 5 moves to place 3. The total is 2037. Complete a second Medium puzzle in 24:00 with no hints: the same score and the same time as the last one, so it goes below it: place 3, and entry 5 (1500 s) is now place 4. The total is 2437.

Not making it. Suppose the Beginner list holds ten entries scoring 100 down to 91. A Beginner puzzle that scores 12 (as entry 4) does not make the list: no Top 10 line shows, but the total grows by 12. A Beginner puzzle in 0:01 with no hints scores 100 plus floor(100 times 479 / 480) = 99, which is 199, takes place 1, and the entry scoring 91 falls off the list. The total keeps its 91.

### 17.6 Reset stats, privacy

- Reset stats clears the lists and the total (13.2). The next completion at each level starts a new list: place 1, and a total equal to that score.
- Nothing leaves the device. There is no network code, no account, no name and no online board. The scoreboard is saved on the phone only (14).

## 18. Daily puzzles

Version 1.1. The Development Manager's choice under Bart's go ahead of 2026-12-02, for Bart to review.

### 18.1 What a daily puzzle is

Decision: every date has five daily puzzles, one for each level. They come from the date alone, so every phone gets the same five puzzles on the same date, now and in every later version, with no network and nothing to download. For Beginner, Easy, Medium and Hard the puzzle is made from the date. Expert's daily puzzle is the bank puzzle the date picks, like every Expert puzzle comes from the bank. The bank holds about 1,000 puzzles, so two dates about 1,000 days apart (a little under three years) share one Expert puzzle. Neighboring dates always differ.
- Reason: a shared daily puzzle gives players something to compare and a reason to come back, with nothing online.
- Example: on 2 Dec 2026 two players who pick the Hard daily get the same givens. On 3 Dec both get a different Hard puzzle. Each of the five levels of one date is a different puzzle. The Expert daily of 2 Dec 2026 comes round again on 28 Aug 2029, 1,000 days later.

### 18.2 Which dates can be played

Decision: any date from 1 January 2026 to today, using the phone's date. Never a future date.
- Reason: the past is a free archive that cannot be farmed ahead of time, and the future is closed so a date is never played before it exists for everyone.
- Example: on 2 Dec 2026, 1 Jan 2026 to 2 Dec 2026 can be played. 3 Dec 2026 cannot. A date before 1 Jan 2026 cannot.

### 18.3 A date is done

Decision: a date is done when at least one of its five puzzles is solved. Each level of a date is also marked solved or not, with its best result.
- Reason: one solve is a day's play. Asking for all five would end every streak.
- Example: the player solves only the Easy daily of 2 Dec 2026. The date is done. Its Beginner, Medium, Hard and Expert rows still read "Not solved yet".

### 18.4 The streak

Decision: a date counts for the streak only when it is done and its first solve happened on that very date, by the phone's date at that moment. Call it an on time day. A date solved on a later day is done, but it is not on time.
- Reason: a streak is about coming back every day. If a missed day could be mended later, the streak would mean nothing.
- The current streak is the number of on time days in a row, counted back from today when today is an on time day. Otherwise it is counted back from yesterday. A day that is not on time ends the run. So the streak does not break at midnight: it breaks when a whole day goes by with no solve.
- The best streak is the longest run of on time days ever recorded. A streak that breaks never lowers it.
- Playing an old date later marks it done on the calendar. It does not make that date on time, so it never mends a streak.
- Solving a second level of a date that is already done changes no streak.

Examples:
- S-1, an unbroken streak. On time solves on 28, 29 and 30 Nov and 1 Dec 2026. On 2 Dec the player has not played yet: the current streak is 4 days and the best is 4 days. After solving any daily of 2 Dec the current streak is 5 days and the best is 5 days. Solving the other four levels of 2 Dec changes nothing.
- S-2, a skipped day. On time solves on 24, 25, 26 and 27 Nov, none on 28 Nov, then on time solves on 29 and 30 Nov and 1 Dec. On 2 Dec before playing: the current streak is 3 days (29 Nov to 1 Dec) and the best is 4 days (24 to 27 Nov). After solving 2 Dec: the current streak is 4 days and the best stays 4. If the player skips 2 Dec and opens the game on 3 Dec, the current streak is 0 days, because 2 Dec was not an on time day. The best is still 4.
- S-3, an old day played late. Starting from S-2 on 2 Dec, before playing today, the player solves the Easy daily of 28 Nov, the skipped day. 28 Nov is now done and shows its mark on the calendar, but it is not on time. The current streak is still 3 days and the best is still 4. The runs on both sides of 28 Nov are not joined. Then the player solves a daily of 2 Dec: the current streak is 4 days (29 Nov to 2 Dec) and the best is 4.
- Streak trophies (19) look at the best streak, so Three in a row, Full week and Thirty days stay earned when a streak breaks.

### 18.5 A daily puzzle is an ordinary puzzle

Decision: in every way not listed in 18.1 to 18.4 and 18.6, a daily puzzle is exactly an ordinary puzzle. It plays the same, it is saved and resumed the same way, and it uses the same level points, par times and hint costs (section 9, 10).
- One puzzle in progress at a time. Starting a daily while another puzzle is in progress asks first, with the dialog of 15.2, worded for a daily.
- Its level's Started goes up when its board first appears, and Completed when it is completed (13.2). Abandoning it changes nothing, as for any puzzle.
- Its completion adds a scoreboard entry, marked as daily (17).
- Starting a daily does not change the last level started that PLAY uses (15.0). Play again on its completion screen starts an ordinary puzzle of the same level, and that puzzle does set the last level started.
- PLAY and Continue resume a daily puzzle in progress, like any puzzle in progress.
- The puzzle in progress remembers its date, and it is saved with it (14). After the app is closed, PLAY resumes it, and its completion still records for that date.
- Reason: one set of rules is easier to learn and to test, and it keeps the scoreboard and the stats honest.
- Example: the player has Medium as the last level started and starts the Hard daily. After abandoning it, PLAY starts a Medium puzzle.

### 18.6 Solving a daily again

Decision: a daily puzzle that was solved can be started again from the Daily screen. It is a fresh puzzle on the same board and counts like any puzzle: Started, Completed, the scoreboard, the trophies. The date and the level keep the better of the two results: the higher score, and with an equal score the shorter time. A worse result leaves the kept one alone. The date's done state and the streak do not change.
- Reason: the player may want a better score on a puzzle they liked, and the board is the same, so a replay is a fair way to improve. The scoreboard lists every completed run, as for any puzzle, so a replay costs nothing and takes nothing away.
- Example: the Hard daily of 2 Dec 2026 is solved in 22:30 with 2 hints, score 595. It is solved again with no hints in 20:00 (1200 s): points 700, bonus floor(700 times 600 / 1800) = 233, score 933. The Hard row now reads "Solved: 933 points, 20:00". A third run scores 500: the row still reads 933, and the Top 10 has all three runs, as three entries.

### 18.7 The phone's date

Decision: the game trusts the phone's date. It never checks the network, and nothing breaks when the date is odd.
- Reason: a game with no network cannot know the real date. A rule that punished a wrong clock would also punish honest players, for example after a trip across time zones.
- The date moves forward: new dates open. Dates that were skipped are missed days, and the streak follows the rule of 18.4.
- The date moves back: dates after the new today cannot be selected, and their results stay stored. The current streak counts only up to today. A daily puzzle that is already in progress for a date after today may still be resumed and completed; it records for its own date, and that date is not on time.
- The date is before 1 Jan 2026, or the phone gives no readable date: no date can be played, the Daily screen shows the message of 21.3, and every other part of the game works. Scoreboard entries made then have no date.
- Midnight during a puzzle: a daily puzzle started before midnight and finished after it is solved for its own date, but its first solve did not happen on that date, so the date is not on time.
- Example: a player with a streak of 3 sets the phone's date a week ahead and solves that day's daily. That day is on time, but the six days between were never solved, so nothing joins them to the old run. Setting the date back, the day in the future is ignored by the current streak and cannot be selected. Cheating the clock gains nothing a player could not get by playing one day at a time, and it spoils only the cheater's own list.

## 19. Trophies

Version 1.1. The Development Manager's choice under Bart's go ahead of 2026-12-02, for Bart to review.

### 19.1 The twenty trophies

The ids and the conditions are the contract's (ARCHITECTURE 17.4). Titles are the contract's. The description of each is one short sentence that says what the player must do. This is the order they show in, four rows of five.

| Id | Title | Description | Earned when |
| --- | --- | --- | --- |
| first_solve | First solve | Solve your first puzzle. | One puzzle solved, any level |
| solve_beginner | Beginner | Solve a Beginner puzzle. | A Beginner puzzle solved |
| solve_easy | Easy | Solve an Easy puzzle. | An Easy puzzle solved |
| solve_medium | Medium | Solve a Medium puzzle. | A Medium puzzle solved |
| solve_hard | Hard | Solve a Hard puzzle. | A Hard puzzle solved |
| solve_expert | Expert | Solve an Expert puzzle. | An Expert puzzle solved |
| all_levels | Full set | Solve a puzzle at each of the five levels. | A puzzle solved at each of the five levels |
| no_hints | On my own | Solve a puzzle without buying a hint. | The puzzle just solved used no hint |
| expert_no_hints | Sharp mind | Solve an Expert puzzle without buying a hint. | The puzzle just solved is Expert and used no hint |
| speedy | Speedy | Solve a puzzle in half its par time or less. | The puzzle just solved took half its level's par time or less |
| high_score | Four digits | Finish a puzzle with a score of 1000 or more. | The puzzle just solved scored 1000 or more |
| solved_10 | Ten down | Solve 10 puzzles. | 10 puzzles solved in all |
| solved_50 | Fifty club | Solve 50 puzzles. | 50 puzzles solved in all |
| solved_100 | Century | Solve 100 puzzles. | 100 puzzles solved in all |
| daily_first | Daily player | Solve a daily puzzle. | One daily date done |
| streak_3 | Three in a row | Reach a daily streak of 3 days. | Best streak of 3 or more |
| streak_7 | Full week | Reach a daily streak of 7 days. | Best streak of 7 or more |
| streak_30 | Thirty days | Reach a daily streak of 30 days. | Best streak of 30 or more |
| full_month | Whole month | Solve a daily puzzle on every day of one month. | Every day of one calendar month done |
| graduate | Graduate | Finish all five lessons. | Every lesson finished |

Details:
- Half the par time (section 9.1) means, for Speedy: Beginner 4:00, Easy 6:00, Medium 10:00, Hard 15:00, Expert 22:30. Exactly half counts. One second more does not.
- Four digits looks at the final score F (section 9). It is out of reach for Beginner and Easy, which top out at 200 and 400 with no hints, and within reach for Hard (about 17:08 or faster with no hints, and then 1000 or more) and Expert.
- Count trophies (Ten down, Fifty club, Century, Full set) read the stats (13). Daily puzzles count in them like any puzzle. Lessons never do.
- Whole month: every day of one calendar month is done, on time or late. A month still running cannot be full before its last day.
- Streak trophies read the best streak (18.4).

### 19.2 Earned once, kept for good

Decision: a trophy is earned once, with the date it was earned. After that it is kept for good. Nothing takes one away: not Reset stats, not abandoning a puzzle, not a broken streak.
- Reason: a trophy is a memory of something the player did.
- Example: the player earns Century after 100 puzzles, resets the stats and solves 3 puzzles. Century is still earned. Ten down is also still earned, and is not announced again when the count reaches 10 again.
- Reset stats sets the counts to zero, so a count trophy that was not earned yet is earned only when the new count reaches its number. The daily log is kept, so the streak and month trophies keep counting.

### 19.3 When they are checked

Decision: trophies are checked at three moments: at the completion of a puzzle (12), after the stats, the scoreboard and the daily log have been updated, after a lesson is finished (15.4), and once when the game starts (the quiet award below).
- Reason: nothing else can change a condition, and the start check makes a player who updates from 1.0 see what they already earned.
- The quiet award at start: when the game starts, every trophy that is not yet earned and whose condition the saved stats, daily log and lesson progress already meet is earned, with that day's date (the phone's date, or no date when the phone gives none) as its earned date. Nothing is announced: no sticker, no sound, no message. The player finds them on the Trophies tab. Trophies that depend on the details of one completion (On my own, Sharp mind, Speedy and Four digits) cannot be earned this way, only at a completion. Every other trophy can.
- Example: a player of 1.0 has solved 12 puzzles, 5 Beginner, 4 Easy and 3 Medium, and has finished all five lessons. On the first start of 1.1 the Trophies tab already shows First solve, Beginner, Easy, Medium, Ten down and Graduate as earned, all dated that day, and the count reads "6 of 20". Full set is still locked (three levels). No sticker or sound came with them. The first puzzle they complete announces only what that completion newly earns, for example "New trophy: Speedy" if it was fast enough.
- Every trophy whose condition holds and that is not yet earned is earned at that moment. Several can be earned at once. The trophies about the puzzle just solved (On my own, Sharp mind, Speedy, Four digits) can only be earned at that completion.
- After a lesson: only Graduate can be earned. It is not announced on a lesson screen. The player finds it on the Trophies tab.
- Decision: the completion screen announces each new trophy with a sticker, "New trophy: " and the title, one per trophy, in the order of the table, above the receipt (21.4).

Examples:
- The very first puzzle: Beginner, 3:30 (210 s), no hints: points 100, bonus floor(100 times 270 / 480) = 56, score 156. It earns First solve, Beginner, On my own and Speedy (210 is at most 240). The completion screen shows "New trophy: First solve", "New trophy: Beginner", "New trophy: On my own" and "New trophy: Speedy", in that order.
- An Expert puzzle in 40:00 (2400 s) with no hints: points 1000, bonus floor(1000 times 300 / 2700) = 111, score 1111. It earns Expert, On my own, Sharp mind and Four digits, and First solve too if it is the player's first puzzle. It does not earn Speedy, since 2400 is over 1350.
- A daily puzzle that is the first one of a date earns Daily player, in the same list.

## 20. Pad counts, group flash and sounds

Version 1.1. The Development Manager's choice under Bart's go ahead of 2026-12-02, for Bart to review.

### 20.1 Counts on the pad

Decision: on the play screen each digit key shows how many of that digit are still missing from the board: 9 minus the number of cells that hold the digit, givens and placed digits both, and never below 0.
- Reason: it saves the player from counting, as Bart's candidate ring saves them from remembering. It is not a hint, because it reads only the board.
- Wrong digits count too. The game never checks the answer (section 6), so a count cannot tell the player that a digit is wrong. A wrong 5 lowers the count for 5 as a right one does.
- A key at 0 looks done: it is dimmed and shows a check mark in place of the number 0 (as built in 1.1), and it still works. It places the digit in Place mode and crosses it in Cross Out mode.
- Reason for "still works": the player may need to replace a wrong digit, and a locked key would trap them. Counts below 0 are never shown: with ten 5s on a clashing board, the key reads 0.
- The counts update after every change of the board: place, replace, erase, undo.
- The counts show on the play screen with the pad, whether Show candidates is on or off, whether Auto Cross is on or off and whatever the skin. No setting turns them off. They are not shown in lessons (15.4).
- Example: a puzzle whose givens hold four 5s: the 5 key reads 5. The player places a 5: it reads 4. The 5 clashes with a given and shows the conflict mark, and the key still reads 4. Erase: 5 again.

### 20.2 The group flash

Decision: when a place or a replace leaves a row, a column or a box holding nine different digits, and that group did not before the action, every cell of that group flashes and the group chime plays (20.3).
- "Nine different digits" means all nine cells are filled and no digit is repeated, so the group holds 1 to 9 once each.
- The rule compares the group before the action with the group after it. A group that was already complete does not flash again. Erase, undo, crossing, restoring, Auto Cross, loading a saved puzzle and the start of a puzzle never flash.
- A replace can only flash a group it completes. A replace inside a complete group breaks it, which flashes nothing.
- One action can complete several groups at once: they all flash together, with one chime.
- When the action finishes the puzzle, every cell celebrates and the win fanfare plays, instead of the group flash and the chime (12, 20.3).
- It works in lessons too (15.4).
- The flash is shown after the placed digit's own effect, runs briefly, and never hides a digit, a conflict mark or the selection for longer than that. The designer decides the look and the timing.
- Reason: it rewards finishing a group with a small moment, and it never takes the player's attention away from the board.
- Why it does not reveal the solution: the rule looks only at the board's own groups. It never reads the solution. A group with nine different digits has no clash inside itself, which the player could check by eye. It does not say the digits are right. A group can hold nine different digits that differ from the solution's, and the clash then shows up later, in another group.
- Example: row 1 holds 5 3 4 6 7 8 9 1 in columns 1 to 8 and r1c9 is empty. The player places 2 in r1c9: the row holds 1 to 9 for the first time, so its nine cells flash and the chime plays. Replacing the 2 with 4 breaks the row and flashes nothing. Erasing it and placing 2 again flashes the row again, because it is not complete before the action. If the solution has 2 in r1c8 and 1 in r1c9, the row has the digits swapped, and it still flashes, because the game does not look at the solution.
- Example, two groups: the last digit of column 9 is also the last digit of box 6. Placing it flashes both and plays one chime.

### 20.3 Sounds

Decision: the click rules of 3.4 do not change. Version 1.1 adds two sounds. Everything is made in code, no files.

| Sound | When | Not when |
| --- | --- | --- |
| Click | As 3.4 | As 3.4 |
| Group chime | A place or replace completes a group (20.2), unless it also finishes the puzzle. Two soft rising notes, after the click. Once, however many groups. | Erase, undo, crossing, restoring, Auto Cross, nothing happens, completing the puzzle |
| Win fanfare | The placement that finishes the puzzle, with its click, in place of the group chime. A short rising run of notes that rings out. | Anything else. Lessons have no fanfare. |

- With Sound off, none of them plays. The flash and the confetti still show, because they are not sound.
- The group chime plays in lessons, as the flash does.
- Reason: the sounds are small rewards, and the same Sound switch controls all of them, so a player never has to look for more settings.

### 20.4 Confetti

Decision: when the completion screen opens, confetti is thrown once. It is purely visual: it never covers a button or a text for tapping, it blocks no tap, it ends by itself in a few seconds, and it does nothing to the game. It shows with Sound off. It does not throw again when the player comes back from the browser or changes the window's shape.
- Reason: finishing a puzzle deserves a moment. Once is a moment, and more would be noise.
- Example: the player completes a puzzle: the fanfare plays at the last placement, and the completion screen opens with confetti falling. The player taps Buy me a coffee and comes back: the same screen shows, with no second burst.

## 21. Screens and text for 1.1

Version 1.1. The Development Manager's choices under Bart's go ahead of 2026-12-02, for Bart to review. The designer decides the look (DESIGN_SYSTEM section 11). Everything here is the order, the content and the exact words.

### 21.1 The main menu

Decision: the main menu reads Continue (only when a puzzle is in progress), full width; then New puzzle and Daily as a row of two; then Lessons and Scores as a row of two; then Settings and About as a row of two; then the small Buy me a coffee last.
- Reason: Stats moved into Scores as a tab, so Scores takes its button. Daily goes next to New puzzle, because both start a puzzle.
- Example: with a puzzle in progress at 360 by 800 dp the player sees Continue, then New puzzle | Daily, Lessons | Scores, Settings | About, and the coffee button.
- Daily opens the Daily screen (21.3). Scores opens the Scores screen (21.2). Back on each returns to the main menu. Everything else in 15.1 stays.

### 21.2 The Scores screen

The title is "Scores". Under it three tabs: "Top 10", "Stats" and "Trophies". The screen always opens on Top 10, and the tab is not remembered. Any other way into the old stats screen opens the Stats tab. Back returns to where Scores was opened from.

Top 10 tab:
- A stepper: a left arrow, the current value and a right arrow. The values are "All levels", then "Beginner", "Easy", "Medium", "Hard", "Expert". It opens on "All levels". The arrows do not wrap: the left arrow is off on "All levels" and the right arrow is off on "Expert".
- Under it the list, up to ten rows, best first (17.2). Each row has its place, its score and a second line with the level, the time as m:ss (or h:mm:ss), the hints as "0 hints", "1 hint", "2 hints" and so on, and the date as "2 Dec 2026". The date is left out, with its comma, when the entry has none. A score and the total are plain digits with no thousands separator ("1237", not "1,237"). A daily puzzle's row also has the tag "Daily".
- Example row: "1" and "595", and under it "Hard, 22:30, 2 hints, 2 Dec 2026".
- Empty list, whether the whole list or one level's: "No scores yet. Solve a puzzle to get on the board."
- Under the list a line "Total score" with the total (17.3). It shows in every view and reads 0 when there is nothing.

Stats tab: exactly the stats of 13.1 as they were on the old stats screen, with "-" where there is no result. Nothing is added or removed.

Trophies tab:
- Twenty badges in four rows of five, in the order of 19.1, each with its title. An earned trophy is shown in color. A trophy not earned has the locked look. Its title and description are never secret.
- Under the grid a count line, "7 of 20" (the number earned, then "of 20"), and under it the hint line "Tap a trophy to see how to earn it."
- Tapping a trophy opens a dialog with its badge, its title, its description and one status line: "Earned " and its date, as "Earned 2 Dec 2026", or "Not earned yet" for a trophy not earned. An earned trophy with no known date shows no date line. The dialog closes with its button or Back. (Built this way in 1.1, replacing the earlier plan of a detail line under the grid.)
- Example: the player taps Speedy, which is earned on 2 Dec 2026: the dialog shows the Speedy badge, "Speedy", "Solve a puzzle in half its par time or less." and "Earned 2 Dec 2026".

### 21.3 The Daily screen

The title is "Daily puzzles". One scrolling column.

- The streak card: two values, "Streak" (the current streak) and "Best streak". A value reads "0 days", "1 day", "4 days": "day" only for exactly 1.
- The month calendar:
  - Its title is the month and year, for example "December 2026", with a button for the previous month and one for the next. Weeks start on Monday, with the short day names "Mon", "Tue", "Wed", "Thu", "Fri", "Sat", "Sun".
  - The previous button is off in January 2026. The next button is off in the month of today. Months outside that range cannot be shown. Changing the month does not change the selected date: the day card keeps showing it, even when it is in another month.
  - It opens on today's month with today selected. A done date shows a done mark. Today is marked. The selected date is marked. A date after today is dimmed and cannot be selected: tapping it does nothing.
  - Example: December 2026 starts on a Tuesday, so the 1st is under "Tue" and the 2nd under "Wed". January 2026 starts under "Thu".
- The day card for the selected date. Its heading is the date, as "2 Dec 2026", and "Today" when it is today. Under it five rows, Beginner to Expert. Each row shows the level and one caption:
  - "Not solved yet"
  - "In progress"
  - "Solved: 595 points, 22:30" (the best result kept for that date and level, 18.6; "1 point" when the score is 1)
  - "In progress" wins when a solved puzzle is also being replayed.
- What a tap on a row does:
  - Not solved yet: starts that daily puzzle. With another puzzle in progress, the dialog of 15.2 asks first.
  - Solved: starts it again as a fresh puzzle (18.6), with the same dialog.
  - In progress: resumes it exactly as Continue does. No dialog. Stats do not change.
  - Another puzzle in progress (any other puzzle, daily or not): the dialog of 15.2, "Your {level} puzzle is in progress. Start the {chosen level} daily puzzle for {date}? The current one will count as started, not completed." with Keep playing and Start new.
  - Nothing happens while a puzzle is being made.
- When the phone's date is before 1 Jan 2026 or cannot be read, the screen shows only its title and this message, and no streak card, calendar or rows: "The phone's date looks wrong. Daily puzzles need a date from 1 Jan 2026 or later."
- The streak card, the calendar and the day card are up to date when the player returns from a puzzle.

### 21.4 The completion screen

The stickers for new trophies come before the receipt, as the first thing in the scrolling area, so on a phone shaped window (320 by 568 dp, 360 by 800 dp) the player sees them without scrolling. In a window too short to show them all, such as 583 by 280 dp side by side, the first ones show and the rest are reached by scrolling (DESIGN_SYSTEM 11.6). The receipt of 12 keeps its order: the level, the time, the score with its parts, the hints, the New best labels. In version 1.1 these follow, in this order:
- "Top 10 place" with the place and the level, as "3 in Hard". Only when the entry made the ten of its level's list (17.4). The line reads the same for every place from 1 to 10, with a medal drawn beside it for places 1 to 3.
- For a daily puzzle: "Daily puzzle" with its date, as "2 Dec 2026". Then "Daily streak" with the current streak, as "4 days" or "1 day". The streak line shows only when the streak is 1 or more.
- Above the receipt: a sticker for each trophy earned by this completion, in the order of 19.1: "New trophy: " and the title, for example "New trophy: Speedy". With four new trophies or fewer, every name shows (the first puzzle ever earns four). With five or more, the first three show and a last line reads "And 2 more" ("And N more", N being the rest, at least 2).
- Confetti is thrown once when the screen opens (20.4).
- The stickers, then the receipt and the lines under it, scroll together when they do not fit, as before. Play again, Menu and the small Buy me a coffee never move.
- Example: a Hard daily puzzle for 2 Dec 2026, on its own date, with a streak of 4 and place 3, that earns Speedy: "Top 10 place 3 in Hard", "Daily puzzle 2 Dec 2026", "Daily streak 4 days", and the sticker "New trophy: Speedy".

### 21.5 The play screen

- The digit keys show the counts (20.1).
- The level sticker of a daily puzzle reads "Daily " and the level, for example "Daily Hard". An ordinary puzzle's sticker reads the level only. The same sticker shows in the pause menu.
- Reason: the player should know the puzzle is a daily, and the date is on the Daily screen.

### 21.6 Settings

- The rows are, top to bottom: Sound, Show candidates, Light candidates, Auto Cross, Skin, Reset stats, then About and the small Buy me a coffee.
- The Light candidates row's line reads exactly: "Draws the candidate ring in light grey, so the big digits stand out. Your marks stay." (4.6)
- Skin offers five built in skins: Light, Dark, Mint, Grape and Ocean. Light is the default and the first choice. A skin changes only colors: the layout, the rules and the words stay the same. All five keep the board readable and pass the contrast checks of AT-66. A skin takes effect at once. A saved skin that is not one of the five loads as Light.
- Reset stats asks: "Reset all stats and scores? This cannot be undone." with Cancel and Reset. Trophies, daily puzzles and lessons are kept (13.2).

### 21.7 The words

Every piece of text the player sees that 1.1 adds, exactly:

| Where | Text |
| --- | --- |
| Main menu buttons | "Daily", "Scores" |
| Scores screen title and tabs | "Scores"; "Top 10", "Stats", "Trophies" |
| Top 10 stepper | "All levels", "Beginner", "Easy", "Medium", "Hard", "Expert" |
| Top 10 empty list | "No scores yet. Solve a puzzle to get on the board." |
| Top 10 total line | "Total score" |
| Top 10 row | "{level}, {time}, {n} hints, {date}" ("1 hint" for one); the tag "Daily" |
| Trophies tab | "7 of 20" (the number earned); "Tap a trophy to see how to earn it."; in the trophy dialog "Earned {date}" or "Not earned yet" |
| Daily screen title | "Daily puzzles" |
| Streak card | "Streak", "Best streak"; "0 days", "1 day", "4 days" |
| Calendar | "December 2026" (month and year); "Mon", "Tue", "Wed", "Thu", "Fri", "Sat", "Sun" |
| Day card heading | "Today", or the date, as "2 Dec 2026" |
| Level row captions | "Not solved yet", "In progress", "Solved: 595 points, 22:30" ("1 point" for one) |
| Daily dialog | "Your {level} puzzle is in progress. Start the {chosen level} daily puzzle for {date}? The current one will count as started, not completed." Buttons: "Keep playing", "Start new" |
| Daily date message | "The phone's date looks wrong. Daily puzzles need a date from 1 Jan 2026 or later." |
| Completion lines | "Top 10 place" with "3 in Hard"; "Daily puzzle" with "2 Dec 2026"; "Daily streak" with "4 days" |
| Trophy sticker | "New trophy: Speedy" (the title of the trophy) |
| Daily level sticker | "Daily Hard" (the level's name after "Daily ") |
| Settings | "Light candidates"; its line in 21.6; the skins "Light", "Dark", "Mint", "Grape", "Ocean" |
| Reset stats dialog | "Reset all stats and scores? This cannot be undone." Buttons: "Cancel", "Reset" |
| Info screen | The new text of 15.5 |

None of these contains an em dash or a double hyphen.
