# SysexManager

An iOS app for sending MIDI SysEx files to external devices.

## Features

- Pick and load `.syx` files from the device storage
- Send SysEx data to selected MIDI destinations
- Automatically save loaded files to the app's Documents directory for easy access
- Support for "Open in..." from other apps (e.g., Chrome, Files)
- Remember last opened file and last selected MIDI destination
- Auto-send feature to automatically transmit SysEx data upon loading
- Display transmission status

## Configuration

This project uses a `Config.plist` file for local settings and API keys. This file is not included in the repository for security reasons.

To set up your own configuration:

1. Copy the example file:
   ```
   cp SysexManager/Config.plist.example SysexManager/Config.plist
   ```
2. Edit `SysexManager/Config.plist` and fill in your own values.
3. The `Config.plist` file is already added to `.gitignore` to prevent accidental commits.

## Requirements

- iOS 18.5+
- Xcode 16.4+