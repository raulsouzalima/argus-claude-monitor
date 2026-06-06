# CLAUDE.md

This file provides guidance to Claude Code (claude.ai/code) when working with code in this repository.

## What this is

Argus is a macOS menu-bar/dashboard app that drives a small USB serial monitor
(USB35INCHIPSV2) as a live "Claude usage" display.

## Build / run / test

- Build: `swift build` (executable target is `Argus`; binary at `.build/debug/Argus`).
- Run on device: `pkill -x Argus; .build/debug/Argus &`
- **`swift test` does NOT run here.** Only Command Line Tools are installed (no
  Xcode), so the XCTest/Swift Testing runtime is unavailable. Tests are kept
  compilable and are verified via `swift build` only. Don't report test results
  you didn't actually run.

## Architecture

- Two SwiftPM targets: `ClaudeMonitorKit` (pure logic — Models + Services, no UI,
  no side effects) and `Argus` (executable — SwiftUI views, AppDelegate, AppState).
  Put business logic in the Kit so it stays testable.
- The monitor is a **serial CDC-ACM device** (Turing Smart Screen Rev A protocol),
  NOT a DisplayLink/NSScreen display — it never appears in `NSScreen`. It lives at
  `/dev/cu.usbmodemUSB35INCHIPSV21`, 115200 baud, RGB565 little-endian, full frame
  320×480×2 = 307200 bytes. See `USBDisplayDriver`.
- The dashboard is rendered **landscape 480×320**, then rotated CCW 90° to portrait
  before being sent to the device.
- Serial writes MUST be serialized on `USBRenderer.frameQueue`; concurrent writes
  corrupt the frame. A clean serial offset is a whole multiple of 307200.

## Data sources & gotchas

- Claude.ai usage: `GET https://api.anthropic.com/api/oauth/usage` with header
  `anthropic-beta: oauth-2025-04-20`, OAuth token read from the macOS Keychain
  (`Claude Code-credentials`). **Rate-limited (429)** — poll no more than every
  5 minutes.
- Per-model token usage: `~/.claude/stats-cache.json` → `modelUsage`.
- RTK savings: read from `~/Library/Application Support/rtk/history.db` (SQLite,
  WAL — open `SQLITE_OPEN_READWRITE`, READONLY fails to attach). Savings % is
  `saved / input` (matches `rtk gain`), NOT `saved / (input + saved)`.

@docs/rtk.md
