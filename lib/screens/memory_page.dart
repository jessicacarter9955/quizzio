import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:wordweaver/models/memory_record.dart';
import 'package:wordweaver/models/language.dart';
import 'package:wordweaver/services/word_mistake_service.dart';
import 'package:wordweaver/services/topic_service.dart';
import 'package:wordweaver/services/language_service.dart';
import 'package:wordweaver/services/stats_service.dart';
import 'package:wordweaver/services/mnemonic_progress_service.dart';

String memoryLabel(MemoryStatus status) => switch(status) {
  MemoryStatus.memorized => 'Memorized',
  MemoryStatus.learning => 'Learning',
  MemoryStatus.notMemorized => 'Not memorized',
};
Color memoryColor(MemoryStatus status) => switch(status) {
  MemoryStatus.memorized => const Color(0xFF30815D),
  MemoryStatus.learning => const Color(0xFFB17B0D),
  MemoryStatus.notMemorized => const Color(0xFFC74755),
};
String memoryPair(String key) {
  String name(String code) {
    for (final l in Language.supported) { if (l.code == code) return l.flag+' '+l.name; }
    return code;
  }
  return key.split('_').map(name).join(' → ');
}
String memoryTopic(String id) {
  for (final t in TopicService().topics) { if (t.id == id) return t.name; }
  return id;
}
String memoryDate(DateTime? at) => at == null ? '—' : DateFormat('dd MMM yyyy, HH:mm').format(at.toLocal());

class MemoryPage extends StatefulWidget {
  const MemoryPage({super.key});
  @override
  State<MemoryPage> createState() => _MemoryPageState();
}
class _MemoryPageState extends State<MemoryPage> {
  final _service = WordMistakeService();
  bool _ready = false;
  String _pair = '', _query = '', _kind = '';
  final Set<MemoryStatus> _states = {};
  Set<String>? _categories;

  @override
  void initState() {
    super.initState();
    Future.wait([_service.ready, TopicService().ready, LanguageService().initialize()]).then((_) {
      if (!mounted) return;
      final current = LanguageService().currentLanguagePairKey;
      final pairs = _service.memoryRecords.map((r)=>r.word.languagePairKey).toSet();
      setState(() { _pair = pairs.contains(current) ? current : ''; _ready = true; });
    });
  }

  Future<void> _chooseCategories(List<String> available) async {
    final picked = Set<String>.from(_categories ?? available);
    final result = await showModalBottomSheet<Set<String>>(context: context,
      isScrollControlled: true, showDragHandle: true,
      builder: (context) => StatefulBuilder(builder: (context,setLocal) =>
        SafeArea(child: SizedBox(height: MediaQuery.sizeOf(context).height * .65,
          child: Padding(padding:const EdgeInsets.fromLTRB(20,0,20,16),
            child: Column(crossAxisAlignment:CrossAxisAlignment.stretch,children:[
              Row(children:[
                const Expanded(child:Text('Categories',style:TextStyle(fontSize:18,fontWeight:FontWeight.w600))),
                TextButton(onPressed:()=>setLocal(()=>picked.addAll(available)),child:const Text('All')),
                TextButton(onPressed:()=>setLocal(picked.clear),child:const Text('Clear')),
              ]),
              Expanded(child:ListView.builder(itemCount:available.length,itemBuilder:(_,i){
                final c=available[i];
                return CheckboxListTile(value:picked.contains(c),title:Text(memoryTopic(c)),controlAffinity:ListTileControlAffinity.leading,
                  onChanged:(v)=>setLocal(()=>v==true?picked.add(c):picked.remove(c)));
              })),
              FilledButton(onPressed:()=>Navigator.pop(context,picked),child:const Text('Apply')),
            ]),
          ),
        )),
      ));
    if (result != null && mounted) setState(()=>_categories=result.length==available.length?null:result);
  }

  void _detail(MemoryRecord r) {
    final attempts = r.attempts.reversed.toList();
    showModalBottomSheet<void>(context:context,isScrollControlled:true,showDragHandle:true,
      builder:(context)=>SafeArea(child:SizedBox(height:MediaQuery.sizeOf(context).height*.72,
        child:Padding(padding:const EdgeInsets.fromLTRB(20,0,20,16),child:Column(crossAxisAlignment:CrossAxisAlignment.stretch,children:[
          Text(r.word.sourceWord,style:Theme.of(context).textTheme.titleLarge),
          Text(r.word.targetWord,style:Theme.of(context).textTheme.titleMedium),
          const SizedBox(height:8),
          Text(memoryPair(r.word.languagePairKey)),
          Text(r.topics.map(memoryTopic).join(' · ')),
          const SizedBox(height:12),
          Text(memoryLabel(r.assessment.status),style:TextStyle(color:memoryColor(r.assessment.status),fontWeight:FontWeight.w600)),
          Text('Week 1: '+r.assessment.firstWeek.toString()+'/2   ·   Week 2: '+r.assessment.secondWeek.toString()+'/2'),
          if(r.assessment.secondWeekStart!=null && r.assessment.status!=MemoryStatus.memorized)
            Text('Week 2 opens: '+memoryDate(r.assessment.secondWeekStart)),
          if(r.legacy) const Text('Earlier aggregate history preserved; only dated answers establish mastery.',style:TextStyle(fontSize:12)),
          const SizedBox(height:12),
          Expanded(child:attempts.isEmpty?const Center(child:Text('No dated answers yet')):
            ListView.separated(itemCount:attempts.length,separatorBuilder:(_,_)=>const Divider(height:1),itemBuilder:(_,i){
              final a=attempts[i];
              return ListTile(contentPadding:EdgeInsets.zero,
                leading:Icon(a.assisted?Icons.visibility_outlined:a.correct?Icons.check_circle_outline:Icons.cancel_outlined,
                  color:a.assisted?Colors.grey:a.correct?memoryColor(MemoryStatus.memorized):memoryColor(MemoryStatus.notMemorized)),
                title:Text(a.assisted?'Assisted · not scored':a.correct?'Correct':'Incorrect'),
                subtitle:Text(a.mode+' · '+memoryDate(a.at)+'\n'+memoryTopic(a.topic)+(a.subtopic.isEmpty?'':' / '+a.subtopic)));
            })),
        ])),
      )));
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(appBar:AppBar(title:const Text('Memory Recall'),centerTitle:true),
      body:!_ready?const Center(child:CircularProgressIndicator()):ListenableBuilder(listenable:_service,builder:(context,_){
        final all=_service.memoryRecords;
        final pairs=all.map((r)=>r.word.languagePairKey).toSet().toList()..sort();
        final pair=pairs.contains(_pair)?_pair:'';
        final scope=all.where((r)=>(pair.isEmpty||r.word.languagePairKey==pair)&&(_kind.isEmpty||r.word.kind==_kind)).toList();
        final cats=scope.expand((r)=>r.topics).toSet().toList()..sort((a,b)=>memoryTopic(a).compareTo(memoryTopic(b)));
        final categoryScope=scope.where((r)=>_categories==null||r.topics.any(_categories!.contains)).toList();
        final counts={for(final status in MemoryStatus.values) status:categoryScope.where((r)=>r.assessment.status==status).length};
        final visible=categoryScope.where((r)=>(_states.isEmpty||_states.contains(r.assessment.status))&&
          (_query.isEmpty||[r.word.sourceWord,r.word.targetWord,...r.topics.map(memoryTopic),r.word.subtopic].join(' ').toLowerCase().contains(_query))).toList()
          ..sort((a,b){
            final priority={MemoryStatus.notMemorized:0,MemoryStatus.learning:1,MemoryStatus.memorized:2};
            final c=priority[a.assessment.status]!.compareTo(priority[b.assessment.status]!);
            return c!=0?c:a.word.sourceWord.toLowerCase().compareTo(b.word.sourceWord.toLowerCase());
          });
        if(all.isEmpty)return const Center(child:Padding(padding:EdgeInsets.all(28),child:Text('Complete a vocabulary exercise to start your memory history.',textAlign:TextAlign.center)));
        return SafeArea(child:Padding(padding:const EdgeInsets.fromLTRB(20,8,20,12),child:Column(crossAxisAlignment:CrossAxisAlignment.stretch,children:[
          DropdownButton<String>(isExpanded:true,value:pair,
            items:[const DropdownMenuItem(value:'',child:Text('All practiced language pairs')),
              for(final p in pairs) DropdownMenuItem(value:p,child:Text(memoryPair(p),overflow:TextOverflow.ellipsis))],
            onChanged:(v)=>setState((){_pair=v??'';_categories=null;})),
          Row(children:[
            Expanded(child:OutlinedButton.icon(onPressed:()=>_chooseCategories(cats),icon:const Icon(Icons.filter_list),
              label:Text(_categories==null?'All categories':_categories!.length.toString()+' categories',overflow:TextOverflow.ellipsis))),
            const SizedBox(width:8),
            Expanded(child:DropdownButton<String>(isExpanded:true,value:_kind,
              items:const [DropdownMenuItem(value:'',child:Text('Words + phrases')),DropdownMenuItem(value:'word',child:Text('Words')),DropdownMenuItem(value:'phrase',child:Text('Phrases'))],
              onChanged:(v)=>setState((){_kind=v??'';_categories=null;}))),
          ]),
          const SizedBox(height:8),
          Wrap(spacing:6,runSpacing:4,children:[
            FilterChip(label:const Text('All'),selected:_states.isEmpty,onSelected:(_)=>setState(_states.clear)),
            for(final status in MemoryStatus.values)
              FilterChip(visualDensity:VisualDensity.compact,
                avatar:Icon(Icons.circle,size:10,color:memoryColor(status)),
                label:Text(memoryLabel(status)+' '+counts[status].toString()),
                selected:_states.contains(status),onSelected:(v)=>setState(()=>v?_states.add(status):_states.remove(status))),
          ]),
          const SizedBox(height:8),
          TextField(decoration:const InputDecoration(prefixIcon:Icon(Icons.search),hintText:'Search',isDense:true,border:OutlineInputBorder()),
            onChanged:(v)=>setState(()=>_query=v.trim().toLowerCase())),
          const SizedBox(height:8),
          Text(visible.length.toString()+' items · 2 + 2 weekly recalls',style:Theme.of(context).textTheme.labelMedium),
          const SizedBox(height:4),
          Expanded(child:visible.isEmpty?const Center(child:Text('No matching items')):ListView.builder(itemCount:visible.length,itemBuilder:(context,i){
            final r=visible[i], a=r.assessment;
            return Card(elevation:0,margin:const EdgeInsets.only(bottom:8),child:ListTile(
              onTap:()=>_detail(r),
              leading:Icon(Icons.circle,size:13,color:memoryColor(a.status)),
              title:Text(r.word.sourceWord,style:const TextStyle(fontWeight:FontWeight.w600)),
              subtitle:Column(crossAxisAlignment:CrossAxisAlignment.start,children:[
                Text(r.word.targetWord),
                Text(memoryPair(r.word.languagePairKey)+' · '+r.topics.map(memoryTopic).join(' / '),style:Theme.of(context).textTheme.labelSmall),
                const SizedBox(height:4),
                Text(memoryLabel(a.status)+' · '+a.firstWeek.toString()+'/2 | '+a.secondWeek.toString()+'/2',
                  style:TextStyle(color:memoryColor(a.status),fontSize:12,fontWeight:FontWeight.w500)),
              ]),
              trailing:const Icon(Icons.chevron_right),
            ));
          })),
          FilledButton(onPressed:visible.isEmpty?null:()=>Navigator.push(context,MaterialPageRoute(builder:(_)=>_MemoryReviewPage(rows:visible))),
            child:Text('Recall ('+visible.length.toString()+')')),
        ])));
      }));
  }
}

class _MemoryReviewPage extends StatefulWidget {
  const _MemoryReviewPage({required this.rows});
  final List<MemoryRecord> rows;
  @override
  State<_MemoryReviewPage> createState()=>_MemoryReviewPageState();
}
class _MemoryReviewPageState extends State<_MemoryReviewPage> {
  int _index=0, _correct=0;
  bool _revealed=false,_busy=false;
  Future<void> _answer(bool correct) async {
    if(_busy||!_revealed)return;
    setState(()=>_busy=true);
    final word=widget.rows[_index].word;
    await WordMistakeService().recordAnswer(word:word,isCorrect:correct,mode:'memory-recall');
    await StatsService().recordAnswer(isCorrect:correct,topicId:word.topic,languagePairKey:word.languagePairKey);
    await MnemonicProgressService().record(word,correct);
    if(!mounted)return;
    setState((){if(correct)_correct++;_index++;_revealed=false;_busy=false;});
  }
  @override
  Widget build(BuildContext context){
    final done=_index>=widget.rows.length;
    return Scaffold(appBar:AppBar(title:const Text('Memory Recall'),centerTitle:true),
      body:SafeArea(child:Padding(padding:const EdgeInsets.all(24),child:done?
        Center(child:Column(mainAxisSize:MainAxisSize.min,children:[
          const Icon(Icons.check_circle_outline,size:48),
          const SizedBox(height:16),Text('Review complete',style:Theme.of(context).textTheme.headlineSmall),
          Text(_correct.toString()+' / '+widget.rows.length.toString()+' recalled'),
          const SizedBox(height:20),FilledButton(onPressed:()=>Navigator.pop(context),child:const Text('Back to Memory')),
        ])):
        Column(crossAxisAlignment:CrossAxisAlignment.stretch,children:[
          Text((_index+1).toString()+' / '+widget.rows.length.toString(),textAlign:TextAlign.center),
          const SizedBox(height:8),LinearProgressIndicator(value:_index/widget.rows.length),
          const SizedBox(height:16),Text(memoryPair(widget.rows[_index].word.languagePairKey),textAlign:TextAlign.center),
          Expanded(child:Card(elevation:0,child:InkWell(onTap:_revealed?null:()=>setState(()=>_revealed=true),child:Padding(padding:const EdgeInsets.all(20),
            child:Column(mainAxisAlignment:MainAxisAlignment.center,children:[
              Text(widget.rows[_index].word.sourceWord,textAlign:TextAlign.center,style:Theme.of(context).textTheme.headlineMedium),
              const SizedBox(height:24),
              if(_revealed)Text(widget.rows[_index].word.targetWord,textAlign:TextAlign.center,style:Theme.of(context).textTheme.headlineSmall),
            ]))))),
          const SizedBox(height:16),
          if(!_revealed)FilledButton(onPressed:()=>setState(()=>_revealed=true),child:const Text('Reveal answer'))
          else Row(children:[
            Expanded(child:OutlinedButton(onPressed:_busy?null:()=>_answer(false),child:const Text('Again'))),
            const SizedBox(width:12),Expanded(child:FilledButton(onPressed:_busy?null:()=>_answer(true),child:const Text('Remembered'))),
          ]),
        ]))));
  }
}
