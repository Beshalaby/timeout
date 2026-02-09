import SwiftUI
import Auth

struct AccountSettingsView: View {
    @EnvironmentObject var authVM: AuthViewModel
    
    // State moved from SettingsView
    @State private var showingDeleteAlert = false
    @State private var showingUsernameSheet = false
    @State private var newUsername = ""
    
    var body: some View {
        ZStack {
            // Background
            LinearGradient(
                gradient: Gradient(stops: [
                    .init(color: Color(red: 0.14, green: 0.08, blue: 0.22), location: 0.0),
                    .init(color: Color.black, location: 0.9)
                ]),
                startPoint: .top,
                endPoint: .bottom
            )
            .ignoresSafeArea()
            
            ScrollView(showsIndicators: false) {
                VStack(alignment: .leading, spacing: 24) {
                    
                    // PROFILE
                    SettingsSection(title: "PROFILE") {
                        SettingsRow(icon: "person", title: "Username", subtitle: authVM.profile?.username ?? authVM.user?.email ?? "User") {
                            newUsername = authVM.profile?.username ?? ""
                            showingUsernameSheet = true
                        }
                    }
                    
                    // DANGER ZONE
                    SettingsSection(title: "DANGER ZONE") {
                        SettingsRow(icon: "trash", title: "Delete Account", isDestructive: true) {
                            showingDeleteAlert = true
                        }
                    }
                    
                    Spacer()
                }
                .padding(20)
            }
        }
        .navigationTitle("Account")
        .navigationBarTitleDisplayMode(.inline)
        .alert("Delete Account", isPresented: $showingDeleteAlert) {
            Button("Cancel", role: .cancel) { }
            Button("Delete", role: .destructive) {
                Task {
                    await authVM.deleteAccount()
                }
            }
        } message: {
            Text("Are you sure you want to delete your account? This action cannot be undone.")
        }
        .sheet(isPresented: $showingUsernameSheet) {
            UsernameChangeSheet(
                currentUsername: authVM.profile?.username ?? "",
                canChange: authVM.profile?.canChangeUsername ?? true,
                daysRemaining: authVM.profile?.daysUntilUsernameChange ?? 0,
                newUsername: $newUsername,
                onSave: {
                    Task {
                        let success = await authVM.updateUsername(newUsername)
                        if success {
                            showingUsernameSheet = false
                        }
                    }
                },
                onCancel: {
                    showingUsernameSheet = false
                }
            )
            .presentationDetents([.medium])
            .presentationDragIndicator(.visible)
        }
    }
}
