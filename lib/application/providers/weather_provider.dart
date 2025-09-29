import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../domain/entities/weather.dart';
import '../../domain/use_cases/get_weather_use_case.dart';
import 'chat_provider.dart';

// Provide the use case from existing repository wiring
final getWeatherUseCaseProvider = Provider<GetWeatherUseCase>((ref) {
  final weatherRepo = ref.watch(weatherRepositoryProvider);
  return GetWeatherUseCase(weatherRepo);
});

final latestWeatherProvider = FutureProvider.family<Weather, String>((
  ref,
  city,
) async {
  final useCase = ref.watch(getWeatherUseCaseProvider);
  return useCase(city);
});
