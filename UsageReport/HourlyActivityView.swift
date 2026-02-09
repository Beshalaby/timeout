import SwiftUI

struct HourlyUsage: Identifiable, Codable {
    let id = UUID()
    let date: Date
    let duration: TimeInterval
}

struct HourlyActivityView: View {
    let activityReport: [HourlyUsage]
    
    // We want to show a graph for the 24 hours of the day
    // Or just the hours available in the report if that's safer,
    // but a 24h (or waking hours) grid usually looks better.
    // For simplicity and robustness, let's derive the range from the data or default to current day hours.
    
    var body: some View {
        VStack(alignment: .leading, spacing: 16) {
            Text("HOURLY BREAKDOWN")
                .font(.caption2)
                .fontWeight(.bold)
                .tracking(1)
                .foregroundColor(.gray)
            
            if activityReport.isEmpty {
                Text("No data available")
                    .font(.caption)
                    .foregroundColor(.gray)
                    .frame(maxWidth: .infinity, alignment: .center)
                    .padding()
            } else {
                GeometryReader { geometry in
                    let width = geometry.size.width
                    let height = geometry.size.height
                    let maxDuration = activityReport.map(\.duration).max() ?? 60 // Default to 1 min if 0 to avoid div/0
                    let barWidth = (width / CGFloat(activityReport.count)) - 4
                    
                    HStack(alignment: .bottom, spacing: 4) {
                        ForEach(activityReport) { usage in
                            VStack(spacing: 4) {
                                // Bar
                                let barHeight = height * CGFloat(usage.duration / (maxDuration == 0 ? 1 : maxDuration))
                                RoundedRectangle(cornerRadius: 2)
                                    .fill(Color.white.opacity(0.8))
                                    .frame(width: max(2, barWidth), height: max(4, barHeight))
                                
                                // Hour Label (optional, maybe every 4th hour to save space)
                                if shouldShowLabel(for: usage.date) {
                                    Text(formatHour(usage.date))
                                        .font(.system(size: 8))
                                        .foregroundColor(.gray)
                                        .fixedSize()
                                }
                            }
                        }
                    }
                }
                .frame(height: 120) // Fixed height for the graph area
            }
        }
        .padding(16)
        .background(Color.white.opacity(0.03))
        .cornerRadius(16)
        .overlay(
            RoundedRectangle(cornerRadius: 16)
                .stroke(Color.white.opacity(0.05), lineWidth: 1)
        )
        .padding(.horizontal, 16)
    }
    
    private func formatHour(_ date: Date) -> String {
        let formatter = DateFormatter()
        formatter.dateFormat = "H" // 0-23
        return formatter.string(from: date)
    }
    
    private func shouldShowLabel(for date: Date) -> Bool {
        let calendar = Calendar.current
        let hour = calendar.component(.hour, from: date)
        return hour % 4 == 0 // Show label every 4 hours (0, 4, 8, 12...)
    }
}
