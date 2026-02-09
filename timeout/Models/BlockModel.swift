import Foundation
import FamilyControls
import SwiftUI

struct BlockItem: Identifiable, Codable, Hashable {
    var id: UUID = UUID()
    var name: String
    var icon: String
    var colorHex: String
    var selection: FamilyActivitySelection
    var limitMinutes: Double
    var isEnabled: Bool
    
    // Preset Type to help with UI
    var presetType: BlockPreset?
    
    enum BlockPreset: String, Codable, CaseIterable, Hashable {
        case social = "Social"
        case games = "Games"
        case shopping = "Shopping"
        case entertainment = "Entertainment"
        case news = "News"
        case dating = "Dating"
        case overnight = "Overnight"
        case custom = "Custom"
        
        var icon: String {
            switch self {
            case .social: return "message.fill"
            case .games: return "gamecontroller.fill"
            case .shopping: return "cart.fill"
            case .entertainment: return "tv.fill"
            case .news: return "newspaper.fill"
            case .dating: return "heart.fill"
            case .overnight: return "moon.fill"
            case .custom: return "slider.horizontal.3"
            }
        }
        
        var defaultColor: String {
            switch self {
            case .social: return "#007AFF" // Blue
            case .games: return "#AF52DE"  // Purple
            case .shopping: return "#FF2D55" // Pink
            case .entertainment: return "#FF9500" // Orange
            case .news: return "#FF3B30" // Red
            case .dating: return "#D32F2F" // Dark Red
            case .overnight: return "#5856D6" // Indigo
            case .custom: return "#FFFFFF" // White/Custom
            }
        }
    }
    
    // Scheduling
    var isScheduled: Bool
    var startTime: Date
    var endTime: Date
    var selectedDays: Set<Int> // 1 = Sunday, 7 = Saturday
    
    init(name: String, icon: String, colorHex: String, selection: FamilyActivitySelection = FamilyActivitySelection(), limitMinutes: Double = 60, isEnabled: Bool = true, presetType: BlockPreset? = nil, isScheduled: Bool = false, startTime: Date = Date(), endTime: Date = Date(), selectedDays: Set<Int> = [1,2,3,4,5,6,7]) {
        self.name = name
        self.icon = icon
        self.colorHex = colorHex
        self.selection = selection
        self.limitMinutes = limitMinutes
        self.isEnabled = isEnabled
        self.presetType = presetType
        self.isScheduled = isScheduled
        self.startTime = startTime
        self.endTime = endTime
        self.selectedDays = selectedDays
    }
    
    // Manual Hashable
    func hash(into hasher: inout Hasher) {
        hasher.combine(id)
    }
    
    // Manual Equatable
    static func == (lhs: BlockItem, rhs: BlockItem) -> Bool {
        lhs.id == rhs.id &&
        lhs.name == rhs.name &&
        lhs.icon == rhs.icon &&
        lhs.colorHex == rhs.colorHex &&
        lhs.selection == rhs.selection &&
        lhs.limitMinutes == rhs.limitMinutes &&
        lhs.isEnabled == rhs.isEnabled &&
        lhs.presetType == rhs.presetType &&
        lhs.isScheduled == rhs.isScheduled &&
        lhs.startTime == rhs.startTime &&
        lhs.endTime == rhs.endTime &&
        lhs.selectedDays == rhs.selectedDays
    }
    
    // Check if block is currently active (Scheduled window or 24/7 strict)
    var isActive: Bool {
        guard isEnabled else { return false }
        
        if isScheduled {
            let calendar = Calendar.current
            let now = Date()
            let currentDay = calendar.component(.weekday, from: now)
            
            if selectedDays.contains(currentDay) {
                // Compare hours/minutes
                let startComp = calendar.dateComponents([.hour, .minute], from: startTime)
                let endComp = calendar.dateComponents([.hour, .minute], from: endTime)
                let nowComp = calendar.dateComponents([.hour, .minute], from: now)
                
                guard let sH = startComp.hour, let sM = startComp.minute,
                      let eH = endComp.hour, let eM = endComp.minute,
                      let nH = nowComp.hour, let nM = nowComp.minute else { return false }
                
                let startMins = sH * 60 + sM
                let endMins = eH * 60 + eM
                let nowMins = nH * 60 + nM
                
                if startMins < endMins {
                    // Standard: 9:00 -> 17:00
                    return nowMins >= startMins && nowMins < endMins
                } else {
                    // Overnight: 22:00 -> 07:00
                    return nowMins >= startMins || nowMins < endMins
                }
            }
            return false
        } else {
            // 24/7 Limit
            // If limit is 0, it's always "Restricted"
            return limitMinutes == 0
        }
    }
}
