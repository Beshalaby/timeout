import SwiftUI
import DeviceActivity

struct MostUsedAppsView: View {
    @Environment(\.dismiss) var dismiss
    @EnvironmentObject var screenTimeVM: ScreenTimeViewModel
    @State private var filter = DeviceActivityFilter(
        segment: .daily(
            during: Calendar.current.dateInterval(of: .day, for: .now)!
        )
    )
    @State private var refreshID = UUID()
    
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
            // Background matching app theme
            LinearGradient(
                gradient: Gradient(stops: [
                    .init(color: Color(red: 0.18, green: 0.10, blue: 0.28), location: 0.0),
                    .init(color: Color.black, location: 0.5)
                ]),
                startPoint: .top,
                endPoint: .bottom
            )
            .ignoresSafeArea()
            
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
                        
                        // App list - fixed height to prevent separate scrolling
                        DeviceActivityReport(.init(rawValue: "Total Activity Scrollable"), filter: filter)
                            .id(refreshID)
                            .frame(height: 600)
                    }
                    .padding(.bottom, 40)
                    .padding(.top, 10)
                }
            }
        }
        .preferredColorScheme(.dark)
        .onAppear {
            filter = DeviceActivityFilter(
                segment: .daily(
                    during: Calendar.current.dateInterval(of: .day, for: .now)!
                )
            )
            refreshID = UUID()
        }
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
