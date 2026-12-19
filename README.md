# Straddle

A personal iPhone tracker for **live cash-game poker**: live sessions with a timer and rebuys, all statistics in US dollars whatever currency you play in, detailed charts and reports, and reliable backups.

The app runs fully on the phone: no account, no server, no ads. The only network request is the optional “Load today’s rate” button.

> Fork of [Cammm123/Straddle](https://github.com/Cammm123/Straddle), heavily reworked: cash games only, currencies, live sessions, extended analytics, backups.

---

## Features

### Live session
- **Start live session** on the Dashboard or via the **+** button.
- Pick the venue from a list (or enter it manually), choose stakes, currency and rate, enter the buy-in, and the timer starts.
- While you play:
  - **Rebuy** in one tap (same amount as last time) or for a different amount;
  - **break**: the timer pauses;
  - edit the venue, stakes, rate, start time and notes.
- **Finish session**: enter the cash-out; duration, profit and hourly are calculated automatically.
- A bar with the timer sits above the tab bar on every tab.
- The session is saved to disk on every change, so it survives the app being closed, the phone restarting, or an update installed over the top.

### Currencies
- All statistics are **in US dollars**.
- Each session stores the **game currency** and the **rate** at the time of play.
- Amounts are entered in the game currency, and the dollar equivalent is shown next to them.
- The last currency and rate are filled in automatically. The rate can also be loaded online (open.er-api.com).
- Settings has a bulk tool that marks old sessions entered in a local currency as that currency at a chosen rate.

### Sessions and history
- Quick entry of a completed session: date, venue, stakes, game, currency, total buy-in, number of rebuys, cash-out, duration, notes.
- Venue, stakes and game are chosen from a **dropdown** (most frequent first) or entered manually.
- The venue list is managed in **Settings → Venues**.
- History has search, a filter for All / Wins / Losses, editing and deletion.

### Dashboard
- Filter chips at the top: **period** (all time, this / last month, last 30 / 90 days, this year, last 12 months, or a custom date range), **venue**, **stakes**, **game**. Profit, trend, hourly, win rate and recent sessions all follow the filters; **Reset** clears them.
- The profit total is hidden by default; tap it to show.

### Analytics
Filters: period (30D / 90D / YTD / 1Y / All), venue, stakes, game.

| Section | Contents |
|---|---|
| **Stats** | Net profit, $/hour, **BB/hour**, win rate, sessions, hours; average result/win/loss, best and worst session; **standard deviation** per session and per hour, max drawdown, distance from peak, all-time high, win/loss streaks; total and average buy-in, **ROI on buy-ins**, rebuy rate; average and longest session, sessions per week, best/worst month |
| **Charts** | Bankroll by date / session number / hours (drag a finger to read values); results by month (tap a bar for the exact amount); by day of week, time of day and session length (switchable Profit / Hourly / Win%); session result distribution; win/loss share; comparison by stakes and venue |
| **Reports** | Tables by month, year, stakes, venue, game, day of week, time of day, session length |
| **Calendar** | Each day coloured by its result; tap a day to see its sessions |

BB/hour is calculated from the stakes field: `50/100`, `$1/$2` and `100/200/400` (straddle) are understood; the big blind is the second number.

### Backup
**Settings → Backup:**
- **Save backup to Files**: a JSON file with all sessions, settings, the venue list and the running session.
- **Share backup**: send it via Telegram, Mail or AirDrop.
- **Export CSV**: for Numbers / Google Sheets.
- **Import backup**: shows what is in the file (new / updated / damaged), then **Merge** (no duplicates) or **Replace all**.
- **From the Files app**: long-press a backup `.json` → Share → **Straddle** opens the same import window.

Import also accepts old `sessions.json` files, dates in any common format, and numbers written as strings. Damaged entries are skipped instead of breaking the whole import.

---

## Building without a Mac

The IPA is built by GitHub Actions ([`.github/workflows/main.yml`](.github/workflows/main.yml)) as an **unsigned IPA**, which you then sign on the phone (for example with GBox).

1. A build starts automatically when app code in `main` changes. Edits to README, `docs/` or LICENSE don’t start one. You can also start it manually: Actions → **build-ipa** → **Run workflow**.
2. A new build cancels the previous unfinished one.
   Free GitHub Macs are sometimes not assigned at all (the build waits ~15 minutes in the queue and is cancelled). The `retry-build` workflow ([`.github/workflows/retry.yml`](.github/workflows/retry.yml)) notices such builds and re-runs them automatically, up to 4 times. Builds that actually ran and failed are not retried.
3. When it finishes, open the run → Artifacts → download `Straddle-<N>-unsigned` (inside is `Straddle-<N>.ipa`).
4. The same run also executes the unit tests (in the “Run unit tests” step).

**Build number.** `<N>` is the run number in Actions. It is put into the app itself: the home-screen name is `Straddle <N>`, the version is `1.2.<N>` (build `<N>`). So you can always tell which build is installed and match it to its run. The major/minor part (`1.2`) is `MARKETING_VERSION` in `project.yml`.

The repository is public, so GitHub Actions minutes, including Mac, are free.

### Updating without losing data
- **Install the new build over the existing app, without deleting it.** Data and a running session are kept.
- Before an update, especially a risky one, make a backup: Settings → Save backup to Files.
- If you need to delete the app: backup first → delete → install → Settings → Import backup.
- Check the installed build under the icon (`Straddle <N>`) or in **Settings → Version**.

---

## Data storage

The files live in the app’s Documents folder (Files → On My iPhone → Straddle):

```text
sessions.json        # all sessions (array)
live-session.json    # the session currently being played, if any
```

Settings (default currency, rates, venue list, last backup date) are stored in UserDefaults and included in the backup.

Backup format:

```json
{
  "format": "straddle-backup",
  "version": 2,
  "exportedAt": 785000000,
  "sessions": [ … ],
  "preferences": { "defaultCurrency": "EUR", "rates": { "EUR": 0.92 }, "venues": [ … ] },
  "liveSession": { … }
}
```

A session stores amounts in the game currency (`buyIn`, `cashOut`) plus `currency` and `exchangeRate` (units of currency per 1 USD). Dates are seconds since 2001-01-01 (Foundation reference date).

---

## Technical details

- Swift 5.10, SwiftUI, Swift Charts, iOS 17+, iPhone, portrait orientation
- No third-party dependencies
- The Xcode project is generated with [XcodeGen](https://github.com/yonaskolb/XcodeGen) from [`project.yml`](project.yml)

```text
Straddle/
├── Analytics/   # all metrics: hourly, BB/h, std dev, drawdown, streaks, breakdowns
├── App/         # entry point, tabs, live session bar
├── Components/  # amount fields, dropdowns, currency/rate field, charts
├── Models/      # PokerSession, LiveSession, Currency
├── Services/    # SessionStore: storage, live session, settings, import/export
├── Theme/       # colours and styles
└── Views/       # Dashboard, History, Analytics, Settings, live session, forms
StraddleTests/   # analytics, storage, currencies, backups, live session
```

On a Mac:

```bash
brew install xcodegen
xcodegen generate
xcodebuild -project Straddle.xcodeproj -scheme Straddle \
  -destination 'platform=iOS Simulator,name=iPhone 16' test
```

## License

MIT — see [LICENSE](LICENSE).
