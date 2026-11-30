import 'dart:convert';
import 'package:flutter_test/flutter_test.dart';
import 'package:wordweaver/models/memory_record.dart';
import 'package:wordweaver/models/vocabulary_word.dart';

void main() {
  final start = DateTime.utc(2026,1,1,10);
  MemoryAttempt a(int day, bool good, {bool assisted=false}) => MemoryAttempt(
    at:start.add(Duration(days:day)),correct:good,mode:'test',topic:'food',assisted:assisted);
  MemoryAssessment score(List<MemoryAttempt> events)=>MemoryAssessment.evaluate(events);
  test('2 correct in each consecutive 7-day window is mastered',(){
    final s=score([a(0,true),a(2,true),a(7,true),a(9,true)]);
    expect(s.status,MemoryStatus.memorized);
    expect(s.firstWeek,2);expect(s.secondWeek,2);
  });
  test('four in one week or only one in second week stays learning',(){
    expect(score([a(0,true),a(1,true),a(2,true),a(3,true)]).status,MemoryStatus.learning);
    expect(score([a(0,true),a(1,true),a(7,true)]).status,MemoryStatus.learning);
  });
  test('a missed window never counts as two consecutive weeks',(){
    expect(score([a(0,true),a(1,true),a(14,true),a(15,true)]).status,MemoryStatus.learning);
  });
  test('errors break a sequence and two errors demote mastery',(){
    final mastered=[a(0,true),a(1,true),a(7,true),a(8,true)];
    expect(score([...mastered,a(9,false)]).status,MemoryStatus.learning);
    expect(score([...mastered,a(9,false),a(10,false)]).status,MemoryStatus.notMemorized);
    expect(score([...mastered,a(9,false),a(10,false),a(11,true)]).status,MemoryStatus.learning);
    expect(score([a(0,true),a(1,true),a(2,false),a(7,true),a(8,true)]).status,MemoryStatus.learning);
  });
  test('copy and hints cannot advance or break recall sequence',(){
    final s=score([a(0,true),a(1,true,assisted:true),a(7,true),a(8,true)]);
    expect(s.status,MemoryStatus.learning);
    expect(score([a(0,false),a(1,true,assisted:true),a(2,false)]).status,MemoryStatus.notMemorized);
  });
  test('a memorized item retains mastery on later correct recall',(){
    expect(score([a(0,true),a(1,true),a(7,true),a(8,true),a(50,true)]).status,MemoryStatus.memorized);
  });
  test('journal JSON preserves exact dates, topics, kind and direction',(){
    VocabularyWord w(String pair)=>VocabularyWord(id:'1',sourceWord:'bread',targetWord:'pan',languagePairKey:pair,topic:'food',createdAt:start,kind:'phrase');
    final r=MemoryRecord(word:w('en_es'),topics:['food','travel'],attempts:[a(0,true),a(1,false,assisted:true)]);
    final restored=MemoryRecord.fromJson(jsonDecode(jsonEncode(r.toJson())) as Map<String,dynamic>);
    expect(restored.key,r.key);expect(restored.topics,['food','travel']);
    expect(restored.attempts.first.at,start);expect(restored.assisted,1);
    expect(MemoryRecord.keyFor(w('es_en')),isNot(r.key));
  });
}
