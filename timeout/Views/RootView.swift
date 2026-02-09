import SwiftUI

struct RootView: View {
    @EnvironmentObject var authVM: AuthViewModel
    @State private var showAuth = false
    
    var body: some View {
        Group {
            if authVM.session != nil {
                ContentView()
            } else {
                if showAuth {
                    AuthView(showAuth: $showAuth)
                        .transition(.move(edge: .bottom))
                } else {
                    OnboardingView(showAuth: $showAuth)
                }
            }
        }
        .animation(.default, value: authVM.session != nil)
        .animation(.default, value: showAuth)
    }
}
