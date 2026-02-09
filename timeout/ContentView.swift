import SwiftUI
import DeviceActivity

struct ContentView: View {
    @EnvironmentObject var groupVM: GroupViewModel
    @State private var selectedTab: Tab = .home
    @Namespace private var animation // For the sliding bubble effect
    
    // Haptic feedback generator
    private let hapticFeedback = UIImpactFeedbackGenerator(style: .light)
    
    var body: some View {
        // Main Content Layer
        Group {
            switch selectedTab {
            case .home:
                HomeView()
            case .circle:
                GroupView()
            case .goals:
                GoalsView()
            case .settings:
                NavigationView {
                    SettingsView(selectedTab: $selectedTab)
                }
                .navigationViewStyle(.stack)
            }
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .safeAreaInset(edge: .bottom) {
            // Custom Floating Tab Bar
            HStack(spacing: 0) {
                ForEach(Tab.allCases, id: \.self) { tab in
                    Button {
                        if selectedTab != tab {
                            hapticFeedback.impactOccurred()
                            withAnimation(.spring(response: 0.3, dampingFraction: 0.7)) {
                                selectedTab = tab
                            }
                        }
                    } label: {
                        HStack(spacing: 6) {
                            Image(systemName: selectedTab == tab ? tab.filledIcon : tab.rawValue)
                                .font(.system(size: 17))
                                .fontWeight(.semibold)
                            
                            if selectedTab == tab {
                                Text(tab.title)
                                    .font(.system(size: 14, weight: .bold))
                                    .fixedSize(horizontal: true, vertical: false)
                            }
                        }
                        .foregroundColor(selectedTab == tab ? .white : .gray)
                        .padding(.vertical, 12)
                        .padding(.horizontal, selectedTab == tab ? 16 : 12)
                        .background {
                            if selectedTab == tab {
                                Capsule()
                                    .fill(
                                        LinearGradient(
                                            gradient: Gradient(colors: [
                                                Color(red: 0.45, green: 0.35, blue: 1.0),
                                                Color(red: 0.35, green: 0.25, blue: 0.95)
                                            ]),
                                            startPoint: .topLeading,
                                            endPoint: .bottomTrailing
                                        )
                                    )
                                    .matchedGeometryEffect(id: "activeTab", in: animation)
                                    .shadow(color: Color(red: 0.85, green: 0.3, blue: 0.8).opacity(0.35), radius: 8, x: 0, y: 5)
                            }
                        }
                    }
                    .frame(maxWidth: .infinity)
                }
            }
            .padding(.horizontal, 8)
            .padding(.vertical, 10)
            .background {
                ZStack {
                    Capsule()
                        .fill(.ultraThinMaterial)
                        .colorScheme(.dark)
                    
                    Capsule()
                        .fill(Color(red: 0.1, green: 0.1, blue: 0.12).opacity(0.9))
                }
                .overlay(
                    Capsule()
                        .stroke(Color.white.opacity(0.12), lineWidth: 0.5)
                )
                .shadow(color: .black.opacity(0.4), radius: 15, x: 0, y: 10)
            }
            .padding(.horizontal, 16)
            .padding(.bottom, 4)
        }
        .preferredColorScheme(.dark)
        .onAppear {
            hapticFeedback.prepare()
        }
    }
}

#Preview {
    ContentView()
}
