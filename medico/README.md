# Medico AI — Medical Study Assistant

> An AI-powered Flutter mobile app for medical students and doctors that generates **interactive flowcharts** and **step-by-step schematics** from natural language medical queries.

---

## Table of Contents

- [Overview](#overview)
- [Features](#features)
- [Architecture](#architecture)
- [Tech Stack](#tech-stack)
- [Project Structure](#project-structure)
- [Screens & User Flows](#screens--user-flows)
- [Services](#services)
- [Data Models](#data-models)
- [Firebase Configuration](#firebase-configuration)
- [Getting Started](#getting-started)
- [Build & Run](#build--run)

---

## Overview

**Medico AI** is a Flutter application designed for MBBS students and medical professionals. Users ask medical questions in a chat interface and receive:

1. **Rich Markdown explanations** — structured with definitions, key points, treatment plans, and clinical examples.
2. **Visual flowcharts** — interactive, zoomable, and exportable medical flowcharts rendered via custom `CustomPaint` graphics.
3. **Step-by-step schematics** — sequential mechanism breakdowns with highlighted medical terms.

The app includes a **role-based access system** with admin approval, Firebase Authentication, and Cloud Firestore persistence.

---

## Features

| Feature | Description |
|---|---|
| 🤖 AI Chat | Conversational medical assistant powered by NVIDIA NIM (Moonshot Kimi K2) |
| 📊 Flowchart Generation | Auto-generated flowcharts from AI responses with BFS-based graph layout |
| 📝 Schematic View | Sequential step-by-step mechanism diagrams with keyword highlighting |
| 🔐 Auth System | Email/password registration with admin approval workflow |
| 👤 Admin Panel | Approve/reject pending users, view all registered users |
| 📤 Image Export | Export flowcharts as PNG images and share via system share sheet |
| 🔥 Firebase Backend | Auth + Firestore for user management and flowchart history |
| 🎨 Dark Theme UI | Premium dark interface with blue/green accent colors |

---

## Architecture

```
┌─────────────┐     ┌──────────────┐     ┌──────────────────────┐
│   Flutter    │────▶│   Services   │────▶│   External APIs      │
│   Screens    │     │   (Layer)    │     │                      │
│              │◀────│              │◀────│  • Firebase Auth     │
│  • Splash    │     │  • AuthSvc   │     │  • Cloud Firestore   │
│  • Login     │     │  • Firestore │     │  • NVIDIA NIM API    │
│  • Register  │     │  • AiService │     │    (Kimi K2 Model)   │
│  • Pending   │     │              │     │                      │
│  • Home/Chat │     └──────────────┘     └──────────────────────┘
│  • Flowchart │
│  • Schematic │
│  • Admin     │
└─────────────┘
```

**State Management:** [Provider](https://pub.dev/packages/provider)
- `AuthService` is a `ChangeNotifier` exposed via `ChangeNotifierProvider`
- `FirestoreService` is exposed via a plain `Provider`

---

## Tech Stack

| Layer | Technology |
|---|---|
| Framework | Flutter (Dart SDK ^3.11.0) |
| State Management | Provider 6.x |
| Authentication | Firebase Auth 6.x |
| Database | Cloud Firestore 6.x |
| AI Backend | NVIDIA NIM API (Moonshot Kimi K2 Instruct) |
| HTTP Client | `http` package |
| Markdown Rendering | `flutter_markdown` |
| Typography | Google Fonts (Roboto) |
| Image Export | `share_plus` + `path_provider` |

---

## Project Structure

```
medico/
├── lib/
│   ├── main.dart                          # App entry point, theme, provider setup
│   ├── firebase_options.dart              # Auto-generated Firebase config
│   ├── services/
│   │   ├── auth_service.dart              # Firebase Auth + user data management
│   │   ├── firestore_service.dart         # Firestore CRUD for users & flowcharts
│   │   └── ai_service.dart               # NVIDIA NIM API integration
│   └── screens/
│       ├── splash_screen.dart             # Animated splash → auth routing
│       ├── auth/
│       │   ├── login_screen.dart          # Email/password login
│       │   ├── register_screen.dart       # Registration with roll number
│       │   └── pending_screen.dart        # Waiting for admin approval
│       ├── home/
│       │   └── home_screen.dart           # Main AI chat interface
│       ├── flowchart/
│       │   └── flowchart_screen.dart      # Interactive flowchart viewer
│       ├── schematic/
│       │   └── schematic_screen.dart      # Step-by-step schematic viewer
│       └── admin/
│           └── admin_screen.dart          # User approval management
├── pubspec.yaml                           # Dependencies & metadata
├── firestore.rules                        # Firestore security rules
├── firestore.indexes.json                 # Firestore composite indexes
├── firebase.json                          # Firebase project config
└── test/
    └── widget_test.dart                   # Widget tests
```

---

## Screens & User Flows

### 1. Splash Screen (`splash_screen.dart`)

- Displays animated logo (scale + fade) for 2 seconds
- Routes based on auth state:
  - **Not logged in** → `LoginScreen`
  - **Logged in + approved** → `HomeScreen`
  - **Logged in + not approved** → `PendingScreen`

### 2. Login Screen (`login_screen.dart`)

- Email and password fields with validation
- Password visibility toggle
- On success: checks approval status and routes accordingly
- "Forgot password" link (placeholder)
- Navigation to `RegisterScreen`

### 3. Register Screen (`register_screen.dart`)

- Fields: Full Name *, Email *, MBBS Roll Number (optional), Password *
- Client-side validation (required fields, min 6-char password)
- On registration:
  - Creates Firebase Auth user
  - Creates Firestore user document with `approved: false`
  - Special case: `rziaur196@gmail.com` is auto-approved as admin
- Routes to `PendingScreen` (or `HomeScreen` for admin)

### 4. Pending Screen (`pending_screen.dart`)

- Informational screen shown while awaiting admin approval
- "Check Again" button polls Firestore for approval status
- "Log Out" button to return to Login

### 5. Home Screen / Chat (`home_screen.dart`)

The primary screen — an AI-powered chat interface:

- **Welcome message** with usage instructions
- **Message input** with send button
- **AI responses** rendered as Markdown with styled headings, bold, lists, code blocks
- **Typing indicator** with animated pulsing dots
- **Flowchart detection**: when the AI returns JSON with `"nodes"` and `"status": "ready"`, the app:
  - Shows action buttons: "📊 Flowchart" and "📝 Schematic"
  - Saves the flowchart data to Firestore under the user's document
- **Menu**: Clear Chat, Log Out

### 6. Flowchart Screen (`flowchart_screen.dart`)

Renders an interactive, zoomable flowchart using `CustomPaint`:

- **Graph layout**: BFS-based level assignment with centered positioning
- **Node types** with distinct rendering:
  | Type | Shape | Text Color |
  |---|---|---|
  | `start` | Rounded rectangle | Dark green (#2E7D32) |
  | `process` | Rounded rectangle | Blue (#1565C0) |
  | `decision` | Diamond | Deep orange (#E65100) |
  | `end` | Rounded rectangle | Red (#C62828) |
- **Edges**: Smart connection points (vertical/horizontal/L-shaped), arrowheads, labeled pills
- **White nodes** with dark gray borders on a gradient background
- **Export**: Captures `RepaintBoundary` at 3x pixel ratio → PNG → system share sheet
- **Disclaimer bar** at the bottom

### 7. Schematic Screen (`schematic_screen.dart`)

Renders a linear, step-by-step breakdown of a medical mechanism:

- **Color-coded steps**: Green (first), Blue (middle), Red (last)
- **Keyword highlighting**: ALL-CAPS terms and parenthesized text are auto-highlighted with bold + background color
- **Numbered circles** for each step
- **Arrow connectors** between steps
- **Disclaimer** info box at the bottom

### 8. Admin Screen (`admin_screen.dart`)

Two-tab admin panel:

- **Pending Tab**: Lists users with `approved: false`, with Approve/Reject action buttons
- **All Users Tab**: Lists all registered users with their approval status badges
- Real-time updates via Firestore `StreamBuilder`

---

## Services

### `AuthService` (`auth_service.dart`)

A `ChangeNotifier` managing Firebase Authentication:

| Method | Returns | Description |
|---|---|---|
| `signIn(email, password)` | `String?` (error or null) | Signs in with email/password |
| `register(name, email, rollNumber, password)` | `String?` (error or null) | Creates user + Firestore doc |
| `getUserData()` | `Map<String, dynamic>?` | Fetches current user's Firestore document |
| `isApproved()` | `bool` | Checks if user is approved |
| `isAdmin()` | `bool` | Checks if user has admin privileges |
| `signOut()` | `void` | Signs out and notifies listeners |

**Properties:**
- `currentUser` — the currently signed-in `User?`
- `isLoggedIn` — whether a user is signed in
- `authStateChanges` — a stream of auth state changes

### `FirestoreService` (`firestore_service.dart`)

Stateless service for Firestore operations:

| Method | Returns | Description |
|---|---|---|
| `getPendingUsers()` | `Stream<List<Map>>` | Streams users where `approved == false` |
| `getAllUsers()` | `Stream<List<Map>>` | Streams all user documents |
| `approveUser(uid)` | `void` | Sets `approved: true` on a user doc |
| `rejectUser(uid)` | `void` | Deletes the user's Firestore document |
| `saveFlowchart(userId, data)` | `void` | Saves flowchart to user's subcollection |
| `getFlowcharts(userId)` | `Stream<List<Map>>` | Streams user's saved flowcharts (newest first) |

### `AiService` (`ai_service.dart`)

Manages conversational AI interaction with NVIDIA NIM API:

| Method | Returns | Description |
|---|---|---|
| `sendMessage(userMessage)` | `Map<String, dynamic>` | Sends message, returns `{type, data/message}` |
| `clearHistory()` | `void` | Resets conversation context |

**Response types:**
- `{'type': 'text', 'message': '...'}` — regular markdown response
- `{'type': 'flowchart', 'data': {...}}` — parsed flowchart JSON
- `{'type': 'error', 'message': '...'}` — error description

**AI Configuration:**
- Model: `moonshotai/kimi-k2-instruct`
- Temperature: `0.4`
- Max tokens: `4096`
- System prompt instructs structured medical responses and JSON flowchart output

---

## Data Models

### Firestore: `users/{userId}`

```json
{
  "name": "Dr. John Doe",
  "email": "john@med.edu",
  "rollNumber": "MBBS-2024-0001",
  "approved": false,
  "isAdmin": false,
  "createdAt": "<server_timestamp>"
}
```

### Firestore: `users/{userId}/flowcharts/{flowchartId}`

```json
{
  "status": "ready",
  "title": "Pathogenesis of SLE",
  "disclaimer": "For educational purposes only.",
  "nodes": [
    { "id": "1", "type": "start", "text": "Start" },
    { "id": "2", "type": "process", "text": "Step 1" },
    { "id": "3", "type": "decision", "text": "Decision?" },
    { "id": "4", "type": "end", "text": "End" }
  ],
  "edges": [
    { "from": "1", "to": "2", "label": "" },
    { "from": "2", "to": "3", "label": "" },
    { "from": "3", "to": "4", "label": "Yes" }
  ],
  "schematic": [
    "Step 1: Genetic predisposition activates...",
    "Step 2: Autoantibodies form against..."
  ],
  "createdAt": "<server_timestamp>"
}
```

---

## Firebase Configuration

### Security Rules (`firestore.rules`)

```
users/{userId}:
  READ  → Authenticated user can read own doc; admins can read any
  WRITE → Only admins can update/delete user docs
  CREATE → Authenticated user can create their own doc

users/{userId}/flowcharts/{flowchartId}:
  READ + WRITE → Only the owning user (auth.uid == userId)
```

### Indexes (`firestore.indexes.json`)

Composite indexes are configured for:
- `users` collection filtered by `approved` field
- `flowcharts` subcollection ordered by `createdAt` descending

---

## Getting Started

### Prerequisites

- **Flutter SDK** ≥ 3.11.0
- **Dart SDK** ≥ 3.11.0
- **Firebase project** with Auth + Firestore enabled
- **Android Studio** or **VS Code** with Flutter extension

### Setup

1. **Clone the repository**
   ```bash
   git clone <repository-url>
   cd medico
   ```

2. **Install dependencies**
   ```bash
   flutter pub get
   ```

3. **Firebase setup**
   - The project is already configured with `firebase_options.dart`
   - If reconfiguring, run:
     ```bash
     flutterfire configure
     ```

4. **Deploy Firestore rules** (if needed)
   ```bash
   firebase deploy --only firestore:rules
   ```

---

## Build & Run

### Development

```bash
flutter run
```

### Production APK

```bash
flutter build apk --release
```

### Production App Bundle (Play Store)

```bash
flutter build appbundle --release
```

---

## Design System

### Color Palette

| Token | Hex | Usage |
|---|---|---|
| Background | `#0D1117` | Scaffold, app bar background |
| Surface | `#161B22` | Input bar, elevated surfaces |
| Card | `#1C2333` | Chat bubbles, cards, input fields |
| Primary | `#2196F3` | Buttons, links, accents |
| Secondary | `#00E676` | Success, register, approve |
| Error | `#EF5350` | Errors, reject, delete |
| Warning | `#FFA726` | Pending status |

### Typography

- Font: **Roboto** (via `fontFamily` in theme)
- Headings: Bold, 24–32px
- Body: 14–15px, 1.4–1.6 line height
- Markdown styled: blue bold, green list bullets, custom blockquotes

---

> **Disclaimer:** Medico AI is designed for educational purposes only. All medical information should be verified with healthcare professionals before clinical use.
