import 'dart:async';
import 'dart:math';
import '../../domain/entities/personality.dart';
import '../../application/services/llm_service.dart';
import '../../domain/entities/weather.dart';
import '../../domain/repositories/weather_repository.dart';

class MockLLMService implements LLMService {
  final WeatherRepository _weatherRepository;
  final Random _random = Random();

  MockLLMService(this._weatherRepository);

  Stream<String> generateResponse(
    String userMessage,
    Personality personality,
  ) async* {
    final weatherCity = _extractWeatherQuery(userMessage);

    if (weatherCity != null) {
      yield* _handleWeatherQuery(weatherCity, personality, userMessage);
      return;
    }

    final response = _generatePersonalityResponse(userMessage, personality);

    final words = response.split(' ');
    for (int i = 0; i < words.length; i++) {
      await Future.delayed(const Duration(milliseconds: 80));
      yield i == 0 ? words[i] : ' ${words[i]}';
    }
  }

  String? _extractWeatherQuery(String message) {
    final lowerMessage = message.toLowerCase().trim();

    final weatherPatterns = [
      RegExp(r'what.{0,10}weather.{0,10}in\s+(\w+)', caseSensitive: false),
      RegExp(r'weather\s+in\s+(\w+)', caseSensitive: false),
      RegExp(r'weather\s+for\s+(\w+)', caseSensitive: false),
      RegExp(r'temperature\s+in\s+(\w+)', caseSensitive: false),
      RegExp(r'temperature\s+for\s+(\w+)', caseSensitive: false),
      RegExp(r'how.{0,10}weather.{0,10}in\s+(\w+)', caseSensitive: false),
      RegExp(r'tell\s+me.{0,20}weather.{0,10}in\s+(\w+)', caseSensitive: false),
    ];

    for (final pattern in weatherPatterns) {
      final match = pattern.firstMatch(lowerMessage);
      if (match != null && match.groupCount >= 1) {
        final city = match.group(1)?.trim();
        if (city != null && city.isNotEmpty) {
          // Capitalize first letter
          return city[0].toUpperCase() + city.substring(1);
        }
      }
    }

    return null;
  }

  Stream<String> _handleWeatherQuery(
    String cityName,
    Personality personality,
    String originalMessage,
  ) async* {
    yield 'Checking the weather for $cityName...';

    await Future.delayed(const Duration(milliseconds: 800));

    try {
      final weather = await _weatherRepository.getCurrentWeather(cityName);

      final response = _formatWeatherResponse(weather, personality);
      final words = response.split(' ');

      for (int i = 0; i < words.length; i++) {
        await Future.delayed(const Duration(milliseconds: 60));
        yield ' ${words[i]}';
      }
    } catch (e) {
      yield ' I couldn\'t get the weather right now. ${e.toString()}';
    }
  }

  String _formatWeatherResponse(Weather weather, Personality personality) {
    final header = 'Weather in ${weather.cityName}:';
    final lines = [
      'Temperature: ${weather.temperature.round()}°C',
      'Conditions: ${weather.description}',
      'Humidity: ${weather.humidity}%',
      'Wind: ${weather.windSpeed.toStringAsFixed(1)} m/s',
    ];
    final note =
        personality.id == 'arman'
            ? _getArmanWeatherAdvice(weather)
            : _getMiraWeatherComment(weather);
    return '\n$header\n\n${lines.join('\n')}\n\n$note';
  }

  String _getArmanWeatherAdvice(Weather weather) {
    if (weather.temperature > 30) {
      return 'Analysis: High temperature conditions. I recommend staying hydrated and utilizing air conditioning if available.';
    } else if (weather.temperature < 10) {
      return 'Analysis: Cold weather conditions. Appropriate layered clothing would be advisable for outdoor activities.';
    } else if (weather.description.contains('rain')) {
      return 'Analysis: Precipitation expected. Consider carrying rain protection if you plan to go outside.';
    } else {
      return 'Analysis: Weather conditions appear suitable for most outdoor activities.';
    }
  }

  String _getMiraWeatherComment(Weather weather) {
    if (weather.description.contains('rain'))
      return 'Carry an umbrella if you go out.';
    if (weather.description.contains('sun') ||
        weather.description.contains('clear'))
      return 'Nice day to be outside.';
    if (weather.description.contains('cloud')) return 'Mild and cloudy.';
    if (weather.temperature > 30) return 'Hot conditions—stay hydrated.';
    if (weather.temperature < 10) return 'Cold—dress warmly.';
    return 'Overall conditions look fine.';
  }

  String _generatePersonalityResponse(String message, Personality personality) {
    // Keep a tiny bit of variety to feel natural without adding complexity
    final variantsArman = [
      'I understand. Let me summarize briefly and keep things practical.',
      'Understood. I\'ll keep it concise and actionable.',
    ];
    final variantsMira = [
      'Got it. Let\'s keep this simple and helpful.',
      'Alright. I\'ll keep this clear and to the point.',
    ];
    final choices = personality.id == 'arman' ? variantsArman : variantsMira;
    return choices[_random.nextInt(choices.length)];
  }
}
