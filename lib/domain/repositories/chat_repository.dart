import '../entities/message.dart';
import '../entities/personality.dart';

abstract class ChatRepository {
  Stream<String> sendMessage(String message, Personality personality);
  List<Message> getMessages(String personalityId);
  void addMessage(Message message, String personalityId);
  void clearMessages(String personalityId);
}