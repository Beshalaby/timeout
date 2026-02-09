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
    
    private let supabase = SupabaseManager.shared
    
    init() {
        Task {
            await checkSession()
        }
    }
    
    func checkSession() async {
        do {
            // Fetch session and user concurrently for faster loading
            async let sessionTask = supabase.getCurrentSession()
            async let userTask = supabase.getCurrentUser()
            
            let (session, user) = try await (sessionTask, userTask)
            self.session = session
            self.user = user
            
            if let user = self.user {
                await fetchProfile(userId: user.id)
            }
        } catch {
            print("Session check error: \(error)")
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
        do {
            _ = try await supabase.signUp(email: email, password: password)
            // After signup, we might need to wait for email confirmation unless autoconfirm is on.
            // If session is created properly:
            await checkSession()
            
            if let user = self.user {
                _ = try await supabase.getOrCreateProfile(userId: user.id, username: username)
                await fetchProfile(userId: user.id)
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
}
