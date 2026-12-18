# Kamrupa — Mobile App (Flutter)

> Native mobile client for **Kamrupa**, built with **Flutter** and connected to the [**Kamrupa FastAPI Backend**](https://github.com/Samarjitkashyp/kamrupa).

---

## Ecosystem

| Component | Stack | Repository |
| :--- | :--- | :--- |
| **Mobile App (Android / iOS)** | Flutter, Dart, Material 3, `video_player`, `fl_chart` | [`Samarjitkashyp/kamrupa-mobile-app`](https://github.com/Samarjitkashyp/kamrupa-mobile-app) *(this repo)* |
| **Backend API & Web App** | FastAPI, PostgreSQL, React, Vite, Tailwind | [`Samarjitkashyp/kamrupa`](https://github.com/Samarjitkashyp/kamrupa) |

All accounts, posts, reels, stories, reactions, messages, and communities sync in real time with the shared backend and web platform.

---

## Key Features

- **Onboarding & Auth:** 4-step registration with auto-generated unique usernames, persistent JWT sessions, and configurable server endpoint.
- **Navigation & Live Search:** Top bar with Drawer (cover-photo header), real-time debounced user search (`220ms`), notifications, messenger, and icon-only top tabs (**Home, Reels, Friends, Groups, Profile**).
- **Feed & Viewport Playback:** Lazy `ListView.builder` feed with automatic viewport-based video playback (auto-pauses and releases `MediaCodec` off-screen).
- **Reactions, Comments & Share:** Long-press floating emoji reaction tray with spring animation and haptic/sound feedback, Facebook-style Comments sheet with emoji picker & nested replies, and Share sheet with post preview.
- **Full-Screen Reels Viewer:** Edge-to-edge vertical `PageView`, double-tap heart burst, spinning audio disc, save/bookmark, and scrubbable progress bar.
- **Story Studio & 12h Viewer:** Text, Photo, and Video (auto-cropped to 30s) creation with pinch-to-zoom, rotate, drag & drop stickers/text, music search & FFmpeg merge, 12-hour expiry, and 3-dot Archive/Delete menu.
- **Communities, Profile & Analytics:** Facebook-style Profile & Edit Profile modal, 4-step Create Group wizard with Discussion/About/Members/Media tabs, Pages, Friend Requests, Messenger chat, Creator Analytics (`fl_chart`), and Settings & Privacy.

---

## Quick Start

### 1. Prerequisites

- Flutter SDK `3.24+` (Dart `3.10+`)
- Running instance of **[Kamrupa Backend](https://github.com/Samarjitkashyp/kamrupa)** (`uvicorn app.main:app --host 0.0.0.0 --port 8000`)

### 2. Install & Run

```bash
git clone https://github.com/Samarjitkashyp/kamrupa-mobile-app.git
cd kamrupa-mobile-app

flutter pub get
flutter run
```

### 3. Verify

```bash
flutter analyze
flutter test
```

### 4. Connecting on a Physical Device (Same Wi-Fi)

1. Start the backend bound to all interfaces:

   ```bash
   uvicorn app.main:app --host 0.0.0.0 --port 8000
   ```

2. In the mobile app, tap **Server** on the login screen (or **Drawer → Settings & privacy → Server Connection**) and enter your machine's LAN URL (e.g., `http://192.168.x.x:8000`).

---

## Project Structure

```text
lib/
├── core/
│   └── theme.dart                 # Design tokens & Assam-inspired palette
├── models/
│   └── models.dart                # Typed API data models
├── services/
│   └── api_client.dart            # JWT persistence, REST & multipart client
├── widgets/
│   ├── avatar.dart                # Cached avatar with initials fallback
│   ├── clean_video.dart           # Lazy video player with height constraints
│   └── post_card.dart             # Optimistic reactions, comments & share sheet
├── screens/
│   ├── auth_screen.dart           # Login & 4-step registration
│   ├── home_shell.dart            # Header, live AJAX search, drawer & top nav
│   ├── feed_screen.dart           # Feed, composer & viewport video manager
│   ├── reels_viewer_screen.dart   # Full-screen vertical Reels player
│   ├── stories_widgets.dart       # Story Studio, music picker & 12h viewer
│   ├── profile_screen.dart        # Profile & Facebook-style Edit Profile modal
│   ├── communities_screen.dart    # Groups (4-tab detail) & Pages
│   ├── friends_chat_screen.dart   # Friends, requests, chat & notifications
│   ├── dashboard_screen.dart      # Creator analytics charts
│   └── settings_screen.dart       # Facebook-style Settings & privacy
└── main.dart
```

---

## Backend & Web

For API documentation, database migrations, and the React web frontend, see **[kamrupa](https://github.com/Samarjitkashyp/kamrupa)**.
