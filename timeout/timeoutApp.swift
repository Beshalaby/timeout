import SwiftUI
import DeviceActivity
import FamilyControls
import Supabase
import UIKit

class AppDelegate: NSObject, UIApplicationDelegate {
    func application(
        _ application: UIApplication,
        supportedInterfaceOrientationsFor window: UIWindow?
    ) -> UIInterfaceOrientationMask {
        return .portrait
    }
}

@main
struct timeoutApp: App {
    @UIApplicationDelegateAdaptor(AppDelegate.self) var appDelegate
    @StateObject var authVM = AuthViewModel()
    @StateObject var groupVM = GroupViewModel()
     
    // Request authorization on launch
    let center = AuthorizationCenter.shared
    
    init() {
        // Start loading data IMMEDIATELY when app launches
        // This runs before any views appear
        let authVM = self._authVM.wrappedValue
        let groupVM = self._groupVM.wrappedValue
        let center = self.center
        
        Task { @MainActor in
            // Load auth session first (this is fast - just checks cache)
            await authVM.checkSession()
            
            // Then load group data in background
            await groupVM.loadData()
            await groupVM.loadMembersWithProfiles()
            
            // Evaluate streaks if needed (once per day)
            if let userId = authVM.user?.id {
                await StreakManager.shared.evaluateStreaksIfNeeded(
                    userId: userId,
                    circleId: groupVM.circle?.id
                )
            }
        }
        

    }
    
    @State private var showSplash = true
    
    var body: some Scene {
        WindowGroup {
            ZStack {
                if showSplash {
                    SplashView(isActive: $showSplash)
                        .transition(.opacity)
                } else {
                    ZStack(alignment: .topLeading) {
                        RootView()
                        
                        // Pre-warm extension - must not be completely hidden or iOS won't run it
                        ScreenTimePreloader()
                            .opacity(0.01) // Nearly invisible but still rendered
                    }
                    .environmentObject(authVM)
                    .environmentObject(groupVM)
                    .transition(.opacity)
                }
            }
            .animation(.easeInOut, value: showSplash)
            .onOpenURL { url in
                Task {
                    await authVM.handleDeepLink(url: url)
                }
            }
        }
    }
}

// Pre-load the report extension
struct ScreenTimePreloader: View {
    @State private var context: DeviceActivityReport.Context = .init(rawValue: "Total Time")
    @State private var filter = DeviceActivityFilter(
        segment: .daily(
            during: Calendar.current.dateInterval(of: .day, for: .now)!
        )
    )
    
    var body: some View {
        ZStack {
            // Pre-warm both key reports
            DeviceActivityReport(.init(rawValue: "Total Time"), filter: filter)
                .frame(width: 1, height: 1)
            
            DeviceActivityReport(.init(rawValue: "Mini App Strip"), filter: filter)
                .frame(width: 1, height: 1)
        }
    }
}
