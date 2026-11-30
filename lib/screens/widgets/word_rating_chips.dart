import 'package:flutter/material.dart';
import 'package:wordweaver/models/vocabulary_word.dart';
import 'package:wordweaver/services/word_difficulty_service.dart';

class WordRatingChips extends StatelessWidget {
  const WordRatingChips({super.key, required this.word, this.onChanged});
  final VocabularyWord word;
  final VoidCallback? onChanged;
  static Color color(WordDifficulty d) => switch(d) {
    WordDifficulty.hard => const Color(0xFFC74755),
    WordDifficulty.medium => const Color(0xFFE6A92D),
    WordDifficulty.easy => const Color(0xFF30815D),
  };
  @override
  Widget build(BuildContext context) {
    final service = WordDifficultyService();
    return ListenableBuilder(listenable: service, builder: (context, _) {
      final current = service.getDifficulty(word);
      return Wrap(spacing: 6, runSpacing: 4, children: [
        for (final d in [WordDifficulty.hard, WordDifficulty.medium, WordDifficulty.easy])
          ChoiceChip(
            visualDensity: VisualDensity.compact,
            avatar: Icon(Icons.circle, size: 12, color: color(d)),
            label: Text(switch(d) {
              WordDifficulty.hard => 'Hard', WordDifficulty.medium => 'Medium',
              WordDifficulty.easy => 'Easy',
            }),
            selected: current == d,
            onSelected: (selected) async {
              await service.setDifficulty(word, selected ? d : null);
              onChanged?.call();
            },
          ),
      ]);
    });
  }
}
