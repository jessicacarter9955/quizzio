import 'package:flutter_test/flutter_test.dart';
import 'package:wordweaver/models/memory_record.dart';
import 'package:wordweaver/models/memory_statistics.dart';
import 'package:wordweaver/models/vocabulary_word.dart';
void main(){
  final start=DateTime(2026,1,1,12);
  MemoryAttempt event(int d,String mode,bool correct,{bool assisted=false,String topic='food'})=>MemoryAttempt(at:start.add(Duration(days:d)),mode:mode,correct:correct,topic:topic,assisted:assisted);
  MemoryRecord row(String pair,List<MemoryAttempt> attempts)=>MemoryRecord(
    word:VocabularyWord(id:'1',sourceWord:'bread',targetWord:'pan',languagePairKey:pair,topic:'food',createdAt:start),
    topics:attempts.map((a)=>a.topic),attempts:attempts);
  test('combined and independent skill mastery do not leak across modes',(){
    final r=row('en_es',[event(0,'standard',true),event(1,'quiz-touch',true),event(7,'speaking-quiz',true),event(8,'speaking-fill',true)]);
    expect(r.assessment.status,MemoryStatus.memorized);
    expect(r.scoped(skill:MemorySkill.quiz)!.assessment.status,MemoryStatus.learning);
    expect(r.scoped(skill:MemorySkill.speaking)!.assessment.status,MemoryStatus.learning);
    expect(r.scoped(skill:MemorySkill.listening),isNull);
  });
  test('topic and language filter use real events and no invented denominator',(){
    final stats=MemoryStatistics([
      row('en_es',[event(0,'writing',true),event(1,'copy',true,assisted:true),event(2,'listening',false,topic:'travel')]),
      row('es_en',[event(2,'writing',false)]),
    ]);
    expect(stats.attempts,3);expect(stats.assisted,1);expect(stats.correct,1);
    expect(stats.filter(pair:'en_es').attempts,2);
    expect(stats.byTopic['travel']!.wrong,1);
    expect(stats.byTopic['travel']!.records.single.word.topic,'travel');
    expect(stats.bySkill[MemorySkill.writing]!.attempts,2);
    expect(stats.daily(3,start.add(const Duration(days:2))).values.last,[0,2]);
  });
}
