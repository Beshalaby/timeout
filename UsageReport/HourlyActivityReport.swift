@preconcurrency import DeviceActivity
import SwiftUI
import ExtensionKit
import ManagedSettings

struct HourlyActivityReport: DeviceActivityReportScene {
    nonisolated let context: DeviceActivityReport.Context = .hourlyActivity
    let content: ([HourlyUsage]) -> HourlyActivityView

    nonisolated func makeConfiguration(representing data: DeviceActivityResults<DeviceActivityData>) async -> [HourlyUsage] {
        var hourlyData: [Date: TimeInterval] = [:]
        
        // Initialize all hours of the day with 0
        let calendar = Calendar.current
        let startOfDay = calendar.startOfDay(for: Date())
        for hour in 0..<24 {
            if let date = calendar.date(byAdding: .hour, value: hour, to: startOfDay) {
                hourlyData[date] = 0
            }
        }
        
        for await activity in data {
            for await segment in activity.activitySegments {
                // Segment duration corresponds to the interval of the segment (e.g. an hour)
                // We need to check the segment's date interval
                let segmentStart = segment.dateInterval.start
                
                // Align segment start to the nearest hour (down)
                let hourDate = calendar.date(bySetting: .minute, value: 0, of: segmentStart) ?? segmentStart
                let alignedDate = calendar.date(bySetting: .second, value: 0, of: hourDate) ?? hourDate
                
                var totalSegmentDuration: TimeInterval = 0
                for await category in segment.categories {
                    for await application in category.applications {
                        totalSegmentDuration += application.totalActivityDuration
                    }
                }
                
                // Add to existing
                if let current = hourlyData[alignedDate] {
                    hourlyData[alignedDate] = current + totalSegmentDuration
                } else {
                    hourlyData[alignedDate] = totalSegmentDuration
                }
            }
        }
        
        return hourlyData.map { HourlyUsage(date: $0.key, duration: $0.value) }
            .sorted { $0.date < $1.date }
    }
}
