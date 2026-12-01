import 'package:flutter/material.dart';
import 'package:video_player/video_player.dart';
import 'package:wordweaver/models/vocabulary_word.dart';
import 'package:wordweaver/models/memory_record.dart';
import 'package:wordweaver/services/social_studio_api.dart';
import 'package:wordweaver/services/script_display.dart';
import 'package:wordweaver/services/vocabulary_service.dart';
import 'package:wordweaver/services/language_service.dart';
import 'package:wordweaver/services/topic_service.dart';
import 'package:wordweaver/services/word_mistake_service.dart';
import 'package:wordweaver/services/playlist_service.dart';

class SocialStudioPage extends StatefulWidget {
  const SocialStudioPage({super.key, this.seedWords});
  final List<VocabularyWord>? seedWords;
  @override State<SocialStudioPage> createState()=>_SocialStudioPageState();
}

class _SocialStudioPageState extends State<SocialStudioPage> {
  final _endpoint=TextEditingController(),_token=TextEditingController(),_caption=TextEditingController();
  SocialStudioApi? _api;
  bool _ready=false,_busy=false;
  String? _error,_topic,_playlist;
  String _pair='en_es',_kind='all',_format='word',_theme='yellow',_ratio='9:16';
  MemoryStatus? _memory;
  DateTime? _date;
  final _channels=<String>{};
  final _selected=<String,VocabularyWord>{};
  List<Map<String,dynamic>> _jobs=[];
  final _vocab=VocabularyService();
  @override void initState(){
    super.initState();
    Future.wait([_vocab.ready,TopicService().ready,WordMistakeService().ready,PlaylistService().ready]).then((_){
      if(!mounted)return;
      setState((){
        _pair=widget.seedWords?.firstOrNull?.languagePairKey??LanguageService().currentLanguagePairKey;
        for(final w in (widget.seedWords??[]).take(10)){_selected[MemoryRecord.keyFor(w)]=w;}
        _ready=true;
      });
    });
  }
  @override void dispose(){_endpoint.dispose();_token.dispose();_caption.dispose();super.dispose();}
  Future<void> _run(Future<void> Function() task)async{
    if(_busy)return;
    setState((){_busy=true;_error=null;});
    try{await task();}catch(e){if(mounted)setState(()=>_error=e.toString());}
    finally{if(mounted)setState(()=>_busy=false);}
  }
  Future<void> _connect() async=>_run(()async{
    final api=SocialStudioApi(_endpoint.text,_token.text.trim());
    final jobs=await api.jobs();
    if(mounted)setState((){_api=api;_jobs=jobs;_token.clear();});
  });
  Future<void> _refresh()async{
    final jobs=await _api!.jobs();
    if(mounted)setState(()=>_jobs=jobs);
  }
  String _topicName(String id){
    for(final t in TopicService().topics){if(t.id==id)return t.name;}
    return id;
  }
  List<VocabularyWord> _pool(){
    Iterable<VocabularyWord> words;
    if(_playlist!=null){
      words=PlaylistService().items.where((p)=>p.id==_playlist).expand((p)=>p.words);
    }else if(_memory!=null){
      words=WordMistakeService().memoryRecords.where((r)=>r.assessment.status==_memory&&r.word.languagePairKey==_pair).map((r)=>r.word);
    }else{
      words=_vocab.getCatalogWords(_pair,kind:_kind=='all'?null:_kind);
    }
    return words.where((w)=>(_topic==null||w.topic==_topic)&&(_kind=='all'||w.kind==_kind)).toList();
  }
  Future<void> _pickDate()async{
    final now=DateTime.now();
    final day=await showDatePicker(context:context,initialDate:_date??now.add(const Duration(days:1)),firstDate:now,lastDate:now.add(const Duration(days:365)));
    if(day==null||!mounted)return;
    final time=await showTimePicker(context:context,initialTime:const TimeOfDay(hour:9,minute:0));
    if(time==null||!mounted)return;
    setState(()=>_date=DateTime(day.year,day.month,day.day,time.hour,time.minute));
  }
  Map<String,dynamic> _entry(VocabularyWord w){
    final codes=w.languagePairKey.split('_');
    final options=_vocab.getCatalogWords(w.languagePairKey,kind:w.kind)
      .map((x)=>x.targetWord).where((x)=>x.trim().toLowerCase()!=w.targetWord.trim().toLowerCase()).toSet().toList()..shuffle();
    return {'source':w.sourceWord,'target':w.targetWord,'source_native':ScriptDisplay.original(codes.first,w.sourceWord,rowId:w.id),
      'target_native':ScriptDisplay.original(codes.last,w.targetWord,rowId:w.id),
      'pair':w.languagePairKey,'topic':_topicName(w.topic),'kind':w.kind,
      'distractors':_format=='quiz'?options.take(2).toList():<String>[]};
  }
  Future<void> _create()async=>_run(()async{
    final entries=_selected.values.toList();
    if(entries.isEmpty)return;
    if(_date!=null&&!_date!.isAfter(DateTime.now()))throw StateError('Select a future date.');
    final job=await _api!.create({'format':_format,'theme':_theme,'ratio':_ratio,
      'entries':entries.map(_entry).toList(),'caption':_caption.text,'channels':_channels.toList(),
      'scheduled_at':_date?.toUtc().toIso8601String()});
    await _refresh();
    await _api!.action(job['id'].toString(),'render');
    await _refresh();
  });
  Future<void> _action(Map<String,dynamic> job,String action)async{
    if(action=='handoff'){
      final confirmed=await showDialog<bool>(context:context,builder:(c)=>AlertDialog(
        title:const Text('Schedule real social posts?'),
        content:const Text('This sends the reviewed media and caption to the configured social channels through Postiz. Only continue if the content, date and accounts are correct.'),
        actions:[TextButton(onPressed:()=>Navigator.pop(c,false),child:const Text('Cancel')),
          FilledButton(onPressed:()=>Navigator.pop(c,true),child:const Text('Schedule'))]));
      if(confirmed!=true||!mounted)return;
    }
    await _run(()async{await _api!.action(job['id'].toString(),action);await _refresh();});
  }
  Widget _dropdown(String label,String current,Map<String,String> items,ValueChanged<String?> change)=>DropdownButtonFormField<String>(
    initialValue:current,decoration:InputDecoration(labelText:label),isExpanded:true,
    items:items.entries.map((e)=>DropdownMenuItem(value:e.key,child:Text(e.value,overflow:TextOverflow.ellipsis))).toList(),onChanged:_busy?null:change);
  @override Widget build(BuildContext context){
    final api=_api;
    final pool=_ready?_pool():<VocabularyWord>[];
    final theme=Theme.of(context);
    return Scaffold(appBar:AppBar(title:const Text('Content Studio'),actions:[
      if(api!=null)IconButton(icon:const Icon(Icons.refresh),onPressed:_busy?null:()=>_run(_refresh)),
    ]),body:SafeArea(child:!_ready?const Center(child:CircularProgressIndicator()):ListView(padding:const EdgeInsets.all(20),children:[
      Text('Create · Review · Schedule',style:theme.textTheme.titleLarge),
      const SizedBox(height:8),
      const Text('Rendering and social scheduling happen on your private backend, not on this device.'),
      if(api==null)...[
        const SizedBox(height:20),
        TextField(controller:_endpoint,decoration:const InputDecoration(labelText:'Backend HTTPS URL',border:OutlineInputBorder()),keyboardType:TextInputType.url),
        const SizedBox(height:12),TextField(controller:_token,obscureText:true,decoration:const InputDecoration(labelText:'Studio access token',border:OutlineInputBorder()),autocorrect:false,enableSuggestions:false),
        const SizedBox(height:12),FilledButton(onPressed:_busy?null:_connect,child:const Text('Connect')),
        const Text('Token is kept in memory only. Use your own trusted HTTPS backend.'),
      ]else...[
        const SizedBox(height:14),Text('Vocabulary · '+_pair,style:theme.textTheme.titleMedium),
        _dropdown('Format',_format,{'word':'Word post','phrase':'Phrase post','carousel':'Carousel','quiz':'Quiz video'},(v)=>setState(()=>_format=v!)),
        _dropdown('Aspect ratio',_ratio,{'9:16':'9:16 vertical','4:5':'4:5 feed','1:1':'Square','2:3':'Pinterest'},(v)=>setState(()=>_ratio=v!)),
        _dropdown('Template',_theme,{'yellow':'WordWeaver yellow','ink':'Dark ink','paper':'Paper mint'},(v)=>setState(()=>_theme=v!)),
        _dropdown('Type',_kind,{'all':'Words and phrases','word':'Words','phrase':'Phrases'},(v)=>setState(()=>_kind=v!)),
        DropdownButtonFormField<String>(initialValue:_topic??'',isExpanded:true,decoration:const InputDecoration(labelText:'Topic'),
          items:[const DropdownMenuItem(value:'',child:Text('All topics')),for(final t in TopicService().topics)DropdownMenuItem(value:t.id,child:Text(t.name,overflow:TextOverflow.ellipsis))],
          onChanged:_busy?null:(v)=>setState(()=>_topic=v==''?null:v)),
        DropdownButtonFormField<String>(initialValue:_memory?.name??'',decoration:const InputDecoration(labelText:'Memory filter'),
          items:const [DropdownMenuItem(value:'',child:Text('All vocabulary')),DropdownMenuItem(value:'memorized',child:Text('Memorized')),DropdownMenuItem(value:'learning',child:Text('Learning')),DropdownMenuItem(value:'notMemorized',child:Text('Not memorized'))],
          onChanged:_busy?null:(v)=>setState(()=>_memory=v==''?null:MemoryStatus.values.firstWhere((s)=>s.name==v))),
        DropdownButtonFormField<String>(initialValue:_playlist??'',isExpanded:true,decoration:const InputDecoration(labelText:'Saved playlist / completed quiz'),
          items:[const DropdownMenuItem(value:'',child:Text('Use vocabulary filters')),for(final p in PlaylistService().items)DropdownMenuItem(value:p.id,child:Text(p.name,overflow:TextOverflow.ellipsis))],
          onChanged:_busy?null:(v)=>setState(()=>_playlist=v==''?null:v)),
        const SizedBox(height:12),
        Row(children:[Expanded(child:Text('Selected '+_selected.length.toString()+'/10 · '+pool.length.toString()+' available')),
          TextButton(onPressed:_busy?null:()=>setState(_selected.clear),child:const Text('Clear'))]),
        SizedBox(height:240,child:ListView.builder(itemCount:pool.length,itemBuilder:(_,i){
          final w=pool[i],id=MemoryRecord.keyFor(pool[i]);final checked=_selected.containsKey(id);
          return CheckboxListTile(dense:true,value:checked,title:Text(w.sourceWord),subtitle:Text(w.targetWord),
            onChanged:_busy||(!checked&&_selected.length>=10)?null:(v)=>setState((){if(v==true){_selected[id]=w;}else{_selected.remove(id);}}));
        })),
        if(_selected.isNotEmpty)Wrap(spacing:4,children:[for(final e in _selected.entries)InputChip(label:Text(e.value.sourceWord,maxLines:1,overflow:TextOverflow.ellipsis),onDeleted:_busy?null:()=>setState(()=>_selected.remove(e.key)))]),
        const SizedBox(height:12),TextField(controller:_caption,maxLines:3,decoration:const InputDecoration(labelText:'Caption (optional)',border:OutlineInputBorder())),
        const SizedBox(height:12),Text('Channels',style:theme.textTheme.titleSmall),
        Wrap(spacing:6,children:[for(final s in ['instagram','facebook','pinterest','tiktok','youtube'])FilterChip(label:Text(s),selected:_channels.contains(s),onSelected:_busy?null:(v)=>setState((){if(v){_channels.add(s);}else{_channels.remove(s);}}))]),
        OutlinedButton.icon(onPressed:_busy?null:_pickDate,icon:const Icon(Icons.calendar_today),label:Text(_date?.toString().substring(0,16)??'Schedule (optional)')),
        FilledButton.icon(onPressed:_busy||_selected.isEmpty?null:_create,icon:const Icon(Icons.auto_awesome),label:const Text('Generate on backend')),
        const SizedBox(height:22),Text('Review & queue',style:theme.textTheme.titleLarge),
        for(final job in _jobs)Card(elevation:0,child:Padding(padding:const EdgeInsets.all(12),child:Column(crossAxisAlignment:CrossAxisAlignment.stretch,children:[
          Text((job['payload'] as Map)['format'].toString()+' · '+job['status'].toString(),style:theme.textTheme.titleMedium),
          Text(((job['payload'] as Map)['caption']??'').toString()),
          if((job['payload'] as Map)['scheduled_at']!=null)Text('Schedule: '+(job['payload'] as Map)['scheduled_at'].toString()),
          if(job['error']!=null)Text(job['error'].toString(),style:TextStyle(color:theme.colorScheme.error)),
          for(final name in (job['assets'] as List).where((a)=>a.toString().endsWith('.png'))) Padding(padding:const EdgeInsets.only(top:8),child:Image.network(api.asset(job['id'].toString(),name.toString()).toString(),headers:api.headers,height:260,fit:BoxFit.contain,errorBuilder:(_,__,___)=>const Text('Preview unavailable'))),
          if((job['assets'] as List).contains('quiz.mp4'))OutlinedButton.icon(onPressed:()=>Navigator.push(context,MaterialPageRoute(builder:(_)=>_StudioVideo(api:api,id:job['id'].toString()))),icon:const Icon(Icons.play_arrow),label:const Text('Preview quiz video')),
          if(['queued','render_failed'].contains(job['status']))OutlinedButton(onPressed:_busy?null:()=>_action(job,'render'),child:const Text('Render')),
          if(job['status']=='ready_for_review')FilledButton(onPressed:_busy?null:()=>_action(job,'approve'),child:const Text('Approve media')),
          if(job['status']=='approved_for_export')OutlinedButton(onPressed:_busy?null:()=>_action(job,'handoff'),child:const Text('Schedule via Postiz')),
        ]))),
      ],
      if(_busy)const Padding(padding:EdgeInsets.all(12),child:LinearProgressIndicator()),
      if(_error!=null)Text(_error!,style:TextStyle(color:theme.colorScheme.error)),
    ])));
  }
}

class _StudioVideo extends StatefulWidget{
  const _StudioVideo({required this.api,required this.id});
  final SocialStudioApi api;
  final String id;
  @override State<_StudioVideo> createState()=>_StudioVideoState();
}
class _StudioVideoState extends State<_StudioVideo>{
  late final VideoPlayerController _video;
  late final Future<void> _init;
  @override void initState(){
    super.initState();
    _video=VideoPlayerController.networkUrl(widget.api.asset(widget.id,'quiz.mp4'),httpHeaders:widget.api.headers);
    _init=_video.initialize();
  }
  @override void dispose(){_video.dispose();super.dispose();}
  @override Widget build(BuildContext context)=>Scaffold(appBar:AppBar(title:const Text('Quiz preview')),body:FutureBuilder<void>(
    future:_init,builder:(context,snapshot){
      if(snapshot.hasError)return Center(child:Text(snapshot.error.toString()));
      if(snapshot.connectionState!=ConnectionState.done)return const Center(child:CircularProgressIndicator());
      return Column(children:[Expanded(child:Center(child:AspectRatio(aspectRatio:_video.value.aspectRatio,child:VideoPlayer(_video)))),
        IconButton(onPressed:(){setState((){if(_video.value.isPlaying){_video.pause();}else{_video.play();}});},icon:Icon(_video.value.isPlaying?Icons.pause:Icons.play_arrow))]);
    }));
}
