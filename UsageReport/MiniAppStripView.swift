import SwiftUI
@preconcurrency import DeviceActivity
@preconcurrency import ManagedSettings
import FamilyControls

struct MiniAppStripView: View {
    let activityReport: [AppDeviceActivity]
    
    var body: some View {
        VStack(spacing: 4) { // Reduced from 8 to 4 to bring lines closer
            // Top Fade Line
            Rectangle()
                .fill(
                    LinearGradient(
                        gradient: Gradient(colors: [.clear, .white.opacity(0.4), .clear]), // Increased opacity
                        startPoint: .leading,
                        endPoint: .trailing
                    )
                )
                .frame(height: 1)
            
            VStack(spacing: 4) {
                // Header (Centered)
                Text("MOST USED")
                    .font(.system(size: 11, weight: .bold))
                    .foregroundColor(.gray)
                    .tracking(1)
                
                // Scrollable Icons (Real Data) + Chevron
                HStack(spacing: 4) {
                    Spacer()
                    
                    HStack(spacing: 1) {
                        if activityReport.isEmpty {
                            ForEach(0..<3, id: \.self) { index in
                                LoadingAppIcon(delay: Double(index) * 0.15)
                            }
                        } else {
                            ForEach(activityReport) { item in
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
            .padding(.vertical, 2) // Very tight padding
            
            // Bottom Fade Line
            Rectangle()
                .fill(
                    LinearGradient(
                        gradient: Gradient(colors: [.clear, .white.opacity(0.4), .clear]), // Increased opacity
                        startPoint: .leading,
                        endPoint: .trailing
                    )
                )
                .frame(height: 1)
        }
        .background(Color.clear)
    }
}

// Animated loading icon for app strip
struct LoadingAppIcon: View {
    let delay: Double
    @State private var isAnimating = false
    
    var body: some View {
        Rectangle()
            .fill(Color.white.opacity(isAnimating ? 0.15 : 0.05))
            .frame(width: 24, height: 24)
            .cornerRadius(6)
            .animation(
                Animation.easeInOut(duration: 0.6).repeatForever(autoreverses: true).delay(delay),
                value: isAnimating
            )
            .onAppear {
                isAnimating = true
            }
    }
}
