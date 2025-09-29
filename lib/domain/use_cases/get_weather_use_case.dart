import '../entities/weather.dart';
import '../repositories/weather_repository.dart';

class GetWeatherUseCase {
  final WeatherRepository _repository;

  const GetWeatherUseCase(this._repository);

  Future<Weather> call(String cityName) {
    return _repository.getCurrentWeather(cityName);
  }
}
