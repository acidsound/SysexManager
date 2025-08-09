import SwiftUI
import UniformTypeIdentifiers   // ← 여기서 .sysx 확장자 정의
import CoreMIDI

// MARK: – .sysx UTType 정의
extension UTType {
    /// “.syx” 확장자를 가진 파일을 나타내는 커스텀 UTI.
    /// public.data 로부터 파생되므로 Data 로 바로 읽을 수 있다.
    static var syx: UTType {
        UTType(tag: "syx",
               tagClass: .filenameExtension,
               conformingTo: .data) ?? .data
    }
}


// MARK: – UI
struct ContentView: View {
    @StateObject private var midi = MIDIManager()
    @ObservedObject private var fileHandler = FileHandler.shared   // 싱글톤 구독
    
    @State private var showingPicker = false
    
    var body: some View {
        NavigationView {
            Form {
                // ---------- 파일 정보 ----------
                Section(header: Text("SysEx (.syx) File")) {
                    Button("Pick .syx…") { showingPicker = true }
                    
                    Toggle("Auto-send", isOn: $fileHandler.autoSendEnabled)
                    
                    if let name = fileHandler.fileName,
                       let data = fileHandler.sysxData {
                        Text("File: \(name)")
                        Text("\(data.count) bytes loaded")
                    } else {
                        Text("No file selected")
                    }
                }
                
                // ---------- MIDI Destination ----------
                Section(header: Text("MIDI Destination")) {
                    Picker("Send To", selection: $midi.selectedDestination) {
                        // Add a "None" option for when no destination is selected
                        Text("None").tag(nil as MIDIDestination?)
                        
                        ForEach(midi.destinations) { d in
                            Text(d.name).tag(d as MIDIDestination?)
                        }
                    }
                    
                    // Display the last send result
                    if !midi.lastSendResult.isEmpty {
                        Text(midi.lastSendResult)
                            .foregroundColor(midi.lastSendResult.starts(with: "✅") ? .green : 
                                           (midi.lastSendResult.starts(with: "⚠️") || midi.lastSendResult.starts(with: "❌") ? .red : .primary))
                    }
                }
                
                // ---------- 전송 ----------
                Section {
                    Button("Send SysEx") {
                        if let data = fileHandler.sysxData {
                            midi.sendSysEx(data)
                        }
                    }
                    .disabled(fileHandler.sysxData == nil ||
                              midi.selectedDestination == nil)
                }
            }
            .navigationTitle("SYX Sender")
            .fileImporter(isPresented: $showingPicker,
                          allowedContentTypes: [.syx],
                          allowsMultipleSelection: false) { result in
                switch result {
                case .success(let urls):
                    guard let url = urls.first else { return }
                    FileHandler.shared.loadSyxFile(at: url)   // 내부 로직 재사용
                case .failure(let err):
                    print("Picker error: \(err.localizedDescription)")
                }
            }
            .onOpenURL { url in
                print("🔔 ContentView: onOpenURL called with \(url)")
                if url.pathExtension.lowercased() == "syx" {
                    print("🔔 ContentView: Handling .syx file")
                    FileHandler.shared.loadSyxFile(at: url)
                } else {
                    print("🔔 ContentView: URL is not a .syx file")
                }
            }
        }
    }
}
