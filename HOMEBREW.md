# Distributing Java Daemon Watcher via Homebrew

This guide covers how to distribute Java Daemon Watcher as a Homebrew Cask.

Homebrew Casks are the standard way to distribute macOS `.app` bundles. Since this is a native GUI app (not a CLI tool), a Cask is the right choice — not a formula.

---

## Prerequisites

- A GitHub account (you have `grishaster80`)
- The repo: `github.com/grishaster80/java-daemon-watcher`
- Homebrew installed locally (`brew --version`)
- The app must be **code-signed and notarized** for distribution (see Step 1)

---

## Step 1: Code-Sign and Notarize the App

Homebrew Casks distribute pre-built `.app` bundles. macOS Gatekeeper will block unsigned apps, so you need an Apple Developer account ($99/year).

### Get a Developer ID

1. Enroll at https://developer.apple.com/programs/
2. In Xcode > Settings > Accounts, add your Apple ID
3. Create a "Developer ID Application" certificate in Keychain Access or Xcode

### Build a Signed Release

```bash
cd JavaDaemonWatcher

xcodebuild -scheme JavaDaemonWatcher \
  -configuration Release \
  -archivePath build/JavaDaemonWatcher.xcarchive \
  archive

xcodebuild -exportArchive \
  -archivePath build/JavaDaemonWatcher.xcarchive \
  -exportPath build/ \
  -exportOptionsPlist ExportOptions.plist
```

Create `ExportOptions.plist`:

```xml
<?xml version="1.0" encoding="UTF-8"?>
<!DOCTYPE plist PUBLIC "-//Apple//DTD PLIST 1.0//EN"
  "http://www.apple.com/DTDs/PropertyList-1.0.dtd">
<plist version="1.0">
<dict>
    <key>method</key>
    <string>developer-id</string>
    <key>teamID</key>
    <string>YOUR_TEAM_ID</string>
</dict>
</plist>
```

### Notarize

```bash
# Zip the app
ditto -c -k --keepParent build/JavaDaemonWatcher.app JavaDaemonWatcher.zip

# Submit for notarization
xcrun notarytool submit JavaDaemonWatcher.zip \
  --apple-id your@email.com \
  --team-id YOUR_TEAM_ID \
  --password YOUR_APP_SPECIFIC_PASSWORD \
  --wait

# Staple the ticket to the app
xcrun stapler staple build/JavaDaemonWatcher.app

# Re-zip the stapled app (this is what you'll upload to GitHub)
ditto -c -k --keepParent build/JavaDaemonWatcher.app JavaDaemonWatcher.zip
```

---

## Step 2: Create a GitHub Release

Upload the notarized zip as a GitHub release asset.

```bash
VERSION="1.0.0"

gh release create "v${VERSION}" JavaDaemonWatcher.zip \
  --repo grishaster80/java-daemon-watcher \
  --title "v${VERSION}" \
  --notes "Java Daemon Watcher v${VERSION}"
```

Note the download URL — it will be:
```
https://github.com/grishaster80/java-daemon-watcher/releases/download/v1.0.0/JavaDaemonWatcher.zip
```

Get the SHA-256 hash (you'll need it for the Cask):

```bash
shasum -a 256 JavaDaemonWatcher.zip
```

---

## Step 3: Create a Homebrew Tap

Since this is a personal/niche app, use a **tap** (your own Homebrew repository) rather than submitting to the official `homebrew-cask` repo.

### Create the tap repo

```bash
gh repo create homebrew-tap --public \
  --description "Homebrew tap for grishaster80 projects"
```

### Create the Cask formula

Clone and add the cask:

```bash
# Clone your tap repo
gh repo clone grishaster80/homebrew-tap
cd homebrew-tap
mkdir -p Casks
```

Create `Casks/java-daemon-watcher.rb`:

```ruby
cask "java-daemon-watcher" do
  version "1.0.0"
  sha256 "PASTE_SHA256_HERE"

  url "https://github.com/grishaster80/java-daemon-watcher/releases/download/v#{version}/JavaDaemonWatcher.zip"
  name "Java Daemon Watcher"
  desc "macOS app that detects and kills idle Gradle/Kotlin daemons"
  homepage "https://github.com/grishaster80/java-daemon-watcher"

  depends_on macos: ">= :sonoma"

  app "JavaDaemonWatcher.app"

  zap trash: [
    "~/Library/Application Support/JavaDaemonWatcher",
    "~/Library/Preferences/com.javadaemonwatcher.app.plist",
  ]
end
```

Push it:

```bash
git add Casks/java-daemon-watcher.rb
git commit -m "Add java-daemon-watcher cask"
git push
```

---

## Step 4: Users Can Now Install

```bash
# Add your tap (one-time)
brew tap grishaster80/tap

# Install
brew install --cask java-daemon-watcher

# Update
brew upgrade --cask java-daemon-watcher

# Uninstall
brew uninstall --cask java-daemon-watcher
```

---

## Releasing Updates

When you release a new version:

1. **Build, sign, notarize** the new version (Step 1)
2. **Create a GitHub release** with the new zip (Step 2)
3. **Update the Cask** in your tap repo:

```bash
cd homebrew-tap

# Update version and sha256 in Casks/java-daemon-watcher.rb
# Then:
git commit -am "Update java-daemon-watcher to VERSION"
git push
```

Users then run `brew upgrade --cask java-daemon-watcher`.

---

## Optional: Submit to homebrew-cask (Official)

If the app gains traction and you want it in the official Homebrew Cask repository:

1. The app must be **notable** (significant user base, not just personal tooling)
2. It must be **signed, notarized, and publicly downloadable**
3. Fork `https://github.com/Homebrew/homebrew-cask`
4. Add your cask to `Casks/j/java-daemon-watcher.rb` (same format as above)
5. Submit a PR — Homebrew maintainers will review

Their acceptance criteria: https://docs.brew.sh/Acceptable-Casks

---

## Without an Apple Developer Account

If you don't want to pay for an Apple Developer account, you can still distribute via Homebrew, but users will see a Gatekeeper warning on first launch. They'll need to right-click > Open (or go to System Settings > Privacy & Security > Open Anyway).

The Cask works the same way — just skip the notarization step and build an unsigned release zip:

```bash
cd JavaDaemonWatcher
xcodebuild -scheme JavaDaemonWatcher -configuration Release build
cd ~/Library/Developer/Xcode/DerivedData/JavaDaemonWatcher-*/Build/Products/Release/
ditto -c -k --keepParent JavaDaemonWatcher.app JavaDaemonWatcher.zip
```

Then create the release and cask as described above.
