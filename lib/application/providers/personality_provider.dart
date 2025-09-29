import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../domain/entities/personality.dart';

final selectedPersonalityProvider = StateProvider<Personality>((ref) {
  return Personality.arman;
});