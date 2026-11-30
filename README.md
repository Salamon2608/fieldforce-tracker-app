# 🚀 FieldForce Tracker (Employee Self-Service & Field Mobility App)

[![Flutter](https://img.shields.io/badge/Flutter-3.x-02569B?logo=flutter&logoColor=white)](https://flutter.dev)
[![Dart](https://img.shields.io/badge/Dart-3.x-0175C2?logo=dart&logoColor=white)](https://dart.dev)
[![Riverpod](https://img.shields.io/badge/State-Riverpod%202.6-blueviolet)](https://riverpod.dev)
[![OpenStreetMap](https://img.shields.io/badge/Map-FlutterMap%208.x-7EBC6F?logo=openstreetmap&logoColor=white)](https://www.openstreetmap.org)
[![License](https://img.shields.io/badge/License-Proprietary-red)](#)

**FieldForce Tracker** is an enterprise-grade multi-tenant mobile self-service and field workforce management client built with **Flutter & Dart**. 

It empowers field executives, sales teams, and remote staff with **real-time Swiggy/Uber-style GPS breadcrumb tracking**, **live selfie-verified geofenced attendance**, **task management**, **HR roster reporting**, and **helpdesk ticketing**, all seamlessly integrated into a centralized multi-tenant cloud backend.

---

## 🏛 System Architecture

The application adopts a **Clean Feature-First Architecture** with **Riverpod 2.6** for reactive state management, **Dio** with interceptors for multi-tenant network routing, and **OpenStreetMap (FlutterMap)** for real-time route visualization.

```mermaid
graph TD
    subgraph Presentation_Layer["Presentation Layer (Flutter UI)"]
        UI_Screens["Mobile Screens<br/>(Dashboard, Attendance, Live Tracking, Tasks, Helpdesk)"]
        UI_Controllers["Riverpod State Notifiers & Providers<br/>(AttendanceNotifier, TrackingController, TasksController)"]
        UI_Widgets["Custom UI Components<br/>(RouteMapView, PunchActionDialog, TaskDetailSheet)"]
    end

    subgraph Core_Layer["Core & Infrastructure Layer"]
        API_Client["ApiClient (Dio Singleton & Interceptors)"]
        Storage["SecureStorageService (FlutterSecureStorage)"]
        Location_Service["LocationService (Geolocator GPS)"]
    end

    subgraph Backend_Cloud["Multi-Tenant Backend Cloud (Flexiq SaaS)"]
        Central_Auth["Central Domain Auth (/api/central/mobile/login)"]
        Tenant_API["Tenant Workspace Base API (/api/v1)"]
        Admin_Web["Admin & Manager Live Fleet Web Portal"]
    end

    UI_Screens --> UI_Controllers
    UI_Controllers --> UI_Widgets
    UI_Controllers --> Core_Layer
    Core_Layer --> Backend_Cloud
    Tenant_API <--> Admin_Web
```

---

## 🔄 Live Tracking & Mobility Flow (Swiggy-Style)

```mermaid
sequenceDiagram
    autonumber
    actor Employee as Field Executive (Mobile)
    participant App as FieldForce App
    participant GPS as Device GPS (Geolocator)
    participant Server as Tenant Cloud API
    actor Admin as Manager (Web Portal)

    Employee->>App: Tap "Start Live Tracking" or Clock In
    loop Every 15-30 Seconds
        App->>GPS: Acquire current Lat, Lng, Speed, Accuracy
        GPS-->>App: Position (11.940218, 79.810391, 24.5 km/h)
        App->>Server: POST /api/v1/tracking/ping (coords, speed, battery, address)
        Server-->>App: 200 OK (ping_id, next_ping_interval)
        Server->>Admin: Live Stream to Fleet Map (Moving Pin, Speed, Dwell Halts)
    end
    Employee->>App: Open "Live Route Map"
    App->>Server: GET /api/v1/tracking/employees/{id}/timeline
    Server-->>App: Route Points, Dwell Stops, Encoded Polyline
    App-->>Employee: Render Interactive OpenStreetMap with Route Path
```

---

## 🌿 Git Branching Strategy & Workflow Diagram

The project adheres to **GitFlow** and **Semantic Versioning** (`vMAJOR.MINOR.PATCH`). All development is decoupled into atomic feature branches, validated via automated CI pipelines before merging into `develop`, and delivered to `main` as stable releases.

### Git Branching Graph (`gitGraph`)

```mermaid
gitGraph
    commit id: "init repo"
    commit id: "core dio & auth"
    branch develop
    checkout develop
    commit id: "riverpod setup"
    branch feature/selfie-attendance
    checkout feature/selfie-attendance
    commit id: "front-camera selfie"
    commit id: "geofence validator"
    checkout develop
    merge feature/selfie-attendance id: "PR #1 (attendance)"
    branch feature/live-gps-tracking
    checkout feature/live-gps-tracking
    commit id: "geolocator pings"
    commit id: "openstreetmap polyline"
    checkout develop
    merge feature/live-gps-tracking id: "PR #2 (tracking)"
    branch release/v1.0.0
    checkout release/v1.0.0
    commit id: "bump v1.0.0"
    checkout main
    merge release/v1.0.0 tag: "v1.0.0"
    checkout develop
    merge release/v1.0.0
```

### Git CI/CD & Delivery Lifecycle Flow

```mermaid
flowchart LR
    subgraph Feature_Dev["1. Feature Development"]
        F1["feature/selfie-attendance"]
        F2["feature/live-gps-tracking"]
        F3["feature/task-management"]
    end

    subgraph Integration["2. Integration & Review"]
        DEV["develop branch"]
        PR["Pull Request & Code Review"]
        CI["CI: flutter analyze + flutter test"]
    end

    subgraph Staging["3. Staging & Release"]
        REL["release/v1.0.0"]
        QA["QA Testing & Validation"]
    end

    subgraph Production["4. Production Deployment"]
        MAIN["main branch (Protected)"]
        TAG["v1.0.0 Release Tag"]
        STORE["Google Play / TestFlight Build"]
    end

    F1 & F2 & F3 --> PR
    PR --> CI
    CI --> DEV
    DEV --> REL
    REL --> QA
    QA --> MAIN
    MAIN --> TAG
    TAG --> STORE
    REL -. Back-merge changes .-> DEV
```

### Git Strategy Description & Branching Standards

| Branch Name | Base Branch | Merge Target | Description | Protection Level |
| :--- | :--- | :--- | :--- | :--- |
| **`main`** | — | — | **Production-ready code**. Every commit represents a stable release tagged with SemVer. | 🔒 Protected (Requires PR approval & passing CI) |
| **`develop`** | `main` | `main` | **Integration branch**. Aggregates completed features for sprint cycles and internal testing. | 🔒 Protected |
| **`feature/*`** | `develop` | `develop` | **Feature work**. Isolated branches for individual modules (e.g. `feature/selfie-attendance`). | 🔓 Developer branch |
| **`release/*`** | `develop` | `main` & `develop` | **Release preparation**. Version bumps, changelog generation, and final staging QA. | 🔒 Pre-release branch |
| **`hotfix/*`** | `main` | `main` & `develop` | **Critical production fixes**. Fast-tracked patches directly addressing production bugs. | 🔒 Immediate review |

#### 📝 Conventional Commit Guidelines
All commits in this repository strictly follow the [Conventional Commits](https://www.conventionalcommits.org/) standard:
- `feat:` A new end-user or mobility capability (e.g. `feat: add live camera selfie in attendance dialog`)
- `fix:` A bug fix in tracking, auth, or UI (e.g. `fix: prevent tracking timer leak on screen dispose`)
- `refactor:` Code refactoring without changing functionality (e.g. `refactor: extract location utility to core`)
- `test:` Adding or updating unit/widget tests (e.g. `test: add widget tests for punch action dialog`)
- `docs:` Updating architecture diagrams, README, or API docs (e.g. `docs: add git diagram and architecture`)
- `chore:` Dependency bumps, CI updates, or build configuration (e.g. `chore: bump flutter_map to 8.3.2`)

---

## ✨ Core Features

### 1. 🔑 Zero-Subdomain Universal Mobile Login
- **No Company Codes Required**: Employees never need to enter tenant names or subdomain prefixes.
- **Auto-Discovery in < 50ms**: Authenticates via central domain (`POST /api/central/mobile/login`) using 10-digit phone number or email.
- **Dynamic Routing**: Backend automatically detects company workspace (`brightupdigital.flexiq.work`), injects `X-Tenant` headers, and returns Sanctum Bearer tokens.

### 2. 📸 Live Selfie & Geofenced Mobile Attendance
- **Live Selfie Photo Verification**: Front camera capture with base64 encoding (`selfie_base64`) prevents buddy punching.
- **GPS Coordinates & Geofencing**: Real-time accuracy (`±10m`), distance from branch meters, and shift notes.
- **Manager Approval Workflow**: Automatic submission to manager review queue (`/attendance/approvals`) with approve/reject capabilities.

### 3. 🗺️ Real-Time GPS Route Breadcrumbs & Interactive Map
- **Swiggy-Style Live Tracking**: Streams location pings with speed (`km/h`), heading, battery percentage, and stationary halt detection.
- **Interactive OpenStreetMap**: Rendered using `flutter_map` (zero API key dependencies):
  - 🟢 **Start Pin**: Origin of shift/trip.
  - 🟠 **Stop Pins**: Client visits, delivery halts, and dwell times.
  - 🔵 **Live Pin**: Current real-time position.
  - **Route Polyline**: Full-day path connecting all waypoints.
- **Full Screen Map Mode**: Floating dashboard showing speed, distance traveled, battery, and address.

### 4. 📊 Attendance Roster & Analytical Reports
- **Daily Roster**: View team attendance for any target date (`GET /attendance?date=...`).
- **Monthly Analytics**: Target working days, actual present days, half days, festival holidays, late penalties, and average hours worked.
- **Quarterly Progression**: Q1–Q4 trends, cumulative hours, and employee-level breakdowns.

### 5. ✅ Tasks & Productivity Checklist
- **Task Pipeline**: Interactive status counters (`All`, `To Do`, `In Progress`, `Completed`) and priority filtering (`Urgent`, `High`, `Medium`, `Low`).
- **Checklist Subtasks**: Real-time checkbox toggling synced directly with `POST /tasks/{id}/subtasks/{subtaskId}/toggle`.
- **Task Detail Bottom Sheet**: Quick status updates, descriptions, project tags, and deadlines.

### 6. 🎧 Help & Support Desk
- Dedicated support ticketing system (`/help`) with category selection, ticket creation, priority flags, and threaded messaging.

---

## 🛠️ Tech Stack & Packages

| Category | Technology |
| :--- | :--- |
| **Framework** | Flutter 3.x (Dart 3.x) |
| **Architecture** | Feature-First Clean Architecture |
| **State Management** | Flutter Riverpod 2.6 |
| **Networking** | Dio 5.x with interceptors and token management |
| **Local Storage** | FlutterSecureStorage & SharedPreferences |
| **Mapping Engine** | `flutter_map: ^8.3.2` & `latlong2: ^0.10.1` (OpenStreetMap) |
| **Location & GPS** | `geolocator: ^14.1.2` |
| **Camera & Media** | `image_picker: ^1.1.2` (Front-facing selfie capture) |
| **Icons & Design** | `lucide_icons: ^0.257.0` & `google_fonts: ^8.2.1` |
| **Routing** | `go_router: ^17.5.0` |

---

## 📂 Project Structure

```text
lib/
├── core/
│   ├── api/             # Dio client, API endpoints, error interceptors
│   ├── storage/         # Secure storage service (Tokens, tenant headers)
│   ├── theme/           # AppColors, AppTheme (Dark & Light themes)
│   └── utils/           # LocationService, device helpers
├── features/
│   ├── auth/            # Universal mobile login, user session
│   ├── attendance/      # Clock in/out, selfie capture, roster, analytics
│   ├── tracking/        # Live GPS tracking, RouteMapView, FullScreenMapScreen
│   ├── tasks/           # My tasks, checklist subtasks, task detail sheet
│   ├── dashboard/       # Executive summary, today attendance card, metrics
│   ├── helpdesk/        # Ticket listing, category selection, support chat
│   ├── navigation/      # Dynamic permission-based navigation drawer
│   ├── payroll/         # Payslips, salary advance requests
│   └── profile/         # Employee profile, avatar, credentials
└── main.dart            # ProviderScope, GoRouter initialization
```

---

## 🚀 Getting Started

### Prerequisites
- [Flutter SDK](https://flutter.dev/docs/get-started/install) (version `>= 3.11.1`)
- Android Studio / VS Code with Flutter extension
- An active Android/iOS emulator or physical device

### Installation

1. **Clone the repository**:
   ```bash
   git clone https://github.com/Salamon2608/fieldforce-tracker-app.git
   cd fieldforce-tracker-app
   ```

2. **Install dependencies**:
   ```bash
   flutter pub get
   ```

3. **Run static analysis & tests**:
   ```bash
   flutter analyze
   flutter test
   ```

4. **Launch the application**:
   ```bash
   # Run on Chrome (Web)
   flutter run -d chrome

   # Run on connected Android device
   flutter run -d android
   ```

---

## 🛡️ License

This project is proprietary software developed for enterprise workforce tracking. All rights reserved.
