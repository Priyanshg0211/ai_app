import 'dart:async';
import 'dart:convert';
import 'package:dio/dio.dart';
import 'package:flutter/foundation.dart';
import '../../domain/entities/personality.dart';
import '../../application/services/llm_service.dart';
import '../../domain/repositories/weather_repository.dart';


class GeminiLLMService implements LLMService {
  final Dio _dio;
  final WeatherRepository _weatherRepository;
  final String _apiKey;
  
  static const String _baseUrl = 'https://generativelanguage.googleapis.com/v1beta';
  static const String _model = 'gemini-2.0-flash-exp'; 
  
  GeminiLLMService({
    required Dio dio,
    required WeatherRepository weatherRepository,
    required String apiKey,
  })  : _dio = dio,
        _weatherRepository = weatherRepository,
        _apiKey = apiKey;

  @override
  Stream<String> generateResponse(
    String userMessage,
    Personality personality,
  ) async* {
    try {
      final requestBody = {
        'contents': [
          {
            'role': 'user',
            'parts': [
              {'text': userMessage}
            ]
          }
        ],
        'systemInstruction': {
          'parts': [
            {'text': personality.systemPrompt}
          ]
        },
        'tools': [
          {
            'functionDeclarations': [
              {
                'name': 'get_current_weather',
                'description': 
                    'Get the current weather for a given city. Call this when the user asks about weather, temperature, or weather conditions in any location.',
                'parameters': {
                  'type': 'object',
                  'properties': {
                    'city': {
                      'type': 'string',
                      'description': 'The city name, e.g., London, Mumbai, Tokyo, New York',
                    },
                  },
                  'required': ['city'],
                },
              }
            ]
          }
        ],
        'generationConfig': {
          'temperature': 0.7,
          'topP': 0.95,
          'topK': 40,
        },
      };

      debugPrint('Sending request to Gemini API...');

      final response = await _dio.post(
        '$_baseUrl/models/$_model:streamGenerateContent?alt=sse',
        data: requestBody,
        options: Options(
          headers: {
            'Content-Type': 'application/json',
            'x-goog-api-key': _apiKey,
          },
          responseType: ResponseType.stream,
        ),
      );

      debugPrint('Got response from Gemini, processing stream...');

      final stream = response.data.stream as Stream<Uint8List>;
      String buffer = '';

      await for (final chunk in stream) {
        buffer += utf8.decode(chunk);
        
        final lines = buffer.split('\n');
        buffer = lines.removeLast();
        
        for (final line in lines) {
          final trimmedLine = line.trim();
          
          if (trimmedLine.isEmpty) continue;
          
          // SSE format: "data: {...}"
          if (trimmedLine.startsWith('data: ')) {
            final jsonStr = trimmedLine.substring(6);
            
            if (jsonStr.trim().isEmpty) continue;

            try {
              final json = jsonDecode(jsonStr);
              final candidates = json['candidates'] as List?;
              
              if (candidates == null || candidates.isEmpty) continue;

              final content = candidates[0]['content'];
              final parts = content?['parts'] as List?;
              
              if (parts == null || parts.isEmpty) continue;

              for (final part in parts) {
                // check if it's a function call
                if (part['functionCall'] != null) {
                  final functionCallData = part['functionCall'] as Map<String, dynamic>;
                  final functionName = functionCallData['name'] as String;
                  final args = functionCallData['args'] as Map<String, dynamic>;
                  final city = args['city'] as String;
                  
                  debugPrint('Function call detected: $functionName($city)');
                  yield '\n\n🌤️ Fetching weather for $city...\n';
                  
                  yield* _executeFunctionAndContinue(
                    functionName,
                    city,
                    userMessage,
                    personality,
                  );
                  return;
                }
                
                // regular text chunk
                if (part['text'] != null) {
                  final text = part['text'] as String;
                  debugPrint('Yielding text chunk: ${text.substring(0, text.length > 50 ? 50 : text.length)}...');
                  yield text;
                }
              }
            } catch (e) {
              debugPrint('Error parsing SSE chunk: $e');
              debugPrint('Problematic JSON: $jsonStr');
            }
          }
        }
      }
      
      // handle any leftover buffer content
      if (buffer.trim().isNotEmpty && buffer.trim().startsWith('data: ')) {
        final jsonStr = buffer.substring(6);
        try {
          final json = jsonDecode(jsonStr);
          final candidates = json['candidates'] as List?;
          if (candidates != null && candidates.isNotEmpty) {
            final content = candidates[0]['content'];
            final parts = content?['parts'] as List?;
            if (parts != null) {
              for (final part in parts) {
                if (part['text'] != null) {
                  yield part['text'] as String;
                }
              }
            }
          }
        } catch (e) {
          debugPrint('Error parsing final buffer: $e');
        }
      }
      
      debugPrint('Stream completed successfully');
    } on DioException catch (e) {
      String errorMessage = 'Unknown error occurred';
      int? statusCode = e.response?.statusCode;
      
      try {
        if (e.response?.data != null) {
          // read the response data
          if (e.response!.data is ResponseBody) {
            final responseBody = e.response!.data as ResponseBody;
            final bytes = await responseBody.stream.toList();
            final data = utf8.decode(bytes.expand((x) => x).toList());
            debugPrint('Error response data: $data');
            final json = jsonDecode(data);
            errorMessage = json['error']?['message'] ?? errorMessage;
          } else if (e.response!.data is Map) {
            errorMessage = e.response!.data['error']?['message'] ?? errorMessage;
          } else if (e.response!.data is String) {
            final json = jsonDecode(e.response!.data);
            errorMessage = json['error']?['message'] ?? errorMessage;
          }
        } else if (e.message != null) {
          errorMessage = e.message!;
        }
      } catch (parseError) {
        debugPrint('Error parsing error response: $parseError');
        if (e.message != null) {
          errorMessage = e.message!;
        }
      }
      
      debugPrint('Gemini API Error ($statusCode): $errorMessage');
      
      if (statusCode == 400) {
        yield 'Sorry, there was an issue with the request: $errorMessage';
      } else if (statusCode == 429) {
        yield 'Sorry, the API rate limit has been exceeded. Please try again in a moment.';
      } else if (statusCode == 403 || statusCode == 401) {
        yield 'Sorry, the API key is invalid or doesn\'t have access. Please check your Gemini API key.';
      } else if (statusCode == 404) {
        yield 'Sorry, the model "$_model" was not found. It may not be available for your API key yet.';
      } else {
        yield 'Sorry, I encountered an error: $errorMessage';
      }
    } catch (e) {
      debugPrint('Unexpected error: $e');
      yield 'Sorry, an unexpected error occurred: ${e.toString()}';
    }
  }

  Stream<String> _executeFunctionAndContinue(
    String functionName,
    String city,
    String originalMessage,
    Personality personality,
  ) async* {
    try {
      if (functionName != 'get_current_weather') {
        yield '\n\n❌ Unknown function requested.';
        return;
      }

      // get weather info
      final weather = await _weatherRepository.getCurrentWeather(city);
      debugPrint('Weather fetched: ${weather.cityName}, ${weather.temperature}°C');

      final functionResponse = {
        'temperature': weather.temperature,
        'description': weather.description,
        'humidity': weather.humidity,
        'wind_speed': weather.windSpeed,
        'city': weather.cityName,
        'country': weather.country,
      };

      // send function result back to gemini
      final requestBody = {
        'contents': [
          {
            'role': 'user',
            'parts': [
              {'text': originalMessage}
            ]
          },
          {
            'role': 'model',
            'parts': [
              {
                'functionCall': {
                  'name': functionName,
                  'args': {'city': city}
                }
              }
            ]
          },
          {
            'role': 'user',
            'parts': [
              {
                'functionResponse': {
                  'name': functionName,
                  'response': functionResponse
                }
              }
            ]
          }
        ],
        'systemInstruction': {
          'parts': [
            {'text': personality.systemPrompt}
          ]
        },
        'generationConfig': {
          'temperature': 0.7,
          'topP': 0.95,
          'topK': 40,
        },
      };

      debugPrint('Sending function response back to Gemini...');

      final response = await _dio.post(
        '$_baseUrl/models/$_model:streamGenerateContent?alt=sse',
        data: requestBody,
        options: Options(
          headers: {
            'Content-Type': 'application/json',
            'x-goog-api-key': _apiKey,
          },
          responseType: ResponseType.stream,
        ),
      );

      // stream the response
      final stream = response.data.stream as Stream<Uint8List>;
      String buffer = '';

      await for (final chunk in stream) {
        buffer += utf8.decode(chunk);
        final lines = buffer.split('\n');
        buffer = lines.removeLast();
        
        for (final line in lines) {
          final trimmedLine = line.trim();
          if (trimmedLine.isEmpty) continue;
          
          if (trimmedLine.startsWith('data: ')) {
            final jsonStr = trimmedLine.substring(6);
            if (jsonStr.trim().isEmpty) continue;

            try {
              final json = jsonDecode(jsonStr);
              final candidates = json['candidates'] as List?;
              
              if (candidates == null || candidates.isEmpty) continue;

              final content = candidates[0]['content'];
              final parts = content?['parts'] as List?;
              
              if (parts == null || parts.isEmpty) continue;

              for (final part in parts) {
                if (part['text'] != null) {
                  yield part['text'] as String;
                }
              }
            } catch (e) {
              debugPrint('Error parsing function response chunk: $e');
            }
          }
        }
      }
      
      debugPrint('Function response stream completed');
    } on DioException catch (e) {
      String errorMessage = 'Unknown error';
      try {
        if (e.response?.data != null) {
          if (e.response!.data is ResponseBody) {
            final responseBody = e.response!.data as ResponseBody;
            final bytes = await responseBody.stream.toList();
            final data = utf8.decode(bytes.expand((x) => x).toList());
            final json = jsonDecode(data);
            errorMessage = json['error']?['message'] ?? errorMessage;
          }
        }
      } catch (_) {}
      
      debugPrint('Function execution error: $errorMessage');
      yield '\n\n❌ I couldn\'t fetch the weather data: $errorMessage';
    } catch (e) {
      debugPrint('Tool execution error: $e');
      yield '\n\n❌ I encountered an error getting the weather: ${e.toString()}';
    }
  }
}