import Foundation

/// Manages streak calculation and updates for both individual users and circles
class StreakManager {
    static let shared = StreakManager()
    
    private let supabase = SupabaseManager.shared
    private let defaults = UserDefaults.standard
    
    private let lastEvaluationKey = "lastStreakEvaluationDate"
    
    private init() {}
    
    // MARK: - Main Evaluation Entry Point
    
    /// Evaluates streaks if we haven't done so today
    /// Call this on app launch after user data is loaded
    func evaluateStreaksIfNeeded(userId: UUID, circleId: UUID?) async {
        guard shouldEvaluateToday() else {
            print("DEBUG: Streak already evaluated today, skipping")
            return
        }
        
        print("DEBUG: Evaluating streaks for user \(userId)")
        
        // Evaluate individual streak
        let newStreak = await evaluateIndividualStreak(userId: userId)
        print("DEBUG: Individual streak updated to \(newStreak)")
        
        // Evaluate circle streak if user is in a circle
        if let circleId = circleId {
            let circleStreak = await evaluateCircleStreak(circleId: circleId)
            print("DEBUG: Circle streak updated to \(circleStreak)")
        }
        
        // Mark today as evaluated
        markTodayAsEvaluated()
    }
    
    // MARK: - Individual Streak
    
    /// Evaluates and updates individual streak based on yesterday's usage
    /// Returns the new streak value
    @discardableResult
    func evaluateIndividualStreak(userId: UUID) async -> Int {
        do {
            let profile = try await supabase.getProfile(userId: userId)
            
            // Get yesterday's date
            let calendar = Calendar.current
            let today = calendar.startOfDay(for: Date())
            let yesterday = calendar.date(byAdding: .day, value: -1, to: today)!
            
            // Check if we already evaluated today
            if let lastDate = profile.lastStreakDate {
                let lastEvalDay = calendar.startOfDay(for: lastDate)
                if lastEvalDay >= today {
                    // Already evaluated today
                    return profile.currentStreak ?? 0
                }
            }
            
            // Get usage and limit
            let usageSeconds = profile.currentUsageSeconds ?? 0
            let limitMinutes = profile.dailyLimitMinutes ?? 120 // Default 2 hours
            
            // Check if yesterday was under limit
            let wasUnderLimit = wasUnderLimitYesterday(usageSeconds: usageSeconds, limitMinutes: limitMinutes)
            
            // Calculate new streak
            var newStreak: Int
            
            if let lastDate = profile.lastStreakDate {
                let lastEvalDay = calendar.startOfDay(for: lastDate)
                
                if lastEvalDay == yesterday && wasUnderLimit {
                    // Consecutive day, increment streak
                    newStreak = (profile.currentStreak ?? 0) + 1
                } else if wasUnderLimit {
                    // Gap in days or first time under limit, start fresh
                    newStreak = 1
                } else {
                    // Over limit, reset streak
                    newStreak = 0
                }
            } else {
                // First evaluation ever
                newStreak = wasUnderLimit ? 1 : 0
            }
            
            // Update profile with new streak
            try await supabase.updateUserStreak(userId: userId, streak: newStreak)
            
            return newStreak
        } catch {
            print("DEBUG: Error evaluating individual streak: \(error)")
            return 0
        }
    }
    
    // MARK: - Circle Streak
    
    /// Evaluates and updates circle streak
    /// Circle streak resets if ANY member goes over their limit
    /// Returns the new circle streak value
    @discardableResult
    func evaluateCircleStreak(circleId: UUID) async -> Int {
        do {
            // Get all members with their profiles
            let membersWithProfiles = try await supabase.getCircleMembersWithProfiles(circleId: circleId)
            
            // Check if ALL members were under their limit
            var allUnderLimit = true
            
            for (_, profile) in membersWithProfiles {
                let usageSeconds = profile.currentUsageSeconds ?? 0
                let limitMinutes = profile.dailyLimitMinutes ?? 120
                
                if !wasUnderLimitYesterday(usageSeconds: usageSeconds, limitMinutes: limitMinutes) {
                    allUnderLimit = false
                    print("DEBUG: Member \(profile.username ?? "unknown") was OVER limit")
                    break
                }
            }
            
            // Get current circle
            let circle = try await supabase.getCircleById(circleId: circleId)
            
            // Calculate new streak
            let currentStreak = circle.currentStreak
            let newStreak = allUnderLimit ? currentStreak + 1 : 0
            
            // Update circle streak
            _ = try await supabase.updateCircleStreak(circleId: circleId, streak: newStreak)
            
            return newStreak
        } catch {
            print("DEBUG: Error evaluating circle streak: \(error)")
            return 0
        }
    }
    
    // MARK: - Helpers
    
    /// Checks if user was under their daily limit
    func wasUnderLimitYesterday(usageSeconds: Int, limitMinutes: Int) -> Bool {
        let limitSeconds = limitMinutes * 60
        return usageSeconds < limitSeconds
    }
    
    /// Checks if we need to evaluate streaks today
    private func shouldEvaluateToday() -> Bool {
        guard let lastEvalDate = defaults.object(forKey: lastEvaluationKey) as? Date else {
            return true // Never evaluated
        }
        
        let calendar = Calendar.current
        let today = calendar.startOfDay(for: Date())
        let lastEvalDay = calendar.startOfDay(for: lastEvalDate)
        
        return lastEvalDay < today
    }
    
    /// Marks today as the last evaluation date
    private func markTodayAsEvaluated() {
        defaults.set(Date(), forKey: lastEvaluationKey)
    }
    
    /// Force reset evaluation flag (for testing)
    func resetEvaluationFlag() {
        defaults.removeObject(forKey: lastEvaluationKey)
    }
}
