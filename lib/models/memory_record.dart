import 'dart:convert';
import 'package:wordweaver/models/vocabulary_word.dart';

enum MemoryStatus { memorized, learning, notMemorized }

enum MemorySkill { quiz, writing, speaking, listening, mnemonic, recall }

extension MemorySkillLabel on MemorySkill {
  String get label => switch(this) {
    MemorySkill.quiz => 'Quiz', MemorySkill.writing => 'Writing',
    MemorySkill.speaking => 'Speaking', MemorySkill.listening => 'Listening',
    MemorySkill.mnemonic => 'Mnemonic', MemorySkill.recall => 'Recall',
  };
  static MemorySkill? fromMode(String mode) => switch(mode) {
    'standard' || 'quiz' || 'quiz-touch' => MemorySkill.quiz,
    'writing' || 'fill-word' || 'copy' => MemorySkill.writing,
    'speaking' || 'speaking-quiz' || 'speaking-fill' => MemorySkill.speaking,
    'listening' => MemorySkill.listening,
    'mnemonic' => MemorySkill.mnemonic,
    'memory-recall' || 'recall' => MemorySkill.recall,
    _ => null,
  };
}

class MemoryAttempt {
  const MemoryAttempt({
    required this.at, required this.correct, required this.mode,
    required this.topic, this.subtopic = '', this.assisted = false,
  });
  final DateTime at;
  final bool correct;
  final String mode, topic, subtopic;
  final bool assisted;
  factory MemoryAttempt.fromJson(Map<String, dynamic> j) => MemoryAttempt(
    at: DateTime.parse(j['at'] as String).toUtc(),
    correct: j['correct'] as bool,
    mode: j['mode'] as String? ?? 'unknown',
    topic: j['topic'] as String? ?? 'uncategorized',
    subtopic: j['subtopic'] as String? ?? '',
    assisted: j['assisted'] == true,
  );
  Map<String, dynamic> toJson() => {
    'at': at.toUtc().toIso8601String(), 'correct': correct,
    'mode': mode, 'topic': topic, 'subtopic': subtopic, 'assisted': assisted,
  };
}

class MemoryAssessment {
  const MemoryAssessment(this.status, this.firstWeek, this.secondWeek,
    this.wrongStreak, this.windowStart);
  final MemoryStatus status;
  final int firstWeek, secondWeek, wrongStreak;
  final DateTime? windowStart;
  DateTime? get secondWeekStart => windowStart?.add(const Duration(days: 7));

  /// Two correct recalls in days 0–6, followed by two in days 7–13.
  /// Only unassisted answers participate. Any error breaks the correct run.
  /// After mastery, one error downgrades to learning; two consecutive errors
  /// mean not memorized. A later correct answer returns to learning.
  static MemoryAssessment evaluate(Iterable<MemoryAttempt> attempts) {
    final ordered = attempts.where((a) => !a.assisted).toList()
      ..sort((a,b) => a.at.compareTo(b.at));
    var state = MemoryStatus.learning;
    var wrong = 0, first = 0, second = 0;
    DateTime? anchor;
    final run = <DateTime>[];
    for (final attempt in ordered) {
      if (!attempt.correct) {
        wrong++;
        state = wrong >= 2 ? MemoryStatus.notMemorized : MemoryStatus.learning;
        run.clear(); anchor = null; first = 0; second = 0;
        continue;
      }
      wrong = 0;
      if (state == MemoryStatus.memorized) continue;
      state = MemoryStatus.learning;
      final now = attempt.at.toUtc();
      run.removeWhere((d) => now.difference(d) >= const Duration(days: 14));
      run.add(now);
      first = 0; second = 0; anchor = null;
      // Try each possible start so a long correct streak may form a new
      // qualifying window even when a previous window expired.
      for (var i = 0; i < run.length; i++) {
        final start = run[i];
        var a = 0, b = 0;
        for (var j = i; j < run.length; j++) {
          final elapsed = run[j].difference(start);
          if (elapsed < const Duration(days: 7)) { a++; }
          else if (elapsed < const Duration(days: 14)) { b++; }
        }
        final cappedA = a.clamp(0,2).toInt();
        final cappedB = a >= 2 ? b.clamp(0,2).toInt() : 0;
        if (cappedA + cappedB > first + second) {
          first = cappedA; second = cappedB; anchor = start;
        }
        if (a >= 2 && b >= 2) {
          state = MemoryStatus.memorized;
          first = 2; second = 2; anchor = start;
          break;
        }
      }
      if (state == MemoryStatus.memorized) run.clear();
    }
    return MemoryAssessment(state, first, second, wrong, anchor);
  }
}

class MemoryRecord {
  MemoryRecord({
    required this.word, required Iterable<String> topics,
    required Iterable<MemoryAttempt> attempts, this.legacy = false,
  }) : topics = List.unmodifiable(topics.toSet()),
       attempts = List.unmodifiable(attempts);
  final VocabularyWord word;
  final List<String> topics;
  final List<MemoryAttempt> attempts;
  final bool legacy;
  // Preserve translation direction, kind, accents and punctuation.
  // Case and repeated whitespace are ignored to merge equivalent prompts.
  static String normalize(String s) => s.trim().toLowerCase().replaceAll(RegExp(r'\s+'), ' ');
  static String keyFor(VocabularyWord w) => jsonEncode([
    w.languagePairKey, w.kind, normalize(w.sourceWord), normalize(w.targetWord),
  ]);
  String get key => keyFor(word);
  late final MemoryAssessment assessment = MemoryAssessment.evaluate(attempts);
  List<MemoryAttempt> attemptsFor(MemorySkill? skill, {Set<String>? categories}) =>
    attempts.where((a) => (skill == null || MemorySkillLabel.fromMode(a.mode) == skill) &&
      (categories == null || categories.contains(a.topic))).toList();
  bool hasSkill(MemorySkill skill) => attemptsFor(skill).isNotEmpty;
  MemoryRecord? scoped({MemorySkill? skill, Set<String>? categories}) {
    if (skill == null && categories == null) return this;
    final events = attemptsFor(skill, categories: categories);
    if (events.isEmpty && !(legacy && skill == null &&
        (categories == null || topics.any(categories.contains)))) return null;
    final scopedTopics = <String>{...events.map((a)=>a.topic),
      if (legacy && skill == null) ...topics.where((t)=>categories == null || categories.contains(t))};
    final recent = events.isEmpty ? null : events.reduce((a,b)=>a.at.isAfter(b.at)?a:b);
    final selectedWord = VocabularyWord(id:word.id,sourceWord:word.sourceWord,targetWord:word.targetWord,
      languagePairKey:word.languagePairKey,topic:recent?.topic ?? scopedTopics.firstOrNull ?? word.topic,
      createdAt:word.createdAt,kind:word.kind,subtopic:recent?.subtopic ?? word.subtopic);
    return MemoryRecord(word:selectedWord,topics:scopedTopics,attempts:events,legacy:legacy && skill == null);
  }
  int get correct => attempts.where((a) => !a.assisted && a.correct).length;
  int get wrong => attempts.where((a) => !a.assisted && !a.correct).length;
  int get assisted => attempts.where((a) => a.assisted).length;
  DateTime? get lastAttempt => attempts.isEmpty ? null : attempts.map((a) => a.at)
    .reduce((a,b) => a.isAfter(b) ? a : b);
  MemoryRecord append(VocabularyWord w, MemoryAttempt a) => MemoryRecord(
    word: w, topics: [...topics, w.topic], attempts: [...attempts, a], legacy: legacy,
  );
  factory MemoryRecord.fromJson(Map<String, dynamic> j) => MemoryRecord(
    word: VocabularyWord.fromJson(Map<String,dynamic>.from(j['word'] as Map)),
    topics: (j['topics'] as List? ?? []).map((v) => v.toString()),
    attempts: (j['attempts'] as List? ?? []).map((v) =>
      MemoryAttempt.fromJson(Map<String,dynamic>.from(v as Map))),
    legacy: j['legacy'] == true,
  );
  Map<String,dynamic> toJson() => {
    'word':word.toJson(), 'topics':topics, 'legacy':legacy,
    'attempts':attempts.map((a)=>a.toJson()).toList(),
  };
}
