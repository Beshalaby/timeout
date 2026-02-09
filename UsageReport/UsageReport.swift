@preconcurrency import DeviceActivity
import SwiftUI
import ExtensionKit
@preconcurrency import ManagedSettings

@main
struct UsageReport: DeviceActivityReportExtension {
    var body: some DeviceActivityReportScene {
        // Report for the App List (Bottom)
        TotalActivityReport { totalActivity in
            TotalActivityView(activityReport: totalActivity)
        }
        
        // Report for the Header Time (Top)
        TotalTimeReport { totalActivity in
            TotalHeaderView(activityReport: totalActivity)
        }
        
        // Report for the Mini App Strip (Middle)
        MiniAppStripReport { topApps in
            MiniAppStripView(activityReport: topApps)
        }
        
        // Report for the Full Screen Scrollable List
        TotalActivityScrollableReport { totalActivity in
             TotalActivityScrollView(activityReport: totalActivity)
        }
        
        // Report for Hourly Activity
        HourlyActivityReport { hourlyUsage in
            HourlyActivityView(activityReport: hourlyUsage)
        }
      }
}

extension DeviceActivityReport.Context {
    static let totalActivity = Self("Total Activity")
    static let totalTime = Self("Total Time")
    static let totalActivityScrollable = Self("Total Activity Scrollable")
    static let hourlyActivity = Self("Hourly Activity")
}

struct TotalActivityScrollableReport: DeviceActivityReportScene {
    let context: DeviceActivityReport.Context = .totalActivityScrollable
    let content: ([AppDeviceActivity]) -> TotalActivityScrollView
    
    func makeConfiguration(representing data: DeviceActivityResults<DeviceActivityData>) async -> [AppDeviceActivity] {
        return await TotalActivityLogic.makeAppList(representing: data)
    }
}

struct TotalActivityScrollView: View {
    let activityReport: [AppDeviceActivity]
    
    var body: some View {
        ScrollView {
            TotalActivityView(activityReport: activityReport)
                .padding(.bottom, 40)
        }
        .background(Color.black)
    }
}
