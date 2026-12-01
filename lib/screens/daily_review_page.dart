import 'package:flutter/material.dart';
import 'package:wordweaver/models/memory_record.dart';
import 'package:wordweaver/models/daily_review.dart';
import 'package:wordweaver/screens/memory_skill_review_page.dart';
import 'package:wordweaver/services/language_service.dart';
import 'package:wordweaver/services/topic_service.dart';
import 'package:wordweaver/services/vocabulary_service.dart';
import 'package:wordweaver/services/word_mistake_service.dart';

class DailyReviewPage extends StatefulWidget {
  const DailyReviewPage({super.key});
  @override State<DailyReviewPage> createState()=>_DailyReviewPageState();
}
class _DailyReviewPageState extends State<DailyReviewPage>{
  bool _ready=false,_selectedOnly=false;
  int _limit=20,_newLimit=5;
  MemorySkill _skill=MemorySkill.recall;
  bool _allSkills=true;
  final _memory=WordMistakeService();
  @override void initState(){super.initState();Future.wait([_memory.ready,VocabularyService().ready,TopicService().ready]).then((_){if(mounted)setState(()=>_ready=true);});}
  String _reason(ReviewReason reason)=>switch(reason){
    ReviewReason.forgotten=>'Forgotten',ReviewReason.overdue=>'Overdue',
    ReviewReason.consolidating=>'Consolidation',ReviewReason.newWord=>'New',
    ReviewReason.masteredReview=>'Mastered · maintenance',
  };
  @override Widget build(BuildContext context){
    final pair=LanguageService().currentLanguagePairKey;
    final selected=TopicService().getSelectedTopics().map((t)=>t.id).toSet();
    return Scaffold(appBar:AppBar(title:const Text('Daily Smart Review')),body:!_ready?const Center(child:CircularProgressIndicator()):
      ListenableBuilder(listenable:_memory,builder:(context,_){
        final words=VocabularyService().getCatalogWords(pair,topics:_selectedOnly&&selected.isNotEmpty?selected:null);
        final plan=DailyReview.plan(words,_memory.memoryRecords,DateTime.now(),limit:_limit,newLimit:_newLimit,skill:_allSkills?null:_skill);
        return ListView(padding:const EdgeInsets.all(20),children:[
          Text(pair.replaceAll('_',' → '),style:Theme.of(context).textTheme.titleLarge),
          const Text('A daily queue of forgotten, due and new items. Mastery still requires two correct answers in each of two successive weeks.'),
          const SizedBox(height:12),
          SwitchListTile(contentPadding:EdgeInsets.zero,title:const Text('Selected topics only'),value:_selectedOnly,onChanged:(v)=>setState(()=>_selectedOnly=v)),
          DropdownButtonFormField<int>(initialValue:_limit,decoration:const InputDecoration(labelText:'Session size'),items:[for(final n in [10,20,30,50])DropdownMenuItem(value:n,child:Text(n.toString()))],onChanged:(v)=>setState(()=>_limit=v!)),
          DropdownButtonFormField<int>(initialValue:_newLimit,decoration:const InputDecoration(labelText:'Maximum new items'),items:[for(final n in [0,5,10,20])DropdownMenuItem(value:n,child:Text(n.toString()))],onChanged:(v)=>setState(()=>_newLimit=v!)),
          DropdownButtonFormField<MemorySkill>(initialValue:_skill,decoration:const InputDecoration(labelText:'Practice skill'),items:[for(final s in MemorySkill.values)DropdownMenuItem(value:s,child:Text(s.label))],onChanged:(v)=>setState(()=>_skill=v!)),
          SwitchListTile(contentPadding:EdgeInsets.zero,title:const Text('Schedule using combined skills'),subtitle:const Text('Off: use only attempts for the selected skill.'),value:_allSkills,onChanged:(v)=>setState(()=>_allSkills=v)),
          Wrap(spacing:8,runSpacing:8,children:[for(final r in ReviewReason.values)Chip(label:Text(_reason(r)+' · '+plan.where((i)=>i.reason==r).length.toString()))]),
          const SizedBox(height:12),
          FilledButton.icon(onPressed:plan.isEmpty?null:()async{
            await Navigator.push(context,MaterialPageRoute(builder:(_)=>MemorySkillReviewPage(words:plan.map((i)=>i.word).toList(),initialSkill:_skill)));
            if(mounted)setState((){});
          },icon:const Icon(Icons.play_arrow),label:Text('Start '+plan.length.toString()+' items')),
          if(plan.isEmpty)const Padding(padding:EdgeInsets.all(12),child:Text('No due items for this selection. Try another skill, topic or allow new items.')),
          for(final i in plan)ListTile(contentPadding:EdgeInsets.zero,title:Text(i.word.sourceWord),subtitle:Text(i.word.targetWord),trailing:Text(_reason(i.reason),style:Theme.of(context).textTheme.labelSmall)),
        ]);
      }));
  }
}
