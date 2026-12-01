import 'package:flutter_test/flutter_test.dart';
import 'package:wordweaver/models/daily_review.dart';
import 'package:wordweaver/models/memory_record.dart';
import 'package:wordweaver/models/vocabulary_word.dart';
void main(){
 final now=DateTime.utc(2026,12,1,12);
 VocabularyWord word(String id)=>VocabularyWord(id:id,sourceWord:id,targetWord:'t'+id,languagePairKey:'it_ru',topic:'travel',createdAt:now);
 MemoryAttempt attempt(int hours,bool correct)=>MemoryAttempt(at:now.subtract(Duration(hours:hours)),correct:correct,mode:'quiz-touch',topic:'travel');
 test('forgotten and due items precede new; new cap enforced',(){
   final a=word('a'),b=word('b'),c=word('c'),d=word('d');
   final records=[MemoryRecord(word:a,topics:['travel'],attempts:[attempt(48,false),attempt(24,false)]),
     MemoryRecord(word:b,topics:['travel'],attempts:[attempt(1,true)])];
   final plan=DailyReview.plan([a,b,c,d],records,now,limit:4,newLimit:1);
   expect(plan.length,2);expect(plan.first.word.id,'a');expect(plan.first.reason,ReviewReason.forgotten);
   expect(plan.last.reason,ReviewReason.newWord);
 });
 test('second week opens seven days after anchor',(){
   final a=word('a');
   final r=MemoryRecord(word:a,topics:['travel'],attempts:[attempt(72,true),attempt(48,true)]);
   expect(DailyReview.dueAt(r,now),now.subtract(const Duration(hours:72)).add(const Duration(days:7)));
   expect(DailyReview.plan([a],[r],now,newLimit:0),isEmpty);
 });
 test('skill scope does not borrow quiz history for speaking',(){
   final a=word('a'),r=MemoryRecord(word:word('a'),topics:['travel'],attempts:[attempt(1,true)]);
   expect(DailyReview.plan([a],[r],now,skill:MemorySkill.speaking).single.reason,ReviewReason.newWord);
 });
}
