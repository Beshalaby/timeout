import Foundation
import Combine

struct Profile: Codable, Identifiable {
    let id: UUID
    let username: String?
    let avatarUrl: String?
    let currentMood: String
    let updatedAt: Date
    let usernameChangedAt: Date?
    let currentUsageSeconds: Int?
    let dailyLimitMinutes: Int?
    let currentStreak: Int?
    let lastStreakDate: Date?
    
    enum CodingKeys: String, CodingKey {
        case id
        case username
        case avatarUrl = "avatar_url"
        case currentMood = "current_mood"
        case updatedAt = "updated_at"
        case usernameChangedAt = "username_changed_at"
        case currentUsageSeconds = "current_usage_seconds"
        case dailyLimitMinutes = "daily_limit_minutes"
        case currentStreak = "current_streak"
        case lastStreakDate = "last_streak_date"
    }
    
    /// Returns true if the user can change their username (30 days have passed or never changed)
    var canChangeUsername: Bool {
        guard let lastChanged = usernameChangedAt else { return true }
        let daysSinceChange = Calendar.current.dateComponents([.day], from: lastChanged, to: Date()).day ?? 0
        return daysSinceChange >= 30
    }
    
    /// Returns the number of days until the user can change their username again
    var daysUntilUsernameChange: Int {
        guard let lastChanged = usernameChangedAt else { return 0 }
        let daysSinceChange = Calendar.current.dateComponents([.day], from: lastChanged, to: Date()).day ?? 0
        return max(0, 30 - daysSinceChange)
    }
}
