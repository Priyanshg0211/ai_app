import '../../domain/entities/personality.dart';

abstract class LLMService {
  Stream<String> generateResponse(String userMessage, Personality personality);
}
