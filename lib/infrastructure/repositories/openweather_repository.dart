import 'package:dio/dio.dart';
import 'package:flutter_dotenv/flutter_dotenv.dart';
import '../../domain/entities/weather.dart';
import '../../domain/repositories/weather_repository.dart';

class OpenWeatherRepository implements WeatherRepository {
  final Dio _dio;
  static const String _baseUrl = 'https://api.openweathermap.org/data/2.5';

  OpenWeatherRepository(this._dio);

  @override
  Future<Weather> getCurrentWeather(String cityName) async {
    // Use fallback if dotenv isn't initialized (e.g., missing .env)
    final apiKey =
        dotenv.isInitialized
            ? (dotenv.env['OPENWEATHER_API_KEY'] ?? 'demo_key')
            : 'demo_key';

    try {
      final response = await _dio.get(
        '$_baseUrl/weather',
        queryParameters: {'q': cityName, 'appid': apiKey, 'units': 'metric'},
      );

      return Weather.fromJson(response.data);
    } on DioException catch (e) {
      if (e.response?.statusCode == 404) {
        throw Exception('City "$cityName" not found');
      } else if (e.response?.statusCode == 401) {
        throw Exception('Invalid API key');
      } else {
        throw Exception('Failed to fetch weather: ${e.message}');
      }
    } catch (e) {
      throw Exception('Unexpected error: $e');
    }
  }
}
