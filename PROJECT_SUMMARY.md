# SysexManager Project Summary

This document provides a comprehensive overview of the SysexManager iOS application, including its structure, key features, implementation details, and design decisions. This summary is intended to help resume development or understand the project's state in future sessions.

## Project Overview

SysexManager is an iOS application designed to facilitate the transmission of MIDI System Exclusive (SysEx) files to external MIDI devices. The app allows users to select `.syx` files from their device storage, choose a MIDI destination, and send the SysEx data over MIDI.

## Key Features

1.  **File Handling**:
    *   Pick `.syx` files using the system file picker.
    *   Open `.syx` files shared from other apps (e.g., Chrome, Files app).
    *   Automatically save loaded files to the app's Documents directory.
    *   Access and manage `.syx` files directly from the Files app under "Browse > My iPhone > SysexManager".
    *   Remember the last opened file and automatically load it on app startup.

2.  **MIDI Functionality**:
    *   Discover and list available MIDI destinations.
    *   Retrieve specific device names for MIDI destinations (e.g., instrument model name).
    *   Send SysEx data to a selected MIDI destination in chunks (to comply with Core MIDI packet size limits).
    *   Remember the last selected MIDI destination and restore it on app startup (if still available).

3.  **User Experience**:
    *   Toggle for "Auto-send" feature to automatically transmit SysEx data upon loading a file.
    *   Display transmission status and results directly in the UI.
    *   Clean and intuitive SwiftUI-based interface.

## Project Structure

```
SysexManager/
├── SysexManager/                     # Main application source code
│   ├── AppDelegate.swift             # Application delegate for setup and URL handling
│   ├── SceneDelegate.swift           # Scene delegate for UI lifecycle and URL handling
│   ├── SysexManagerApp.swift         # Main entry point for the SwiftUI app
│   ├── ContentView.swift             # Primary UI view
│   ├── FileHandler.swift             # Logic for file loading, saving, and management
│   ├── MIDIManager.swift             # Core MIDI handling and destination management
│   ├── Info.plist                    # Application configuration and document type declarations
│   └── Assets.xcassets/              # App icons, images, and other assets
├── SysexManager.xcodeproj/           # Xcode project files
├── SysexManagerTests/                # Unit tests (not implemented)
├── SysexManagerUITests/              # UI tests (not implemented)
├── .gitignore                        # Git ignore rules
├── README.md                         # Project README
└── SysexManager/Config.plist.example # Example configuration file
```

## Detailed Component Analysis

### 1. `SysexManagerApp.swift`

*   **Role**: The main entry point of the SwiftUI application.
*   **Key Responsibilities**:
    *   Initializes the `AppDelegate`.
    *   Sets up the main `ContentView` within a `WindowGroup`.
    *   Handles incoming URLs via the `.onOpenURL` modifier.

### 2. `AppDelegate.swift`

*   **Role**: Handles application-level events and URL handling.
*   **Key Responsibilities**:
    *   Logs application lifecycle events.
    *   Handles URLs passed to the application during launch (`didFinishLaunchingWithOptions`).
    *   Handles URLs passed to the application when it's already running (`application(_:open:options:)`).
    *   Logs connection options when a new scene is created (`configurationForConnecting`).

### 3. `SceneDelegate.swift`

*   **Role**: Manages the UI scene lifecycle and URL handling.
*   **Key Responsibilities**:
    *   Logs scene connection and URL handling events.
    *   Handles URLs when the app is launched from a cold start (`willConnectTo`).
    *   Handles URLs when the app is already running (`openURLContexts`).
    *   Delegates URL handling to `FileHandler.shared.loadSyxFile(at:)`.

### 4. `ContentView.swift`

*   **Role**: The primary user interface view built with SwiftUI.
*   **Key Responsibilities**:
    *   Displays file information (name, size).
    *   Provides a button to pick files using the system file importer.
    *   Shows a toggle for the "Auto-send" feature.
    *   Displays a picker for selecting MIDI destinations.
    *   Shows the last MIDI transmission result.
    *   Provides a button to manually send SysEx data.
    *   Handles file imports and URL openings.
*   **Sub-View**: `DocumentsView` (removed in final version but was used for managing files in the app's Documents directory).

### 5. `FileHandler.swift`

*   **Role**: Manages file operations and state related to SysEx files.
*   **Key Responsibilities**:
    *   Implemented as a singleton (`FileHandler.shared`).
    *   Stores loaded SysEx data and file name using `@Published` properties.
    *   Manages the "Auto-send" toggle state, persisting it using `UserDefaults`.
    *   Gets the URL for the app's Documents directory.
    *   Saves loaded `.syx` files to the Documents directory.
    *   Loads `.syx` files from any URL (including security-scoped URLs from the Files app or shared from other apps).
    *   Validates that loaded files start with `0xF0` and end with `0xF7`.
    *   Remembers the last opened file name using `UserDefaults` and loads it on app startup.
    *   Posts a `Notification.Name.autoSendSysEx` notification when a file is loaded and "Auto-send" is enabled.

### 6. `MIDIManager.swift`

*   **Role**: Manages all Core MIDI operations and MIDI destination state.
*   **Key Responsibilities**:
    *   Implemented as an `ObservableObject`.
    *   Discovers and stores available MIDI destinations (`[MIDIDestination]`).
    *   Stores the currently selected MIDI destination using a `@Published` property.
    *   Remembers the last selected MIDI destination ID using `UserDefaults` and restores it on app startup (if still available).
    *   Attempts to retrieve specific device names for destinations using `kMIDIPropertyDisplayName` and `kMIDIPropertyModel`.
    *   Sends SysEx data to the selected destination in 1024-byte chunks.
    *   Stores and publishes the result of the last MIDI transmission.
    *   Observes the `Notification.Name.autoSendSysEx` notification to trigger automatic transmission.

### 7. `Info.plist`

*   **Role**: Application configuration file.
*   **Key Configurations**:
    *   Declares support for `.syx` document types (`CFBundleDocumentTypes`).
    *   Exports the custom UTI for `.syx` files (`UTExportedTypeDeclarations`).
    *   Enables "Open in..." support (`LSSupportsOpeningDocumentsInPlace`).
    *   Declares support for the document browser (`UISupportsDocumentBrowser`).

## Design Decisions & Rationale

1.  **File Handling**:
    *   **Security-Scoped Bookmarks**: Used `startAccessingSecurityScopedResource` and `stopAccessingSecurityScopedResource` when accessing files from external sources to comply with iOS security requirements.
    *   **Documents Directory**: Chose to save files to the app's Documents directory to make them accessible via the Files app and for persistent storage.
    *   **File Validation**: Implemented basic SysEx validation by checking for start (`0xF0`) and end (`0xF7`) bytes.

2.  **MIDI Handling**:
    *   **Specific Device Names**: Implemented logic to retrieve more user-friendly device names by querying `kMIDIPropertyDisplayName` and `kMIDIPropertyModel` properties, falling back to `kMIDIPropertyName` if needed. This provides a better user experience than generic names like "Session 1".
    *   **Persistent Destination Selection**: Used `UserDefaults` to store the unique ID of the last selected MIDI destination, allowing the app to restore the user's choice on restart.

3.  **UI/UX**:
    *   **SwiftUI**: Chose SwiftUI for its modern declarative syntax and ease of use for form-based interfaces.
    *   **Auto-send Feature**: Implemented a toggle for automatic transmission to cater to different user workflows.
    *   **Transmission Feedback**: Added real-time feedback for MIDI transmission results to inform the user of success or failure.

4.  **Architecture**:
    *   **Singleton Pattern**: Used a singleton for `FileHandler` to ensure a single source of truth for file-related state across the app.
    *   **ObservableObject**: Used `ObservableObject` for `MIDIManager` to integrate seamlessly with SwiftUI's state management.
    *   **Notification Pattern**: Used `NotificationCenter` for loose coupling between `FileHandler` and `MIDIManager` for the auto-send feature.

## Potential Improvements

1.  **Error Handling**: Implement more robust error handling and user-facing error messages.
2.  **Unit Tests**: Add unit tests for core logic in `FileHandler` and `MIDIManager`.
3.  **UI Tests**: Add UI tests to ensure the interface behaves as expected.
4.  **Localization**: Add support for multiple languages.
5.  **Advanced Features**: Consider adding features like batch sending, SysEx file editing, or device-specific SysEx libraries.

## Conclusion

The SysexManager app provides a solid foundation for sending MIDI SysEx files from an iOS device. Its implementation covers the core functionalities required for this task, with a focus on user experience and data persistence. The project structure and code organization should make it relatively straightforward to extend or modify in future development sessions.