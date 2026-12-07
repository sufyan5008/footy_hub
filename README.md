# Footy Hub: Football Live Scores & Updates

![Flutter](https://img.shields.io/badge/Flutter-3.x-02569B?logo=flutter)
![Pattern](https://img.shields.io/badge/pattern-MVVM%20%2B%20Provider-blue)
![Platforms](https://img.shields.io/badge/platforms-Android%20%7C%20iOS-lightgrey)

A production football app that was published on Google Play and iOS. It shows live scores, fixtures by date, league standings and favourites, using real data from the API-Football (api-sports.io) REST API. It was monetised with AdMob and mediation.

## Features

- **Live matches** with real-time scores, refreshed from the API
- **Games by date:** browse fixtures for any day
- **Leagues:** all current leagues, league detail with standings and fixtures, and search
- **Favourites:** pin leagues, saved on the device
- **PSL section:** an embedded WebView for Pakistan Super League coverage
- **Light / dark theme**, remembered between launches
- **Lottie animations**, native splash screen
- **Monetisation:** banner, interstitial, native and app-open ads through Google AdMob, with **Meta Audience Network** and **AppLovin** mediation, plus `app-ads.txt` verification hosted on Firebase Hosting

## Architecture (MVVM)

```
lib/
├── main.dart
├── core/
│   ├── constants/api_constants.dart  # base URL + key from --dart-define
│   └── services/
│       ├── api_service.dart          # HTTP client for api-sports.io
│       └── ad_service.dart           # ad unit config + loading
└── view/
    ├── viewmodels/                   # ChangeNotifier view models (match, PSL, theme, navigation)
    ├── screens/                      # live, games, leagues, league detail, favourites, PSL, settings
    └── widgets/                      # app bar, search delegate, match details
```

Screens only observe view models through `provider`. All networking and ad logic stays in services.

## Run it

The app needs a free API key from [api-football.com](https://www.api-football.com/).

```bash
flutter pub get
flutter run --dart-define=API_SPORTS_KEY=your_key_here
```

> The public repo uses Google's official **test** ad IDs. The production ad IDs, signing keys and API key are kept out of source control.

## Author

**Sufyan Hashmi**, Senior Flutter & Android Developer · [LinkedIn](https://www.linkedin.com/in/sufyan-hashmi08/)
