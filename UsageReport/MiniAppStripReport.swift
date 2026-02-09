@preconcurrency import DeviceActivity
import SwiftUI
@preconcurrency import ManagedSettings
import FamilyControls
import ExtensionKit

extension DeviceActivityReport.Context {
    static let miniAppStrip = Self("Mini App Strip")
}

struct MiniAppStripReport: DeviceActivityReportScene {
    let context: DeviceActivityReport.Context = .miniAppStrip
    let content: ([AppDeviceActivity]) -> MiniAppStripView
    
    func makeConfiguration(representing data: DeviceActivityResults<DeviceActivityData>) async -> [AppDeviceActivity] {
        print("🟠 MiniAppStripReport.makeConfiguration called at \(Date())")
        let allApps = await TotalActivityLogic.makeAppList(representing: data)
        let topApps = Array(allApps.prefix(3))
        // Cache total data when mini strip loads too
        ScreenTimeCache.shared.cacheTotalData(apps: allApps)
        print("🟠 MiniAppStripReport: Found \(allApps.count) apps, returning top \(topApps.count)")
        return topApps
    }
}
