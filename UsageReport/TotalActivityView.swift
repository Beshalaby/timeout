import SwiftUI
@preconcurrency import DeviceActivity
@preconcurrency import ManagedSettings
import FamilyControls

struct TotalHeaderView: View {
    let activityReport: [AppDeviceActivity]
    @State private var isAnimating = false
    
    private var dailyLimitMinutes: Double {
        let defaults = UserDefaults(suiteName: "group.com.monsterstudio.timeout")
        let minutes = defaults?.double(forKey: "dailyLimitMinutes") ?? 60
        return minutes == 0 ? 60 : minutes
    }
    
    // Try to get cached duration if extension hasn't loaded yet
    private var cachedDuration: TimeInterval {
        let defaults = UserDefaults(suiteName: "group.com.monsterstudio.timeout")
        return defaults?.double(forKey: "cachedTotalDuration") ?? 0
    }
    
    private var effectiveDuration: TimeInterval {
        let extensionDuration = activityReport.reduce(0) { $0 + $1.duration }
        // Use extension data if available, otherwise fall back to cache
        if extensionDuration > 0 || !activityReport.isEmpty {
            return extensionDuration
        }
        return cachedDuration
    }
    
    private var isLoading: Bool {
        // Loading if no extension data AND no cached data
        return activityReport.isEmpty && cachedDuration == 0
    }
    
    var body: some View {
        let (hours, minutes) = getDurationParts(effectiveDuration)
        
        VStack(spacing: 8) {
            if isLoading {
                // Show loading skeleton
                HStack(alignment: .firstTextBaseline, spacing: 2) {
                    Text("--")
                        .font(.system(size: 86, weight: .bold))
                        .foregroundColor(.white.opacity(isAnimating ? 0.3 : 0.6))
                    Text("h")
                        .font(.system(size: 40, weight: .medium))
                        .foregroundColor(Color(white: 0.5))
                        .padding(.trailing, 8)
                    
                    Text("--")
                        .font(.system(size: 86, weight: .bold))
                        .foregroundColor(.white.opacity(isAnimating ? 0.3 : 0.6))
                    Text("m")
                        .font(.system(size: 40, weight: .medium))
                        .foregroundColor(Color(white: 0.5))
                }
                .offset(y: 10)
                .onAppear {
                    withAnimation(.easeInOut(duration: 0.8).repeatForever(autoreverses: true)) {
                        isAnimating = true
                    }
                }
            } else {
                // Show actual time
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
            }
            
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
        .background(Color.clear)
    }
    
    private func getDurationParts(_ duration: TimeInterval) -> (Int, Int) {
        let minutes = Int(duration / 60)
        let h = minutes / 60
        let m = minutes % 60
        return (h, m)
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

struct TotalActivityView: View {
    let activityReport: [AppDeviceActivity]
    
    var body: some View {
        VStack(spacing: 12) {
            if activityReport.isEmpty {
                // Show loading skeleton instead of "no data"
                VStack(spacing: 12) {
                    ForEach(0..<3, id: \.self) { _ in
                        LoadingAppRow()
                    }
                }
                .padding(.horizontal, 16)
            } else {
                LazyVStack(spacing: 12) {
                    ForEach(activityReport) { item in
                        AppUsageRow(item: item)
                    }
                }
                .padding(.horizontal, 16)
            }
        }
        .background(Color.clear)
    }
}

// Skeleton loading row for app usage
struct LoadingAppRow: View {
    @State private var isAnimating = false
    
    var body: some View {
        HStack(spacing: 14) {
            // Placeholder icon
            RoundedRectangle(cornerRadius: 10)
                .fill(Color.white.opacity(0.1))
                .frame(width: 44, height: 44)
            
            VStack(alignment: .leading, spacing: 8) {
                // Placeholder name
                RoundedRectangle(cornerRadius: 4)
                    .fill(Color.white.opacity(0.1))
                    .frame(width: 120, height: 16)
                
                // Placeholder stats
                HStack(spacing: 16) {
                    RoundedRectangle(cornerRadius: 4)
                        .fill(Color.white.opacity(0.05))
                        .frame(width: 80, height: 12)
                    
                    RoundedRectangle(cornerRadius: 4)
                        .fill(Color.white.opacity(0.05))
                        .frame(width: 60, height: 12)
                }
            }
            
            Spacer()
        }
        .padding(14)
        .background(Color.white.opacity(0.03))
        .cornerRadius(14)
        .overlay(
            RoundedRectangle(cornerRadius: 14)
                .stroke(Color.white.opacity(0.05), lineWidth: 1)
        )
        .opacity(isAnimating ? 0.5 : 1.0)
        .animation(
            Animation.easeInOut(duration: 0.8).repeatForever(autoreverses: true),
            value: isAnimating
        )
        .onAppear {
            isAnimating = true
        }
    }
}

struct AppUsageRow: View {
    let item: AppDeviceActivity
    
    // Consider "distracting" if used more than 30 minutes
    private var isDistracting: Bool {
        item.duration > 30 * 60
    }
    
    var body: some View {
        HStack(spacing: 14) {
            // App Icon
            Group {
                if let token = item.token {
                    Label(token)
                        .labelStyle(.iconOnly)
                } else {
                    Image(systemName: "questionmark.app.fill")
                        .foregroundStyle(.gray.opacity(0.5))
                }
            }
            .scaleEffect(1.3)
            .frame(width: 44, height: 44)
            .clipShape(RoundedRectangle(cornerRadius: 10))
            
            VStack(alignment: .leading, spacing: 8) {
                // Top row: Name + Badge
                HStack {
                    Group {
                        if let token = item.token {
                            Label(token)
                                .labelStyle(.titleOnly)
                        } else {
                            Text("Unknown")
                        }
                    }
                    .font(.system(size: 16, weight: .semibold))
                    .foregroundColor(.white)
                    .lineLimit(1)
                    
                    Spacer()
                    
                    // Distracting badge
                    if isDistracting {
                        Text("Distracting")
                            .font(.system(size: 11, weight: .semibold))
                            .foregroundColor(.white)
                            .padding(.horizontal, 10)
                            .padding(.vertical, 5)
                            .background(
                                Capsule()
                                    .fill(Color.orange)
                            )
                    }
                }
                
                // Bottom row: Pickups + Time
                HStack(spacing: 16) {
                    // Pickups
                    HStack(spacing: 4) {
                        Image(systemName: "iphone")
                            .font(.system(size: 11))
                            .foregroundColor(.gray)
                        Text("\(item.pickups) Pickups")
                            .font(.system(size: 12, weight: .medium))
                            .foregroundColor(.gray)
                    }
                    
                    // Time
                    HStack(spacing: 4) {
                        Image(systemName: "clock")
                            .font(.system(size: 11))
                            .foregroundColor(.gray)
                        Text(formatDuration(item.duration))
                            .font(.system(size: 12, weight: .medium))
                            .foregroundColor(.gray)
                    }
                    
                    Spacer()
                }
            }
        }
        .padding(14)
        .background(Color.white.opacity(0.05))
        .cornerRadius(14)
        .overlay(
            RoundedRectangle(cornerRadius: 14)
                .stroke(Color.white.opacity(0.08), lineWidth: 1)
        )
    }
    
    private func formatDuration(_ duration: TimeInterval) -> String {
        let minutes = Int(duration / 60)
        let hours = minutes / 60
        let remainingMinutes = minutes % 60
        
        if hours > 0 {
            return "\(hours)h \(remainingMinutes)m"
        } else {
            return "\(minutes)m"
        }
    }
}

extension AppDeviceActivity {
    // Generate a consistent color based on the token or ID
    var color: Color {
        // Simple distinct colors for demo purposes
        let colors: [Color] = [
            .pink,      // Instagram-ish
            .white,     // TikTok (Black/White)
            .green,     // Messages
            .blue,      // Facebook
            .red,       // Youtube
            .orange,    // Reddit
            .purple,    // Twitch
            .yellow     // Snapchat
        ]
        // Use the hash of the ID to pick a stable color
        let index = abs(id.hashValue) % colors.count
        return colors[index]
    }
}
