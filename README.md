<p align="center">
  <img src="JavaDaemonWatcher/JavaDaemonWatcher/Assets.xcassets/AppIcon.appiconset/icon_256@2x.png" width="128" height="128" alt="Java Daemon Watcher icon" />
</p>

<h1 align="center">Java Daemon Watcher</h1>

<p align="center">
  <strong>Automatic cleanup for Gradle &amp; Kotlin daemons on macOS</strong>
  <br />
  Built for Android engineers who use AI coding agents
</p>

<p align="center">
  <img src="https://img.shields.io/badge/platform-macOS%2014%2B-blue" alt="macOS 14+" />
  <img src="https://img.shields.io/badge/swift-5.9%2B-orange" alt="Swift 5.9+" />
  <img src="https://img.shields.io/badge/dependencies-none-brightgreen" alt="No dependencies" />
  <img src="https://img.shields.io/badge/license-MIT-lightgrey" alt="MIT License" />
</p>

---

## The Problem

If you're an Android engineer using AI coding agents like **Claude Code**, **Cursor**, **Windsurf**, or **Aider**, you've probably noticed your Mac grinding to a halt after a few hours of work.

Here's why: every time an AI agent runs a Gradle build, sync, or Kotlin compilation, it spawns **new JVM daemon processes**. These daemons are designed to stay alive for **3 hours** after their last use to speed up subsequent builds. That's great for normal development — but AI agents don't reuse them the way an IDE does. They just keep spawning more.

A single Gradle daemon eats **500 MB - 2 GB of RAM**. After a productive session with an AI agent, you can easily end up with **5-10 orphaned daemons** silently hoarding **4-10 GB** of memory, doing absolutely nothing.

Running `gradle --stop` only kills Gradle daemons from one specific Gradle version and misses Kotlin compile daemons entirely. Hunting down PIDs manually with `jps` and `kill` gets old fast.

**Java Daemon Watcher solves this automatically.** It monitors your system, detects idle daemons, and clears them — reclaiming gigabytes of RAM without you lifting a finger.

## How It Works

```
                    ┌─────────────────┐
                    │    jps -lv      │  Discover Java processes
                    └────────┬────────┘
                             │
                    ┌────────▼────────┐
                    │   Allowlist      │  Only GradleDaemon &
                    │   Filter         │  KotlinCompileDaemon
                    └────────┬────────┘
                             │
                    ┌────────▼────────┐
                    │  CPU Sampling    │  6-sample ring buffer
                    │  (per scan)      │  per daemon
                    └────────┬────────┘
                             │
                     All 6 samples < 1% CPU?
                      ┌──────┴──────┐
                      │ No          │ Yes
                      ▼             ▼
                   Active       Idle timer starts
                   (green)      (orange)
                                    │
                             Idle > threshold?
                                    │ Yes
                            ┌───────▼───────┐
                            │   SIGTERM      │
                            │   wait 5s      │
                            │   SIGKILL      │
                            │   (if needed)  │
                            └───────┬───────┘
                                    │
                             Memory freed ✓
```

1. **Detection** — Runs `jps -lv` every 10 seconds to discover Java processes, then filters through a strict allowlist. Only `GradleDaemon` and `KotlinCompileDaemon` are tracked. Your IDE, Android Studio, and every other Java app are completely ignored.

2. **Monitoring** — Collects CPU usage via `ps` on each scan cycle, maintaining a rolling buffer of 6 samples per daemon.

3. **Idle classification** — A daemon is marked idle only when *all 6 consecutive CPU samples* fall below 1%. A single spike resets the counter. This conservative approach prevents false positives.

4. **Graceful cleanup** — Sends SIGTERM first, giving the daemon up to 5 seconds to release file locks and shut down cleanly. Falls back to SIGKILL only if necessary.

5. **Statistics** — Every cleared daemon is recorded with timestamp, type, and freed memory. Stats are persisted to disk and auto-pruned after 90 days.

## Features

- **Automatic clearing** of idle Gradle and Kotlin daemons after a configurable threshold
- **Real-time dashboard** showing every daemon with PID, memory usage, CPU state, and idle duration
- **Manual controls** — clear individual daemons or batch-clear all idle ones at once
- **Kill statistics** — track how many daemons you've cleared and how much RAM you've reclaimed (today and all time)
- **Smart JDK discovery** — finds `jps` through JAVA_HOME, SDKMAN, `java_home` utility, or PATH
- **Launch at login** — set it and forget it
- **Zero dependencies** — pure Swift, no third-party libraries

## Installation

### Build from source

```bash
git clone https://github.com/grishaster80/java-daemon-watcher.git
cd java-daemon-watcher/JavaDaemonWatcher

# Build
xcodebuild -scheme JavaDaemonWatcher -configuration Release build

# Copy to Applications
cp -R ~/Library/Developer/Xcode/DerivedData/JavaDaemonWatcher-*/Build/Products/Release/JavaDaemonWatcher.app /Applications/

# Launch
open /Applications/JavaDaemonWatcher.app
```

### Or open in Xcode

```bash
open JavaDaemonWatcher/JavaDaemonWatcher.xcodeproj
```

Press **Cmd+R** to build and run.

### Requirements

- macOS 14.0 (Sonoma) or later
- Xcode 15+ (to build)
- JDK installed (`jps` binary is required for daemon detection)

## Settings

| Setting | Default | Options |
|---|---|---|
| Auto-clear idle daemons | On | On / Off |
| Clear after idle for | 10 min | 5m, 10m, 15m, 30m, 45m, 1h, 2h |
| Scan interval | 10 sec | 5s, 10s, 30s, 60s |
| Launch at login | Off | On / Off |

## Safety

This app is designed to be conservative and safe:

- **Allowlist-only policy.** Only `GradleDaemon` and `KotlinCompileDaemon` class names are ever touched. Android Studio, IntelliJ IDEA, and all other Java processes are completely ignored — even if they're using lots of RAM.
- **Graceful-first kill sequence.** SIGTERM gives daemons time to flush caches, release file locks, and clean up. SIGKILL is only a last resort.
- **No false positives.** All 6 CPU samples in the ring buffer must be below 1% before a daemon is considered idle. Any activity — even a brief spike — resets the idle timer entirely.
- **No sandbox escape needed.** The app runs without a sandbox because it needs direct access to `kill()`, `jps`, and `ps`. There are no network calls, no analytics, no telemetry.

## Why Not Just Use `gradle --stop`?

| | `gradle --stop` | Java Daemon Watcher |
|---|---|---|
| Kills Gradle daemons | Only for one Gradle version | All Gradle daemons |
| Kills Kotlin daemons | No | Yes |
| Automatic | No, manual command | Yes, runs in background |
| Idle detection | No, kills immediately | Yes, waits for confirmed idle state |
| Memory tracking | No | Yes, tracks freed memory |
| Multiple JDK versions | No | Yes, finds all via `jps` |

## Data Storage

| What | Where |
|---|---|
| Kill statistics | `~/Library/Application Support/JavaDaemonWatcher/statistics.json` |
| Settings | UserDefaults (`com.javadaemonwatcher.app`) |

Statistics are automatically pruned after 90 days.

## Architecture

```
├── App/                    SwiftUI @main entry, WindowGroup, AppDelegate
├── Models/                 DaemonType, JavaDaemon, Statistics (all Sendable structs)
├── Services/               Stateless enums with static methods
│   ├── JpsLocator          4-tier JDK discovery (JAVA_HOME → SDKMAN → java_home → PATH)
│   ├── DaemonDetector      jps parsing + allowlist filtering + ps stats
│   ├── ProcessMonitor      CPU ring buffer + idle classification
│   └── DaemonKiller        SIGTERM → wait → SIGKILL sequence
├── Persistence/
│   ├── StatisticsStore     Actor, JSON file I/O, 90-day pruning
│   └── SettingsStore       @Observable, UserDefaults, SMAppService
├── ViewModels/             @Observable @MainActor orchestration + scan loop
├── Views/                  SwiftUI (MenuBarView, DaemonRowView, SettingsView, StatisticsView)
└── Utilities/              Async shell executor, memory/duration formatters
```

**Key design choices:**
- Swift Concurrency throughout (`async/await`, `actor`, `TaskGroup`) — no GCD
- Strict `Sendable` conformance on all models
- Zero third-party dependencies
- Stateless services as `enum` with `static` methods

## License

MIT
