import SwiftUI
import Supabase

struct SettingsView: View {
    @EnvironmentObject var authVM: AuthViewModel
    @EnvironmentObject var groupVM: GroupViewModel
    @Binding var selectedTab: Tab
    @Environment(\.openURL) var openURL
    
    @State private var showingLeaveAlert = false

    
    // For error handling
    @State private var showErrorAlert = false
    
    var body: some View {
        ZStack {
             // Background (Matches App Theme)
            LinearGradient(
                gradient: Gradient(stops: [
                    .init(color: Color(red: 0.14, green: 0.08, blue: 0.22), location: 0.0), // Darker, subtle purple
                    .init(color: Color.black, location: 0.9) // Fades to pure black
                ]),
                startPoint: .top,
                endPoint: .bottom
            )
            .ignoresSafeArea()
            
            ScrollView(showsIndicators: false) {
                VStack(alignment: .leading, spacing: 24) {
                    Text("Settings")
                        .font(.largeTitle)
                        .fontWeight(.bold)
                        .foregroundColor(AppTheme.Colors.darkText)
                        .padding(.top, 20)
                    
                    // FEEDBACK
                    SettingsSection(title: "FEEDBACK") {
                        SettingsRow(icon: "envelope.fill", title: "Request a Feature / Report a Bug") {
                            if let url = URL(string: "https://forms.gle/j38GceKM9dKr6mch6") {
                                openURL(url)
                            }
                        }
                    }

                    // CIRCLE
                    SettingsSection(title: "CIRCLE") {
                        if let circle = groupVM.circle {
                            // User is in a circle
                            ShareLink(item: circle.joinCode) {
                                HStack(spacing: 16) {
                                    Image(systemName: "square.and.arrow.up")
                                        .font(.system(size: 20))
                                        .foregroundColor(.gray)
                                        .frame(width: 24)
                                    
                                    VStack(alignment: .leading, spacing: 2) {
                                        ThemedText(text: "Share Invite Link", type: .default)
                                        Text(circle.joinCode)
                                            .font(.caption)
                                            .foregroundColor(.gray)
                                    }
                                    
                                    Spacer()
                                    
                                    Image(systemName: "chevron.right")
                                        .font(.caption)
                                        .foregroundColor(Color(white: 0.3))
                                }
                                .padding(.horizontal, 16)
                                .padding(.vertical, 16)
                            }
                            
                            Divider().background(Color.white.opacity(0.1)).padding(.leading, 56)
                            
                            SettingsRow(icon: "rectangle.portrait.and.arrow.right", title: "Leave Circle", isDestructive: true) {
                                showingLeaveAlert = true
                            }
                        } else {
                            // User is NOT in a circle
                            SettingsRow(icon: "person.2.badge.plus", title: "Join or Create a Circle") {
                                withAnimation(.spring(response: 0.3, dampingFraction: 0.7)) {
                                    selectedTab = .circle
                                }
                            }
                        }
                    }
                    

                    
                    // ACCOUNT
                    SettingsSection(title: "ACCOUNT") {
                        NavigationLink(destination: AccountSettingsView()) {
                            HStack(spacing: 16) {
                                Image(systemName: "person")
                                    .font(.system(size: 20))
                                    .foregroundColor(.gray)
                                    .frame(width: 24)
                                
                                VStack(alignment: .leading, spacing: 2) {
                                    ThemedText(text: "Account", type: .default)
                                    Text("Username, Logout, Advanced")
                                        .font(.caption)
                                        .foregroundColor(.gray)
                                }
                                
                                Spacer()
                                
                                Image(systemName: "chevron.right")
                                    .font(.caption)
                                    .foregroundColor(Color(white: 0.3))
                            }
                            .padding(.horizontal, 16)
                            .padding(.vertical, 16)
                            .contentShape(Rectangle())
                        }
                        .buttonStyle(.plain)
                        
                        Divider().background(Color.white.opacity(0.1)).padding(.leading, 56)
                        
                        SettingsRow(icon: "rectangle.portrait.and.arrow.right", title: "Log Out") {
                            Task {
                                await authVM.signOut()
                            }
                        }
                    }
                    
                    VStack(spacing: 4) {
                        Text("Timeout 1.0.0 (MVP)")
                            .font(.caption)
                            .foregroundColor(.gray)
                        Text("Made with ❤️")
                            .font(.caption2)
                            .foregroundColor(.gray.opacity(0.8))
                    }
                    .frame(maxWidth: .infinity)
                    .padding(.top, 20)
                    

                }
                .padding(.horizontal, 20)
                .padding(.bottom, 20)
            }
        }
        .alert("Leave Circle", isPresented: $showingLeaveAlert) {
            Button("Cancel", role: .cancel) { }
            Button("Leave", role: .destructive) {
                Task {
                    await groupVM.leaveCircle()
                }
            }
        } message: {
            Text("Are you sure you want to leave this circle? If you are the last member, the circle will be disbanded.")
        }

        // Monitor groupVM errors
        .onChange(of: groupVM.errorMessage) {
            if groupVM.errorMessage != nil {
                showErrorAlert = true
            }
        }
        .alert("Error", isPresented: $showErrorAlert) {
             Button("OK") {
                 groupVM.errorMessage = nil
             }
         } message: {
             Text(groupVM.errorMessage ?? "Unknown error")
         }
         .navigationBarHidden(true)


    }
}

// MARK: - Username Change Sheet

struct UsernameChangeSheet: View {
    let currentUsername: String
    let canChange: Bool
    let daysRemaining: Int
    @Binding var newUsername: String
    let onSave: () -> Void
    let onCancel: () -> Void
    
    @State private var isLoading = false
    
    var body: some View {
        NavigationView {
            ZStack {
                Color.black.ignoresSafeArea()
                
                VStack(spacing: 24) {
                    if canChange {
                        // Can change username
                        VStack(alignment: .leading, spacing: 8) {
                            Text("NEW USERNAME")
                                .font(.caption)
                                .fontWeight(.bold)
                                .foregroundColor(.gray)
                                .padding(.leading, 8)
                            
                            TextField("Enter username...", text: $newUsername)
                                .padding()
                                .background(Color.white.opacity(0.05))
                                .cornerRadius(12)
                                .overlay(RoundedRectangle(cornerRadius: 12).stroke(Color.white.opacity(0.1)))
                                .foregroundColor(.white)
                                .autocapitalization(.none)
                                .autocorrectionDisabled()
                        }
                        
                        Text("You can only change your username once every 30 days.")
                            .font(.caption)
                            .foregroundColor(.gray)
                            .multilineTextAlignment(.center)
                        
                        Button(action: {
                            isLoading = true
                            onSave()
                        }) {
                            HStack {
                                if isLoading {
                                    ProgressView()
                                        .tint(.white)
                                } else {
                                    Text("Save Username")
                                }
                            }
                            .fontWeight(.bold)
                            .foregroundColor(.white)
                            .frame(maxWidth: .infinity)
                            .padding()
                            .background(
                                LinearGradient(colors: [.blue, .purple], startPoint: .leading, endPoint: .trailing)
                                    .opacity(newUsername.isEmpty || newUsername == currentUsername ? 0.5 : 1)
                            )
                            .cornerRadius(12)
                        }
                        .disabled(newUsername.isEmpty || newUsername == currentUsername || isLoading)
                        
                    } else {
                        // Cannot change username yet
                        VStack(spacing: 16) {
                            Image(systemName: "clock.badge.xmark")
                                .font(.system(size: 60))
                                .foregroundColor(.orange)
                            
                            Text("Username Change Locked")
                                .font(.title2)
                                .fontWeight(.bold)
                                .foregroundColor(.white)
                            
                            Text("You can change your username again in **\(daysRemaining) days**.")
                                .font(.body)
                                .foregroundColor(.gray)
                                .multilineTextAlignment(.center)
                            
                            Text("Current username: **\(currentUsername)**")
                                .font(.subheadline)
                                .foregroundColor(.gray)
                        }
                        .padding(.vertical, 20)
                    }
                    
                    Spacer()
                }
                .padding(24)
            }
            .navigationTitle(canChange ? "Change Username" : "Username")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .navigationBarLeading) {
                    Button("Cancel") {
                        onCancel()
                    }
                    .foregroundColor(.gray)
                }
            }
        }
        .preferredColorScheme(.dark)
    }
}

// Helper Views

struct SettingsSection<Content: View>: View {
    let title: String
    let content: Content
    
    init(title: String, @ViewBuilder content: () -> Content) {
        self.title = title
        self.content = content()
    }
    
    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            Text(title)
                .font(.caption)
                .fontWeight(.bold)
                .foregroundColor(.gray)
                .padding(.leading, 8)
                .tracking(1)
            
            VStack(spacing: 0) {
                content
            }
            .background(Color(white: 0.1))
            .cornerRadius(16)
        }
    }
}

struct SettingsRow: View {
    let icon: String
    let title: String
    var subtitle: String? = nil
    var isDestructive: Bool = false
    var action: (() -> Void)? = nil
    
    var body: some View {
        Button(action: { action?() }) {
            HStack(spacing: 16) { // Increased spacing for icons
                Image(systemName: icon)
                .font(.system(size: 20))
                .foregroundColor(isDestructive ? .red : .gray)
                .frame(width: 24)
            
            VStack(alignment: .leading, spacing: 2) {
                if isDestructive {
                    Text(title)
                        .font(.system(size: 16))
                        .foregroundColor(.red)
                } else {
                    ThemedText(text: title, type: .default)
                }
                
                if let subtitle = subtitle {
                    Text(subtitle)
                        .font(.caption)
                        .foregroundColor(.gray)
                }
            }
            
            Spacer()
            
            Image(systemName: "chevron.right")
                .font(.caption)
                .foregroundColor(Color(white: 0.3))
        }
        .padding(.horizontal, 16)
        .padding(.vertical, 16)
        .contentShape(Rectangle())
    }
    .buttonStyle(.plain)
}
}
