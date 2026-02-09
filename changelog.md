# Changelog

## v1.0.14

### Bug Fixes

- **Fixed slow screen time loading**: Screen time data now displays immediately when the app loads:
  - Replaced DeviceActivityReport for the main time header with a native `ScreenTimeHeaderView` that reads directly from cached data
  - Added `ScreenTimeCache` system that stores screen time data to shared UserDefaults (app group) whenever extension reports load
  - HomeView polls the cache every second and updates the display with smooth animation when new data arrives
  - Main screen time display shows immediately on app launch (from cache) instead of waiting for extension
  - Added animated skeleton loading states for app usage rows (`LoadingAppRow`) and app icons (`LoadingAppIcon`)
  - MiniAppStripView shows pulsing placeholder icons during loading
  - TotalActivityView shows skeleton loading rows instead of "No usage data available" while loading
  - The limit pill in the header now uses the actual `dailyLimitMinutes` from settings

## v1.0.13

### Improvements

- **Enhanced Usage Breakdown Popup**: Redesigned to match app's design language:
  - Purple-to-black gradient background matching HomeView
  - Today's Stats card with date, total time, and daily limit pill
  - Weekly overview bar chart (white = under limit, orange = over limit)
  - Clean card styling with subtle borders

- **New App Usage Row Design**: Each app now displays:
  - Large app icon on the left
  - App name with "Distracting" orange badge (for apps used 30+ minutes)
  - Pickup count with phone icon
  - Usage time with clock icon
  - Card-style background matching app theme

## v1.0.12

### Improvements

- **Real Circle Pace Data**: Home page Circle Pace section now shows:
  - Actual circle members from your circle
  - Your real screen time goal from settings
  - Circle streak from your circle's data
  - "Join a circle to see friends' pace" message when not in a circle
  - Dynamic limit display showing your actual daily limit setting

## v1.0.11

### Features

- **Circle Voting System**: Major new feature for democratic circle decisions:
  - All circle changes now go through a voting process
  - Proposal types: screen time bailout, rename circle, kick member
  - Members can vote to approve or reject proposals
  - Proposals are auto-resolved when majority votes are cast
  - Visual proposal cards show in the circle chat area
  - Circle Settings now creates proposals for name changes instead of direct edits
  - **New proposal button** (plus icon) to the left of the chat input bar with popup menu
  - Options: "Request More Time" and "Rename Circle"

### Database Migration Required

Create the `circle_proposals` table in Supabase:

```sql
CREATE TABLE circle_proposals (
    id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    circle_id UUID REFERENCES circles(id) ON DELETE CASCADE,
    user_id UUID REFERENCES auth.users(id) ON DELETE CASCADE,
    proposal_type TEXT NOT NULL,
    status TEXT NOT NULL DEFAULT 'pending',
    title TEXT NOT NULL,
    description TEXT,
    metadata JSONB,
    votes_for INTEGER NOT NULL DEFAULT 0,
    votes_against INTEGER NOT NULL DEFAULT 0,
    voted_by UUID[] NOT NULL DEFAULT '{}',
    created_at TIMESTAMPTZ DEFAULT NOW(),
    expires_at TIMESTAMPTZ
);

-- RLS Policies
ALTER TABLE circle_proposals ENABLE ROW LEVEL SECURITY;

CREATE POLICY "Members can view circle proposals"
ON circle_proposals FOR SELECT
USING (circle_id IN (
    SELECT circle_id FROM circle_members WHERE user_id = auth.uid()
));

CREATE POLICY "Members can create proposals"
ON circle_proposals FOR INSERT
WITH CHECK (circle_id IN (
    SELECT circle_id FROM circle_members WHERE user_id = auth.uid()
));

CREATE POLICY "Members can vote on proposals"
ON circle_proposals FOR UPDATE
USING (circle_id IN (
    SELECT circle_id FROM circle_members WHERE user_id = auth.uid()
));
```

## v1.0.10

### Features

- **Circle Settings**: Added a settings sheet accessible from the Circle page (gear icon in header):
  - View and edit circle name (admin only)
  - Copy invite code with one tap
  - View all members with their roles
  - Leave circle option with confirmation
  - Delete circle option for admins with confirmation

### Bug Fixes

- **Fixed App Group mismatch**: Changed `group.timeout` to `group.com.monsterstudio.timeout` in:
  - ActivityMonitorExtension.entitlements
  - ScreenTimeViewModel.swift
  - DeviceActivityMonitorExtension.swift

## v1.0.9

### Improvements

- **Redesigned Goals Page**: Complete visual overhaul for a cleaner, more elegant experience:
  - Removed cluttered "How it works" section
  - Removed unnecessary enable/disable toggle
  - Replaced heavy circular ring with clean, large typography time display
  - Consolidated controls into simple horizontal preset pills (30m, 1h, 1h 30m, 2h, 3h, 4h)
  - Removed plus/minus buttons - presets cover common use cases
  - Simplified app selection with cleaner button design
  - Removed excessive explanatory text
  - Better vertical spacing and visual hierarchy

## v1.0.8

### Improvements

- **Tab Bar Improvements**:
  - Reordered tabs: Home → Circle → Goals → Settings
  - Added haptic feedback (light impact) when switching tabs
  - Improved spacing and padding for better visual balance
  - Tab bar now sits properly at the bottom with safe area padding
  - Changed Settings icon to gearshape for better recognition
  - Smoother animations and better touch targets

## v1.0.7

### Features

- **New Goals Tab**: Added a dedicated "Goals" tab in the tab bar for setting up screen time limits and app blocking. Features include:
  - Visual circular time selector with animated progress ring
  - Quick preset buttons (30m, 1h, 2h)
  - Plus/minus buttons for fine-tuning
  - App & category selector for choosing what to block
  - "How it works" explainer section
- **4-Tab Navigation**: Tab bar now has Home, Goals, Circle, and Settings tabs

## v1.0.6

### Features

- **Screen Time section in Settings**: Added a new "SCREEN TIME" section in Settings with easy access to "Daily Limit & Blocked Apps" settings. Users can now set their goals and select which apps to block directly from Settings.

## v1.0.5

### Features

- **Redesigned Circle Join/Create Page**: Beautiful new card-based UI with animated glow effects. Users can choose between "Join a Circle" or "I Want to Create My Own" with separate sheets for each action.
- **Renamed "Group" to "Circle" everywhere**: Updated all references throughout the app including tab bar, home screen stats (Circle Streak, Circle Pace), and chat header.

## v1.0.4

### Features

- **Username Change**: Users can now tap their username in Settings to change it. Username changes are limited to once every 30 days. Shows a countdown when locked.

### Database Migration Required

Add this column to your `profiles` table in Supabase:
```sql
ALTER TABLE profiles ADD COLUMN username_changed_at TIMESTAMPTZ;
```

## v1.0.3

### Features

- **Navigation**: "Join or Create a Circle" button in Settings now navigates to the Group tab.
- **Refactoring**: Moved `Tab` enum to a dedicated model file for better accessibility.

## v1.0.2

### Bug Fixes

- **Enhanced Leave Circle with verification and debugging** - Added verification logic to `leaveCircle()` in `SupabaseManager.swift` that checks if the membership was actually deleted from the database. Supabase delete operations succeed silently even when 0 rows are affected (e.g., due to RLS policies blocking the delete). The function now:
  - Verifies membership exists before delete
  - Performs the delete operation
  - Verifies the membership no longer exists after delete
  - Throws a descriptive error if the membership still exists (indicating RLS policy issues)
  - Added comprehensive DEBUG logging throughout the leave flow

## v1.0.1

### Bug Fixes

- **Fixed Leave Circle button not working** - The `leaveCircle` function in `SupabaseManager.swift` was using `.match()` with a dictionary of UUIDs, which silently failed to delete the membership record. Changed to use chained `.eq()` calls (matching the pattern used by all other delete operations in the codebase). This caused users to appear to leave the circle locally, but when navigating to the Group tab, `loadData()` would reload the still-existing membership from the database.
