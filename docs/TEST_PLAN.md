# Zakovat Club: test plan

Manual test cases for the two user flows from the midterm document (§6 Main user flow, §8 Flutter plan) and the edge cases around registration, scoring and game end.
Owner: Farrux Buriyev (QA). Runs: **Test pass #1** on the Firebase build (student flow Dec 21, coordinator flow Dec 22), then a re-test of every failure before the code freeze on Dec 29.

## How to use this file

- Run each case on a clean install unless the preconditions say otherwise.
- Set **Status** to `Pass`, `Fail (#issue)` or `Blocked`. A failure gets a `bug` issue labelled with the screen owner (see [PLAN.md](PLAN.md) §1); put the issue number in the status.
- Test data comes from the seed (2 coordinators, 20 students, 5 teams, 6 games: 2 upcoming, 1 live, 3 finished, 30 questions). Cases marked **2 devices** need two phones on the Firebase build.

**Status legend:** `Not run` · `Pass` · `Fail (#n)` · `Blocked`

### Test accounts

| Alias | Role | Team | Used for |
|---|---|---|---|
| S1 | student | captain of Team A | registering, live game |
| S2 | student | member of Team A (not captain) | not-captain cases |
| S3 | student | no team | sign-up, create team, no-team cases |
| S4 | student | no team | receives invites |
| C1 | coordinator | none | coordinator flow |

---

## 1. Student flow

| Step | Screen | What the user does → result |
|---|---|---|
| 1 Sign up | Login / Sign up → Profile | Enters name, faculty, student ID and Telegram or phone once, lands on Home |
| 2 Create the team (one time) | Team | Creates the team, adds teammates by student ID; they accept the in-app invite; creator is captain |
| 3 Find a game | Home → Game Details | Scrolls upcoming games, opens one to see time, place, rules and registered teams |
| 4 Register in one tap | Game Details → Confirm sheet | Taps Register, checks team and members, confirms; Home shows green "Registered" |
| 5 Follow the live game | Game Page | Leaderboard with rank, team and per-round scores, own team highlighted, updates when scores change |
| 6 Practise | Game Page (final) → Past Questions | Views final ranking, filters Past Questions by game or date, taps to reveal answers |

### Step 1: Sign up (Auth, Profile)

| ID | Steps | Expected result | Status |
|---|---|---|---|
| ST-01 | Open the app for the first time. | Auth screen opens; SegmentedButton shows **Log in \| Sign up**; Log in mode shows only student ID and password. | Not run |
| ST-02 | Tap **Sign up**. Fill full name, faculty (dropdown), 6-digit student ID, phone `+998901234567`, password `secret1`. Submit. | Profile is saved with role `student`; app goes to **Home** and Back does not return to Auth (`pushNamedAndRemoveUntil`). | Not run |
| ST-03 | In Sign up, switch the contact type to **Telegram**, enter `@zakovat_fan`, submit. | Phone field is replaced by the Telegram field (collection-if); account is created with the Telegram contact. | Not run |
| ST-04 | Sign up with student ID `12345`, password `abc`, phone `998901234567`, Telegram `@ab`, empty name. | Each field shows its own error under the field (ID format, password ≥ 6, `+998XXXXXXXXX`, `@username` 5–32 chars, name required); nothing is submitted. | Not run |
| ST-05 | Sign up with a student ID that already has an account. | "ID already in use" error; stays on Auth. | Not run |
| ST-06 | Log in as S1 with the correct ID and password. | Role is student → lands on **Home**, not Dashboard. | Not run |
| ST-07 | Log in with a wrong password. | Readable error in a SnackBar or under the field; no crash. | Not run |
| ST-08 | Tap the show/hide icon on the password field. | Password toggles between hidden and visible. | Not run |
| ST-09 | On a small phone (360 dp wide) open the keyboard in Sign up and scroll to the last field. | No overflow stripes; every field is reachable (Form in SingleChildScrollView). | Not run |
| ST-10 | Open **Profile**, change the contact, save. | New contact is shown and kept after restarting the app. | Not run |

### Step 2: Create the team (Team)

| ID | Steps | Expected result | Status |
|---|---|---|---|
| ST-11 | Log in as S3 and open Team. | No-team state: short explanation and the Create Team form (team name, student ID + **Add**). | Not run |
| ST-12 | Enter "Team Z", add S4's student ID, tap Create. | Team is created with S3 as **captain**; added IDs show as Chips before submit; S4 is listed as **Pending**. | Not run |
| ST-13 | Team name `AB` (2 chars), a 31-char name, or a name another team already has. | Error "3–30 chars" / "name taken"; team is not created. | Not run |
| ST-14 | Add a student ID that does not exist, add the same ID twice, add S2 (already in Team A), and add more than the max team size. | Each is refused with its own message; the Chip is not added. | Not run |
| ST-15 | Log in as S4 and open Team. | Invite Card from "Team Z" with **Accept / Decline**. Accept → S4 becomes a member (Accepted); Decline → card disappears and S3 no longer sees S4. | Not run |
| ST-16 | As S2 (member, not captain) tap **Leave team**. | S2 is removed from Team A and sees the no-team state; Team A's member list updates. | Not run |

### Step 3: Find a game (Home → Game Details)

| ID | Steps | Expected result | Status |
|---|---|---|---|
| ST-17 | Log in as S1 and look at Home. | Upcoming games as GameCards: date, place, spots left; red **LIVE** chip on the live game; empty state if there are no games. | Not run |
| ST-18 | Tap an upcoming game card. | Game Details opens (`/game-details` with gameId): time, place, rules, registered teams, "12/20" with LinearProgressIndicator, bottom **Register** button. | Not run |
| ST-19 | Tap the live game card. | Opens the **Game Page** (`/game`), not Game Details. | Not run |

### Step 4: Register in one tap (Game Details → Confirm sheet)

| ID | Steps | Expected result | Status |
|---|---|---|---|
| ST-20 | As S1 (captain) tap **Register** on an open game. | Confirm sheet shows the team name and its members. | Not run |
| ST-21 | Tap **Confirm**. | Sheet returns `true`; SnackBar confirms; spots left drops by 1; Home card shows the green **Registered** badge. | Not run |
| ST-22 | Tap Register, then **Cancel** (or swipe the sheet down). | Nothing is registered; spots left unchanged. | Not run |

### Step 5: Follow the live game (Game Page)

| ID | Steps | Expected result | Status |
|---|---|---|---|
| ST-23 | As S1 open the live game Team A plays in. | Header with title, LIVE chip, "Round 3 of 6"; rows show rank, rank change, team name, per-round scores, total. | Not run |
| ST-24 | Find Team A on the leaderboard. | Own team row is highlighted. | Not run |
| ST-25 | **2 devices.** Keep ST-23 open; C1 taps + for Team A on another phone. | Score, total and order update within a few seconds without refreshing; rank change is shown. | Not run |
| ST-26 | Two teams have the same total. | Ranking is stable and correct (ties by team name). | Not run |

### Step 6: Practise (final Game Page → Past Questions)

| ID | Steps | Expected result | Status |
|---|---|---|---|
| ST-27 | Open the Game Page of a finished game. | **Final** leaderboard with medals for the top 3; scores are read-only. | Not run |
| ST-28 | From the final Game Page open Past Questions. | List is pre-filtered to that game (`/past-questions` with gameId). | Not run |
| ST-29 | Open Past Questions from Home. | Only questions of **finished** games, grouped by game then round; answers hidden. | Not run |
| ST-30 | Tap a question (ExpansionTile). | The answer is revealed; tapping again hides it. | Not run |
| ST-31 | Filter by one game (dropdown), then pick a date range (date range picker). | Filters combine; only matching questions are shown; empty state if none. | Not run |
| ST-32 | Log out from Profile. | Returns to Auth; Back does not reopen Home. | Not run |

---

## 2. Coordinator flow

| Step | Screen | What the user does → result |
|---|---|---|
| 1 Log in | Login → Dashboard | Dashboard with tabs Upcoming, Live, Finished |
| 2 Create a game | Create Game form | Title, date and time, place, team limit, registration deadline → Publish; game appears on every student's Home |
| 3 Watch registrations | Game → Registered Teams | Each team, its members and the live count (e.g. 12/20); can remove a team |
| 4 Add questions and answers | Game → Questions | Adds questions per round with answers; hidden from students until the game ends |
| 5 Start and score | Game → Start → Scoring | Start Game, pick the round, + / − per team or type the score; Undo reverses the last change; leaderboard re-sorts |
| 6 End the game | Game → End | End Game + confirm; final leaderboard published; questions move to Past Questions. Menu: Edit (before start), Delete (if not live) |

### Step 1: Log in (Dashboard)

| ID | Steps | Expected result | Status |
|---|---|---|---|
| CO-01 | Log in as C1. | Role is coordinator → lands on **Dashboard**, not Home. | Not run |
| CO-02 | Look at the Dashboard. | Tabs **Upcoming / Live / Finished**, each a list of game tiles (title, date, place, "12/20", status) or an empty state ("No live games"). | Not run |

### Step 2: Create a game (Create / Edit Game sheet)

| ID | Steps | Expected result | Status |
|---|---|---|---|
| CO-03 | Tap the FAB; fill title, place, rules, date and time (pickers), team limit 20, rounds 6, registration deadline; tap **Publish**. | Sheet closes (`pop(true)`), SnackBar confirms; game is in Upcoming and on every student's Home. | Not run |
| CO-04 | In the form leave the title empty, team limit `1` or `51`, rounds `0` or `11`. | Error under each field (all required, limit 2–50, rounds 1–10); not saved. | Not run |
| CO-05 | Set the start time in the past, or the deadline after the start time. | Errors "start must be in the future" / "deadline before start"; not saved. | Not run |

### Step 3: Watch registrations (Teams tab)

| ID | Steps | Expected result | Status |
|---|---|---|---|
| CO-06 | Open a game's Game Control → **Teams** tab. | Header with the live count "N/limit teams"; ExpansionTile per team shows its members. | Not run |
| CO-07 | **2 devices.** Keep the Teams tab open while S1 registers Team A. | Team A appears and the count goes up without reopening the screen. | Not run |
| CO-08 | Tap remove on a team, confirm. | Team disappears; students see one more spot left; that team loses its Registered badge. | Not run |

### Step 4: Add questions and answers (Questions tab)

| ID | Steps | Expected result | Status |
|---|---|---|---|
| CO-09 | Questions tab → pick round 2 (ChoiceChip) → add a question with an answer. | Question appears under round 2. | Not run |
| CO-10 | Try to save a question with an empty text or empty answer. | "Required" errors; not saved. | Not run |
| CO-11 | Swipe a question away (Dismissible). | Question is deleted. | Not run |

### Step 5: Start and score (Scores tab)

| ID | Steps | Expected result | Status |
|---|---|---|---|
| CO-12 | Tap **Start Game** and confirm. | Game moves to the Live tab; students see LIVE; Game Control jumps to the **Scores** tab. | Not run |
| CO-13 | Round 1: tap **+** twice and **−** once for Team A. | Team A round 1 = 1; total updates; student leaderboard re-sorts. | Not run |
| CO-14 | Type a score of `5` directly for Team B. | Saved instantly; total and ranking update. | Not run |
| CO-15 | Pick round 2, enter scores, then go back to round 1 and fix a score. | Students see "Round 2 of 6"; round 1 is corrected and totals update. | Not run |

### Step 6: End the game (and Edit / Delete)

| ID | Steps | Expected result | Status |
|---|---|---|---|
| CO-16 | Tap **End Game**, confirm in the AlertDialog. | Game moves to Finished; students see the final leaderboard; its questions appear in Past Questions. | Not run |
| CO-17 | On an **upcoming** game: menu → **Edit**, change the place, save. | Change shows on Dashboard and on the student's Game Details. | Not run |
| CO-18 | On an upcoming game: menu → **Delete**, confirm in the AlertDialog. | Game disappears from Dashboard and from students' Home. | Not run |

---

## 3. Edge cases

| ID | Steps | Expected result | Status |
|---|---|---|---|
| EC-01 | **Game full.** As a captain open a game where all `teamLimit` spots are taken. | Register is disabled (`onPressed: null`) and shows **Full**; Home card shows Full. | Not run |
| EC-02 | **Game full at the same time.** **2 devices.** Two captains confirm the last spot at the same time. | Only one team is registered; the other gets "game is full". | Not run |
| EC-03 | **No team yet.** As S3 tap Register on Game Details. | App opens Team (`pushNamed('/team')`); after creating the team it pops back with the team and the Confirm sheet opens again. | Not run |
| EC-04 | **No team yet, cancel.** Same as EC-03 but press Back without creating a team. | Back on Game Details; nothing registered; no crash. | Not run |
| EC-05 | **Deadline passed.** Open a game whose registration deadline is past but start time is in the future. | **Closed** chip; Register disabled; the notifier also refuses it ("registration is closed"). | Not run |
| EC-06 | **Not captain.** As S2 (member) open an open game. | Register is disabled or shows "only the captain can register". | Not run |
| EC-07 | **Already registered.** As S1 try to register Team A again for the same game. | Refused with "already registered"; spots left unchanged. | Not run |
| EC-08 | **Undo score.** C1 taps + for Team A, then **Undo**. | Score returns to the previous value; students' leaderboard follows. | Not run |
| EC-09 | **Undo several times.** Make 3 changes on different teams/rounds, tap Undo 3 times. | Changes are reverted in reverse order; Undo then becomes disabled. | Not run |
| EC-10 | **Nothing to undo.** Open Scores right after Start Game. | Undo is disabled. | Not run |
| EC-11 | **Score below 0 / not a number.** Tap − on a score of 0; type `-2`, `2.5` or `abc`. | Score stays ≥ 0; invalid input is refused (whole number only, `int.tryParse`). | Not run |
| EC-12 | **End game, then score.** After End Game try +, −, typing a score or Undo. | Scores are read-only; nothing changes. | Not run |
| EC-13 | **Questions hidden before the end.** Before End Game, as a student search Past Questions for that game's questions. | Not visible (game is not `finished`; Firestore rules also deny the read). After End Game they appear. | Not run |
| EC-14 | **Edit / Delete a live game.** Open the menu on a live game. | Edit is unavailable (upcoming only) and Delete is unavailable (not while live). | Not run |
| EC-15 | **Role guard.** As a student try to open `/dashboard` or `/game-control`. | Refused or redirected to Home; no coordinator actions possible. | Not run |
| EC-16 | **No connection.** Turn on airplane mode, open Home and the Game Page. | ErrorView with a readable message and **Retry**; works again after reconnecting. | Not run |

---

## Summary

| Section | Cases |
|---|---|
| Student flow (6 steps) | 32 |
| Coordinator flow (6 steps) | 18 |
| Edge cases | 16 |
| **Total** | **66** |

## Results log

| Date | Build | Tester | Pass | Fail | Blocked | Notes |
|---|---|---|---|---|---|---|
| | | | | | | |
