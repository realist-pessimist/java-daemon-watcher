<p align="center">
  <img src="JavaDaemonWatcher/JavaDaemonWatcher/Assets.xcassets/AppIcon.appiconset/icon_256@2x.png" width="128" height="128" alt="Java Daemon Watcher icon" />
</p>

<h1 align="center">Java Daemon Watcher</h1>

<p align="center">
  <strong>AI coding agents are silently eating your RAM.</strong><br />
  Java Daemon Watcher auto-kills idle Gradle &amp; Kotlin daemons before they drain gigabytes.
</p>

<p align="center">
  <img src="https://img.shields.io/badge/platform-macOS%2014%2B-blue" alt="macOS 14+" />
  <img src="https://img.shields.io/badge/swift-5.9%2B-orange" alt="Swift 5.9+" />
  <img src="https://img.shields.io/badge/dependencies-none-brightgreen" alt="No dependencies" />
  <img src="https://img.shields.io/badge/license-MIT-lightgrey" alt="MIT License" />
</p>

---

## The Problem

AI agents (Claude Code, Cursor, Windsurf, Aider) spawn new Gradle/Kotlin daemons on every build. Each daemon sticks around for **3 hours** and eats **500 MB – 2 GB of RAM**. After a few hours of agentic coding you can have 5–10 orphaned daemons hoarding gigabytes of memory, doing nothing. `gradle --stop` only covers one Gradle version and misses Kotlin daemons entirely.

**Java Daemon Watcher** runs in the background, detects idle daemons via `jps` + CPU sampling, and clears them automatically — reclaiming RAM without you thinking about it.

## Screenshot

<p align="center">
  <img width="794" height="676" alt="image" src="https://github.com/user-attachments/assets/caf1b96e-82ef-40a8-b747-8828b8a60163" />
</p>


## Features

- Auto-clears idle Gradle & Kotlin daemons (configurable threshold)
- Real-time list with PID, memory, CPU state, and idle duration
- Manual clear per daemon or batch "Clear all idle"
- Tracks stats: daemons cleared and RAM freed (today / all time)
- Finds `jps` automatically (JAVA_HOME, SDKMAN, PATH)
- Launch at login — set it and forget it
- **Safe:** allowlist-only (never touches your IDE), SIGTERM before SIGKILL, 6 CPU samples required for idle classification

## Install

```bash
git clone https://github.com/grishaster80/java-daemon-watcher.git
cd java-daemon-watcher/JavaDaemonWatcher
xcodebuild -scheme JavaDaemonWatcher -configuration Release build
cp -R ~/Library/Developer/Xcode/DerivedData/JavaDaemonWatcher-*/Build/Products/Release/JavaDaemonWatcher.app /Applications/
open /Applications/JavaDaemonWatcher.app
```

Or open `JavaDaemonWatcher.xcodeproj` in Xcode and press **Cmd+R**.

Requires macOS 14+, Xcode 15+, and a JDK.

## Settings

| Setting | Default | Options |
|---|---|---|
| Auto-clear idle daemons | On | On / Off |
| Clear after idle for | 10 min | 5m, 10m, 15m, 30m, 45m, 1h, 2h |
| Scan interval | 10 sec | 5s, 10s, 30s, 60s |
| Launch at login | Off | On / Off |

## License

[MIT](LICENSE)
