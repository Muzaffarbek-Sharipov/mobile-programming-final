# Demo script

About 7 minutes, one phone, no setup beyond installing the app. Every step
below works on a fresh start of the app: the demo data comes back each time
it is opened.

## Before you start

- Install `zakovat-club-v1.0.0.apk` from
  [Releases](https://github.com/Muzaffarbek-Sharipov/mobile-programming-final/releases)
  (or `flutter run` from the repo).
- Close and reopen the app right before the demo so the data is fresh.
- Every account uses the password **`zakovat123`**.

| Student ID | Who | Used in |
|---|---|---|
| `240118` | Gulnora Xolmatova, no team | part 1 |
| `240117` | Akmal Rustamov, invited to Mantiq | part 1 |
| `240101` | Aziza Karimova, captain of Bilimdonlar | part 2 |
| `100001` | Dilshod Rakhimov, coordinator | part 3 |

To switch accounts: **Profile** (or **Account** for the coordinator) →
**Log out**.

## Part 1 · A new student (1.5 min)

1. Start screen: point out the two modes. Tap **Sign up** to show the form
   (name, faculty, student ID, Telegram or phone), then switch back to
   **Log in**. Don't create an account; it isn't needed for the rest.
2. Log in as `240118`. Open **Team** from the bottom bar.
   - No team yet: the screen explains it and shows **Create team**.
   - Type a team name, add `240119` as a teammate (it shows as a chip),
     tap **Create team**. Gulnora is the captain; Temur is **Pending**.
3. Log out, log in as `240117`. Open **Team**: an invite from Mantiq.
   Tap **Accept**. The team page shows the members and the free spots.

## Part 2 · The captain on game day (2.5 min)

4. Log out, log in as `240101` (Aziza, captain of Bilimdonlar).
5. **Home**: the live game is the dark card at the top (gold LIVE badge).
   Below it, upcoming games with spots left; Bilimdonlar is already
   registered for the first two (turquoise).
6. Tap **Leaderboard** on the live card.
   - Rank, per-round scores and total; Bilimdonlar is highlighted with
     **YOU**.
   - Switch between **Overall** and the **Round** tabs; the bar at the
     bottom says where your team stands ("Your team is 2nd").
7. Back to Home. Scroll to **Past games**, open one: final results with the
   podium and medals. Tap **Practise these questions**.
   - The list is filtered to that game. Tap a question to reveal the
     answer, tap again to hide it.
   - Clear the filter and use search or the game filter.
8. **Profile**: student ID, faculty, contact (tap the pencil to edit it),
   team.

## Part 3 · The coordinator runs a game (3 min)

9. Log out, log in as `100001`. The **Dashboard** opens instead of Home:
   tabs **Upcoming / Live / Finished**.
10. **New game** → fill title and place → **Publish game**. It appears in
    Upcoming (and on every student's Home).
11. **Live** tab: the running game. Tap **Open scoring**.
    - Pick the step (1 / 5 / 10), tap **+** / **−** for a few teams. Totals
      and order update straight away.
    - Tap a score to type it. Tap **Undo** to take back the last change.
    - **Next round** moves on; in the last round the button becomes
      **End game**.
12. **End game** → confirm. The game moves to Finished with its winner;
    students now see the final results and its questions in Past
    Questions.
13. Optional: on the game you created, **⋮** → **Edit** or **Delete**;
    **Questions** → **Add question** to add one per round.

## If something goes wrong

- Wrong account or messy data: close the app fully and reopen it; the demo
  data resets.
- Only one game can be live at a time. To start the game you created, end
  the demo's live game first (step 12).
- The same flows run automatically: `flutter test test/flows` (student) and
  `flutter test test/e2e` (coordinator).
