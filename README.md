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

## Install

### Homebrew (recommended)

```bash
brew tap grishaster80/tap
brew install --cask java-daemon-watcher
```

> **macOS Gatekeeper:** Since the app isn't signed with an Apple Developer ID, macOS may block it on first launch. Run this to allow it:
> ```bash
> xattr -d com.apple.quarantine /Applications/JavaDaemonWatcher.app
> ```

### Build from source

```bash
git clone https://github.com/grishaster80/java-daemon-watcher.git
cd java-daemon-watcher/JavaDaemonWatcher
xcodebuild -scheme JavaDaemonWatcher -configuration Release build
cp -R ~/Library/Developer/Xcode/DerivedData/JavaDaemonWatcher-*/Build/Products/Release/JavaDaemonWatcher.app /Applications/
```

Requires macOS 14+, Xcode 15+, and a JDK.

---

## Why You Need This

Every Gradle/Kotlin build spawns daemon processes that linger for **3 hours**, each consuming **500 MB – 2 GB of RAM**. AI coding agents (Claude Code, Cursor, Windsurf) make this worse — spawning dozens of daemons across Gradle versions. `gradle --stop` only covers one version and misses Kotlin daemons entirely.

**Java Daemon Watcher** runs in the background, detects idle daemons via CPU sampling, and clears them automatically.

- **Safe** — only targets Gradle & Kotlin daemons, never your IDE
- **Zero maintenance** — enable Launch at Login and forget about it
- **Tracks stats** — daemons cleared and RAM freed (today / all time)

## Settings

| Setting | Default | Options |
|---|---|---|
| Auto-clear idle daemons | On | On / Off |
| Clear after idle for | 10 min | 5m, 10m, 15m, 30m, 45m, 1h, 2h |
| Scan interval | 60 sec | 5s, 10s, 30s, 60s |
| Launch at login | Off | On / Off |

## License

[MIT](LICENSE)
