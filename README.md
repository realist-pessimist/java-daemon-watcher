<p align="center">
  <img src="JavaDaemonWatcher/JavaDaemonWatcher/Assets.xcassets/AppIcon.appiconset/icon_256@2x.png" width="128" height="128" alt="Java Daemon Watcher icon" />
</p>

<h1 align="center">Java Daemon Watcher</h1>

<p align="center">
  <strong>Save up to 100 GB of RAM a week — without thinking about it.</strong><br />
  Auto-kills idle Gradle &amp; Kotlin daemons that pile up during development.
</p>

<p align="center">
  <img src="https://img.shields.io/badge/platform-macOS%2014%2B-blue" alt="macOS 14+" />
  <img src="https://img.shields.io/badge/swift-5.9%2B-orange" alt="Swift 5.9+" />
  <img src="https://img.shields.io/badge/dependencies-none-brightgreen" alt="No dependencies" />
  <img src="https://img.shields.io/badge/license-MIT-lightgrey" alt="MIT License" />
</p>

<p align="center">
  <img width="811" alt="Java Daemon Watcher screenshot" src="assets/screenshot.png" />
</p>

---

## Why You Need This

Every Gradle or Kotlin build spawns a daemon process. Each one lingers for **3 hours** and consumes **500 MB – 2 GB of RAM** — even when completely idle.

AI coding agents (Claude Code, Cursor, Windsurf, Aider) make this dramatically worse. They trigger builds constantly, spawning new daemons across different Gradle versions. After a few hours of agentic coding, **5–15 orphaned daemons can silently hoard 10–30 GB of your memory.**

You won't notice until your Mac slows to a crawl, fans spin up, or Xcode starts swapping.

`gradle --stop` only covers one Gradle version and misses Kotlin daemons entirely. Hunting down PIDs manually is tedious and easy to forget.

## The Fix: Set It and Forget It

**Java Daemon Watcher** runs quietly in the background. It detects idle daemons via CPU sampling, waits until they're truly idle, and clears them automatically — giving you back gigabytes of RAM throughout the day without any manual effort.

- **Up to 30 GB of RAM reclaimed daily** if you're actively coding with AI agents
- **Zero maintenance** — enable Launch at Login and never think about it again
- **Safe by design** — only targets Gradle & Kotlin daemons (never your IDE), requires 6 consecutive idle CPU samples before acting, and uses graceful SIGTERM before SIGKILL


## Features

- Auto-clears idle Gradle & Kotlin daemons (configurable idle threshold)
- Real-time daemon list with PID, memory, CPU state, and idle duration
- Manual clear per daemon or batch "Clear all idle"
- Tracks stats: daemons cleared and RAM freed (today / all time)
- Finds `jps` automatically (JAVA_HOME, SDKMAN, PATH)
- Launch at login — set it and forget it

## Install

### Homebrew (recommended)

```bash
brew tap grishaster80/tap
brew install --cask java-daemon-watcher
```

To update later:

```bash
brew update && brew upgrade --cask java-daemon-watcher
```

### Build from source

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
