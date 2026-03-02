import DeviceActivity
import ManagedSettings
import FamilyControls
import Foundation

class DeviceActivityMonitorExtension: DeviceActivityMonitor {
    let store = ManagedSettingsStore()
    
    override func intervalDidStart(for activity: DeviceActivityName) {
        super.intervalDidStart(for: activity)
        print("Interval started for activity: \(activity.rawValue)")
        
        let activityRaw = activity.rawValue
        
        // Handle global daily limit: reset shields at start of day
        if activity == .dailyLimit {
            store.shield.applications = nil
            store.shield.applicationCategories = nil
            store.shield.webDomains = nil
            print("Daily limit interval started: Shields cleared for new day.")
            return
        }
        
        // Handle scheduled blocks: Check if this is a strict block (0 minute limit)
        // Activity names for blocks are: "block_<UUID>" or "block_<UUID>_<day>"
        if activityRaw.hasPrefix("block_") {
            let defaults = UserDefaults(suiteName: "group.com.monsterstudio.timeout")
            
            // Extract UUID from activity name
            var uuidString = activityRaw.replacingOccurrences(of: "block_", with: "")
            // If it has a day suffix (e.g., "_1"), remove it
            if let underscoreRange = uuidString.range(of: "_", options: .backwards) {
                let potentialDay = String(uuidString[underscoreRange.upperBound...])
                // Check if what's after the underscore is a day number (1-7)
                if let day = Int(potentialDay), day >= 1 && day <= 7 {
                    uuidString = String(uuidString[..<underscoreRange.lowerBound])
                }
            }
            
            // Load blocks and find matching one
            if let data = defaults?.data(forKey: "savedBlocks"),
               let blocks = try? JSONDecoder().decode([BlockItem].self, from: data),
               let block = blocks.first(where: { $0.id.uuidString == uuidString }) {
                
                // If this is a scheduled block with 0 minute limit, apply shields immediately
                if block.isScheduled && block.limitMinutes == 0 {
                    store.shield.applications = block.selection.applicationTokens
                    store.shield.applicationCategories = ShieldSettings.ActivityCategoryPolicy.specific(block.selection.categoryTokens)
                    store.shield.webDomains = block.selection.webDomainTokens
                    print("Strict block '\(block.name)' shields applied immediately at interval start.")
                } else {
                    print("Block '\(block.name)' interval started - monitoring for \(Int(block.limitMinutes))m threshold.")
                }
            } else {
                print("Block not found for activity: \(activity.rawValue)")
            }
        }
    }
    
    override func intervalDidEnd(for activity: DeviceActivityName) {
        super.intervalDidEnd(for: activity)
        print("Interval ended for activity: \(activity.rawValue)")
        
        let activityRaw = activity.rawValue
        
        // For scheduled blocks, clear shields when their interval ends
        if activityRaw.hasPrefix("block_") {
            let defaults = UserDefaults(suiteName: "group.com.monsterstudio.timeout")
            
            // Extract UUID from activity name
            var uuidString = activityRaw.replacingOccurrences(of: "block_", with: "")
            if let underscoreRange = uuidString.range(of: "_", options: .backwards) {
                let potentialDay = String(uuidString[underscoreRange.upperBound...])
                if let day = Int(potentialDay), day >= 1 && day <= 7 {
                    uuidString = String(uuidString[..<underscoreRange.lowerBound])
                }
            }
            
            if let data = defaults?.data(forKey: "savedBlocks"),
               let blocks = try? JSONDecoder().decode([BlockItem].self, from: data),
               let block = blocks.first(where: { $0.id.uuidString == uuidString }) {
                
                // Clear shields for this block when its scheduled time ends
                // Note: This clears all shields. For more granular control, you'd need separate stores.
                if block.isScheduled {
                    store.shield.applications = nil
                    store.shield.applicationCategories = nil  
                    store.shield.webDomains = nil
                    print("Block '\(block.name)' interval ended: Shields cleared.")
                }
            }
        }
    }
    
    override func eventDidReachThreshold(_ event: DeviceActivityEvent.Name, activity: DeviceActivityName) {
        super.eventDidReachThreshold(event, activity: activity)
        print("Event reached threshold: \(event.rawValue) for activity: \(activity.rawValue)")
        
        let defaults = UserDefaults(suiteName: "group.com.monsterstudio.timeout")
        
        // Check if this is the daily distracting app limit event
        if event == .limitReached {
            // Load the user's selected apps/categories from shared UserDefaults
            if let data = defaults?.data(forKey: "savedSelection"),
               let selection = try? JSONDecoder().decode(FamilyActivitySelection.self, from: data) {
                store.shield.applications = selection.applicationTokens
                store.shield.applicationCategories = ShieldSettings.ActivityCategoryPolicy.specific(selection.categoryTokens)
                store.shield.webDomains = selection.webDomainTokens
                print("Total Time limit reached: Selected apps/categories are now shielded.")
            } else {
                print("Total Time limit reached but failed to load saved selection.")
            }

            // Cache that the limit was reached
            defaults?.set(Date().timeIntervalSince1970, forKey: "limitReachedTimestamp")

            return
        }
        
        // Handle custom block events (event names start with "event_")
        let eventRaw = event.rawValue
        if eventRaw.hasPrefix("event_") {
            // Extract the block ID from the event name (format: "event_<UUID>")
            let blockIdString = String(eventRaw.dropFirst(6)) // Remove "event_" prefix
            
            // Load all blocks from UserDefaults
            if let data = defaults?.data(forKey: "savedBlocks"),
               let blocks = try? JSONDecoder().decode([BlockItem].self, from: data) {
                
                // Find the matching block by ID
                if let block = blocks.first(where: { $0.id.uuidString == blockIdString }) {
                    // Apply shields for this specific block
                    store.shield.applications = block.selection.applicationTokens
                    store.shield.applicationCategories = ShieldSettings.ActivityCategoryPolicy.specific(block.selection.categoryTokens)
                    store.shield.webDomains = block.selection.webDomainTokens
                    print("Block '\(block.name)' shields applied.")
                } else {
                    print("Block with ID \(blockIdString) not found in saved blocks.")
                }
            } else {
                print("Failed to load blocks from UserDefaults.")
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
