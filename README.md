बाल खोप ट्र्याकर (Child Vaccine Tracker)
Automated Child Vaccination Tracker System — Phase 1 (Complete)
Flutter + Firebase mobile app that digitizes Nepal's National Immunization Programme schedule. Parents register, add their child, get an auto-generated vaccine schedule, receive 7-day/3-day/same-day reminders, mark doses as taken, give optional side-effect feedback, and find nearby health posts on a map. Admins get a dashboard, health center management, and reports.
This is Phase 1 — fully working end to end: real Firebase Auth, real Firestore database, offline support via Hive, proper form validation, and a responsive UI that adapts to phones and tablets.

1. What's included
Feature	Status	Where
Register / Login (phone number + password)	✅ Real Firebase Auth	screens/auth/
Role selection (Parent vs Admin) with logo	✅ Complete	screens/auth/role_select_screen.dart
Add child (name, UID, DOB, gender, contact, address)	✅ Firestore + Hive	screens/parent/child/add_child_screen.dart
Auto-generated vaccine schedule from DOB	✅ Complete	core/utils/schedule_calculator.dart
National vaccine schedule (from government poster)	✅ Hardcoded, all 8 doses	core/constants/vaccine_schedule_data.dart
7-day / 3-day / same-day reminder notifications	✅ Complete (in-app)	screens/parent/notifications/
Dose recalculation based on actual taken date	✅ Complete	schedule_calculator.dart → recalculateFollowingDoses()
Mark vaccine as taken (tick to confirm)	✅ Firestore + Hive	schedule_tab.dart, notifications_screen.dart
Optional feedback / side-effect form (saves to Firestore)	✅ Complete	screens/parent/feedback/feedback_screen.dart
Offline mode (Hive) — app works with no internet	✅ Complete	core/utils/hive_service.dart
Form validation (phone format, password match, name format)	✅ Complete	core/utils/validation_helper.dart
Nepali UI labels + English data entry placeholders	✅ Complete	core/constants/app_strings.dart
Responsive UI (phones + tablets, auto-scaling)	✅ Complete	core/utils/responsive.dart
Map for nearby health posts	✅ UI complete (needs free API key)	screens/parent/map/map_tab.dart
Admin dashboard (stats: children, vaccinations, pending)	✅ Complete	screens/admin/home/admin_home_screen.dart
Admin: manage health centers	✅ Complete (local list, see note below)	screens/admin/centers/
Admin: view all children's progress	✅ Complete	screens/admin/reports/

Not in Phase 1 (suggested as "future work" in your defense)
    • Push notifications when the app is fully closed (needs Cloud Functions — see FIREBASE_SETUP_GUIDE.md)
    • Real SMS gateway (Sparrow SMS / Twilio)
    • Missed-vaccine tracking dashboard, parent/health-worker user management, vaccine inventory (Phase 2 ideas)
    • Admin's "Manage Centers" currently edits a local in-memory list, not Firestore yet

2. How registration & login actually work
Firebase Auth requires an email-shaped string internally. Since you wanted phone number as the login ID with no OTP, the app quietly converts the phone number into something like 9841234567@childvaccine.app behind the scenes — the user only ever sees/types their phone number. This is in login_screen.dart and register_screen.dart, clearly commented.

3. Offline mode (Hive) — how it works
    1. App opens → tries Firestore first.
    2. If internet works: loads from Firestore, also saves a copy into Hive (local database on the phone).
    3. If internet is down: loads from Hive instead, so the parent still sees their children and schedule.
    4. Adding a child or marking a dose taken while offline still saves to Hive immediately. If the Firestore write fails (no internet), it's marked "pending sync".
    5. Next time syncPendingDoses() runs (call it on app resume, or wire a connectivity listener later), pending changes get pushed to Firestore automatically.
This means the app never crashes from lack of internet — it just quietly works from local cache and catches up later.

4. Form validation rules
All centralized in core/utils/validation_helper.dart:
    • Phone number: must be exactly 10 digits
    • Password: minimum 6 characters
    • Confirm Password: must exactly match the password field
    • Name: minimum 2 characters, letters/spaces/hyphens only
    • Child UID: optional, but if filled must be alphanumeric (3+ chars)
    • Address: minimum 3 characters
Change any rule by editing the matching function in that one file — no need to touch the screens.

5. Project structure
childvaccine_project/
├── android/                              # Android platform files (manifest, etc.)
├── lib/
│   ├── main.dart                         # App entry: Hive init -> Firebase init -> runApp
│   ├── core/
│   │   ├── constants/
│   │   │   ├── app_strings.dart              # All Nepali UI labels, centralized
│   │   │   └── vaccine_schedule_data.dart    # National schedule (from government poster)
│   │   ├── theme/
│   │   │   ├── app_colors.dart               # Color palette
│   │   │   ├── app_text_styles.dart          # Responsive font styles (Nepali + English)
│   │   │   └── app_theme.dart                # Flutter ThemeData, rebuilt per screen size
│   │   ├── utils/
│   │   │   ├── app_state.dart                # Auth + Firestore + Hive offline-first logic
│   │   │   ├── hive_service.dart             # Local offline database wrapper
│   │   │   ├── validation_helper.dart        # All form validation rules
│   │   │   ├── schedule_calculator.dart      # Auto-scheduling + recalculation logic
│   │   │   └── responsive.dart               # Screen-size-aware scaling helper
│   │   └── widgets/                      # Shared buttons, chips, cards, gaps, responsive wrapper
│   ├── models/
│   │   ├── child_model.dart                  # Child profile + Firestore/Hive conversion
│   │   └── vaccine_record_model.dart         # One dose record + status logic
│   └── screens/
│       ├── splash/                       # App logo splash screen
│       ├── auth/                         # Role select, Login, Register
│       ├── parent/
│       │   ├── home/                     # Bottom-nav shell + dashboard
│       │   ├── child/                    # Add child form
│       │   ├── schedule/                 # Full vaccine schedule list
│       │   ├── notifications/            # 7-day/3-day/same-day reminders
│       │   ├── feedback/                 # Optional side-effect form (saves to Firestore)
│       │   ├── map/                      # Google Maps nearby health posts
│       │   └── profile/                  # Profile + logout
│       └── admin/
│           ├── home/                     # Admin dashboard stats
│           ├── centers/                  # Manage health centers
│           └── reports/                  # View all children's progress
├── pubspec.yaml
├── FIREBASE_SETUP_GUIDE.md               # Step-by-step Firebase console setup
└── README.md (this file)

6. How to run this project
Do this first: Follow FIREBASE_SETUP_GUIDE.md to create your Firebase project and download google-services.json into android/app/. The app will crash on launch without this file.
Then:
flutter pub get
flutter run
Register a test parent account in the app, add a child, and open your Firebase console → Firestore Database to watch the children and users collections fill in with real data.
To test offline mode: turn on airplane mode on your device/emulator, then try adding a child or marking a dose taken — it still works, saved to Hive locally.

7. Enabling the Map screen (optional)
The Map tab uses google_maps_flutter, which needs a free Google Maps API key:
    1. Go to https://console.cloud.google.com/ → create a project (or use existing)
    2. Enable "Maps SDK for Android"
    3. Create an API key under "Credentials"
    4. Open android/app/src/main/AndroidManifest.xml and replace YOUR_GOOGLE_MAPS_API_KEY_HERE with your real key
    5. Re-run flutter run
Without this key, every screen except the map tiles still works fully — the health post list below the map still renders.

8. How "auto-scheduling" works (for defense Q&A)
    1. AddChildScreen collects the child's Date of Birth.
    2. AppState.addChild() calls ScheduleCalculator.generateScheduleFromDOB(), which loops through the 8 doses in vaccine_schedule_data.dart and calculates dueDate = DOB + ageInDays for each one.
    3. The Schedule tab colors each dose by how close today is to that dueDate (green = done, yellow = due soon ≤3 days, red = overdue, blue = upcoming) — logic lives in vaccine_record_model.dart's status getter.
    4. The Notifications tab uses ScheduleCalculator.getReminderTypeForToday() to check: is today exactly 7 days before due? 3 days before? Or the due date itself?
    5. When a parent taps confirm taken, AppState.markDoseTaken() stores the actual date AND calls recalculateFollowingDoses(), shifting every later, not-yet-taken dose by the same number of days the parent was early/late — keeping the medically required spacing between future doses intact.

9. Code comments
Comments throughout the code are written in Roman Nepali (Nepali words written in English letters) in a casual, explain-to-a-friend style — e.g. // yo function le user lai login garaucha. This was a deliberate choice so the comments read naturally to a Nepali-speaking developer while still using standard English code syntax.
