import 'package:wordweaver/models/memory_record.dart';
import 'package:wordweaver/models/vocabulary_word.dart';

enum ReviewReason { forgotten, overdue, consolidating, newWord, masteredReview }

class DailyReviewItem {
  const DailyReviewItem(this.word,this.reason,this.due);
  final VocabularyWord word;
  final ReviewReason reason;
  final DateTime due;
}
class DailyReview {
  static DateTime dueAt(MemoryRecord r,DateTime now){
    final attempts=r.attempts.where((a)=>!a.assisted).toList()..sort((a,b)=>a.at.compareTo(b.at));
    if(attempts.isEmpty)return now;
    final last=attempts.last.at;
    final a=r.assessment;
    if(!attempts.last.correct)return last.add(const Duration(hours:4));
    if(a.status==MemoryStatus.memorized)return last.add(const Duration(days:14));
    final start=a.windowStart;
    if(start!=null&&a.firstWeek>=2&&a.secondWeek==0&&now.isBefore(start.add(const Duration(days:7)))){
      return start.add(const Duration(days:7));
    }
    return last.add(const Duration(hours:20));
  }
  static List<DailyReviewItem> plan(Iterable<VocabularyWord> catalog,Iterable<MemoryRecord> records,
      DateTime now,{int limit=20,int newLimit=5,MemorySkill? skill}){
    if(limit<=0)return [];
    final words=<String,VocabularyWord>{};
    for(final w in catalog){words.putIfAbsent(MemoryRecord.keyFor(w),()=>w);}
    final history=<String,MemoryRecord>{};
    for(final r in records){
      final scoped=r.scoped(skill:skill);
      if(scoped!=null)history[r.key]=scoped;
    }
    final due=<DailyReviewItem>[],fresh=<DailyReviewItem>[];
    for(final e in words.entries){
      final r=history[e.key];
      if(r==null){fresh.add(DailyReviewItem(e.value,ReviewReason.newWord,now));continue;}
      final date=dueAt(r,now);
      if(date.isAfter(now))continue;
      final reason=r.assessment.status==MemoryStatus.notMemorized?ReviewReason.forgotten:
          r.assessment.status==MemoryStatus.memorized?ReviewReason.masteredReview:
          r.attempts.where((a)=>!a.assisted).isEmpty||now.difference(date)>=const Duration(days:2)?
          ReviewReason.overdue:ReviewReason.consolidating;
      due.add(DailyReviewItem(e.value,reason,date));
    }
    due.sort((a,b){final p=a.reason.index.compareTo(b.reason.index);return p!=0?p:a.due.compareTo(b.due);});
    // Stable daily rotation: not always the first vocabulary items.
    fresh.sort((a,b)=>MemoryRecord.keyFor(a.word).compareTo(MemoryRecord.keyFor(b.word)));
    if(fresh.isNotEmpty){
      final start=DateTime.utc(now.year,now.month,now.day).millisecondsSinceEpoch~/86400000 % fresh.length;
      final rotated=[...fresh.skip(start),...fresh.take(start)];
      fresh..clear()..addAll(rotated);
    }
    final selected=due.take(limit).toList();
    selected.addAll(fresh.take((limit-selected.length).clamp(0,newLimit.clamp(0,limit)).toInt()));
    return selected;
  }
}
