# Java Daemon Watcher

macOS Menu Bar app that automatically finds and kills idle Gradle and Kotlin daemons.

Android development with AI agents (Claude, Cursor, etc.) spawns many Gradle/Kotlin daemons that live for 3 hours after last use, each consuming 500MB-2GB of RAM. This app monitors them and cleans up automatically.

## Features

- Detects Gradle and Kotlin daemons via `jps`
- Shows memory usage and idle duration for each daemon
- Auto-kills daemons after configurable idle threshold (default: 30 min)
- Manual kill button per daemon and "Kill All Idle" batch action
- Tracks kill statistics (today + all time)
- Configurable scan interval, idle threshold, launch at login
- Menu bar icon with active daemon count badge

## Requirements

- macOS 14.0 (Sonoma) or later
- Xcode 15+ (to build)
- JDK installed (the app needs `jps` to detect Java daemons)

## Installation

### Build from source

```bash
git clone <repo-url>
cd java-daemon-watcher/JavaDaemonWatcher
xcodebuild -scheme JavaDaemonWatcher -configuration Release build
```

The built app will be at:
```
~/Library/Developer/Xcode/DerivedData/JavaDaemonWatcher-*/Build/Products/Release/JavaDaemonWatcher.app
```

Copy it to `/Applications` and launch.

### Open in Xcode

```bash
open JavaDaemonWatcher/JavaDaemonWatcher.xcodeproj
```

Then press Cmd+R to build and run.

## Usage

After launching, a coffee cup icon appears in the menu bar. Click it to see:

- List of running Gradle/Kotlin daemons with memory usage and idle time
- Kill button for each idle daemon
- "Kill All Idle Daemons" batch action
- Statistics: how many daemons killed today and all time, how much RAM freed
- Settings panel

The app runs in the background with no dock icon.

## Settings

| Setting | Default | Description |
|---|---|---|
| Auto-kill idle daemons | On | Automatically kill daemons that exceed the idle threshold |
| Kill after idle for | 30 min | How long a daemon must be idle before auto-kill |
| Scan interval | 10 sec | How often the app checks for daemons |
| Launch at login | Off | Start the app automatically on login |

## How It Works

1. **Detection:** Runs `jps -lv` to find Java processes, filters by allowlist (GradleDaemon, KotlinCompileDaemon only)
2. **Monitoring:** Samples CPU usage every scan interval, maintains a ring buffer of 6 samples
3. **Idle detection:** A daemon is idle when all 6 CPU samples are below 1%
4. **Kill flow:** Sends SIGTERM first (allows graceful cleanup), waits up to 5 seconds, escalates to SIGKILL if needed

## Safety

- **Allowlist-only:** Only GradleDaemon and KotlinCompileDaemon processes can be killed. Android Studio, IntelliJ, and all other Java apps are completely ignored.
- **Graceful first:** SIGTERM before SIGKILL gives daemons time to release file locks and clean up.
- **No false positives:** All 6 CPU samples must be below 1% for idle classification. Any activity resets the timer.
- **PID reuse safe:** Even if a PID is reused, the new process must also appear as a daemon in `jps` output to be tracked.

## Data Storage

- Kill statistics: `~/Library/Application Support/JavaDaemonWatcher/statistics.json` (auto-pruned after 90 days)
- Settings: standard UserDefaults

## License

MIT
