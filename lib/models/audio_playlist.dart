import 'package:wordweaver/models/vocabulary_word.dart';
import 'package:wordweaver/models/memory_record.dart';

enum PlaylistRepeat { off, all, one }
enum PlaylistVoice { target, source, both }

class AudioPlaylist {
  AudioPlaylist({required this.id,required this.name,required Iterable<VocabularyWord> words,
    required this.createdAt,this.quiz=false,this.repeat=PlaylistRepeat.all,
    this.voice=PlaylistVoice.both,this.speed=0.45,this.gap=2,this.shuffle=false})
      : words=List.unmodifiable(distinct(words));
  final String id,name;
  final List<VocabularyWord> words;
  final DateTime createdAt;
  final bool quiz,shuffle;
  final PlaylistRepeat repeat;
  final PlaylistVoice voice;
  final double speed;
  final int gap;
  static List<VocabularyWord> distinct(Iterable<VocabularyWord> words){
    final map=<String,VocabularyWord>{};
    for(final w in words){map.putIfAbsent(MemoryRecord.keyFor(w),()=>w);}
    return map.values.toList();
  }
  static AudioPlaylist draft(String name,Iterable<VocabularyWord> words,{bool quiz=false})=>AudioPlaylist(
    id:DateTime.now().microsecondsSinceEpoch.toString(),name:name,words:words,createdAt:DateTime.now(),quiz:quiz);
  AudioPlaylist copyWith({String? id,String? name,bool? quiz,PlaylistRepeat? repeat,PlaylistVoice? voice,double? speed,int? gap,bool? shuffle})=>AudioPlaylist(
    id:id??this.id,name:name??this.name,words:words,createdAt:createdAt,quiz:quiz??this.quiz,
    repeat:repeat??this.repeat,voice:voice??this.voice,speed:speed??this.speed,gap:gap??this.gap,shuffle:shuffle??this.shuffle);
  static int? nextIndex(int current,int length,PlaylistRepeat repeat){
    if(length==0)return null;
    if(repeat==PlaylistRepeat.one)return current;
    if(current+1<length)return current+1;
    return repeat==PlaylistRepeat.all?0:null;
  }
  factory AudioPlaylist.fromJson(Map<String,dynamic> j)=>AudioPlaylist(
    id:j['id'] as String,name:j['name'] as String,
    words:(j['words'] as List).map((w)=>VocabularyWord.fromJson(Map<String,dynamic>.from(w as Map))),
    createdAt:DateTime.parse(j['createdAt'] as String),quiz:j['quiz']==true,
    repeat:PlaylistRepeat.values.firstWhere((v)=>v.name==j['repeat'],orElse:()=>PlaylistRepeat.all),
    voice:PlaylistVoice.values.firstWhere((v)=>v.name==j['voice'],orElse:()=>PlaylistVoice.both),
    speed:((j['speed'] as num?)?.toDouble()??0.45).clamp(0.25,0.65).toDouble(),
    gap:((j['gap'] as num?)?.toInt()??2).clamp(0,8).toInt(),shuffle:j['shuffle']==true);
  Map<String,dynamic> toJson()=>{'id':id,'name':name,'words':words.map((w)=>w.toJson()).toList(),
    'createdAt':createdAt.toIso8601String(),'quiz':quiz,'repeat':repeat.name,'voice':voice.name,
    'speed':speed,'gap':gap,'shuffle':shuffle};
}
