# Argus

A macOS app that turns a small USB serial monitor into a live **Claude usage dashboard**.

Argus polls your Claude.ai usage limits, per-model token consumption, and
[RTK](docs/rtk.md) token savings, renders them as a compact dashboard, and
streams the result to a cheap USB display sitting on your desk — so you can see
how close you are to your session/weekly limits at a glance, without opening a
terminal.

![dashboard layout: ARGUS header + clock, a CLAUDE USAGE column (Session /
Weekly · all models / Weekly · Opus) and a BY MODEL column with an RTK savings line]

```
┌──────────────────────────────────────────────┐
│ ✴ ARGUS                               14:32   │
├──────────────────────┬───────────────────────┤
│ ⌗ CLAUDE USAGE       │ ⌘ BY MODEL            │
│ Session         62%  │ Opus 4.8       1.2M   │
│ ▓▓▓▓▓▓▓░░░░░          │ ▓▓▓▓▓▓▓▓▓░░           │
│ Weekly·all      48%  │ Sonnet 4.6    430K    │
│ ▓▓▓▓▓░░░░░░░          │ ▓▓▓░░░░░░░░            │
│ Weekly·Opus     31%  │ Haiku 4.5      92K    │
│ ▓▓▓░░░░░░░░░          │ ▓░░░░░░░░░░            │
│                      │ ───────────────────── │
│                      │ ⚡ RTK  359K saved 82% │
└──────────────────────┴───────────────────────┘
```

## The device

- **Hardware:** a USB35INCHIPSV2 3.5" IPS panel — a [Turing Smart Screen
  Rev A](https://github.com/mathoudebine/turing-smart-screen-python) clone
  (VID `0x1A86`, PID `0x5722`).
- **It is NOT a DisplayLink/regular monitor.** It never shows up in System
  Settings → Displays or in `NSScreen`. It's a **serial CDC-ACM device** you
  push raw framebuffers to.
- **Connection:** appears as `/dev/cu.usbmodemUSB35INCHIPSV21`, 115200 baud.
- **Framebuffer:** 320×480, RGB565 little-endian → one full frame is
  320 × 480 × 2 = **307200 bytes**.
- The dashboard is laid out **landscape (480×320)** then rotated 90° CCW to
  portrait before being sent, so the panel reads landscape on the desk.

The serial protocol (6-byte command packets, screen on/off, brightness,
orientation, bitmap upload) was reverse-engineered from the
[turing-smart-screen-python](https://github.com/mathoudebine/turing-smart-screen-python)
project and lives in `Sources/ClaudeMonitorKit/Services/USBDisplayDriver.swift`.

## What it shows

| Panel | Source |
| --- | --- |
| **Session** / **Weekly · all models** / **Weekly · Opus** utilization + reset times | `GET https://api.anthropic.com/api/oauth/usage` (the same data behind Claude Code's `/usage`) |
| **By model** token usage (top 4 models) | `~/.claude/stats-cache.json` → `modelUsage` |
| **RTK** tokens saved + savings % | `~/Library/Application Support/rtk/history.db` |

## Requirements

- macOS 13+ (Apple Silicon or Intel).
- Swift toolchain — Command Line Tools are enough to **build and run**; full
  **Xcode** is required to run the test suite and SwiftLint.
- An authenticated **Claude Code** install. Argus reads your OAuth token from
  the macOS Keychain (service `Claude Code-credentials`) to call the usage API —
  no API key or extra setup needed. If you've run `claude` and signed in, you're
  good.
- The USB monitor plugged in (optional — the app also shows the dashboard in a
  Mac window).

## Build & run

```bash
swift build                       # builds the `Argus` executable
.build/debug/Argus &              # run it (opens a Mac window + drives the display)
```

Restart cleanly:

```bash
pkill -x Argus; .build/debug/Argus &
```

A release build:

```bash
swift build -c release
.build/release/Argus &
```

On launch Argus opens the serial port, turns the screen on, sets brightness and
orientation, then refreshes on two timers:

- **local data** (RTK + per-model stats + re-render) every 60s,
- **Claude.ai usage** every 5 minutes — the usage endpoint is **rate-limited
  (429)**, so don't poll it harder than that.

## Project layout

```
Sources/
  ClaudeMonitorKit/        # pure logic — no UI, no side effects (unit-testable)
    Models/                #   ClaudeUsage, ModelUsage, RTKStats
    Services/              #   ClaudeUsageService, ClaudeStatsService,
                           #   RTKService, USBDisplayDriver
  Argus/                   # the executable
    main.swift             #   entry point
    AppDelegate.swift      #   NSApplication + window
    AppState.swift         #   @Published state + refresh timers
    USBRenderer.swift      #   renders SwiftUI → CGImage → serial frames
    ContentView.swift      #   Mac-window dashboard
    Views/                 #   CompactDashboardView (the 480×320 layout),
                           #   ClaudeMark (the spark logo), Colors
Tests/ClaudeMonitorTests/  # unit tests for the Kit
docs/rtk.md                # RTK command reference
```

**Design rule:** keep business logic in `ClaudeMonitorKit` (it has no UI/AppKit
dependencies, so it stays testable) and keep `Argus` for wiring + views.

## Tests & linting

```bash
swift test                        # runs the unit suite (26 tests, Swift Testing)
swiftlint                         # style/lint checks   (autofix: swiftlint --fix)
```

> Both `swift test` and SwiftLint require a full **Xcode** install — Command Line
> Tools alone aren't enough. Lint rules live in `.swiftlint.yml`.

A tracked **pre-commit hook** (`.githooks/pre-commit`) runs SwiftLint + the test
suite and blocks the commit on failure. Enable it once per clone:

```bash
git config core.hooksPath .githooks
```

Bypass for a single commit with `git commit --no-verify`.

## Gotchas worth knowing

- **Serial writes must be serialized.** Two concurrent writes interleave and
  corrupt the frame. All frames go through `USBRenderer.frameQueue`; a healthy
  serial offset is always a whole multiple of 307200 bytes.
- **RTK history DB is WAL mode.** Open it `SQLITE_OPEN_READWRITE` —
  `READONLY` fails to attach the WAL from a second process.
- **RTK savings % is `saved / input`** (matches `rtk gain`), not
  `saved / (input + saved)`.
- **`seven_day_opus` is `null`** on plans without a separate Opus weekly bucket;
  the "Weekly · Opus" row shows "not available" in that case.

## License

Personal project — no license specified.
