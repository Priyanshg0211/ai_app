## AI Chat Assistant (R2)

Minimal but solid Flutter app demonstrating a conversational AI with two switchable personalities, streaming responses, and a tool-call to fetch current weather from OpenWeatherMap. Built with clean architecture and Riverpod.

### Features
- Two personalities: `Arman` (professional, analytical) and `Mira` (creative, empathetic)
- Streaming chat bubbles (user vs assistant)
- Tool-calling: detects weather queries and fetches from OpenWeather Current Weather API
- Per-personality conversation state and clear-chat
- `.env` API key management via `flutter_dotenv`

### Architecture
```
lib/
  domain/               # Entities, repositories, use cases
  application/          # Providers, state notifiers (Riverpod)
  infrastructure/       # External services (Dio/OpenWeather, mock LLM)
  presentation/         # UI (screens, widgets, theme)
```

Key files:
- `domain/entities/`: `message.dart`, `personality.dart`, `weather.dart`
- `domain/repositories/`: `weather_repository.dart`
- `domain/use_cases/`: `get_weather_use_case.dart`
- `infrastructure/repositories/`: `openweather_repository.dart` (Dio client + error handling)
- `infrastructure/services/`: `mock_llm_service.dart` (streaming + tool-calling)
- `application/providers/`: `chat_provider.dart`, `personality_provider.dart`, `weather_provider.dart`
- `presentation/screens/`: `chat_screen.dart`
- `presentation/widgets/`: `chat_input.dart`, `message_bubble.dart`, `personality_selector.dart`
- `presentation/theme/`: `app_theme.dart`
- `main.dart`: app bootstrap and `.env` load

### Requirements
- Flutter (stable)
- Riverpod (`flutter_riverpod`)
- Dio
- flutter_dotenv

### Setup
1) Install deps
```bash
flutter pub get
```

2) Create `.env` in the project root and add your OpenWeather API key:
```bash
OPENWEATHER_API_KEY=YOUR_REAL_KEY
```

3) Ensure the asset is declared (already in `pubspec.yaml`):
```yaml
flutter:
  assets:
    - .env
```

4) Run
```bash
flutter clean
flutter run
```

### Usage
- Pick `Arman` or `Mira` from the top selector
- Type messages; responses stream chunk-by-chunk
- Ask weather, e.g. "What is the weather in Mumbai?"
- Clear chat via the AppBar action

### Weather API Notes
- Keys may take up to ~2 hours to activate after creation
- Use the API Key (App ID), not the v4 access token
- Remove IP/domain restrictions while testing
- If you see `Invalid API key`, first validate with curl:
```bash
curl 'https://api.openweathermap.org/data/2.5/weather?q=Mumbai&appid=YOUR_KEY&units=metric'
```

### Testing/Extending
- Swap `MockLLMService` with a real LLM provider by implementing a compatible service and wiring it in `chat_provider.dart`
- Add more tools by creating new repositories/use cases and dispatching from the LLM service

### License
MIT

# ai_chat_app

A new Flutter project.

## Getting Started

This project is a starting point for a Flutter application.


For help getting started with Flutter development, view the
[online documentation](https://docs.flutter.dev/), which offers tutorials,
samples, guidance on mobile development, and a full API reference.
