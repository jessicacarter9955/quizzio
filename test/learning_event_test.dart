import 'package:flutter_test/flutter_test.dart';
import 'package:wordweaver/models/learning_event.dart';
import 'package:wordweaver/models/memory_record.dart';
import 'package:wordweaver/models/vocabulary_word.dart';
void main(){
 test('cross-device deterministic event round-trip and separate skills',(){
  final date=DateTime.utc(2026,12,1,1,2,3,456);
  final word=VocabularyWord(id:'sample',sourceWord:'Hello',targetWord:'Ciao',languagePairKey:'en_it',topic:'conversation',createdAt:date);
  final a=MemoryAttempt(at:date,correct:true,mode:'quiz-touch',topic:'conversation');
  final e=LearningEvent(word,a);
  expect(e.id.length,64);
  expect(LearningEvent.fromRow(e.toRow('owner')).id,e.id);
  expect(LearningEvent(word,MemoryAttempt(at:date,correct:true,mode:'writing',topic:'conversation')).id,isNot(e.id));
  expect(()=>LearningEvent.fromRow({...e.toRow('owner'),'event_id':'bad'}),throwsFormatException);
 });
}
