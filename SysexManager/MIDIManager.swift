import SwiftUI
import CoreMIDI

// ---------- MIDIDestination (Hashable) ----------
final class MIDIDestination: Identifiable, Equatable, Hashable {
    let id: Int32          // kMIDIPropertyUniqueID 로 얻은 값
    let name: String       // The specific name of the device
    let endpoint: MIDIEndpointRef
    
    init(id: Int32, name: String, endpoint: MIDIEndpointRef) {
        self.id = id
        self.name = name
        self.endpoint = endpoint
    }
    
    // Equatable
    static func == (lhs: MIDIDestination, rhs: MIDIDestination) -> Bool {
        lhs.id == rhs.id
    }
    
    // Hashable
    func hash(into hasher: inout Hasher) {
        hasher.combine(id)
    }
}

// ---------- CoreMIDI manager ----------
final class MIDIManager: ObservableObject {
    @Published var destinations: [MIDIDestination] = []
    @Published var selectedDestination: MIDIDestination? = nil {
        didSet {
            // Store the selected destination's ID in UserDefaults
            if let selectedDestination = selectedDestination {
                UserDefaults.standard.set(selectedDestination.id, forKey: "LastSelectedMIDIDestinationID")
                print("🔔 MIDIManager: Stored selected destination ID: \(selectedDestination.id)")
            }
        }
    }
    @Published var lastSendResult: String = "" // For displaying send status
    
    private var client = MIDIClientRef()
    private var outPort = MIDIPortRef()
    
    init() {
        MIDIClientCreate("SysExClient" as CFString, nil, nil, &client)
        MIDIOutputPortCreate(client, "SysExOutPort" as CFString, &outPort)
        scanDestinations()
        // 자동 갱신 (plug / unplug)
        MIDIClientCreateWithBlock("SysExClient" as CFString, &client) { [weak self] _ in
            self?.scanDestinations()
        }
        
        // Observe auto-send notification from FileHandler
        NotificationCenter.default.addObserver(
            self,
            selector: #selector(handleAutoSendSysEx(_:)),
            name: .autoSendSysEx,
            object: nil
        )
    }
    
    deinit {
        NotificationCenter.default.removeObserver(self, name: .autoSendSysEx, object: nil)
    }
    
    // Handle auto-send notification
    @objc private func handleAutoSendSysEx(_ notification: Notification) {
        print("🔔 MIDIManager: Received auto-send notification")
        guard let userInfo = notification.userInfo,
              let data = userInfo["data"] as? Data else {
            print("❌ MIDIManager: Invalid data in auto-send notification")
            DispatchQueue.main.async {
                self.lastSendResult = "❌ Auto-send failed: Invalid data"
            }
            return
        }
        
        // Dispatch to main queue to ensure UI updates are safe
        DispatchQueue.main.async {
            self.sendSysEx(data)
        }
    }
    
    // ---------------------------------------------------------
    private func scanDestinations() {
        var newList: [MIDIDestination] = []
        let count = MIDIGetNumberOfDestinations()
        for i in 0..<count {
            let endpoint = MIDIGetDestination(i)
            
            // ① Try to get a more specific name
            var specificName: String? = nil
            var nameUnmanaged: Unmanaged<CFString>?
            var status: OSStatus
            
            // Try DisplayName first
            status = MIDIObjectGetStringProperty(endpoint, kMIDIPropertyDisplayName, &nameUnmanaged)
            if status == noErr, let nameUnmanaged = nameUnmanaged {
                specificName = nameUnmanaged.takeRetainedValue() as String
                // No need to manually release after takeRetainedValue()
            }
            
            // If DisplayName fails, try Model
            if specificName == nil {
                status = MIDIObjectGetStringProperty(endpoint, kMIDIPropertyModel, &nameUnmanaged)
                if status == noErr, let nameUnmanaged = nameUnmanaged {
                    specificName = nameUnmanaged.takeRetainedValue() as String
                    // No need to manually release after takeRetainedValue()
                }
            }
            
            // If specific names fail, fall back to the standard endpoint name
            if specificName == nil {
                status = MIDIObjectGetStringProperty(endpoint, kMIDIPropertyName, &nameUnmanaged)
                if status == noErr, let nameUnmanaged = nameUnmanaged {
                    specificName = nameUnmanaged.takeRetainedValue() as String
                    // No need to manually release after takeRetainedValue()
                }
            }
            
            let name = specificName ?? "Unnamed"
            
            // ② 고유 ID
            var uid: Int32 = 0
            status = MIDIObjectGetIntegerProperty(endpoint,
                                                  kMIDIPropertyUniqueID,
                                                  &uid)
            if status != noErr { uid = Int32(endpoint) }   // fallback
            
            // ③ 객체 생성
            newList.append(MIDIDestination(id: uid,
                                           name: name,
                                           endpoint: endpoint))
        }
        
        DispatchQueue.main.async {
            self.destinations = newList
            
            // Check if we have a previously selected destination ID stored
            if self.selectedDestination == nil {
                if let lastSelectedID = UserDefaults.standard.object(forKey: "LastSelectedMIDIDestinationID") as? Int32 {
                    print("🔔 MIDIManager: Found stored destination ID: \(lastSelectedID)")
                    // Try to find the destination with the stored ID
                    if let storedDestination = newList.first(where: { $0.id == lastSelectedID }) {
                        print("🔔 MIDIManager: Found matching destination: \(storedDestination.name)")
                        self.selectedDestination = storedDestination
                        return
                    } else {
                        print("🔔 MIDIManager: Stored destination ID \(lastSelectedID) not found in current destinations")
                    }
                }
                
                // If no stored ID or not found, select the first available destination
                if let first = newList.first {
                    self.selectedDestination = first
                }
            }
        }
    }
    
    // ---------------------------------------------------------
    func sendSysEx(_ data: Data) {
        // Reset send result
        lastSendResult = "⏳ Sending..."
        
        // 1️⃣ Destination이 선택돼 있는지 확인
        guard let dest = selectedDestination else {
            let errorMsg = "⚠️ No destination selected"
            print(errorMsg)
            lastSendResult = errorMsg
            return
        }
        
        // 2️⃣ 바이트 배열로 변환
        let bytes = [UInt8](data)
        var offset = 0
        var hasError = false
        
        // 3️⃣ 1024 바이트 이하의 청크로 나눠서 보냄
        while offset < bytes.count {
            let chunkSize = min(1024, bytes.count - offset)          // CoreMIDI 최대 패킷 길이
            let chunk = Array(bytes[offset ..< offset + chunkSize]) // 현재 청크
            
            // 4️⃣ 패킷 리스트 생성
            var packetList = MIDIPacketList()
            var packet = MIDIPacketListInit(&packetList)            // 첫 번째 패킷 포인터 얻기
            
            // 5️⃣ 청크를 리스트에 추가 (nil‑check 없이 바로 사용)
            packet = MIDIPacketListAdd(&packetList,
                                       1024,                     // 리스트 전체 버퍼 크기
                                       packet,                   // 현재 패킷 포인터
                                       0,                        // 즉시 전송 → timestamp = 0
                                       chunkSize,                // 실제 길이
                                       chunk)                    // 데이터 포인터
            
            // 6️⃣ 전송 – OSStatus 반환값을 확인해 오류를 로그
            let status = MIDISend(outPort, dest.endpoint, &packetList)
            if status != noErr {
                let errorMsg = "❌ MIDISend error: \(status)"
                print(errorMsg)
                lastSendResult = errorMsg
                hasError = true
                break // Stop sending if there's an error
            } else {
                print("✅ Sent \(chunkSize) bytes to ‘\(dest.name)’")
            }
            
            offset += chunkSize        // 다음 청크로 이동
        }
        
        // Update final send result
        if !hasError {
            let successMsg = "✅ Sent \(data.count) bytes to '\(dest.name)'"
            print(successMsg)
            lastSendResult = successMsg
        }
    }
}
