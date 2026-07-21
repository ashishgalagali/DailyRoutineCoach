# Daily Routine Coach

Daily Routine Coach is a personal iPhone app for planning a day as a routine timeline, sending pre-routine reminders, asking for completion confirmation, and showing daily/weekly/monthly consistency stats.

## Current Product Direction

- Style: Minimal and calming
- Routine model: Calendar-like daily routine timeline
- Motivation tone: Coach-like and disciplined
- Data/privacy: Local first, designed to grow into iCloud sync later
- Deployment: Personal app now, with a structure that can grow into a shared app later

## Features

- Create and edit time-based routines
- See today's plan as a vertical timeline
- Schedule pre-alert notifications before routines begin
- Schedule confirmation notifications after routines end
- Confirm routines as Done, Not Done, or Delayed from notifications or inside the app
- View weekly and monthly statistics
- Capture a nightly reflection
- Show an end-of-day summary and next-day motivation
- Recover from incompatible local SwiftData stores during development

## Architecture

- SwiftUI app targeting iOS 17+
- SwiftData for on-device persistence
- UserNotifications for reminders
- Lightweight services for coaching, statistics, and notifications

## Main screens

- Today: Daily progress and quick routine actions
- Stats: Weekly and monthly summaries
- Routines: Create and edit routines
- Reflection: Night summary and motivation

## Build And Run

Open `DailyRoutineCoach/DailyRoutineCoach.xcodeproj` in Xcode, choose your development team, and run on an iPhone or simulator.

For personal iPhone use with a free Apple developer account, the development provisioning profile may expire after several days. For a more reliable daily-driver install, use a paid Apple Developer Program account and deploy through Xcode or TestFlight.
