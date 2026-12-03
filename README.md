<div align="center">

<img src="Di_logo.png" width="128" alt="Dynamic Island Logo">

# Dynamic Island for KDE Plasma 6

A Dynamic Island-inspired status capsule for KDE Plasma.

Music. Notifications. Downloads. Notification pause. IDE builds. System status.
All in a single adaptive panel widget.

[![License: MIT](https://img.shields.io/badge/License-MIT-yellow.svg)](LICENSE)
![Plasma 6](https://img.shields.io/badge/Plasma-6-1d99f3.svg)
![Qt 6](https://img.shields.io/badge/Qt-6-41cd52.svg)

</div>

---

## Preview

<p align="center">
  <img src="screenshots/okak.gif" width="344">
</p>

---

## What is it?

Dynamic Island transforms a small area of your Plasma panel into an intelligent status capsule.

When nothing is happening, it displays a clean clock.

When an event occurs, it smoothly morphs into a compact interactive widget for media playback, notifications, downloads, keyboard layout changes, IDE build results, and system information.

Click the capsule to open a panel with details and controls. When several events are available, use the icons at the top to switch between the current status, media, downloads, and the latest notification.

---

## Features

### Music (MPRIS)

* Album artwork
* Animated audio bars
* Playback progress
* Previous / Play / Pause / Next controls
* Compact and expanded modes

### Notifications

* App icon and title
* Multi-line notification preview
* Animated unread indicator
* Configurable body length

### Keyboard Layout

* Full layout names
* Visual layout switch announcements

### Downloads & Jobs

* Active task detection
* Real-time progress tracking

### Notification Pause

* Shows when an application pauses Plasma notifications
* Shows a pause indicator next to the track while media is playing

### IntelliJ IDEA Integration

* IntelliJ IDEA
* Android Studio
* Gradle
* Maven

Displays build results directly in the capsule with dedicated success and failure states.

### System Monitoring

* CPU usage
* RAM usage
* Live CPU and RAM usage in the expanded System tab

### Quick Settings

* Wi-Fi and Bluetooth switches
* Brightness sliders for supported displays
* Output volume and mute
* Drag tiles to reorder them and choose which ones appear
* Drag a tile to an open grid space or resize it by its lower-right corner
* Configure the System panel size and transparency from its bottom edit controls
* Open System only, with optional music and notification tiles
* Choose CPU, RAM, or CPU temperature and show them as values, graphs, or gauges. Larger graphs show the recorded range.
* Drag a side edge to change the System panel width

### FPS Counter

* Optional real-time FPS display
* Multiple visual styles

### Customization

* Capsule sizes
* Expanded panel sizes
* Colors and opacity
* Corner radius
* Accent colors
* Animation speed
* Module order
* Per-feature toggles

---

## How It Works

Only the most important information is displayed at any given time.

Priority order:

Build Results → Music with Notification Pause → Notification Preview → Keyboard Layout → Downloads → Music → Notification Pause → Clock

After its preview ends, the latest notification remains available in the expanded panel while Plasma retains it. A paused player also remains available there.

The compact capsule is composed of three independent blocks:

* Content
* Time
* FPS

These blocks can be reordered and separated with optional dividers.

---

## Configuration

Dynamic Island includes a complete settings panel.

Available categories:

* Size & Shape
* Layout
* Appearance
* Clock
* Notifications
* Modules
* System & FPS
* Animations

Almost every visual aspect can be customized without editing any files.

---

## Requirements

* KDE Plasma 6.0+
* Qt 6

Optional:

* plasma-systemmonitor
* libksysguard

(Installed by default on most Plasma distributions.)

---

## Installation

Download the latest release and install the `.plasmoid` package.

Or build manually:

```bash
./install.sh
```

Then restart Plasma or reload the widget.

---

## Development

The project is written entirely in QML.

```text
package/
├── metadata.json
└── contents/
    ├── config/
    └── ui/
```

No build step required. Run the event-policy tests with `node --test`.

---

## License

MIT License

© 2026 ifny75
