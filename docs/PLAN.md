# Zakovat Club: final project plan

**Goal:** one fully working Flutter app, **feature complete and released on Friday, December 18, 2026**, built from the midterm design (8 screens, Riverpod) on the in-memory mock data. Saturday and Sunday (Dec 19–20) are a buffer for testing and fixes in case the deadline is the weekend.

> **Deadline moved (Dec 13):** the professor moved the deadline to the end of this week. The Dec 14–31 plan was folded into Dec 14–20. **Firebase is now a stretch goal**: Sobirjon adds it only after the app works end to end on the mock. Everything else stays the same: same owners, same folders, one daily issue each.

Every morning at 08:00 (Tashkent) a GitHub Action opens one issue per member from [`.github/daily-plan.json`](../.github/daily-plan.json). Do your issue, commit, open a PR, get it reviewed, merge it the same day.

---

## 1. Who owns what

| Member | GitHub | Owns | Folders (only you edit these) |
|---|---|---|---|
| **Sobirjon Ismatov** (tech lead) | `@So1jonismatov` | Core: models, repositories (mock + Firebase), providers, routing, Create/Edit Game form, CI, release | `lib/models/` `lib/data/` `lib/providers/` `lib/app.dart` `lib/main.dart` `lib/screens/game_form/` |
| **Muzaffarbek Sharipov** | `@Muzaffarbek-Sharipov` | Auth (1), Team (4), Profile, role-based navigation after login | `lib/screens/auth/` `lib/screens/team/` `lib/screens/profile/` |
| **Shamsiddin Tohirov** (designer) | `@Shamsiddin1206` | Theme, shared widgets, Home (2), Game Details + Confirm sheet (3), design passes, icon, screenshots | `lib/theme/` `lib/widgets/` `lib/screens/home/` `lib/screens/game_details/` |
| **Farrux Buriyev** (research / QA) | `@farrukhburiev` | Game Page live leaderboard (5), Past Questions (6), test plan, usability tests | `lib/screens/game_page/` `lib/screens/past_questions/` `docs/TEST_PLAN.md` `docs/USABILITY.md` |
| **Aslbek Bekmurodov** (team lead) | `@abekmurodov-cpu` | Dashboard (7), Game Control (8), README, final report, slides, demo video | `lib/screens/dashboard/` `lib/screens/game_control/` `README.md` `docs/FINAL_REPORT.md` |

Need a change in someone else's folder? Open an issue or ask them. Don't edit it yourself. This keeps merge conflicts close to zero.

**Reviewer rotation** (who reviews whose PR):
Sobirjon → Muzaffarbek → Shamsiddin → Farrux → Aslbek → Sobirjon.
Each person's PRs go to the next person in the arrow, and Aslbek's go to Sobirjon. Sobirjon can also review any PR that touches providers.

---

## 2. Timeline

| Dates | Milestone | Result |
|---|---|---|
| Dec 8 – 13 | **W1 · Foundations** | Skeleton merged **Dec 8 by 12:00**; models, mock data, provider API; every screen laid out with sample data; Firebase project created |
| Mon 14 – Wed 16 | **W2 · Features** | Every screen wired to providers; Create/Edit Game form; registration, scoring + undo, start / end game, leaderboard, past questions + filters; CI |
| Thu 17 | **W2 · Features** | Both flows end to end on a phone; test passes; bug fixing; release build config |
| **Fri 18** | **W2 · Features** (due) | Feature freeze 16:00, `v1.0.0` APK on GitHub Releases, README, report, slides, demo script. **Submission ready.** |
| Sat 19 – Sun 20 | **Release v1.0** (buffer) | Fixes from the APK test, usability check, demo video, Firebase only if everything else is green, final release + submission |

**Critical path this week:** Home and Game Details (Shamsiddin) are the core of the student flow and are still placeholders. If they are not moving by Monday evening, Sobirjon takes them over; he has room now that Firebase is a stretch goal.

**Merge every PR the same day.** With five days left, a PR that waits a day blocks someone else.

---

## 3. Daily workflow

```bash
git checkout main && git pull
git checkout -b <yourname>/day-03          # e.g. muzaffar/day-03
# work...
git commit -m "feat(auth): validate +998 phone (#14)"
git push -u origin muzaffar/day-03
```

1. Open a PR to `main`. Put `Closes #14` in the description so the issue closes on merge.
2. Your reviewer approves; you merge **the same day**. Keep PRs small.
3. Commit messages: `feat(area): …`, `fix(area): …`, `test(area): …`, `docs: …`, `chore: …`.
4. Blocked? Comment on your issue and tag who you are waiting on. Don't sit silent.
5. Found a bug in someone else's area? Open an issue with the `bug` label + their name label.
6. Never push directly to `main`. Never commit `key.properties`, keystores or service-account JSON.

---

## 4. Routes

Named routes via `onGenerateRoute` in `lib/app.dart`. The `gameId` is passed as `arguments`.

| Route | Screen | Owner | Arguments |
|---|---|---|---|
| `/auth` | Auth (log in / sign up) | Muzaffarbek | none |
| `/home` | Home (student) | Shamsiddin | none |
| `/game-details` | Game Details + Confirm sheet | Shamsiddin | `String gameId` |
| `/team` | Team | Muzaffarbek | `bool fromRegistration` (optional). Returns `Team?` via `pop` |
| `/game` | Game Page (live / final leaderboard) | Farrux | `String gameId` |
| `/past-questions` | Past Questions | Farrux | `String? gameId` (pre-filter) |
| `/profile` | Profile | Muzaffarbek | none |
| `/dashboard` | Dashboard (coordinator) | Aslbek | none |
| `/game-control` | Game Control | Aslbek | `String gameId` |

The Create / Edit Game form is not a route. It is a bottom sheet, `GameFormSheet` (Sobirjon), opened from the Dashboard, and returns `true` via `pop` when saved.

---

## 5. Data model

```dart
enum Role { student, coordinator }
enum GameStatus { upcoming, live, finished }

class AppUser  { String id, name, faculty, studentId, contact; Role role; String? teamId; }
class Team     { String id, name, captainId; List<String> memberIds, invitedIds; }
class Game     { String id, title, place, rules; DateTime startTime, regDeadline;
                 int teamLimit, roundCount, currentRound; GameStatus status;
                 List<String> registeredTeamIds; Map<String, List<int>> scores;
                 int get spotsLeft; bool get isFull; int totalFor(String teamId); }
class Question { String id, gameId; int round; String text, answer; }
```

All fields are `final`; changes go through `copyWith`. Spots left, totals and ranking are computed, never stored.

### Firestore layout

| Collection | Doc id | Notes |
|---|---|---|
| `users` | Firebase Auth `uid` | Profile + `role`. Sign-up always creates `student`; coordinators are set by hand / seed |
| `teams` | auto | `memberIds`, `invitedIds` hold user ids |
| `games` | auto | `scores` is a map `teamId → [round1, round2, …]` |
| `questions` | auto | `gameId`, `round`. Students can read only when the game is `finished` (security rules) |

Firebase Auth uses email + password. The email is built from the student ID, `<studentId>@zakovat.nuu`, so users only ever type their student ID.

---

## 6. Provider API contract

Sobirjon publishes these by **Dec 11 (Day 4)**. Screens call only these, never repositories directly. Names may gain parameters but must not be renamed without telling the team.

```dart
// Auth
authProvider          // AsyncValue<AppUser?>, the current user
  signIn(String studentId, String password)
  signUp({name, faculty, studentId, contact, password})
  signOut()
  updateContact(String contact)

// Teams
teamsProvider         // all teams
myTeamProvider        // derived: Team? of the current user
  createTeam(String name, List<String> inviteStudentIds)
  invite(String teamId, String studentId)
  acceptInvite(String teamId) / declineInvite(String teamId)
  removeMember(String teamId, String userId) / leaveTeam(String teamId)

// Games
gamesProvider         // AsyncValue<List<Game>>, live stream from Firestore
leaderboardProvider(gameId) // derived: sorted List<LeaderboardEntry>
  createGame(Game g) / updateGame(Game g) / deleteGame(String gameId)
  register(String gameId)                   // captain only; throws on full / closed
  removeTeam(String gameId, String teamId)
  startGame(String gameId) / setRound(String gameId, int round) / endGame(String gameId)
  updateScore(String gameId, String teamId, int round, {int? delta, int? value})
  undo(String gameId)  /  bool canUndo(String gameId)

// Questions
questionsProvider     // questions the current user may see
  addQuestion(Question q) / deleteQuestion(String id)
```

Errors: notifier methods throw an exception with a user-readable `message`. Screens catch it and show it in a SnackBar or under the field.

---

## 7. Out of scope

Firebase backend (stretch goal, see the top of this page), push notifications, image upload, iOS release build, password reset by email (sign-in uses a synthetic email).
