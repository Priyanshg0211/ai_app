import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../application/providers/chat_provider.dart';
import '../../application/providers/personality_provider.dart';
import '../widgets/message_bubble.dart';
import '../widgets/personality_selector.dart';
import '../widgets/chat_input.dart';

class ChatScreen extends ConsumerWidget {
  const ChatScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final selectedPersonality = ref.watch(selectedPersonalityProvider);
    final chatState = ref.watch(chatProvider);
    final messages = chatState.getMessagesFor(selectedPersonality.id);

    return Scaffold(
      appBar: AppBar(
        title: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(selectedPersonality.avatar),
            const SizedBox(width: 8),
            Text('Chat with ${selectedPersonality.name}'),
          ],
        ),
        actions: [
          if (messages.isNotEmpty)
            IconButton(
              onPressed: () {
                _showClearDialog(context, ref, selectedPersonality.id);
              },
              icon: const Icon(Icons.clear_all),
              tooltip: 'Clear chat',
            ),
        ],
      ),
      body: Column(
        children: [
          const PersonalitySelector(),
          Expanded(
            child: messages.isEmpty
                ? _buildEmptyState(context, selectedPersonality.name)
                : ListView.builder(
                    itemCount: messages.length,
                    itemBuilder: (context, index) {
                      return MessageBubble(message: messages[index]);
                    },
                  ),
          ),
          const ChatInput(),
        ],
      ),
    );
  }

  Widget _buildEmptyState(BuildContext context, String personalityName) {
    final theme = Theme.of(context);
    
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(32),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(
              Icons.chat_bubble_outline,
              size: 64,
              color: theme.colorScheme.outline,
            ),
            const SizedBox(height: 16),
            Text(
              'Start a conversation with $personalityName',
              style: theme.textTheme.headlineSmall?.copyWith(
                color: theme.colorScheme.onSurface,
              ),
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 8),
            Text(
              'Type a message below to begin chatting. You can ask about the weather or anything else!',
              style: theme.textTheme.bodyMedium?.copyWith(
                color: theme.colorScheme.onSurface.withOpacity(0.7),
              ),
              textAlign: TextAlign.center,
            ),
          ],
        ),
      ),
    );
  }

  void _showClearDialog(BuildContext context, WidgetRef ref, String personalityId) {
    showDialog(
      context: context,
      builder: (BuildContext context) {
        return AlertDialog(
          title: const Text('Clear Chat'),
          content: const Text('Are you sure you want to clear all messages?'),
          actions: [
            TextButton(
              onPressed: () {
                Navigator.of(context).pop();
              },
              child: const Text('Cancel'),
            ),
            TextButton(
              onPressed: () {
                ref.read(chatProvider.notifier).clearMessages(personalityId);
                Navigator.of(context).pop();
              },
              child: const Text('Clear'),
            ),
          ],
        );
      },
    );
  }
}