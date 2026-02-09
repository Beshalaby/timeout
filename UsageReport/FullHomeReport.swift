import SwiftUI
@preconcurrency import DeviceActivity
@preconcurrency import ManagedSettings
import FamilyControls
import ExtensionKit

// MARK: - Full Home Report (Opal-style approach)
// This renders the ENTIRE home screen content inside the extension
// for instant loading - no inter-process communication delay

extension DeviceActivityReport.Context {
    static let fullHome = Self("Full Home")
}

struct FullHomeReport: DeviceActivityReportScene {
    let context: DeviceActivityReport.Context = .fullHome
    let content: ([AppDeviceActivity]) -> FullHomeView
    
    func makeConfiguration(representing data: DeviceActivityResults<DeviceActivityData>) async -> [AppDeviceActivity] {
        print("🏠 FullHomeReport.makeConfiguration called at \(Date())")
        let apps = await TotalActivityLogic.makeAppList(representing: data)
        
        // Cache for other parts of the app
        ScreenTimeCache.shared.cacheTotalData(apps: apps)
        
        let totalDuration = apps.reduce(0) { $0 + $1.duration }
        print("🏠 FullHomeReport: Loaded \(apps.count) apps, \(Int(totalDuration/60)) minutes total")
        
        return apps
    }
}

// MARK: - Full Home View (rendered inside extension)
struct FullHomeView: View {
    let activityReport: [AppDeviceActivity]
    
    private var dailyLimitMinutes: Double {
        let defaults = UserDefaults(suiteName: "group.com.monsterstudio.timeout")
        let minutes = defaults?.double(forKey: "dailyLimitMinutes") ?? 60
        return minutes == 0 ? 60 : minutes
    }
    
    private var totalDuration: TimeInterval {
        activityReport.reduce(0) { $0 + $1.duration }
    }
    
    private var topApps: [AppDeviceActivity] {
        Array(activityReport.prefix(3))
    }
    
    var body: some View {
        VStack(spacing: 24) {
            // Time Header
            TimeHeaderSection(
                totalDuration: totalDuration,
                dailyLimitMinutes: dailyLimitMinutes
            )
            
            // Most Used Apps Strip
            MostUsedSection(topApps: topApps)
        }
        .frame(maxWidth: .infinity)
        .background(Color.clear)
    }
}

// MARK: - Time Header Section
struct TimeHeaderSection: View {
    let totalDuration: TimeInterval
    let dailyLimitMinutes: Double
    
    private var hours: Int {
        Int(totalDuration / 3600)
    }
    
    private var minutes: Int {
        Int(totalDuration / 60) % 60
    }
    
    var body: some View {
        VStack(spacing: 8) {
            HStack(alignment: .firstTextBaseline, spacing: 2) {
                Text("\(hours)")
                    .font(.system(size: 86, weight: .bold))
                    .foregroundColor(.white)
                Text("h")
                    .font(.system(size: 40, weight: .medium))
                    .foregroundColor(Color(white: 0.5))
                    .padding(.trailing, 8)
                
                Text("\(minutes)")
                    .font(.system(size: 86, weight: .bold))
                    .foregroundColor(.white)
                Text("m")
                    .font(.system(size: 40, weight: .medium))
                    .foregroundColor(Color(white: 0.5))
            }
            .offset(y: 10)
            
            Text("Limit: \(formatLimit(dailyLimitMinutes))")
                .font(.system(size: 14, weight: .medium))
                .padding(.horizontal, 16)
                .padding(.vertical, 8)
                .background(Color.white.opacity(0.1))
                .clipShape(Capsule())
                .foregroundColor(.white.opacity(0.7))
        }
        .frame(maxWidth: .infinity)
        .padding(.top, 20)
        .padding(.bottom, 10)
    }
    
    private func formatLimit(_ minutes: Double) -> String {
        let hours = Int(minutes) / 60
        let mins = Int(minutes) % 60
        
        if hours > 0 && mins > 0 {
            return "\(hours)h \(mins)m"
        } else if hours > 0 {
            return "\(hours)h"
        } else {
            return "\(mins)m"
        }
    }
}

// MARK: - Most Used Section
struct MostUsedSection: View {
    let topApps: [AppDeviceActivity]
    
    var body: some View {
        VStack(spacing: 4) {
            // Top Fade Line
            Rectangle()
                .fill(
                    LinearGradient(
                        gradient: Gradient(colors: [.clear, .white.opacity(0.4), .clear]),
                        startPoint: .leading,
                        endPoint: .trailing
                    )
                )
                .frame(height: 1)
            
            VStack(spacing: 4) {
                Text("MOST USED")
                    .font(.system(size: 11, weight: .bold))
                    .foregroundColor(.gray)
                    .tracking(1)
                
                HStack(spacing: 4) {
                    Spacer()
                    
                    HStack(spacing: 1) {
                        if topApps.isEmpty {
                            // Loading state
                            ForEach(0..<3, id: \.self) { _ in
                                Rectangle()
                                    .fill(Color.white.opacity(0.1))
                                    .frame(width: 24, height: 24)
                                    .cornerRadius(6)
                            }
                        } else {
                            ForEach(topApps) { item in
                                if let token = item.token {
                                    Label(token)
                                        .labelStyle(.iconOnly)
                                        .scaleEffect(1.5)
                                        .frame(width: 24, height: 24)
                                        .clipShape(RoundedRectangle(cornerRadius: 6))
                                } else {
                                    Image(systemName: "questionmark.app.fill")
                                        .font(.system(size: 14))
                                        .foregroundColor(.gray)
                                        .frame(width: 24, height: 24)
                                }
                            }
                        }
                    }
                    
                    Image(systemName: "chevron.right")
                        .font(.system(size: 12, weight: .bold))
                        .foregroundColor(Color(white: 0.3))
                        .padding(.leading, 4)
                    
                    Spacer()
                }
            }
            .padding(.vertical, 2)
            
            // Bottom Fade Line
            Rectangle()
                .fill(
                    LinearGradient(
                        gradient: Gradient(colors: [.clear, .white.opacity(0.4), .clear]),
                        startPoint: .leading,
                        endPoint: .trailing
                    )
                )
                .frame(height: 1)
        }
        .background(Color.clear)
    }
}
