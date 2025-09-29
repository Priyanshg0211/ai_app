import '../../domain/entities/message.dart';
import '../../domain/entities/personality.dart';
import '../../domain/repositories/chat_repository.dart';
import '../../application/services/llm_service.dart';

class MockChatRepository implements ChatRepository {
  final LLMService _llmService;
  final Map<String, List<Message>> _conversations = {};

  MockChatRepository(this._llmService);

  @override
  Stream<String> sendMessage(String message, Personality personality) {
    return _llmService.generateResponse(message, personality);
  }

  @override
  List<Message> getMessages(String personalityId) {
    return _conversations[personalityId] ?? [];
  }

  @override
  void addMessage(Message message, String personalityId) {
    _conversations.putIfAbsent(personalityId, () => []);
    _conversations[personalityId]!.add(message);
  }

  @override
  void clearMessages(String personalityId) {
    _conversations[personalityId]?.clear();
  }
}
