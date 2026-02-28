# CLAUDE.md

This file provides guidance to Claude Code (claude.ai/code) when working with code in this repository.

## Build & Run

This is an Xcode-only iOS project (no SPM `Package.swift` or CocoaPods). Build and run through Xcode:

```bash
open timeout.xcodeproj
# Build: Cmd+B in Xcode, or:
xcodebuild -scheme timeout -sdk iphonesimulator -destination 'platform=iOS Simulator,name=iPhone 16' build
```

Tests exist in `timeoutTests/` and `timeoutUITests/` but are currently placeholder stubs.

## Architecture

**MVVM + Service Layer** with SwiftUI.

```
timeoutApp (@main entry)
  → SplashView (animated video intro)
  → RootView (auth guard)
      → ContentView (tab navigation: Home / Circle / Goals / Settings)
      → AuthView / OnboardingView (when logged out)
```

### Targets (5)

| Target | Purpose |
|--------|---------|
| **timeout** | Main iOS app |
| **ActivityMonitorExtension** | Real-time device activity monitoring |
| **UsageReport** | ExtensionKit-based screen time reports (widgets) |
| **ShieldConfiguration** | Custom UI for blocked apps |
| **ShieldAction** | Action handler when shield is tapped |

All extensions share data via **App Group**: `group.com.monsterstudio.timeout`

### Key Layers

- **ViewModels** (`ViewModels/`): `@MainActor`, `@StateObject`/`@Published`, injected via `.environmentObject()`. Three VMs: `AuthViewModel`, `GroupViewModel`, `ScreenTimeViewModel`
- **Services** (`Services/`): `SupabaseManager` is a singleton wrapping all Supabase operations (auth, CRUD, real-time subscriptions). `StreakManager` handles streak logic.
- **Models** (`Models/`): `Codable` + `Identifiable` structs mapping to Supabase tables (`profiles`, `circles`, `circle_members`, `circle_proposals`, `messages`, `bailout_requests`)

### Backend

Supabase (hosted) provides auth (email/password + Google OAuth), PostgreSQL database, and real-time subscriptions. The `SupabaseManager` singleton centralizes all API calls (~1100 LOC).

### Screen Time System

Uses Apple's `FamilyControls` / `DeviceActivity` / `ManagedSettings` frameworks. `ScreenTimeViewModel` stores selections to shared `UserDefaults` (app group) so extensions can read them. A `ScreenTimeCache` system writes usage data to shared UserDefaults for instant display on app launch.

### Circle (Group) System

"Circles" are friend groups with chat, streaks, and a proposal/voting system. Changes like renaming a circle or kicking a member go through `CircleProposal` with majority voting. `GroupViewModel` manages real-time message and proposal subscriptions.

## Conventions

- **Async/await** everywhere for backend calls; no completion handlers
- **@MainActor** on all ViewModels
- **Dark mode UI** with purple-to-black `LinearGradient` backgrounds (see `Theme.swift`)
- Tab order: Home → Circle → Goals → Settings
- "Group" was renamed to "Circle" in v1.0.5 — use "Circle" terminology
- Database dates use `ISO8601DateFormatter` for Supabase compatibility
- Extensive `DEBUG` print logging in ViewModels and SupabaseManager
- Supabase delete operations can silently succeed with 0 rows affected due to RLS — always verify deletes

## Database

SQL migration files at project root (`fix_column_types.sql`, `fix_fk_constraints.sql`, etc.) are run directly in the Supabase dashboard. `changelog.md` documents required migrations per version.
