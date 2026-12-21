# Zakovat Club

One app for team registration, live scores and practice questions for the Zakovat Club at New Uzbekistan University.
Final project for Mobile Programming (Flutter), Team 9 "Asalbek".

- **Students:** set up a profile and team once, register for a game in one tap, follow the live leaderboard, practise with past questions.
- **Coordinators:** publish games, see registered teams, enter scores live with + / −, release questions when the game ends.

**Stack:** Flutter · Riverpod · in-memory mock data (Firebase is a stretch goal)

**Demo video (4 min):** [watch on Google Drive](https://drive.google.com/file/d/19r3Vo9HsFnVo457MjVgVRRpp1Z5DUSHH/view?usp=sharing): a new student builds a team, a captain follows the live game and practises past questions, a coordinator publishes a game, scores it and ends it. Recorded on the iPhone 16 Pro simulator, played at 1.5× speed, following the [demo script](docs/DEMO.md).

**Docs:** [demo script](docs/DEMO.md) · [final report](docs/FINAL_REPORT.md) · [design system](docs/DESIGN.md) · [test plan](docs/TEST_PLAN.md) · [slides](docs/slides/ZakovatClub.pptx)

## Features

### Students

| Screen | What you can do |
|---|---|
| Log in / Sign up | Sign up once with name, faculty, student ID and a Telegram handle or phone. Log in with your student ID. |
| Home | See the live game, upcoming games with spots left, and past games. |
| Team | Create a team and invite teammates by student ID, accept or decline invites, remove members or leave. The creator is the captain. |
| Game Details | Time, place, rules and registered teams. The captain registers the team in one tap after checking the members. |
| Game Page | Live leaderboard with per-round scores and your team highlighted. It re-sorts as soon as the coordinator enters a score. After the game: final results with medals. |
| Past Questions | Questions from finished games, by game and round, tap to reveal the answer. Search, game and date filters. |
| Profile | Your details, edit your contact, log out. |

### Coordinators

| Screen | What you can do |
|---|---|
| Dashboard | Games in Upcoming / Live / Finished tabs with registrations ("3 / 12"), the live leader and the winners. New game opens the Create Game form. The ⋮ menu edits a game (before the start) or deletes it (not while live). |
| Game Control · Teams | Registered teams with members and contacts, search by team, name or student ID, remove a team. |
| Game Control · Questions | Questions per round, add one (round, question, answer), swipe to delete with Undo. Hidden from students until the game ends. |
| Game Control · Scoring | Pre-start checklist and Start game. While live: + / − per team in steps of 1 / 5 / 10, tap a score to type it, Undo, Next round, End game. |

Rules the app enforces: only the captain registers, a game can't go over its team limit or past its deadline, one game is live at a time, scores never go below 0, and finished games are locked.

## Screenshots

| Log in | Home | Game Details | Team |
|---|---|---|---|
| <img src="docs/screenshots/1_login.png" width="200" alt="Log in"> | <img src="docs/screenshots/2_home.png" width="200" alt="Home"> | <img src="docs/screenshots/3_game_details.png" width="200" alt="Game Details"> | <img src="docs/screenshots/4_team.png" width="200" alt="Team"> |
| **Game Page** | **Past Questions** | **Dashboard** | **Game Control** |
| <img src="docs/screenshots/5_game_page.png" width="200" alt="Game Page"> | <img src="docs/screenshots/6_past_questions.png" width="200" alt="Past Questions"> | <img src="docs/screenshots/7b_dashboard_live.png" width="200" alt="Dashboard"> | <img src="docs/screenshots/8_game_control.png" width="200" alt="Game Control"> |

More in [docs/screenshots](docs/screenshots). They are rendered from the app
on a 390 × 844 phone by `flutter test screenshots --update-goldens`.

## How to run

You need **Flutter 3.50 or newer** (Dart 3.14+, see `pubspec.yaml`) and one of:

- an Android phone or emulator (Android Studio), or
- an iPhone simulator (macOS with Xcode).

```bash
git clone https://github.com/Muzaffarbek-Sharipov/mobile-programming-final.git
cd mobile-programming-final
flutter pub get
flutter run            # pick a device when asked, or add -d <device id>
```

Other useful commands:

```bash
flutter devices                 # list phones, emulators and simulators
flutter analyze                 # lint, should print "No issues found!"
flutter test                    # unit, widget and end-to-end tests
flutter build apk --release     # Android APK in build/app/outputs/flutter-apk/
```

**About the data:** the app runs on built-in demo data (`lib/data/mock/seed_data.dart`) kept in memory, with a short delay to feel like a network. Everything you change, like new games, registrations and scores, lasts until the app is closed. Restarting the app brings back the demo data. Dates are relative to today, so upcoming games stay upcoming.

## Test logins

Every account uses the password **`zakovat123`**.

| Student ID | Who | Good for |
|---|---|---|
| `100001` | Dilshod Rakhimov, coordinator | Dashboard and Game Control |
| `100002` | Nodira Saidova, coordinator | a second coordinator |
| `240101` | Aziza Karimova, captain of Bilimdonlar | registering a team, live leaderboard |
| `240105` | Bekzod Rahimov, captain of Quiz Wizards | a second captain |
| `240102` | Jasur Aliyev, member of Bilimdonlar | "only the captain can register" |
| `240117` | Akmal Rustamov, invited to Mantiq | accepting an invite |
| `240118` | Gulnora Xolmatova, no team | creating a team |

The demo data has 2 coordinators, 20 students, 5 teams, 6 games (2 upcoming, 1 live, 3 finished) and 30 questions.

### Try the whole flow on one phone

1. Log in as `100001`. **New game**, fill in a title and place, **Publish game**. Log out (Account → Log out).
2. Log in as `240101`, open the new game on Home, **Register** → **Confirm registration**. Log out and do the same as `240105`.
3. Log in as `100001`. On the new game: **Questions** → **Add question**.
4. Only one game can be live: on the **Live** tab, **End game** for the demo's live game.
5. On the new game: **Start** → **Start game**. Score with + / −, use **Next round**, then **End game**.
6. Log in as a student: the game is under Past games with the final results.

The same flow runs automatically in `test/e2e/coordinator_flow_test.dart`.

## Project structure

```
lib/
  app.dart              routes (AppRoutes) and the MaterialApp
  models/               AppUser, Team, Game, Question, LeaderboardEntry
  data/                 repository interfaces + in-memory mock repositories
  providers/            Riverpod providers: auth, teams, games, questions
  screens/              one folder per screen, each owned by one member
  widgets/              shared widgets (status chip, game card, state views)
test/
  models/ data/ providers/   unit tests
  screens/                   widget tests per screen
  e2e/                       end-to-end coordinator flow
docs/
  PLAN.md               ownership, timeline, routes, data model, provider API
  DESIGN.md             design system: colours, type, spacing, motion, icons
  TEST_PLAN.md          manual test cases and results
  DEMO.md               step-by-step demo script with test logins
  FINAL_REPORT.md       final report
  screenshots/          README screenshots
  slides/               final presentation
assets/svg/             logo, tile pattern and illustrations
screenshots/            renders docs/screenshots
```

Screens only talk to providers, never to repositories directly (see [docs/PLAN.md](docs/PLAN.md) §6), so swapping the mock repositories for Firebase doesn't touch the screens.

## Team

| Member | Role | Owns |
|---|---|---|
| Aslbek Bekmurodov | Team lead | Dashboard, Game Control, README, final report |
| Sobirjon Ismatov | Tech lead | Models, data, providers, routing, Create / Edit Game form, release |
| Muzaffarbek Sharipov | Developer | Auth, Team, Profile |
| Shamsiddin Tohirov | Designer | Theme, shared widgets, Home, Game Details |
| Farrux Buriyev | Research / QA | Game Page, Past Questions, test plan |

## Working on this repo

Read **[docs/PLAN.md](docs/PLAN.md)** first: ownership, timeline, routes, data model, provider API and the daily workflow.
Daily tasks arrive as issues every morning at 08:00 (Tashkent), labelled `daily-task`.
