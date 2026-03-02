import Foundation
import SwiftUI
import Combine
import Supabase

@MainActor
class AuthViewModel: ObservableObject {
    @Published var session: Session?
    @Published var user: User?
    @Published var profile: Profile?
    @Published var isLoading = false
    @Published var errorMessage: String?
    @Published var infoMessage: String?
    @Published var awaitingEmailConfirmation = false
    
    private let supabase = SupabaseManager.shared
    
    init() {
        // Defer checkSession to onAppear to avoid blocking app launch
    }
    
    func checkSession() async {
        print("DEBUG: checkSession() starting")
        
        // Fetch session and user (async now due to actor isolation)
        let session = await supabase.getCurrentSession()
        let user = await supabase.getCurrentUser()
        
        print("DEBUG: checkSession got session: \(String(describing: session)), user: \(user?.email ?? "nil")")
        self.session = session
        self.user = user
        
        if let user = self.user {
            await fetchProfile(userId: user.id)
        }
    }
    
    func fetchProfile(userId: UUID) async {
        do {
            self.profile = try await supabase.getProfile(userId: userId)
        } catch {
            print("Profile fetch error: \(error)")
            // Attempt to create if not exists (handled in getOrCreateProfile usually, but here just fetch)
        }
    }
    
    func signIn(email: String, password: String) async {
        isLoading = true
        errorMessage = nil
        infoMessage = nil
        do {
            _ = try await supabase.signIn(email: email, password: password)
            await checkSession()
        } catch {
            errorMessage = error.localizedDescription
        }
        isLoading = false
    }
    
    func signUp(email: String, password: String, username: String?) async {
        isLoading = true
        errorMessage = nil
        infoMessage = nil
        do {
            var data: [String: AnyJSON] = [:]
            if let username = username, !username.isEmpty {
                data["username"] = .string(username)
            }
            
            let response = try await supabase.signUp(email: email, password: password, data: data)
            
            if let session = response.session {
                // Happy path: Sign up returned a session
                self.session = session
                self.user = response.user
                
                if let user = self.user {
                    _ = try await supabase.getOrCreateProfile(userId: user.id, username: username)
                    await fetchProfile(userId: user.id)
                }
            } else {
                // No session returned (e.g. email confirmation required or implicit login disabled)
                // Attempt immediate sign in to see if we can get a session
                do {
                    let session = try await supabase.signIn(email: email, password: password)
                    self.session = session
                    self.user = session.user
                    
                    if let user = self.user {
                        _ = try await supabase.getOrCreateProfile(userId: user.id, username: username)
                        await fetchProfile(userId: user.id)
                    }
                } catch {
                    // Auto-login failed, likely due to email confirmation requirement
                    // Fallback to original message
                    print("Auto-login failed: \(error)")
                    awaitingEmailConfirmation = true
                    infoMessage = "Account created! Please check your email to confirm your account."
                }
            }
        } catch {
            errorMessage = error.localizedDescription
        }
        isLoading = false
    }
    
    func signOut() async {
        isLoading = true
        do {
            try await supabase.signOut()
            session = nil
            user = nil
            profile = nil
        } catch {
            errorMessage = error.localizedDescription
        }
        isLoading = false
    }
    
    func deleteAccount() async {
         isLoading = true
         do {
             try await supabase.deleteAccount()
             session = nil
             user = nil
             profile = nil
         } catch {
             errorMessage = error.localizedDescription
         }
         isLoading = false
    }
    
    func updateUsername(_ newUsername: String) async -> Bool {
        guard let userId = user?.id else {
            errorMessage = "No user logged in"
            return false
        }
        
        // Check if user can change username
        if let profile = profile, !profile.canChangeUsername {
            errorMessage = "You can only change your username once every 30 days. \(profile.daysUntilUsernameChange) days remaining."
            return false
        }
        
        isLoading = true
        do {
            self.profile = try await supabase.updateUsername(userId: userId, newUsername: newUsername)
            isLoading = false
            return true
        } catch {
            errorMessage = error.localizedDescription
            isLoading = false
            return false
        }
    }

    
    func syncDailyStats(usageSeconds: Int, limitMinutes: Int) async {
        guard let userId = user?.id else { return }
        
        do {
            try await supabase.updateDailyStats(userId: userId, usageSeconds: usageSeconds, limitMinutes: limitMinutes)
            // Ideally we also update local profile state, but since these are stats, maybe not critical to refresh profile immediately
            // But let's assume getProfile will fetch them next time
        } catch {
            print("Sync daily stats error: \(error)")
        }
    }
    
    func signInWithGoogle() async -> URL? {
        isLoading = true
        errorMessage = nil
        do {
            let url = try await supabase.signInWithGoogle()
            isLoading = false
            return url
        } catch {
            errorMessage = error.localizedDescription
            isLoading = false
            return nil
        }
    }
    
    func resetPassword(email: String) async {
        isLoading = true
        errorMessage = nil
        infoMessage = nil
        do {
            try await supabase.resetPassword(email: email)
            infoMessage = "Password reset email sent."
        } catch {
            errorMessage = error.localizedDescription
        }
        isLoading = false
    }
    
    func handleDeepLink(url: URL) async {
        print("DEBUG: handleDeepLink called with URL: \(url)")
        do {
            try await supabase.client.handle(url)
            print("DEBUG: supabase.client.handle(url) successful")
            
            // Retry checkSession a few times to ensure persistence catches up
            for i in 0..<3 {
                await checkSession()
                if session != nil {
                    print("DEBUG: Session found on attempt \(i+1)")
                    awaitingEmailConfirmation = false
                    return
                }
                try? await Task.sleep(nanoseconds: 500_000_000) // 0.5s delay
            }
            
            print("DEBUG: Session still nil after retries")
        } catch {
            print("Handle deep link error: \(error)")
            errorMessage = "Login failed: \(error.localizedDescription)"
        }
    }
}
