import Foundation
import FamilyControls
import DeviceActivity
import ManagedSettings
import SwiftUI
import Combine

class ScreenTimeViewModel: ObservableObject {
    @Published var blocks: [BlockItem] = []
    
    @Published var activitySelection = FamilyActivitySelection()
    @Published var dailyLimitMinutes: Double
    @Published var isLimitEnabled: Bool
    
    // Store cancellables
    private var cancellables = Set<AnyCancellable>()
    
    private let store = ManagedSettingsStore()
    private let center = DeviceActivityCenter()
    
    // Use the shared suite
    let defaults = UserDefaults(suiteName: "group.com.monsterstudio.timeout") ?? .standard
    
    init() {
        // Initialize from defaults with fallback values
        let validDefaults = UserDefaults(suiteName: "group.com.monsterstudio.timeout") ?? .standard
        
        let minutes = validDefaults.double(forKey: "dailyLimitMinutes")
        self.dailyLimitMinutes = minutes == 0 ? 60 : minutes
        
        // Total time limit is always enabled for all apps
        self.isLimitEnabled = true
        
        // Load saved selection (Legacy global selection)
        if let data = validDefaults.data(forKey: "savedSelection"),
           let selection = try? JSONDecoder().decode(FamilyActivitySelection.self, from: data) {
            self.activitySelection = selection
        }
        
        self.blocks = [] // Initialize first
        print("ScreenTimeViewModel init started")
        // Defer heavy lifting to avoid blocking init
        Task { @MainActor in
            print("ScreenTimeViewModel init Task started")
            loadBlocks()
            
            // Setup simple observations to save changes
            $dailyLimitMinutes
                .dropFirst()
                .sink { [weak self] val in
                    self?.defaults.set(val, forKey: "dailyLimitMinutes")
                    self?.scheduleMonitor()
                }
                .store(in: &cancellables)
                
            $isLimitEnabled
                .dropFirst()
                .sink { [weak self] val in
                    self?.defaults.set(val, forKey: "isLimitEnabled")
                    self?.scheduleMonitor()
                }
                .store(in: &cancellables)
            
            // Start monitoring
            print("ScreenTimeViewModel init calling scheduleMonitor")
            scheduleMonitor()
            
            // Check authorization status
            checkAuthorizationStatus()
            print("ScreenTimeViewModel init Task ended")
        }
    }
    
    @Published var authorizationStatus: AuthorizationStatus = .notDetermined
    
    var isSelectionEmpty: Bool {
        activitySelection.applicationTokens.isEmpty && activitySelection.categoryTokens.isEmpty
    }

    var isCurrentlyRestricted: Bool {
        guard isLimitEnabled else { return false }
        let hasSelection = !activitySelection.applicationTokens.isEmpty ||
                           !activitySelection.categoryTokens.isEmpty
        guard hasSelection else { return false }
        let usageSeconds = defaults.double(forKey: "cachedTotalDuration")
        return usageSeconds / 60.0 >= dailyLimitMinutes
    }
    
    func checkAuthorizationStatus() {
        Task { @MainActor in
            self.authorizationStatus = AuthorizationCenter.shared.authorizationStatus
            print("DEBUG: Authorization Status: \(self.authorizationStatus)")
        }
    }
    
    func requestAuthorization() async {
        do {
            try await AuthorizationCenter.shared.requestAuthorization(for: .individual)
            checkAuthorizationStatus()
        } catch {
            print("Failed to request authorization: \(error)")
        }
    }
    
    func saveSelection() {
        if let data = try? JSONEncoder().encode(activitySelection) {
            defaults.set(data, forKey: "savedSelection")
        }
        
        // Explicitly force save other values just in case
        defaults.set(dailyLimitMinutes, forKey: "dailyLimitMinutes")
        defaults.set(isLimitEnabled, forKey: "isLimitEnabled")
        
        // Update the schedule
        scheduleMonitor()
    }
    
    // MARK: - Block Management
    
    func addBlock(_ block: BlockItem) {
        blocks.append(block)
        saveBlocks()
        scheduleMonitor()
    }
    
    func updateBlock(_ block: BlockItem) {
        if let index = blocks.firstIndex(where: { $0.id == block.id }) {
            blocks[index] = block
            saveBlocks()
            scheduleMonitor()
        }
    }
    
    func deleteBlock(_ block: BlockItem) {
        blocks.removeAll { $0.id == block.id }
        saveBlocks()
        scheduleMonitor()
    }
    
    private func saveBlocks() {
        let blocksToSave = self.blocks
        Task {
            if let data = try? JSONEncoder().encode(blocksToSave) {
                UserDefaults(suiteName: "group.com.monsterstudio.timeout")?.set(data, forKey: "savedBlocks")
            }
        }
    }
    
    private func loadBlocks() {
        if let data = defaults.data(forKey: "savedBlocks"),
           let savedBlocks = try? JSONDecoder().decode([BlockItem].self, from: data) {
            self.blocks = savedBlocks
        }
    }

    
    // MARK: - Smart Selection Persistence
    
    func loadSelection(for preset: BlockItem.BlockPreset) -> FamilyActivitySelection? {
        // Example key: "savedSelection_Social"
        let key = "savedSelection_\(preset.rawValue)"
        if let data = defaults.data(forKey: key),
           let selection = try? JSONDecoder().decode(FamilyActivitySelection.self, from: data) {
            return selection
        }
        return nil
    }
    
    func saveSelection(for preset: BlockItem.BlockPreset, selection: FamilyActivitySelection) {
        let key = "savedSelection_\(preset.rawValue)"
        Task {
            if let data = try? JSONEncoder().encode(selection) {
                UserDefaults(suiteName: "group.com.monsterstudio.timeout")?.set(data, forKey: key)
            }
        }
    }
    
    func scheduleMonitor() {
        print("scheduleMonitor called")
        Task {
            print("scheduleMonitor inner Task started")
            // Perform heavy lifting in background
            center.stopMonitoring()
            print("stopMonitoring finished")
            store.clearAllSettings()
            print("clearAllSettings finished")
            
            // Default 24/7 Schedule for legacy/non-scheduled
            let dailySchedule = DeviceActivitySchedule(
                intervalStart: DateComponents(hour: 0, minute: 0),
                intervalEnd: DateComponents(hour: 23, minute: 59),
                repeats: true
            )
            
            // 1. Schedule Distracted Time Limit
            // Note: DeviceActivityEvent REQUIRES specific apps/categories to monitor.
            // These are the "Distracting Apps" selected by the user.
            // If user has selected apps/categories, monitor those.
            // The event tracks cumulative usage across the selected items.
            let hasSelection = !activitySelection.applicationTokens.isEmpty ||
                              !activitySelection.categoryTokens.isEmpty

            if hasSelection && isLimitEnabled {
                let totalTimeEvent = DeviceActivityEvent(
                    applications: activitySelection.applicationTokens,
                    categories: activitySelection.categoryTokens,
                    webDomains: activitySelection.webDomainTokens,
                    threshold: DateComponents(minute: Int(dailyLimitMinutes)),
                    includesPastActivity: true
                )
                
                do {
                    try center.startMonitoring(
                        .dailyLimit,
                        during: dailySchedule,
                        events: [.limitReached: totalTimeEvent]
                    )
                    print("Total Time monitoring started: \(dailyLimitMinutes)m limit")
                } catch {
                    print("Failed to start total time monitoring: \(error)")
                }
            } else {
                print("No apps/categories selected for Total Time limit - monitoring skipped")
            }
        
        // 2. Schedule Custom Blocks
        let calendar = Calendar.current
        
        for block in blocks where block.isEnabled {
            let eventName = DeviceActivityEvent.Name("event_\(block.id.uuidString)")
            
            let event = DeviceActivityEvent(
                applications: block.selection.applicationTokens,
                categories: block.selection.categoryTokens,
                webDomains: block.selection.webDomainTokens,
                threshold: DateComponents(minute: Int(block.limitMinutes))
            )
            
            if block.isScheduled {
                // Scheduled Mode: Specific Times & Days
                let startComponents = calendar.dateComponents([.hour, .minute], from: block.startTime)
                let endComponents = calendar.dateComponents([.hour, .minute], from: block.endTime)
                
                for day in block.selectedDays {
                    // day is 1-7 (Sun-Sat)
                    var start = startComponents
                    start.weekday = day
                    
                    var end = endComponents
                    
                    // Handle overnight logic: if End is "before" Start, it implies next day
                    let sH = start.hour ?? 0
                    let eH = end.hour ?? 0
                    let sM = start.minute ?? 0
                    let eM = end.minute ?? 0
                    
                    var endDay = day
                    if (sH > eH) || (sH == eH && sM >= eM) {
                        endDay = (day % 7) + 1
                    }
                    end.weekday = endDay
                    
                    let schedule = DeviceActivitySchedule(
                        intervalStart: start,
                        intervalEnd: end,
                        repeats: true
                    )
                    
                    let activityName = DeviceActivityName("block_\(block.id.uuidString)_\(day)")
                    
                    do {
                        try center.startMonitoring(
                            activityName,
                            during: schedule,
                            events: [eventName: event]
                        )
                        print("Monitoring started for Block '\(block.name)' on Day \(day)")
                    } catch {
                        print("Failed to start monitoring for \(block.name) on Day \(day): \(error)")
                    }
                }
            } else {
                // 24/7 Mode: Use default daily schedule
                let name = DeviceActivityName("block_\(block.id.uuidString)")
                
                do {
                    try center.startMonitoring(
                        name,
                        during: dailySchedule,
                        events: [eventName: event]
                    )
                    print("Monitoring started for Block '\(block.name)': \(block.limitMinutes)m (24/7)")
                } catch {
                    print("Failed to start monitoring for \(block.name): \(error)")
                }
            }
            }
        }
    }
}

extension DeviceActivityName {
    static let dailyLimit = DeviceActivityName("dailyLimit")
}

extension DeviceActivityEvent.Name {
    static let limitReached = DeviceActivityEvent.Name("limitReached")
}
