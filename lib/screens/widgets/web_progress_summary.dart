import 'package:flutter/material.dart';
import 'package:wordweaver/services/language_service.dart';
import 'package:wordweaver/services/vocabulary_service.dart';
import 'package:wordweaver/services/mnemonic_progress_service.dart';
import 'package:wordweaver/services/word_mistake_service.dart';
import 'package:wordweaver/services/word_difficulty_service.dart';
import 'package:wordweaver/services/topic_service.dart';
import 'package:wordweaver/services/pattern_engine.dart';
import 'package:wordweaver/models/vocabulary_word.dart';

class WebProgressSummary extends StatefulWidget {
  const WebProgressSummary({super.key});
  @override
  State<WebProgressSummary> createState() => _WebProgressSummaryState();
}
class _WebProgressSummaryState extends State<WebProgressSummary> {
  bool _ready=false, _phrases=false;
  final _progress=MnemonicProgressService();
  final _mistakes=WordMistakeService();
  final _ratings=WordDifficultyService();
  final _vocabulary=VocabularyService();
  @override
  void initState() {
    super.initState();
    Future.wait([_progress.ready,_mistakes.ready,_ratings.ready,_vocabulary.ready,TopicService().ready,LanguageService().initialize()]).then((_) {if(mounted)setState(()=>_ready=true);});
  }
  @override
  Widget build(BuildContext context) {
    if(!_ready)return const Center(child:CircularProgressIndicator());
    final pair=LanguageService().currentLanguagePair;
    if(pair==null)return const SizedBox.shrink();
    final words=_vocabulary.getCatalogWords(pair.key,kind:_phrases?'phrase':'word');
    final previous=_mistakes.records.where((r)=>r.pairKey==pair.key).map((r)=>r.key).toSet();
    bool practiced(VocabularyWord w)=>_progress.practiced(w)||previous.contains(PatternEngine.identity(w));
    final n=words.where(practiced).length;
    final mastered=words.where(_progress.mastered).length;
    final topics=words.map((w)=>w.topic).toSet().toList()..sort();
    final labels={for(final t in TopicService().topics)t.id:t.name};
    Widget metric(String title,int v)=>Expanded(child:Card(elevation:0,child:Padding(padding:const EdgeInsets.symmetric(vertical:12,horizontal:6),child:Column(children:[Text(v.toString(),style:Theme.of(context).textTheme.titleLarge),Text(title,textAlign:TextAlign.center,style:Theme.of(context).textTheme.labelSmall)]))));
    return Column(crossAxisAlignment:CrossAxisAlignment.stretch,children:[
      Text('Progress',style:Theme.of(context).textTheme.titleLarge),
      Text(pair.source.name+' → '+pair.target.name),
      const SizedBox(height:12),
      SegmentedButton<bool>(segments:const [ButtonSegment(value:false,label:Text('Words')),ButtonSegment(value:true,label:Text('Phrases'))],selected:{_phrases},onSelectionChanged:(v)=>setState(()=>_phrases=v.first)),
      const SizedBox(height:8),
      Row(children:[metric('Practiced',n),metric('Mastered',mastered),metric('Not practiced',words.length-n)]),
      Text('Due now: '+words.where((w)=>_progress.practiced(w)&&_progress.due(w)).length.toString()),
      const SizedBox(height:8),
      Wrap(spacing:12,children:[for(final d in WordDifficulty.values) Text(d.name+': '+words.where((w)=>_ratings.getDifficulty(w)==d).length.toString())]),
      ExpansionTile(tilePadding:EdgeInsets.zero,title:const Text('By category'),children:[
        for(final t in topics) ListTile(dense:true,contentPadding:EdgeInsets.zero,title:Text(labels[t]??t),subtitle:LinearProgressIndicator(value:words.where((w)=>w.topic==t&&practiced(w)).length/words.where((w)=>w.topic==t).length),trailing:Text(words.where((w)=>w.topic==t&&practiced(w)).length.toString()+'/'+words.where((w)=>w.topic==t).length.toString()))
      ]),
    ]);
  }
}
