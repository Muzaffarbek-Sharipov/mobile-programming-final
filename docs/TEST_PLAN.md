# Zakovat Club: test plan

Manual test cases for the two user flows (student and coordinator) and the edge cases around registration, scoring and game end.
Owner: Farrux Buriyev. Runs: **Test pass #1** on the Firebase build (student flow Dec 21, coordinator flow Dec 22), then a re-test of every failure before the code freeze on Dec 29.

## How to use this file

- Run each case on a clean install unless the preconditions say otherwise.
- Set **Status** to `Pass`, `Fail (#issue)` or `Blocked`. A failure gets a `bug` issue labelled with the screen owner (see [PLAN.md](PLAN.md) §1); put the issue number in the status.
- Test data comes from the seed (2 coordinators, 20 students, 5 teams, 6 games: 2 upcoming, 1 live, 3 finished, 30 questions). Use two phones for the cases marked **2 devices**.

**Status legend:** `Not run` · `Pass` · `Fail (#n)` · `Blocked`

### Test accounts

| Alias | Role | Team | Notes |
|---|---|---|---|
| S1 | student | captain of Team A | |
| S2 | student | member of Team A (not captain) | |
| S3 | student | no team | |
| S4 | student | no team, receives an invite | |
| C1 | coordinator | none | |

---

## 1. Student flow

The six steps: **sign up / log in → browse games → open game details → set up team → register → follow the game and practise past questions.**

### 1.1 Sign up and log in (Auth)

| ID | Steps | Expected result | Status |
|---|---|---|---|
| ST-01 | Open the app for the first time. | Auth screen opens in **Log in** mode; the SegmentedButton shows Log in / Sign up. | Not run |
| ST-02 | Tap **Sign up**. Fill full name, faculty (dropdown), 6-digit student ID, phone `+998901234567`, password `secret1`. Tap Sign up. | Account is created with role `student`; app opens Home. | Not run |
| ST-03 | In Sign up, switch contact type to **Telegram** and enter `@zakovat_fan`. Submit. | Phone field is hidden, Telegram field is shown; account is created with the Telegram contact. | Not run |
| ST-04 | Sign up with student ID `12345` (5 digits), phone `998901234567` (no `+`), password `abc`. | Each field shows its own error under the field; nothing is submitted. | Not run |
| ST-05 | Sign up with a student ID that already has an account. | Error message "account already exists" (or similar) in a SnackBar; stays on Auth. | Not run |
| ST-06 | Log in as S1 with the correct student ID and password. | Home opens; S1's name is shown in Profile. | Not run |
| ST-07 | Log in with a wrong password. | Readable error ("wrong student ID or password"); password field keeps focus; no crash. | Not run |
| ST-08 | Tap the eye icon on the password field. | Password toggles between hidden and visible. | Not run |
| ST-09 | On a small screen (e.g. 5", 360 dp wide), open the keyboard in Sign up and scroll to the last field. | No overflow stripes; every field is reachable. | Not run |
| ST-10 | Log in, kill the app, reopen it. | User is still logged in and lands on Home, not Auth. | Not run |

### 1.2 Browse games (Home)

| ID | Steps | Expected result | Status |
|---|---|---|---|
| ST-11 | Log in as S3 and look at Home. | Upcoming and live games are listed as GameCards with title, date/time, place, "N spots left" and a status chip. | Not run |
| ST-12 | Find the live game on Home. | Card shows the red **LIVE** chip; tapping it opens the Game Page (`/game`). | Not run |
| ST-13 | Find a game where `teamLimit` teams are already registered. | Card shows the **Full** chip and "0 spots left". | Not run |

### 1.3 Game details

| ID | Steps | Expected result | Status |
|---|---|---|---|
| ST-14 | From Home tap an upcoming game. | Game Details shows title, date/time, place, rules, rounds, registration deadline, spots left and a **Register** button. | Not run |
| ST-15 | Open Game Details for a game Team A is already registered for (as S1). | **Registered** chip is shown; the Register button is replaced or disabled. | Not run |

### 1.4 Team

| ID | Steps | Expected result | Status |
|---|---|---|---|
| ST-16 | Log in as S3 and open Team from the Home menu. | No-team state: short explanation and the Create Team form. | Not run |
| ST-17 | Enter team name "Team Z", add S4's student ID, tap Create. | Team is created with S3 as captain; S4 appears under "Invited". | Not run |
| ST-18 | Try to create a team with an empty name, or add a student ID that does not exist. | Error under the field; team is not created. | Not run |
| ST-19 | Log in as S4 and open Team. | Invite from "Team Z" is shown with Accept / Decline. Accept → S4 becomes a member; Decline → invite disappears. | Not run |
| ST-20 | As S2 (already in Team A), open an invite from another team and tap Accept. | Blocked with a clear message ("you are already in a team"). | Not run |
| ST-21 | As S2 (not captain), tap **Leave team**. | S2 is removed from Team A and sees the no-team state. | Not run |

### 1.5 Register for a game

| ID | Steps | Expected result | Status |
|---|---|---|---|
| ST-22 | As S1 (captain), open an upcoming open game and tap Register. | Confirm sheet shows the game and team name. | Not run |
| ST-23 | In the Confirm sheet tap **Confirm**. | Team A is registered; the **Registered** chip appears; spots left drops by 1 on Game Details and Home. | Not run |
| ST-24 | In the Confirm sheet tap **Cancel** (or swipe it down). | Sheet closes; team is **not** registered; spots left is unchanged. | Not run |

### 1.6 Follow the game and practise

| ID | Steps | Expected result | Status |
|---|---|---|---|
| ST-25 | As S1, open the live game Team A plays in. | Game Page shows title, LIVE chip, "Round X of Y" and the leaderboard: rank, team, per-round scores, total. | Not run |
| ST-26 | **2 devices.** Keep ST-25 open; on the other phone C1 adds +1 to Team A in the current round. | Within a few seconds the score, total and rank update on S1's phone without pulling to refresh. | Not run |
| ST-27 | Look for Team A on the leaderboard. | Own team row is highlighted. | Not run |
| ST-28 | Two teams have the same total. | They are ordered by team name; ranks are correct. | Not run |
| ST-29 | Open **Past Questions** from Home. | Questions of finished games only, grouped by game then round; answers are hidden. | Not run |
| ST-30 | Tap a question. | The answer is revealed; tap again collapses it. | Not run |
| ST-31 | Filter by one game, then type a word in search that appears in an answer. | Only matching questions of that game are shown; filters combine. | Not run |
| ST-32 | Open Past Questions from a finished game's Game Page. | List is pre-filtered to that game. | Not run |
| ST-33 | Open Profile, change contact, save. Then log out. | Contact is updated; log out returns to Auth and Back does not reopen Home. | Not run |

---

## 2. Coordinator flow

The six steps: **log in → dashboard → create game → see registered teams → start the game and enter scores → end the game and release questions.**

| ID | Steps | Expected result | Status |
|---|---|---|---|
| CO-01 | Log in as C1. | App opens the **Dashboard**, not student Home. | Not run |
| CO-02 | Look at the Dashboard tabs. | Three tabs: Upcoming / Live / Finished, each with game tiles ("12/20" registrations, date, place, status) or an empty-state text. | Not run |
| CO-03 | Tap the FAB, fill title, place, rules, start time, registration deadline, team limit, round count; Save. | Sheet closes; the new game appears in Upcoming and on students' Home. | Not run |
| CO-04 | In the Create Game form, set the registration deadline **after** the start time, team limit `0`, or leave the title empty. | Errors under the fields; game is not saved. | Not run |
| CO-05 | Open an upcoming game → Game Control → menu **Edit**; change the place; Save. | Change is visible on Dashboard and on the student's Game Details. | Not run |
| CO-06 | Game Control → menu **Delete** on a game with no results; confirm. | Game is removed from the Dashboard and from students' Home. | Not run |
| CO-07 | Open Game Control → **Teams** tab for a game with registrations. | Header shows "N/limit teams"; each team expands to show its members. | Not run |
| CO-08 | In the Teams tab, remove a registered team and confirm. | Team disappears from the list; spots left goes up by 1 for students. | Not run |
| CO-09 | Tap **Start game**. | Game moves to the Live tab; status is LIVE for students; current round is 1. | Not run |
| CO-10 | In **Scores**, tap **+** twice and **−** once for Team A in round 1. | Team A's round-1 score is 1; total and leaderboard update. | Not run |
| CO-11 | Move to the next round, enter scores, then go back to round 1 and fix a score. | "Round X of Y" updates for students; the earlier round's score can be corrected. | Not run |
| CO-12 | Game Control → **Questions** tab: add a question (round, text, answer), then delete another one. | Added question appears in the list; deleted one is gone. | Not run |
| CO-13 | Tap **End game** and confirm. | Game moves to the Finished tab; the student Game Page shows the final leaderboard; the game's questions appear in students' Past Questions. | Not run |

---

## 3. Edge cases

| ID | Steps | Expected result | Status |
|---|---|---|---|
| EC-01 | **Game full.** As a captain, open a game where all `teamLimit` spots are taken. | Register is disabled with "Full"; if forced (two captains confirm at the same time, **2 devices**), the second gets "game is full" and is not registered. | Not run |
| EC-02 | **No team yet.** As S3 (no team), tap Register on Game Details. | App explains a team is needed and opens Team (`fromRegistration: true`). After creating a team it returns to Game Details with the new team selected. | Not run |
| EC-03 | **No team yet, cancel.** Same as EC-02, but press Back on Team without creating a team. | Returns to Game Details; nothing is registered; no crash. | Not run |
| EC-04 | **Deadline passed.** Open a game whose registration deadline is in the past but start time is in the future. | **Closed** chip; Register is disabled; forcing it shows "registration is closed". | Not run |
| EC-05 | **Not captain.** As S2 (member, not captain), open an open game. | Register is disabled or shows "only the captain can register the team". | Not run |
| EC-06 | **Already registered.** As S1, try to register Team A a second time for the same game. | Blocked with "already registered"; spots left is unchanged. | Not run |
| EC-07 | **Undo score.** As C1, add +1 to Team A, then tap **Undo**. | Score returns to the previous value; leaderboard updates on students' phones. | Not run |
| EC-08 | **Undo several times.** Make 3 score changes on different teams, tap Undo 3 times. | Changes are reverted in reverse order; Undo is then disabled (`canUndo` false). | Not run |
| EC-09 | **Undo with nothing to undo.** Open Scores on a freshly started game. | Undo button is disabled. | Not run |
| EC-10 | **Negative score.** Tap **−** on a team whose round score is 0. | Behaviour matches the rules (score stays at 0 or goes negative, but the total and rank are still correct). | Not run |
| EC-11 | **End game.** Tap End game, then try to change a score or undo. | Scores are read-only after the game ends; Undo is disabled. | Not run |
| EC-12 | **End game, questions hidden before.** Before ending the game, as a student look for its questions in Past Questions. | Questions of the live/upcoming game are **not** visible (also denied by Firestore rules). After End game they appear. | Not run |
| EC-13 | **Removed team.** C1 removes Team A from a game while S1 has Game Details open. | S1 sees the Registered chip disappear and can register again if spots and deadline allow. | Not run |
| EC-14 | **Leave team after registering.** S2 leaves Team A after the team is registered. | Team stays registered with the remaining members; S2 no longer sees the game as Registered. | Not run |
| EC-15 | **Role guard.** As a student, try to open `/dashboard` or `/game-control` (e.g. via deep link or debug route). | Access is refused or redirected to Home; no coordinator actions are possible. | Not run |
| EC-16 | **No connection.** Turn on airplane mode and open Home / Game Page. | ErrorView with a readable message and **Retry**; Retry works after reconnecting. | Not run |
| EC-17 | **Empty lists.** Coordinator with no live games opens the Live tab; student opens Past Questions with a filter that matches nothing. | EmptyState with a short message ("No live games", "No questions found"), not a blank screen. | Not run |

---

## Summary

| Section | Cases |
|---|---|
| Student flow | 33 |
| Coordinator flow | 13 |
| Edge cases | 17 |
| **Total** | **63** |

## Results log

| Date | Build | Tester | Pass | Fail | Blocked | Notes |
|---|---|---|---|---|---|---|
| | | | | | | |
