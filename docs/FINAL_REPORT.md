# Zakovat Club: final report

Mobile Programming (Flutter) final project · Team 9 "Asalbek" · New
Uzbekistan University · December 2026

Repository: <https://github.com/Muzaffarbek-Sharipov/mobile-programming-final>
· Release: [`v1.0.1`](https://github.com/Muzaffarbek-Sharipov/mobile-programming-final/releases/tag/v1.0.1)

## 1. The problem

The university's Zakovat (team quiz) club runs games every week. Until now
that happened in Telegram chats and on paper:

- teams registered by messaging the coordinator, who kept a list by hand
  and had to check team limits and deadlines himself;
- scores were written on paper during the game and announced at the end,
  so players never knew where they stood;
- questions from past games were lost, although they are the best way to
  practise.

## 2. What we built

One Android app with two roles.

**Students** set up a profile and a team once, register the team for a game
in one tap, follow the leaderboard live while the game runs, and practise
with questions from finished games.

**Coordinators** publish games, see who registered, add the questions per
round, start the game, enter scores with + / − as answers come in, and end
the game, which publishes the final results and releases the questions.

| # | Screen | Role | What it does |
|---|---|---|---|
| 1 | Log in / Sign up | both | sign up once (name, faculty, student ID, Telegram or phone); the role decides where you land |
| 2 | Home | student | the live game, upcoming games with spots left, past games; filters |
| 3 | Game Details + Confirm sheet | student | time, place, rules, registered teams; captain registers in one tap |
| 4 | Team | student | create a team, invite by student ID, accept / decline, remove, leave |
| 5 | Game Page | student | live leaderboard, Overall / Round tabs, own team highlighted; final podium |
| 6 | Past Questions | student | questions of finished games by game and round, tap to reveal, search and filters |
| 7 | Dashboard | coordinator | Upcoming / Live / Finished, create / edit / delete games |
| 8 | Game Control | coordinator | Teams, Questions and Scoring tabs: start, score with undo, next round, end |

Plus Profile (both roles) and the Create / Edit Game form (a bottom sheet).

**Rules the app enforces:** only the captain registers; a game never goes
over its team limit or past its deadline; one game is live at a time;
scores never go below zero; finished games are read-only; a team of one
that leaves is closed, but its past results are kept.

## 3. How it is built

**Stack:** Flutter 3.50, Dart 3.14, Riverpod 3, `flutter_svg`. Data lives in
an in-memory mock backend with a small artificial delay, so the app behaves
like it talks to a server. Firebase was planned as a stretch goal and was
left out when the deadline moved forward a week.

```
screens  ──watch / call──▶  providers (Riverpod)  ──▶  repositories  ──▶  MockStore
 (UI only)                   auth, teams, games,        interfaces +        streams of
                             questions, leaderboard     mock versions       seed data
```

- **Screens never touch repositories.** They only read providers and call
  notifier methods (`register`, `updateScore`, `undo`, `endGame`…), the
  contract in [PLAN.md §6](PLAN.md). Swapping the mock repositories for
  Firebase would not change a single screen.
- **Live updates:** repositories expose streams; `gamesProvider` listens to
  them, so a score entered by the coordinator re-sorts the leaderboard on
  every screen immediately.
- **Derived data is computed, never stored:** spots left, totals, ranking
  (ties broken by name), "Your team is 3rd".
- **Errors** are thrown as a `RepositoryException` with a readable message
  and shown in a SnackBar or under the field.
- **Navigation:** named routes in `lib/app.dart`; the game id travels as the
  route argument. Team → Game Details hands the new team back with `pop`.

### Design

A design system in `lib/screens/dashboard/wireframe_style.dart`, written up
in [DESIGN.md](DESIGN.md): colours from the Registan tilework (night blue,
lapis, turquoise, a little gold), a 4 pt spacing grid, one dark "hero" card
with a girih tile pattern per screen, SVG illustrations for empty states,
and motion that answers the user (pressed buttons, sliding round picker,
animated scores) while respecting the phone's reduced-motion setting.
It follows Material 3 on Android and Apple's conventions on iOS
(transitions, title alignment).

## 4. Testing

- **Automated:** 250 tests (`flutter test`), run by GitHub Actions on
  every pull request; nothing merges while they fail.
  - unit tests for models, mock repositories and every provider rule
    (full games, deadlines, captain-only registration, undo, leaving teams);
  - widget tests for every screen, including 320 px and large-text layouts;
  - two end-to-end flows on the real app: a new student from sign-up to
    the leaderboard, and a coordinator running a whole game.
- **Manual:** the 67 cases in [TEST_PLAN.md](TEST_PLAN.md), run on the web
  build and again with the release APK on a real phone (Redmi Note 14S,
  Android 16): 62 pass and 5 are blocked. Two failures were found this way
  and fixed: the missing rank-change arrow (#98) and the phone's Back button
  on the login screen opening "Page not found" (#100, fixed in v1.0.1 and
  covered by an automated test). Results are in its log. The blocked cases
  need two phones or a real backend; the app runs on local demo data.
- **Usability:** three team members did the main tasks on the phone, see
  [USABILITY.md](USABILITY.md).
- **Bugs found and fixed through testing,** for example: a team deleted by
  its last player left "Unknown team" in past results, and layouts that
  overflowed on small phones or with large text.

## 5. Process

- Five members, each owning folders (see [PLAN.md §1](PLAN.md)); changes
  in someone else's folder go through an issue or a review.
- A GitHub Action opened one issue per member every morning from a plan
  file; each day ended with a pull request reviewed by the next person in a
  fixed rotation.
- Over 45 pull requests merged and over 60 issues closed between
  7 and 22 December.

## 6. Who did what

| Member | Role | Main work |
|---|---|---|
| Aslbek Bekmurodov | Team lead | Dashboard, Game Control (teams, questions, scoring, start / rounds / end), coordinator end-to-end test, README, report |
| Sobirjon Ismatov | Tech lead | models, mock data and repositories, all providers and business rules, routing, Create / Edit Game form, CI and release pipeline |
| Muzaffarbek Sharipov | Developer | Log in / Sign up with validation, Team (create, invite, accept, leave), Profile, student end-to-end test, the app-wide redesign and design system, demo script |
| Shamsiddin Tohirov | Designer | theme and shared widgets, Home, Game Details and the Confirm sheet, design passes, app icon, screenshots |
| Farrux Buriyev | Research / QA | Game Page (live leaderboard, tabs, podium), Past Questions with filters, test plan and test passes |

## 7. What we would do next

- Firebase (Auth + Firestore) behind the existing repository interfaces,
  so several phones share one game in real time.
- Notifications when registration opens or a game starts.
- A usability test with club members during a real game.
