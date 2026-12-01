import 'package:wordweaver/models/learning_event.dart';
import 'package:wordweaver/models/memory_record.dart';
import 'dart:convert';
import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:wordweaver/models/vocabulary_word.dart';
import 'package:wordweaver/services/pattern_engine.dart';
import 'package:wordweaver/services/topic_service.dart';
import 'package:wordweaver/services/vocabulary_service.dart';

/// One vocabulary item across quiz modes, with its real answer history.
/// The identity uses BOTH expressions and their direction: homographs with
/// different meanings, and reversed language pairs, never get mixed up.
class WordMistakeRecord {
  const WordMistakeRecord({
    required this.key,
    required this.pairKey,
    required this.source,
    required this.target,
    required this.topics,
    required this.wrong,
    required this.correct,
    required this.wrongByMode,
    required this.lastAttempt,
    this.lastWrong,
  });

  final String key;
  final String pairKey;
  final String source;
  final String target;
  final List<String> topics;
  final int wrong;
  final int correct;
  final Map<String, int> wrongByMode;
  final DateTime lastAttempt;
  final DateTime? lastWrong;

  int get attempts => wrong + correct;
  double get errorRate => attempts == 0 ? 0 : wrong / attempts;
  String get topic => topics.isEmpty ? 'uncategorized' : topics.first;

  VocabularyWord toVocabularyWord() => VocabularyWord(
        id: key,
        sourceWord: source,
        targetWord: target,
        languagePairKey: pairKey,
        topic: topic,
        createdAt: lastAttempt,
      );

  factory WordMistakeRecord.fromJson(Map<String, dynamic> data) {
    return WordMistakeRecord(
      key: data['key'] as String,
      pairKey: data['pairKey'] as String,
      source: data['source'] as String,
      target: data['target'] as String,
      topics: (data['topics'] as List<dynamic>? ?? [])
          .map((value) => value.toString()).toList(),
      wrong: (data['wrong'] as num?)?.toInt() ?? 0,
      correct: (data['correct'] as num?)?.toInt() ?? 0,
      wrongByMode: (data['wrongByMode'] as Map<String, dynamic>? ?? {})
          .map((key, value) => MapEntry(key, (value as num).toInt())),
      lastAttempt: DateTime.parse(data['lastAttempt'] as String),
      lastWrong: data['lastWrong'] == null
          ? null : DateTime.tryParse(data['lastWrong'] as String),
    );
  }

  Map<String, dynamic> toJson() => {
        'key': key,
        'pairKey': pairKey,
        'source': source,
        'target': target,
        'topics': topics,
        'wrong': wrong,
        'correct': correct,
        'wrongByMode': wrongByMode,
        'lastAttempt': lastAttempt.toIso8601String(),
        'lastWrong': lastWrong?.toIso8601String(),
      };
}

class WordMistakeService extends ChangeNotifier {
  static const storageKey = 'wordweaver.word_mistakes.v1';
  static const writingHistoryKey = 'wordweaver.pattern.writing.v1';
  static final WordMistakeService _instance = WordMistakeService._internal();
  factory WordMistakeService() => _instance;

  WordMistakeService._internal() {
    ready = _load();
  }

  late final Future<void> ready;
  final Map<String, WordMistakeRecord> _records = {};
  Future<void> _writeQueue = Future<void>.value();
  bool _writingMigrated = false;
  bool _memoryMigrated = false;
  final Map<String, MemoryRecord> _memory = {};
  List<MemoryRecord> get memoryRecords => List.unmodifiable(_memory.values);

  List<WordMistakeRecord> get records => List.unmodifiable(_records.values);
  List<WordMistakeRecord> get mistakes => List.unmodifiable(
      _records.values.where((record) => record.wrong > 0));
  int get mistakenWordCount => _records.values.where((r) => r.wrong > 0).length;
  int get totalMistakes => _records.values.fold(0, (sum, row) => sum + row.wrong);

  Future<void> _load() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final saved = prefs.getString(storageKey);
      if (saved != null) {
        final data = jsonDecode(saved) as Map<String, dynamic>;
        _writingMigrated = data['writingMigrated'] == true;
        _memoryMigrated = data['memoryMigrated'] == true;
        for (final raw in data['memory'] as List? ?? []) {
          try {
            final item = MemoryRecord.fromJson(Map<String,dynamic>.from(raw as Map));
            _memory[item.key] = item;
          } catch (error) { debugPrint('Skipping malformed memory record: $error'); }
        }
        for (final raw in data['records'] as List<dynamic>? ?? []) {
          try {
            final item = WordMistakeRecord.fromJson(raw as Map<String, dynamic>);
            _records[item.key] = item;
          } catch (error) {
            debugPrint('Skipping malformed word history entry: $error');
          }
        }
      }
      if (!_writingMigrated) {
        await _migrateWritingHistory(prefs);
        // Keep the migration marker in the SAME payload as the counters.
        // An interrupted launch cannot double-import old writing attempts.
        _writingMigrated = true;
        await _save();
      }
      if (!_memoryMigrated) {
        await _migrateMemory(prefs);
        _memoryMigrated = true;
        await _save();
      }
    } catch (error) {
      debugPrint('Unable to load word mistake history: $error');
    }
    notifyListeners();
  }

  Future<void> _migrateWritingHistory(SharedPreferences prefs) async {
    final old = prefs.getString(writingHistoryKey);
    if (old == null || old.isEmpty) return;
    List<dynamic> history;
    try {
      history = jsonDecode(old) as List<dynamic>;
    } catch (error) {
      debugPrint('Old writing history cannot be imported: $error');
      return;
    }
    final lookup = <String, Map<String, VocabularyWord>>{};
    await Future.wait([VocabularyService().ready, TopicService().ready]);
    for (final raw in history) {
      if (raw is! Map<String, dynamic>) continue;
      final pair = (raw['pair'] ?? '').toString();
      final source = (raw['source'] ?? '').toString().trim();
      final target = (raw['target'] ?? '').toString().trim();
      if (pair.split('_').length != 2 || source.isEmpty || target.isEmpty ||
          raw['correct'] is! bool) continue;
      final vocabulary = lookup.putIfAbsent(pair, () {
        final all = VocabularyService().getWordsForQuiz(
          pair, TopicService().topics.map((t) => t.id).toList(), 0x7fffffff);
        return {for (final word in all) PatternEngine.identity(word): word};
      });
      final fallback = VocabularyWord(
        id: (raw['word'] ?? '').toString(), sourceWord: source,
        targetWord: target, languagePairKey: pair,
        topic: 'uncategorized', createdAt: DateTime.now(),
      );
      final word = vocabulary[PatternEngine.identity(fallback)] ?? fallback;
      final when = DateTime.tryParse((raw['at'] ?? '').toString()) ?? DateTime.now();
      _apply(word, raw['correct'] as bool, 'writing', when);
    }
  }


  Future<void> _migrateMemory(SharedPreferences prefs) async {
    // Existing aggregate counts cannot prove a dated sequence: preserve
    // the items as Learning, and import only real dated writing events.
    if (_records.isEmpty && prefs.getString(writingHistoryKey) == null) return;
    await VocabularyService().ready;
    final lookup = <String, Map<String,VocabularyWord>>{};
    VocabularyWord resolve(VocabularyWord fallback) {
      final entries = lookup.putIfAbsent(fallback.languagePairKey, () => {
        for (final w in VocabularyService().getCatalogWords(fallback.languagePairKey))
          PatternEngine.identity(w): w,
      });
      return entries[PatternEngine.identity(fallback)] ?? fallback;
    }
    for (final old in _records.values) {
      final word = resolve(old.toVocabularyWord());
      final row = MemoryRecord(word: word, topics: [...old.topics, word.topic],
        attempts: const [], legacy: true);
      _memory.putIfAbsent(row.key, () => row);
    }
    List<dynamic> history;
    try { history = jsonDecode(prefs.getString(writingHistoryKey) ?? '[]') as List<dynamic>; }
    catch (_) { return; }
    for (final raw in history) {
      if (raw is! Map || raw['correct'] is! bool) continue;
      final at = DateTime.tryParse((raw['at'] ?? '').toString());
      final pair = (raw['pair'] ?? '').toString();
      final source = (raw['source'] ?? '').toString();
      final target = (raw['target'] ?? '').toString();
      if (at == null || pair.split('_').length != 2 || source.trim().isEmpty || target.trim().isEmpty) continue;
      final fallback = VocabularyWord(id:(raw['word'] ?? '').toString(),
        sourceWord:source,targetWord:target,languagePairKey:pair,
        topic:'uncategorized',createdAt:at);
      final word = resolve(_records[PatternEngine.identity(fallback)]?.toVocabularyWord() ?? fallback);
      final mode = raw['mode'] == 'copy' ? 'copy' : 'writing';
      _recordMemory(word, raw['correct'] as bool, mode, at, assisted: mode == 'copy');
    }
  }

  void _recordMemory(VocabularyWord word, bool correct, String mode, DateTime at, {bool assisted = false}) {
    final key = MemoryRecord.keyFor(word);
    final old = _memory[key] ?? MemoryRecord(word:word, topics:[word.topic], attempts:const []);
    _memory[key] = old.append(word, MemoryAttempt(at:at.toUtc(),correct:correct,
      mode:mode,topic:word.topic,subtopic:word.subtopic,assisted:assisted));
  }

  void _apply(VocabularyWord word, bool correct, String mode, DateTime when) {
    final key = PatternEngine.identity(word);
    final previous = _records[key];
    final topics = <String>{...?previous?.topics};
    if (word.topic.isNotEmpty && word.topic != 'uncategorized') {
      topics.add(word.topic);
    }
    if (topics.isEmpty) topics.add('uncategorized');
    if (topics.length > 1) topics.remove('uncategorized');
    final byMode = Map<String, int>.from(previous?.wrongByMode ?? {});
    if (!correct) byMode[mode] = (byMode[mode] ?? 0) + 1;
    final oldWrong = previous?.lastWrong;
    _records[key] = WordMistakeRecord(
      key: key, pairKey: word.languagePairKey,
      source: word.sourceWord, target: word.targetWord,
      topics: topics.toList(),
      wrong: (previous?.wrong ?? 0) + (correct ? 0 : 1),
      correct: (previous?.correct ?? 0) + (correct ? 1 : 0),
      wrongByMode: byMode,
      lastAttempt: previous == null || when.isAfter(previous.lastAttempt)
          ? when : previous.lastAttempt,
      lastWrong: correct ? oldWrong
          : (oldWrong == null || when.isAfter(oldWrong) ? when : oldWrong),
    );
  }

  Future<void> recordAnswer({
    required VocabularyWord word,
    required bool isCorrect,
    required String mode,
    bool assisted = false,
  }) async {
    final at = DateTime.now();
    await ready;
    _apply(word, isCorrect, mode, at);
    _recordMemory(word, isCorrect, mode, at, assisted: assisted);
    notifyListeners();
    await _save();
  }

  /// Merge real append-only events. Never add duplicate quiz attempts.
  Future<int> mergeLearningEvents(Iterable<LearningEvent> remote)async{
    await ready;
    final seen=<String>{for(final r in _memory.values)for(final a in r.attempts)LearningEvent(r.word,a).id};
    var added=0;
    for(final event in remote){
      if(!seen.add(event.id))continue;
      final a=event.attempt,w=event.word,key=MemoryRecord.keyFor(w);
      final existing=_memory[key];
      // Retain a known local corpus row ID for native script lookup.
      final current=existing?.word??w;
      final scoped=VocabularyWord(id:current.id,sourceWord:current.sourceWord,targetWord:current.targetWord,
        languagePairKey:current.languagePairKey,topic:a.topic,subtopic:a.subtopic,createdAt:current.createdAt,kind:current.kind);
      _memory[key]=MemoryRecord(word:scoped,topics:[...?existing?.topics,a.topic],
        attempts:[...?existing?.attempts,a],legacy:existing?.legacy??false);
      _apply(scoped,a.correct,a.mode,a.at);
      added++;
    }
    if(added>0){notifyListeners();await _save();}
    return added;
  }
  Future<void> _save() async {
    final snapshot = jsonEncode({
      'version': 2,
      'writingMigrated': _writingMigrated,
      'memoryMigrated': _memoryMigrated,
      'memory': _memory.values.map((r)=>r.toJson()).toList(),
      'records': _records.values.map((record) => record.toJson()).toList(),
    });
    _writeQueue = _writeQueue.then((_) async {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setString(storageKey, snapshot);
    }).catchError((Object error) {
      debugPrint('Unable to persist word mistake history: $error');
    });
    await _writeQueue;
  }
}
