import SwiftUI
import DeviceActivity
import UIKit

// Forces the UIHostingController's underlying UIView background to black,
// bypassing SwiftUI modifier limitations inside sheet presentations.
private struct BlackSheetBackground: UIViewRepresentable {
    func makeUIView(context: Context) -> UIView {
        let view = UIView()
        view.backgroundColor = .clear
        DispatchQueue.main.async {
            var current: UIView? = view
            for _ in 0..<10 {
                guard let parent = current?.superview else { break }
                parent.backgroundColor = .black
                current = parent
            }
        }
        return view
    }
    func updateUIView(_ uiView: UIView, context: Context) {}
}

struct MostUsedAppsView: View {
    @Environment(\.dismiss) var dismiss
    @EnvironmentObject var screenTimeVM: ScreenTimeViewModel
    @State private var filter = DeviceActivityFilter(
        segment: .daily(
            during: Calendar.current.dateInterval(of: .day, for: .now)!
        )
    )
    @State private var refreshID = UUID()
    @State private var showSkeleton = true

    private var cachedAppCount: Int {
        let defaults = UserDefaults(suiteName: "group.com.monsterstudio.timeout")
        let count = defaults?.integer(forKey: "cachedAppCount") ?? 0
        return max(count, 3)
    }
    
    private var todayString: String {
        let formatter = DateFormatter()
        formatter.dateFormat = "EEEE, d MMMM"
        return formatter.string(from: Date())
    }
    
    private var limitFormatted: String {
        let mins = Int(screenTimeVM.dailyLimitMinutes)
        let hours = mins / 60
        let remaining = mins % 60
        if hours > 0 && remaining > 0 {
            return "\(hours)h \(remaining)m"
        } else if hours > 0 {
            return "\(hours)h"
        } else {
            return "\(mins)m"
        }
    }
    
    var body: some View {
        ZStack {
            Color.black
                .ignoresSafeArea()

            BlackSheetBackground()
                .frame(width: 0, height: 0)

            VStack(spacing: 0) {
                // Header
                HStack {
                    Text("Usage Breakdown")
                        .font(.title3)
                        .fontWeight(.bold)
                        .foregroundColor(.white)

                    Spacer()

                    Button {
                        dismiss()
                    } label: {
                        Image(systemName: "xmark")
                            .font(.system(size: 12, weight: .semibold))
                            .foregroundColor(.gray)
                            .frame(width: 28, height: 28)
                            .background(Color.white.opacity(0.1))
                            .clipShape(SwiftUI.Circle())
                    }
                }
                .padding(.horizontal, 20)
                .padding(.top, 20)
                .padding(.bottom, 16)
                .frame(maxWidth: .infinity)
                .background(Color.black)

                ScrollView(showsIndicators: false) {
                    VStack(spacing: 20) {
                        // Apps Section Header
                        HStack {
                            Text("MOST USED")
                                .font(.caption2)
                                .fontWeight(.bold)
                                .tracking(1)
                                .foregroundColor(.gray)
                            Spacer()
                        }
                        .padding(.horizontal, 20)

                        // App list - show skeleton while extension initializes
                        if showSkeleton {
                            VStack(spacing: 12) {
                                ForEach(0..<cachedAppCount, id: \.self) { _ in
                                    AppUsageSkeletonRow()
                                }
                            }
                            .padding(.horizontal, 16)
                        }
                        DeviceActivityReport(.init(rawValue: "Total Activity Scrollable"), filter: filter)
                            .id(refreshID)
                            .frame(minHeight: showSkeleton ? 0 : 400)
                            .opacity(showSkeleton ? 0 : 1)
                            .background(Color.black)
                    }
                    .frame(maxWidth: .infinity)
                    .background(Color.black)
                    .padding(.bottom, 40)
                    .padding(.top, 10)
                }
                .background(Color.black)
            }
            .frame(maxWidth: .infinity, maxHeight: .infinity)
            .background(Color.black)
        }
        .onAppear {
            showSkeleton = true
            filter = DeviceActivityFilter(
                segment: .daily(
                    during: Calendar.current.dateInterval(of: .day, for: .now)!
                )
            )
            refreshID = UUID()
            Task {
                try? await Task.sleep(nanoseconds: 2_500_000_000)
                withAnimation(.easeInOut(duration: 0.4)) {
                    showSkeleton = false
                }
            }
        }
    }
}

// MARK: - App Usage Skeleton Row
struct AppUsageSkeletonRow: View {
    @State private var isAnimating = false

    var body: some View {
        HStack(spacing: 14) {
            RoundedRectangle(cornerRadius: 10)
                .fill(Color.white.opacity(0.1))
                .frame(width: 44, height: 44)

            VStack(alignment: .leading, spacing: 8) {
                RoundedRectangle(cornerRadius: 4)
                    .fill(Color.white.opacity(0.1))
                    .frame(width: 120, height: 16)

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
        .onAppear { isAnimating = true }
    }
}

// MARK: - Simple Weekly Chart
struct SimpleWeeklyChart: View {
    let limitMinutes: Int
    let days = ["M", "T", "W", "T", "F", "S", "S"]
    
    // Sample data (hours)
    let weeklyHours: [Double] = [2.5, 3.2, 2.8, 3.5, 4.8, 3.2, 2.9]
    
    private var limitHours: Double {
        Double(limitMinutes) / 60.0
    }
    
    private var maxValue: Double {
        max(weeklyHours.max() ?? 1, limitHours)
    }
    
    var body: some View {
        VStack(spacing: 12) {
            // Bars
            HStack(alignment: .bottom, spacing: 8) {
                ForEach(0..<7, id: \.self) { i in
                    VStack(spacing: 6) {
                        // Bar
                        let height: CGFloat = 60 * CGFloat(weeklyHours[i] / maxValue)
                        let isOver = weeklyHours[i] > limitHours
                        
                        RoundedRectangle(cornerRadius: 4)
                            .fill(isOver ? Color.orange : Color.white.opacity(0.3))
                            .frame(width: 28, height: max(8, height))
                        
                        // Day
                        Text(days[i])
                            .font(.system(size: 10, weight: .medium))
                            .foregroundColor(.gray)
                    }
                    
                    if i < 6 {
                        Spacer()
                    }
                }
            }
            .frame(height: 80)
            
            // Legend
            HStack(spacing: 16) {
                HStack(spacing: 6) {
                    RoundedRectangle(cornerRadius: 2)
                        .fill(Color.white.opacity(0.3))
                        .frame(width: 12, height: 12)
                    Text("Under limit")
                        .font(.caption2)
                        .foregroundColor(.gray)
                }
                
                HStack(spacing: 6) {
                    RoundedRectangle(cornerRadius: 2)
                        .fill(Color.orange)
                        .frame(width: 12, height: 12)
                    Text("Over limit")
                        .font(.caption2)
                        .foregroundColor(.gray)
                }
                
                Spacer()
            }
        }
    }
}
