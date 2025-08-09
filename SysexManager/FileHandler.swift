// FileHandler.swift
import Foundation
import UniformTypeIdentifiers

// Extension to help with hex string representation for debugging
extension UInt8 {
    var hexString: String {
        String(format: "0x%02X", self)
    }
}

final class FileHandler: ObservableObject {
    static let shared = FileHandler()
    @Published var sysxData: Data? = nil
    @Published var fileName: String? = nil
    @Published var autoSendEnabled: Bool = UserDefaults.standard.bool(forKey: "AutoSendEnabled") {
        didSet {
            UserDefaults.standard.set(autoSendEnabled, forKey: "AutoSendEnabled")
        }
    }
    
    // Get the URL for the app's Documents directory
    private let documentsDirectory = FileManager.default.urls(for: .documentDirectory, in: .userDomainMask).first!
    
    private init() {
        // Ensure the Documents directory exists and is properly configured
        setupDocumentsDirectory()
        
        // Load the last opened file on initialization
        loadLastOpenedFile()
    }
    
    // Ensure the Documents directory exists and is properly configured
    private func setupDocumentsDirectory() {
        do {
            // Create the Documents directory if it doesn't exist
            try FileManager.default.createDirectory(at: documentsDirectory, withIntermediateDirectories: true, attributes: nil)
            print("🔔 FileHandler: Documents directory is ready at \(documentsDirectory)")
        } catch {
            print("❌ Could not create/set up Documents directory: \(error.localizedDescription)")
        }
    }
    
    // Function to get the URL for a file in the Documents directory
    func fileURL(for fileName: String) -> URL {
        return documentsDirectory.appendingPathComponent(fileName)
    }
    
    // Function to get all .syx files in the Documents directory
    func syxFilesInDocuments() -> [String] {
        do {
            let fileURLs = try FileManager.default.contentsOfDirectory(at: documentsDirectory, includingPropertiesForKeys: nil)
            // Filter out any non-.syx files
            return fileURLs.filter { 
                $0.pathExtension.lowercased() == "syx"
            }.map { $0.lastPathComponent }
        } catch {
            print("Error reading Documents directory: \(error)")
            return []
        }
    }
    
    // Function to save a .syx file to the Documents directory
    func saveSyxFile(_ data: Data, fileName: String) {
        let url = fileURL(for: fileName)
        do {
            try data.write(to: url)
            print("🔔 FileHandler: Saved file to \(url)")
        } catch {
            print("❌ Could not save file: \(error.localizedDescription)")
        }
    }
    
    // Function to delete a .syx file from the Documents directory
    func deleteSyxFile(named fileName: String) {
        let url = fileURL(for: fileName)
        do {
            try FileManager.default.removeItem(at: url)
            print("🔔 FileHandler: Deleted file \(url)")
        } catch {
            print("❌ Could not delete file: \(error.localizedDescription)")
        }
    }

    func loadSyxFile(at url: URL) {
        print("🔔 FileHandler: loadSyxFile called with URL: \(url)")
        let displayName = url.lastPathComponent.removingPercentEncoding ?? url.lastPathComponent
        print("🔔 FileHandler: File name: \(displayName)")
        DispatchQueue.main.async { self.fileName = displayName }

        guard url.startAccessingSecurityScopedResource() else {
            print("⚠️ Could not start security‑scoped access for URL: \(url)")
            return
        }
        defer { 
            print("🔔 FileHandler: Stopping security-scoped access for URL: \(url)")
            url.stopAccessingSecurityScopedResource() 
        }

        do {
            print("🔔 FileHandler: Attempting to read data from URL: \(url)")
            let raw = try Data(contentsOf: url, options: .uncached)
            print("🔔 FileHandler: Successfully read \(raw.count) bytes")
            guard raw.first == 0xF0, raw.last == 0xF7 else {
                print("⚠️ Not a valid SysEx file. First byte: \(raw.first?.hexString ?? "nil"), Last byte: \(raw.last?.hexString ?? "nil")")
                return
            }
            print("🔔 FileHandler: Valid SysEx file detected")
            
            // Save the file to the Documents directory
            saveSyxFile(raw, fileName: displayName)
            
            // Store the last opened file name
            UserDefaults.standard.set(displayName, forKey: "LastOpenedSyxFileName")
            
            DispatchQueue.main.async { 
                self.sysxData = raw 
                
                // If auto-send is enabled, send the SysEx data immediately
                if self.autoSendEnabled {
                    print("🔔 FileHandler: Auto-send is enabled, attempting to send SysEx...")
                    // We need to get the MIDIManager instance to send the data
                    // Since FileHandler is a singleton, we can access MIDIManager's shared instance
                    // However, to avoid tight coupling, we'll use a notification
                    NotificationCenter.default.post(name: .autoSendSysEx, object: nil, userInfo: ["data": raw])
                }
            }
        } catch {
            print("❌ Could not read file: \(error.localizedDescription)")
        }
    }
    
    // Load the last opened file on app startup
    private func loadLastOpenedFile() {
        if let lastFileName = UserDefaults.standard.string(forKey: "LastOpenedSyxFileName") {
            let url = fileURL(for: lastFileName)
            if FileManager.default.fileExists(atPath: url.path) {
                print("🔔 FileHandler: Loading last opened file: \(lastFileName)")
                loadSyxFile(at: url) // This will handle setting sysxData and fileName
            } else {
                print("🔔 FileHandler: Last opened file \(lastFileName) not found in Documents directory")
                // Clear the stored file name if the file doesn't exist
                UserDefaults.standard.removeObject(forKey: "LastOpenedSyxFileName")
            }
        } else {
            print("🔔 FileHandler: No last opened file found in UserDefaults")
        }
    }
}

// Custom notification name for auto-send
extension Notification.Name {
    static let autoSendSysEx = Notification.Name("AutoSendSysEx")
}
