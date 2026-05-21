# SpendArc — Professional Personal Finance Tracker

[![Flutter Version](https://img.shields.io/badge/Flutter-3.41.9-blue.svg)](https://flutter.dev)
[![Dart Version](https://img.shields.io/badge/Dart-3.11.5-green.svg)](https://dart.dev)
[![Architecture](https://img.shields.io/badge/Architecture-Clean--Layered-orange.svg)](https://github.com)
[![Testing](https://img.shields.io/badge/Tests-7%20passed-brightgreen.svg)](https://github.com)

**SpendArc** is a highly polished, offline-first personal finance tracking application designed to showcase premium Flutter architecture, high-performance custom animations, and robust background synchronization. 

---

## 🛠️ Environment & SDK Setup

This project is built and optimized for the following SDK environment:
* **Flutter SDK:** `3.41.9` (Stable Channel)
* **Dart SDK:** `3.11.5`
* **Local Database:** ObjectBox (NoSQL High-Performance engine)
* **Target Platforms:** iOS & Android (with fully responsive grid adaptations for Tablet & Desktop)

---

## 📦 Architecture & Feature Breakdown

```mermaid
graph TD
    subgraph Presentation Layer
        UI[Widgets / Responsive Grid] -->|Dispatches Events| BLoC[TransactionBloc / SyncBloc]
        BLoC -->|Emits States| UI
    end
    subgraph Domain Layer
        BLoC -->|Executes| UC[Use Cases]
        UC -->|Contracts / Interfaces| Repo[TransactionRepository Interface]
    end
    subgraph Data Layer
        Repo -->|Implements| RepoImpl[TransactionRepositoryImpl]
        RepoImpl -->|Reads/Writes| LocalDS[LocalDataSource - ObjectBox]
        RepoImpl -->|Syncs| RemoteDS[RemoteDataSource - Mock JSON]
        RepoImpl -.->|Spawns Isolates| Worker[SyncIsolateWorker]
    end
```

### 🧱 Clean Architecture
* **Strict Layer Purity:** Independent `domain`, `data`, and `presentation` layers. Domain remains pure Dart, isolated from database engines and UI frameworks.
* **Dependency Injection:** Seamless service locator configurations using `@LazySingleton` and `@preResolve` with `get_it` and `injectable`.
* **Functional Error Handling:** Explicit functional programming paradigms using `Either<Failure, T>` from `fpdart` to make domain outcomes highly predictable.
* **UseCase Abstraction:** Unified `UseCase<Type, Params>` base classes to isolate business rules into dedicated single-responsibility files.

### 🎨 Premium Custom Animations
* **AnimatedArcMeter:** A gorgeous curved budget arc meter featuring custom spring-back physics (`Curves.easeOutBack`) to dynamically animate financial usage percentages.
* **Dual Cash Flow Line Chart from Scratch:** Built entirely with canvas `CustomPainter` API (no external chart libraries). Renders comparative green (Income) and red (Expense) Bezier curves with drawing clips, boundary-clamped dynamic labels in glassmorphic containers, left-axis value grids, and an ease-out drawing transition.
* **Spring-Swipe Dismissible Cards:** Smooth horizontal gestural swipe-to-delete cards with interactive spring bounce-back logic.
* **Pixel Particle Burst Engine:** Spawned at the exact RenderBox coordinate of the card on dismissal, exploding colored pixels into a short physical burst using gravity vectors.

### ⚡ BLoC State Management
* **Optimistic Local Cache Updates:** Instantly updates local memory list for frictionless UI responsiveness when adding or deleting transactions.
* **Robust Rollbacks:** Automatically rollback state and shows snackbar alerts if the persistent local database or mock network sync experiences a failure.
* **Inter-Bloc Communication:** Reactive stream-based connection between `TransactionBloc` and `SyncBloc` to control the top-right network cloud-sync status indicator.
* **Teardown Safety:** Rigorous subscription teardown in block disposal to guarantee zero memory leaks in background listener streams.

### ☁️ Offline-First & Sync Engines
* **Instant Load Cold Starts:** App starts up instantly using cached local ObjectBox datasets.
* **Isolate Background Synchronization:** Moves heavy outbox serialization and cache-remote data diff comparisons to background `compute` Isolates to guarantee buttery-smooth 60fps UI threads.
* **Outbox Persistent Queue:** Local modifications are saved into a database `PendingSyncAction` outbox queue, persisting local modifications until successfully synchronized.
* **Workmanager Periodic Syncing:** Enrolls native OS-scheduled background tasks with constraints (internet required) to trigger syncs every 15 minutes.

### 🧪 Automated Testing
* **7/7 Passing Tests:** Complete coverage of core systems, containing:
  - **5 Unit Tests:** Covering Domain UseCases, Repository caches/failures, and BLoC optimistic rollbacks.
  - **2 Widget Tests:** Verification of custom Canvas drawing vectors, clipping bounds, and layout dimensions inside custom painters.

---

## 🌟 Standout Bonus Achievements

* **Adaptive UI Grid Layout:** Adaptive layout breakpoints rendering tailored structures across Mobile, Tablet, and Desktop screens (incorporates responsive sidebar navigation and expanded graph panels).
* **Frosted Ambient Ambient Shaders:** Animating HSL orbits overlaid with frosted glass blur filters to simulate premium GLSL shaders.
* **Declarative Routing:** Clean navigation tables using GoRouter with state restorations, path parameters, and deep linking capabilities.

---

## 🛡️ Pro-Architectural Resiliences (Edge Cases Handled)

1. **Isolate Method Channel Safety:** Avoided common platform channel crashes in background isolates by resolving the platform-specific documents directory *on the main isolate* and injecting it as `customDocsDirPath` to background isolates.
2. **Double-Sync Concurrency Guard:** Prevented database sync-lag resurrections by enforcing an empty-outbox precondition before running background remote-local diff tasks, and filtering active deletions in local lookups.
3. **Optimized Custom Paint (`shouldRepaint`):** Implemented strict field comparisons inside custom painters to completely bypass repaint requests if input parameters have not changed.
4. **Safe Restructuring:** Fully refactored and relocated all data-services and presentation-navigation assets into clean, dedicated `lib/core/services` and `lib/core/navigation` paths for top-level modularity.

---

## 🚀 Getting Started

Follow these steps to clean, compile, and run the project:

### 1. Initialize ObjectBox & Code Generators
```bash
# Clean project
flutter clean

# Fetch dependencies
flutter pub get

# Generate Code (ObjectBox, Injectable, BLoC Generators)
flutter pub run build_runner build --delete-conflicting-outputs
```

### 2. Run Automated Verification Tests
```bash
flutter test
```

### 3. Build & Run Application
```bash
# Run application in debug mode
flutter run
```

---

## 📂 Project Directory Structure

```text
lib/
├── core/
│   ├── error/              # Failure hierarchy
│   ├── navigation/         # GoRouter declarative routing configurations
│   ├── services/           # Background Outbox Workers & Workmanager tasks
│   └── usecase/            # Generic Domain UseCase templates
├── data/
│   ├── models/             # Database Models (Transaction, Outbox Action)
│   ├── repositories/       # Core Repository implementations
│   └── sources/            # Local (ObjectBox) & Remote DataSources
├── domain/
│   ├── entities/           # Pure Domain entities
│   ├── repositories/       # Abstract Repository contracts
│   └── usecases/           # Domain business operations
├── presentation/
│   ├── blocs/              # TransactionBloc & SyncBloc controllers
│   ├── screens/            # Glassmorphic responsive screens
│   └── widgets/            # Custom Painters, Shaders & Particle Engines
└── main.dart               # App bootstrap & DI triggers
```
