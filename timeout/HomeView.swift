import SwiftUI
import DeviceActivity
import Auth
import Combine

struct HomeView: View {
    @EnvironmentObject var authVM: AuthViewModel
    @EnvironmentObject var groupVM: GroupViewModel
    @StateObject private var screenTimeVM = ScreenTimeViewModel()
    @Environment(\.scenePhase) var scenePhase
    
    @State private var context: DeviceActivityReport.Context = .init(rawValue: "Total Activity")
    @State private var filter = DeviceActivityFilter(
        segment: .daily(
            during: Calendar.current.dateInterval(of: .day, for: .now)!
        )
    )
    @State private var refreshID = UUID()
    
    @State private var showFullReport = false
    @State private var showLimitSettings = false
    
    // Local Screen Time State for Pacing
    @State private var localUsageSeconds: Int = 0
    
    var body: some View {
        ZStack(alignment: .bottom) {
            // Background
            LinearGradient(
                gradient: Gradient(stops: [
                    .init(color: Color(red: 0.22, green: 0.12, blue: 0.35), location: 0.0), // Darker, subtle purple
                    .init(color: Color.black, location: 0.9) // Fades to pure black much earlier
                ]),
                startPoint: .top,
                endPoint: .bottom
            )
            .ignoresSafeArea()
            
            ScrollView(showsIndicators: false) {
                VStack(spacing: 24) {
                    // Header Area (Title + Time)
                    // Header Area (Title + Time)
                    // Use full width to ensure centering if needed, but report usually takes width
                    HStack {
                        Spacer()
                        DeviceActivityReport(.init(rawValue: "Total Time"), filter: filter)
                            .id(refreshID)
                            .frame(height: 180)
                            .background(Color.clear)
                            .padding(.top, 100) // Original padding
                        Spacer()
                    }
                    .overlay(
                        Text("Timeout")
                            .font(.custom("AvenirNext-Bold", size: 28))
                            .foregroundColor(.white)
                            .padding(.leading, 24)
                        , alignment: .topLeading
                    )
                    
                    // Circle Streak
                    VStack(spacing: 4) {
                        Text("\(groupVM.circle?.currentStreak ?? 0)")
                            .font(.title)
                            .fontWeight(.bold)
                            .foregroundColor(.white)
                        Text("CIRCLE STREAK")
                            .font(.caption2)
                            .fontWeight(.bold)
                            .tracking(1)
                            .foregroundColor(.gray)
                    }
                    .frame(width: 150, height: 85)
                    .background(Color.white.opacity(0.05))
                    .cornerRadius(16)
                    .overlay(
                        RoundedRectangle(cornerRadius: 16)
                            .stroke(Color.white.opacity(0.1), lineWidth: 1)
                    )
                    
                    // Apps Strip (Real Data)
                    DeviceActivityReport(.init(rawValue: "Mini App Strip"), filter: filter)
                        .id(refreshID)
                        .frame(height: 70)
                        .background(Color.clear)
                        .padding(.horizontal, 24)
                        .onTapGesture {
                             showFullReport = true
                        }
                    
                    // Circle Pace Section
                    VStack(alignment: .leading, spacing: 16) {
                        HStack {
                            Text("CIRCLE PACE")
                                .font(.caption)
                                .fontWeight(.bold)
                                .foregroundColor(.gray)
                            Spacer()
                            Button {
                                showLimitSettings = true
                            } label: {
                                Text("Limit: \(formatLimit(screenTimeVM.dailyLimitMinutes))")
                                    .font(.caption)
                                    .foregroundColor(.gray.opacity(0.5))
                                    .underline()
                            }
                        }
                        
                        if groupVM.circle != nil {
                            // Show real circle members
                            ForEach(groupVM.membersWithProfiles, id: \.member.id) { item in
                                let isMe = item.member.userId == authVM.user?.id
                                
                                // Calculate generic usage/limit
                                let usageSec = isMe ? localUsageSeconds : (item.profile.currentUsageSeconds ?? 0)
                                let limitMin = isMe ? Int(screenTimeVM.dailyLimitMinutes) : (item.profile.dailyLimitMinutes ?? 60)
                                let progress = Double(usageSec) / (Double(limitMin) * 60)
                                
                                PaceRow(
                                    name: item.profile.username ?? "Unknown",
                                    time: formatUsage(seconds: usageSec),
                                    progress: progress,
                                    color: isMe ? .white : .gray,
                                    isMe: isMe,
                                    limit: formatLimit(Double(limitMin))
                                )
                            }
                            
                            if groupVM.membersWithProfiles.isEmpty {
                                Text("Loading members...")
                                    .font(.caption)
                                    .foregroundColor(.gray)
                            }
                        } else {
                            // Not in a circle
                            let usageSec = localUsageSeconds
                            let limitMin = Int(screenTimeVM.dailyLimitMinutes)
                            let progress = Double(usageSec) / (Double(limitMin) * 60)
                            
                            PaceRow(
                                name: authVM.profile?.username ?? "You",
                                time: formatUsage(seconds: usageSec),
                                progress: progress,
                                color: .white,
                                isMe: true,
                                limit: formatLimit(Double(limitMin))
                            )
                            
                            Text("Join a circle to see friends' pace")
                                .font(.caption)
                                .foregroundColor(.gray.opacity(0.6))
                                .padding(.top, 4)
                        }
                    }
                    .padding()
                    .background(Color.white.opacity(0.03))
                    .cornerRadius(20)
                    .overlay(
                        RoundedRectangle(cornerRadius: 20)
                            .stroke(Color.white.opacity(0.05), lineWidth: 1)
                    )
                    .padding(.horizontal)
                    
                    // App Usage Report
                    VStack(alignment: .leading, spacing: 16) {
                        DeviceActivityReport(context, filter: filter)
                            .id(refreshID)
                    }
                    .padding(.bottom, 20)
                }
            }
            .onAppear {
                refreshData()
                // Read from UserDefaults cache immediately so the progress bars
                // show real data on first render, before any network calls.
                syncUsageData()
                Task {
                    if groupVM.circle == nil {
                        await groupVM.loadData()
                    }
                    await groupVM.loadMembersWithProfiles()
                    // DeviceActivityReport extension runs asynchronously after the view renders.
                    // Wait for it to finish writing the updated cache, then re-sync.
                    try? await Task.sleep(nanoseconds: 3_000_000_000)
                    syncUsageData()
                }
            }
            .onChange(of: scenePhase) { _, newPhase in
                if newPhase == .active {
                    print("📱 App became active, refreshing screen time...")
                    refreshData()
                    syncUsageData()
                    Task {
                        await groupVM.loadMembersWithProfiles()
                        // Re-sync after extension has had time to update cache
                        try? await Task.sleep(nanoseconds: 3_000_000_000)
                        syncUsageData()
                    }
                }
            }
            .sheet(isPresented: $showFullReport) {
                MostUsedAppsView()
                    .environmentObject(screenTimeVM)
                    .presentationDetents([.large])
                    .presentationDragIndicator(.hidden)
                    .presentationBackground {
                        Color.black
                    }
            }
            .sheet(isPresented: $showLimitSettings) {
                LimitSettingsView()
            }
        }
    }
    
    private func syncUsageData() {
        let defaults = UserDefaults(suiteName: "group.com.monsterstudio.timeout")
        defaults?.synchronize()

        // Guard against stale cache from a previous day
        let cachedDateTS = defaults?.double(forKey: "cachedDataDate") ?? 0
        let cachedDate = Date(timeIntervalSince1970: cachedDateTS)
        let cacheIsFromToday = Calendar.current.isDateInToday(cachedDate)

        let totalDuration: Double
        if cacheIsFromToday {
            totalDuration = defaults?.double(forKey: "cachedTotalDuration") ?? 0
        } else {
            // Cache is from a previous day — don't show it; extension will refresh shortly
            totalDuration = 0
        }

        self.localUsageSeconds = Int(totalDuration)

        Task {
            await authVM.syncDailyStats(
                usageSeconds: Int(totalDuration),
                limitMinutes: Int(screenTimeVM.dailyLimitMinutes)
            )
        }
    }
    
    private func refreshData() {
        // Refresh the filter to get fresh data
        filter = DeviceActivityFilter(
            segment: .daily(
                during: Calendar.current.dateInterval(of: .day, for: .now)!
            )
        )
        // Force refresh by changing the ID
        refreshID = UUID()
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
    
    private func formatUsage(seconds: Int) -> String {
        let minutes = seconds / 60
        let hours = minutes / 60
        let mins = minutes % 60
        
        if hours > 0 {
            return "\(hours)h \(mins)m"
        } else {
            return "\(mins)m"
        }
    }
}

struct PaceRow: View {
    let name: String
    let time: String
    let progress: CGFloat
    let color: Color
    var isMe: Bool = false
    var limit: String? = nil
    
    var body: some View {
        VStack(alignment: .leading, spacing: 6) {
            HStack {
                Text(name)
                    .font(.subheadline)
                    .fontWeight(isMe ? .bold : .regular)
                    .foregroundColor(.white)
                if isMe {
                    Text("YOU")
                        .font(.caption2)
                        .padding(.horizontal, 4)
                        .padding(.vertical, 2)
                        .background(Color.white.opacity(0.2))
                        .cornerRadius(4)
                        .foregroundColor(.white.opacity(0.7))
                }
                Spacer()
                Text(time)
                    .font(.caption)
                    .foregroundColor(.gray)
            }
            
            GeometryReader { geometry in
                ZStack(alignment: .leading) {
                    // Background Track
                    Capsule()
                        .fill(Color.white.opacity(0.1))
                        .frame(height: 6)
                    
                    // Active Progress Bar
                    let barWidth = max(0, min(geometry.size.width * progress, geometry.size.width))
                    
                    Capsule()
                        .fill(
                            LinearGradient(
                                gradient: Gradient(colors: [color.opacity(0.6), color]),
                                startPoint: .leading,
                                endPoint: .trailing
                            )
                        )
                        .frame(width: barWidth, height: 6)
                    
                    // Avatar Thumb
                    ZStack {
                        SwiftUI.Circle()
                            .fill(Color(red: 0.2, green: 0.2, blue: 0.25)) // Dark background for thumb
                            .frame(width: 24, height: 24)
                            .overlay(
                                SwiftUI.Circle().stroke(Color.black, lineWidth: 2)
                            )
                        
                        Text(isMe ? "Y" : String(name.prefix(1)))
                            .font(.system(size: 10, weight: .bold))
                            .foregroundColor(.white)
                    }
                    .offset(x: max(0, barWidth - 12)) // Center thumb on end of bar; clamp to 0 when progress is near zero
                }
            }
            .frame(height: 24) // Increase height to fit thumb
        }
    }
}

struct CulpritIcon: View {
    let color: Color
    let icon: String
    
    var body: some View {
        ZStack(alignment: .bottom) {
            ZStack {
                RoundedRectangle(cornerRadius: 8)
                    .fill(
                        LinearGradient(colors: [color.opacity(0.8), color], startPoint: .top, endPoint: .bottom)
                    )
                    .frame(width: 32, height: 32)
                    .overlay(
                        RoundedRectangle(cornerRadius: 8)
                            .stroke(Color.white.opacity(0.1), lineWidth: 1)
                    )
                
                Image(systemName: icon)
                .font(.system(size: 14))
                .foregroundColor(.white)
            }
            .padding(4) // Space for dot
            
            SwiftUI.Circle()
                .fill(Color.red)
                .frame(width: 4, height: 4)
                .offset(y: 4)
        }
    }
}
