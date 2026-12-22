# Zakovat Club: quick usability test

Owner: Farrux Buriyev (QA). Issue: #107.

## Setup

- **When:** Dec 18, together with the release APK test pass (see the results
  log in [TEST_PLAN.md](TEST_PLAN.md)).
- **Build:** release APK, mock data, on Farrux's phone (Redmi Note 14S,
  Android 16).
- **Testers:** three club members from our project team. Each one used the
  phone on their own; the others watched and wrote down where they got stuck.
- **Limit:** all three testers built the app, so they already knew where
  things are. This shows whether the flows work, not whether they are easy to
  find for a new student. A test with club members who have never seen the
  app is still to do (see [FINAL_REPORT.md](FINAL_REPORT.md) §7).

## Tasks

Each tester started from the login screen with a demo account (password
`zakovat123`, see [DEMO.md](DEMO.md)).

| # | Task | Where it ends | Test cases |
|---|---|---|---|
| 1 | Register your team for an upcoming game | Home shows the turquoise **Registered** badge | ST-18, ST-20, ST-21 |
| 2 | Find your team's rank in the live game | Highlighted row with **YOU** and the "Your team is …" bar | ST-23, ST-24 |
| 3 | Find a question from a past game and see its answer | Answer revealed in Past Questions | ST-27 – ST-31 |

## Results

| Task | Done by all 3 | Notes |
|---|---|---|
| 1 Register | Yes | One tap on **Register**, the Confirm sheet shows the team and members, the badge appears on Home. |
| 2 Find own rank | Yes | The highlighted row and the bar at the bottom answer it without scrolling. Rank change ▲ / ▼ since the previous round was added after this test (#98) and re-checked on the same phone. |
| 3 Past question | Yes | Reached from a finished game (**Practise these questions**, list already filtered) and from Home. Tap to reveal, tap again to hide. |

## Findings

| # | Finding | Severity | Issue | Status |
|---|---|---|---|---|
| 1 | The phone's Back button on the login screen opens "Page not found" instead of closing the app. | Medium | #100 | Fixed in v1.0.1 |
| 2 | The invite card says "1 members". | Low | #101 | Fixed in v1.0.1 |
| 3 | The Telegram error under Sign up was cut off. | Low | none | Fixed by the redesign |

Findings 1 and 2 already have issues with the screen owner's label, as the
test plan asks.
