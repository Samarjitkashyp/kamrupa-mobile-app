# Kamrupa Mobile App (Flutter)

The official **Flutter** mobile app for **Kamrupa** — an Assam-inspired social media platform connected to the [Kamrupa FastAPI Backend](https://github.com/Samarjitkashyp/kamrupa).

---

## Features

- **Authentication & 4-Step Onboarding:** Assam-themed login screen with dark gradient overlay, server URL configuration, and 4-step registration with auto-generated unique usernames.
- **Facebook-Style Header & Navigation:** Hamburger drawer (with user cover photo), `kamrupa` branding, real-time AJAX user search bar, notifications, messenger, and icon-only top navigation tabs (**Home, Reels, Friends, Groups, Profile**).
- **Feed, Reactions & Comments:** Viewport-based auto-play for visible videos, optimistic reactions with floating animated emoji tray, sound/haptic feedback, Facebook-style Comments sheet with emoji picker & nested replies, and Share sheet.
- **Instagram-Style Full Reels Viewer:** Vertical swipe `PageView`, full-bleed video, double-tap heart burst, spinning audio disc, bookmark/save, and scrubbable progress bar.
- **Story Studio & 12-Hour Story Viewer:** Text, Photo, and Video (auto-cropped to 30s) stories with pinch-to-zoom, rotate, drag & drop stickers/text, music search & FFmpeg audio merge, 12h expiry, and 3-dot Archive/Delete menu.
- **Profile, Groups, Pages, Friends, Chat & Analytics:** Facebook-style Profile & Edit Profile modal, 4-step Create Group wizard + Discussion/About/Members/Media tabs, Pages, Friend Requests, Messenger chat, Creator Analytics (`fl_chart`), and Settings & Privacy.

---

## Setup

1. Ensure the [Kamrupa Backend](https://github.com/Samarjitkashyp/kamrupa) is running on port `8000` (`uvicorn app.main:app --host 0.0.0.0 --port 8000`).
2. Install dependencies & run:
   ```bash
   flutter pub get
   flutter run
   ```
3. On a physical phone over Wi-Fi, tap **Server** on the login screen (or **Settings & privacy → Server Connection**) to point to your backend LAN IP (e.g. `http://192.168.0.237:8000`).
