# challenge_tech_interview

GNews Reader is a Flutter mobile app that fetches and displays news articles from the GNews API.

## Setup

1. Get a GNews API key from https://gnews.io.
2. Install dependencies:

   ```bash
   flutter pub get
   ```

3. Run the app with your key:

   ```bash
   flutter run --dart-define=GNEWS_API_KEY=YOUR_API_KEY
   ```

   You can also paste the key directly in the app and it will be saved locally on the device.

## Features

- Provider-based state management
- Search by keyword, title, and author
- Adjustable article count
- Pull to refresh
- Dark mode support
- Cached last successful fetch
