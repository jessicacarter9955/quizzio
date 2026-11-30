import 'package:wordweaver/models/memory_record.dart';

class MemoryStatistics {
  MemoryStatistics(Iterable<MemoryRecord> input):records=List.unmodifiable(input);
  final List<MemoryRecord> records;
  int count(MemoryStatus status)=>records.where((r)=>r.assessment.status==status).length;
  int get correct=>records.fold(0,(n,r)=>n+r.correct);
  int get wrong=>records.fold(0,(n,r)=>n+r.wrong);
  int get assisted=>records.fold(0,(n,r)=>n+r.assisted);
  int get attempts=>correct+wrong;
  double? get accuracy=>attempts==0?null:correct/attempts;
  int get memorized=>count(MemoryStatus.memorized);
  int get learning=>count(MemoryStatus.learning);
  int get notMemorized=>count(MemoryStatus.notMemorized);
  MemoryStatistics filter({String? pair,MemorySkill? skill,Set<String>? categories})=>MemoryStatistics(
    records.where((r)=>pair==null||r.word.languagePairKey==pair)
      .map((r)=>r.scoped(skill:skill,categories:categories)).whereType<MemoryRecord>());
  Map<String,MemoryStatistics> get byPair=>{
    for(final p in records.map((r)=>r.word.languagePairKey).toSet()) p:filter(pair:p),
  };
  Map<String,MemoryStatistics> get byTopic=>{
    for(final t in records.expand((r)=>r.topics).toSet()) t:filter(categories:{t}),
  };
  Map<MemorySkill,MemoryStatistics> get bySkill=>{
    for(final s in MemorySkill.values) s:filter(skill:s),
  };
  static DateTime day(DateTime d){final l=d.toLocal();return DateTime(l.year,l.month,l.day);}
  Map<DateTime,List<int>> daily(int days,DateTime now){
    final end=day(now);
    final result=<DateTime,List<int>>{
      for(var i=days-1;i>=0;i--) DateTime(end.year,end.month,end.day-i):[0,0],
    };
    for(final r in records){
      for(final a in r.attempts.where((a)=>!a.assisted)){
        final row=result[day(a.at)];
        if(row!=null)row[a.correct?0:1]++;
      }
    }
    return result;
  }
}
