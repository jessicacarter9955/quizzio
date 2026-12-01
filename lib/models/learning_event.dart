import 'dart:convert';
import 'package:crypto/crypto.dart';
import 'package:wordweaver/models/memory_record.dart';
import 'package:wordweaver/models/vocabulary_word.dart';

class LearningEvent {
  const LearningEvent(this.word,this.attempt);
  final VocabularyWord word;
  final MemoryAttempt attempt;
  /// Canonical cross-device identity. Millisecond precision matches web Date.
  String get id=>sha256.convert(utf8.encode(jsonEncode([
    word.languagePairKey,word.kind,MemoryRecord.normalize(word.sourceWord),
    MemoryRecord.normalize(word.targetWord),attempt.at.millisecondsSinceEpoch,
    attempt.correct,attempt.mode,attempt.topic,attempt.subtopic,attempt.assisted
  ]))).toString();
  Map<String,dynamic> toRow(String owner)=>{'user_id':owner,'event_id':id,
    'occurred_at':attempt.at.toUtc().toIso8601String(),'word':word.toJson(),'attempt':attempt.toJson()};
  factory LearningEvent.fromRow(Map<String,dynamic> r){
    final event=LearningEvent(VocabularyWord.fromJson(Map<String,dynamic>.from(r['word'] as Map)),
      MemoryAttempt.fromJson(Map<String,dynamic>.from(r['attempt'] as Map)));
    if(event.id!=r['event_id']||event.word.sourceWord.trim().isEmpty||
       event.word.targetWord.trim().isEmpty||event.word.languagePairKey.split('_').length!=2||
       !['word','phrase'].contains(event.word.kind))throw const FormatException('Invalid learning event');
    return event;
  }
}
