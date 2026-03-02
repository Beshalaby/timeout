@preconcurrency import DeviceActivity
import SwiftUI
@preconcurrency import ManagedSettings
import FamilyControls
import ExtensionKit

struct AppDeviceActivity: Identifiable {
    let id = UUID()
    let token: ApplicationToken?
    let duration: TimeInterval
    var pickups: Int = 0
}

struct TotalActivityReport: DeviceActivityReportScene {
    nonisolated let context: DeviceActivityReport.Context = .totalActivity
    let content: ([AppDeviceActivity]) -> TotalActivityView

    nonisolated func makeConfiguration(representing data: DeviceActivityResults<DeviceActivityData>) async -> [AppDeviceActivity] {
        print("🔵 TotalActivityReport.makeConfiguration called at \(Date())")
        let apps = await TotalActivityLogic.makeAppList(representing: data)
        // Cache total duration and pickup count
        ScreenTimeCache.shared.cacheTotalData(apps: apps)
        print("🔵 TotalActivityReport: Found \(apps.count) apps")
        return apps
    }
}

struct TotalTimeReport: DeviceActivityReportScene {
    nonisolated let context: DeviceActivityReport.Context = .totalTime
    let content: ([AppDeviceActivity]) -> TotalHeaderView

    nonisolated func makeConfiguration(representing data: DeviceActivityResults<DeviceActivityData>) async -> [AppDeviceActivity] {
        print("🟢 TotalTimeReport.makeConfiguration called at \(Date())")
        let apps = await TotalActivityLogic.makeAppList(representing: data)
        // Cache total duration
        ScreenTimeCache.shared.cacheTotalData(apps: apps)
        print("🟢 TotalTimeReport: Found \(apps.count) apps")
        return apps
    }
}

// Shared cache for screen time data
class ScreenTimeCache {
    static let shared = ScreenTimeCache()

    private let defaults = UserDefaults(suiteName: "group.com.monsterstudio.timeout")

    private init() {}

    nonisolated func cacheTotalData(apps: [AppDeviceActivity]) {
        let totalDuration = apps.reduce(0) { $0 + $1.duration }
        let totalPickups = apps.reduce(0) { $0 + $1.pickups }
        let appCount = apps.count
        
        defaults?.set(totalDuration, forKey: "cachedTotalDuration")
        defaults?.set(totalPickups, forKey: "cachedTotalPickups")
        defaults?.set(appCount, forKey: "cachedAppCount")
        defaults?.set(Date().timeIntervalSince1970, forKey: "cachedDataTimestamp")
        
        // Also cache the date so we know if it's stale
        let calendar = Calendar.current
        let todayStart = calendar.startOfDay(for: Date())
        defaults?.set(todayStart.timeIntervalSince1970, forKey: "cachedDataDate")
        
        // Force synchronize to ensure data is immediately available to main app
        defaults?.synchronize()
        
        print("ScreenTimeCache: Cached \(apps.count) apps, total duration: \(Int(totalDuration/60)) minutes")
    }
}

// Shared logic to reuse code
struct TotalActivityLogic {
    static func makeAppList(representing data: DeviceActivityResults<DeviceActivityData>) async -> [AppDeviceActivity] {
        var appUsage: [ApplicationToken: (duration: TimeInterval, pickups: Int)] = [:]
        
        for await activity in data {
            for await segment in activity.activitySegments {
                for await category in segment.categories {
                    for await application in category.applications {
                        let duration = application.totalActivityDuration
                        // Safely get pickups count
                        let pickups = application.numberOfPickups
                        if duration > 0 {
                            if let token = application.application.token {
                                let existing = appUsage[token] ?? (0, 0)
                                appUsage[token] = (existing.duration + duration, existing.pickups + pickups)
                            }
                        }
                    }
                }
            }
        }
        
        return appUsage.map { 
            AppDeviceActivity(token: $0.key, duration: $0.value.duration, pickups: $0.value.pickups) 
        }
        .sorted { $0.duration > $1.duration }
    }
}
