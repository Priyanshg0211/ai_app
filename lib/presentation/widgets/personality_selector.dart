import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../application/providers/personality_provider.dart';
import '../../domain/entities/personality.dart';

class PersonalitySelector extends ConsumerWidget {
  const PersonalitySelector({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final selectedPersonality = ref.watch(selectedPersonalityProvider);
    final theme = Theme.of(context);

    return Container(
      margin: const EdgeInsets.all(16),
      child: Row(
        children:
            Personality.all.map((personality) {
              final isSelected = personality.id == selectedPersonality.id;

              return Expanded(
                child: Container(
                  margin: const EdgeInsets.symmetric(horizontal: 4),
                  child: Material(
                    color: Colors.transparent,
                    child: InkWell(
                      onTap: () {
                        ref.read(selectedPersonalityProvider.notifier).state =
                            personality;
                      },
                      borderRadius: BorderRadius.circular(12),
                      child: AnimatedContainer(
                        duration: const Duration(milliseconds: 200),
                        padding: const EdgeInsets.all(12),
                        decoration: BoxDecoration(
                          color:
                              isSelected
                                  ? theme.colorScheme.primary
                                  : theme.colorScheme.surfaceVariant,
                          borderRadius: BorderRadius.circular(12),
                          border: Border.all(
                            color:
                                isSelected
                                    ? theme.colorScheme.primary
                                    : theme.colorScheme.outline.withOpacity(
                                      0.5,
                                    ),
                            width: 1,
                          ),
                        ),
                        child: Column(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Text(
                              personality.name,
                              style: const TextStyle(fontSize: 18),
                            ),
                            const SizedBox(height: 4),
                            const SizedBox.shrink(),
                            const SizedBox(height: 2),
                            Text(
                              personality.description,
                              textAlign: TextAlign.center,
                              style: theme.textTheme.bodySmall?.copyWith(
                                color:
                                    isSelected
                                        ? theme.colorScheme.onPrimary
                                            .withOpacity(0.8)
                                        : theme.colorScheme.onSurfaceVariant
                                            .withOpacity(0.8),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                ),
              );
            }).toList(),
      ),
    );
  }
}
