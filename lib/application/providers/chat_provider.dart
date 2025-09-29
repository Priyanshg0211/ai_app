import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:dio/dio.dart';
import '../../domain/entities/message.dart';
import '../../domain/entities/personality.dart';
import '../../domain/repositories/chat_repository.dart';
import '../../infrastructure/repositories/mock_chat_repository.dart';
import '../../infrastructure/repositories/openweather_repository.dart';
import '../../application/services/llm_service.dart';
import '../../infrastructure/services/mock_llm_service.dart';

// Base Providers - These are initialized first
final dioProvider = Provider<Dio>((ref) {
  return Dio(
    BaseOptions(
      connectTimeout: const Duration(seconds: 10),
      receiveTimeout: const Duration(seconds: 10),
    ),
  );
});

final weatherRepositoryProvider = Provider((ref) {
  final dio = ref.watch(dioProvider);
  return OpenWeatherRepository(dio);
});

final llmServiceProvider = Provider<LLMService>((ref) {
  final weatherRepo = ref.watch(weatherRepositoryProvider);
  return MockLLMService(weatherRepo);
});

final chatRepositoryProvider = Provider<ChatRepository>((ref) {
  final llmService = ref.watch(llmServiceProvider);
  return MockChatRepository(llmService);
});

// Chat State
class ChatState {
  final Map<String, List<Message>> conversations;
  final bool isLoading;
  final String? error;

  const ChatState({
    this.conversations = const {},
    this.isLoading = false,
    this.error,
  });

  ChatState copyWith({
    Map<String, List<Message>>? conversations,
    bool? isLoading,
    String? error,
  }) {
    return ChatState(
      conversations: conversations ?? this.conversations,
      isLoading: isLoading ?? this.isLoading,
      error: error,
    );
  }

  List<Message> getMessagesFor(String personalityId) {
    return conversations[personalityId] ?? [];
  }
}

// Chat Notifier
class ChatNotifier extends StateNotifier<ChatState> {
  final ChatRepository _repository;

  ChatNotifier(this._repository) : super(const ChatState());

  List<Message> getMessages(String personalityId) {
    return state.getMessagesFor(personalityId);
  }

  Future<void> sendMessage(String content, Personality personality) async {
    if (content.trim().isEmpty) return;

    final timestamp = DateTime.now();
    final userMessage = Message(
      id: '${timestamp.millisecondsSinceEpoch}_user',
      content: content.trim(),
      type: MessageType.user,
      timestamp: timestamp,
    );

    // Add user message
    _addMessage(userMessage, personality.id);

    // Create streaming assistant message
    final assistantTimestamp = DateTime.now();
    var assistantMessage = Message(
      id: '${assistantTimestamp.millisecondsSinceEpoch}_assistant',
      content: '',
      type: MessageType.assistant,
      timestamp: assistantTimestamp,
      isStreaming: true,
    );

    _addMessage(assistantMessage, personality.id);

    try {
      // Stream the response
      await for (final chunk in _repository.sendMessage(content, personality)) {
        assistantMessage = assistantMessage.copyWith(
          content: assistantMessage.content + chunk,
        );
        _updateMessage(assistantMessage, personality.id);
      }

      // Mark as complete
      assistantMessage = assistantMessage.copyWith(isStreaming: false);
      _updateMessage(assistantMessage, personality.id);
    } catch (e) {
      assistantMessage = assistantMessage.copyWith(
        content: 'Sorry, I encountered an error: ${e.toString()}',
        isStreaming: false,
      );
      _updateMessage(assistantMessage, personality.id);
    }
  }

  void _addMessage(Message message, String personalityId) {
    final currentConversations = Map<String, List<Message>>.from(
      state.conversations,
    );
    currentConversations.putIfAbsent(personalityId, () => []);
    currentConversations[personalityId] = List<Message>.from(
      currentConversations[personalityId]!,
    )..add(message);

    state = state.copyWith(conversations: currentConversations);
  }

  void _updateMessage(Message message, String personalityId) {
    final currentConversations = Map<String, List<Message>>.from(
      state.conversations,
    );
    final messages = List<Message>.from(
      currentConversations[personalityId] ?? [],
    );

    final index = messages.indexWhere((m) => m.id == message.id);
    if (index != -1) {
      messages[index] = message;
      currentConversations[personalityId] = messages;
      state = state.copyWith(conversations: currentConversations);
    }
  }

  void clearMessages(String personalityId) {
    final currentConversations = Map<String, List<Message>>.from(
      state.conversations,
    );
    currentConversations[personalityId] = [];
    state = state.copyWith(conversations: currentConversations);
  }
}

// Chat Provider - This depends on chatRepositoryProvider
final chatProvider = StateNotifierProvider<ChatNotifier, ChatState>((ref) {
  final repository = ref.watch(chatRepositoryProvider);
  return ChatNotifier(repository);
});
