<p align="center">
  <img src="docs/icon.png" width="128" alt="RAM app icon">
</p>

<h1 align="center">RAM</h1>

<p align="center">
  A tiny macOS menu bar app that shows memory usage, memory pressure, and which apps and processes use the most RAM.
</p>

<p align="center">
  <img src="docs/screenshots/chip.png" alt="RAM chip in the macOS menu bar showing 71% memory used">
</p>

<p align="center">
  <img src="docs/screenshots/popup.png" width="300" alt="RAM popup: pressure, usage ring, usage history, memory details, and the top 10 processes">
  &nbsp;&nbsp;
  <img src="docs/screenshots/popup-nested.png" width="300" alt="RAM popup in Nested view with an app expanded into its helper processes">
</p>

> [!NOTE]
> This app is heavily inspired by [Stats](https://github.com/exelban/stats), which has way more features. **You should probably use it instead.**

## Features

- **Menu bar chip:** memory used as a percent, colored by usage and memory pressure.
- **Popup:** pressure gauge, usage ring, usage history graph, and a breakdown of app, wired, compressed, free, and swap memory.
- **Top processes:** the 10 biggest memory users, from every user on the Mac.
- **Nested view:** helper processes fold into the app that owns them; expand an app to see each one.
- **Search:** filter by process name, or type an exact PID.
- **Force Quit:** on a single process, with a confirm dialog every time.
- **Activity Monitor:** opens it on the Memory tab.
- **Launch at Login:** one checkbox.

Requires macOS 14 or later.

## Install (DMG)

Grab the latest `.dmg` from [Releases](https://github.com/edheltzel/RAM/releases).

**Warnings**

- Builds are **ad-hoc signed** (not Apple Developer ID). They are **not notarized**.
- macOS **Gatekeeper** will likely block the first open after download.
- To open anyway: in Finder, **right-click** `RAM.app` → **Open**, then confirm. Or: System Settings → Privacy & Security → allow the blocked app.
- Prefer copying `RAM.app` into `/Applications` before enabling Launch at Login.

Anyone with Xcode can also build and run it. See [Getting started](docs/getting-started.md).
