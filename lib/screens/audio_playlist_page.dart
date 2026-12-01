import 'package:wordweaver/services/background_playlist.dart';
import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter_tts/flutter_tts.dart';
import 'package:intl/intl.dart';
import 'package:wordweaver/models/audio_playlist.dart';
import 'package:wordweaver/models/memory_record.dart';
import 'package:wordweaver/models/vocabulary_word.dart';
import 'package:wordweaver/models/language.dart';
import 'package:wordweaver/services/playlist_service.dart';
import 'package:wordweaver/services/script_display.dart';
import 'package:wordweaver/services/language_service.dart';
import 'package:wordweaver/services/topic_service.dart';
import 'package:wordweaver/services/vocabulary_service.dart';
import 'package:wordweaver/services/word_mistake_service.dart';

String playlistLanguage(String code){
  for(final lang in Language.supported){if(lang.code==code)return lang.flag+' '+lang.name;}
  return code;
}
String playlistPair(String pair)=>pair.split('_').map(playlistLanguage).join(' → ');
String playlistTopic(String id){
  for(final t in TopicService().topics){if(t.id==id)return t.name;}
  return id;
}
Future<void> openAudioPlaylist(BuildContext context,Iterable<VocabularyWord> words,{String name='Listening playlist',AudioPlaylist? saved})async{
  final playlist=saved??AudioPlaylist.draft(name,words);
  if(playlist.words.isEmpty)return;
  await Navigator.push(context,MaterialPageRoute(builder:(_)=>AudioPlaylistPlayer(playlist:playlist)));
}

class AudioPlaylistPage extends StatefulWidget{
  const AudioPlaylistPage({super.key});
  @override
  State<AudioPlaylistPage> createState()=>_AudioPlaylistPageState();
}
class _AudioPlaylistPageState extends State<AudioPlaylistPage>{
  final _store=PlaylistService(),_vocab=VocabularyService(),_memory=WordMistakeService();
  bool _ready=false,_practiced=false;
  String _pair='en_es',_kind='';
  Set<String>? _topics;
  final _states=<MemoryStatus>{};
  @override
  void initState(){
    super.initState();
    Future.wait([_store.ready,_vocab.ready,_memory.ready,TopicService().ready,LanguageService().initialize()]).then((_){
      if(mounted)setState(()=>{_pair=LanguageService().currentLanguagePairKey,_ready=true});
    });
  }
  bool get _fromMemory=>_practiced||_states.isNotEmpty;
  Iterable<MemoryRecord> _memoryRows()=>_memory.memoryRecords.where((r)=>r.word.languagePairKey==_pair&&(_states.isEmpty||_states.contains(r.assessment.status))&&(_kind.isEmpty||r.word.kind==_kind));
  List<VocabularyWord> _pool(){
    if(_fromMemory)return _memoryRows().where((r)=>_topics==null||r.topics.any(_topics!.contains)).map((r)=>r.word).toList();
    return _vocab.getCatalogWords(_pair,kind:_kind.isEmpty?null:_kind,topics:_topics);
  }
  Future<void> _pickTopics(List<String> available)async{
    final selected=Set<String>.from(_topics??available);
    final result=await showModalBottomSheet<Set<String>>(context:context,isScrollControlled:true,showDragHandle:true,
      builder:(context)=>StatefulBuilder(builder:(context,local)=>SafeArea(child:SizedBox(height:MediaQuery.sizeOf(context).height*.65,child:Column(children:[
        Padding(padding:const EdgeInsets.symmetric(horizontal:16),child:Row(children:[
          const Expanded(child:Text('Select topics',style:TextStyle(fontSize:18,fontWeight:FontWeight.w600))),
          TextButton(onPressed:()=>local(()=>selected.addAll(available)),child:const Text('All')),
          TextButton(onPressed:()=>local(selected.clear),child:const Text('Clear')),
        ])),
        Expanded(child:ListView.builder(itemCount:available.length,itemBuilder:(_,i)=>CheckboxListTile(
          title:Text(playlistTopic(available[i])),value:selected.contains(available[i]),onChanged:(v)=>local((){
            if(v==true){selected.add(available[i]);}else{selected.remove(available[i]);}
          })))),
        Padding(padding:const EdgeInsets.all(16),child:FilledButton(onPressed:()=>Navigator.pop(context,selected),child:const Text('Apply'))),
      ])))));
    if(result!=null&&mounted)setState(()=>_topics=result.length==available.length?null:result);
  }
  Future<void> _chooseLanguage({required bool source})async{
    final pair=_pair.split('_');
    final codes=Language.supported.where((l)=>source?_vocab.hasAvailableTarget(l.code):_vocab.getPairWordCount(pair.first,l.code)>0).toList();
    final selected=await showModalBottomSheet<String>(context:context,isScrollControlled:true,showDragHandle:true,
      builder:(context)=>SafeArea(child:SizedBox(height:MediaQuery.sizeOf(context).height*.7,child:ListView(
        children:[for(final l in codes)ListTile(title:Text(l.flag+' '+l.name),onTap:()=>Navigator.pop(context,l.code))]))));
    if(selected==null||!mounted)return;
    setState((){
      if(source){
        final target=_vocab.getPairWordCount(selected,pair.last)>0?pair.last:
          Language.supported.firstWhere((l)=>_vocab.getPairWordCount(selected,l.code)>0).code;
        _pair=selected+'_'+target;
      }else{_pair=pair.first+'_'+selected;}
      _topics=null;
    });
  }
  Future<void> _delete(AudioPlaylist p)async{
    final yes=await showDialog<bool>(context:context,builder:(c)=>AlertDialog(title:const Text('Delete playlist?'),content:Text(p.name),
      actions:[TextButton(onPressed:()=>Navigator.pop(c,false),child:const Text('Cancel')),TextButton(onPressed:()=>Navigator.pop(c,true),child:const Text('Delete'))]));
    if(yes==true)await _store.remove(p.id);
  }
  Widget _library(bool quiz){
    final items=_store.items.where((p)=>p.quiz==quiz).toList();
    return ListView(padding:const EdgeInsets.all(16),children:[
      if(items.isEmpty)Padding(padding:const EdgeInsets.all(20),child:Text(quiz?
        'Completed sessions are archived from this version. Older score-only quizzes cannot be reconstructed.':
        'Save a playlist from the player to listen again later.')),
      for(final p in items)Card(elevation:0,child:ListTile(
        leading:Icon(quiz?Icons.history:Icons.queue_music),title:Text(p.name),
        subtitle:Text(p.words.length.toString()+' tracks · '+DateFormat('dd MMM yyyy, HH:mm').format(p.createdAt)),
        onTap:()=>openAudioPlaylist(context,p.words,saved:p),
        trailing:IconButton(tooltip:'Delete',onPressed:()=>_delete(p),icon:const Icon(Icons.delete_outline)))),
    ]);
  }
  Widget _builder(){
    final categories=(_fromMemory?_memoryRows().expand((r)=>r.topics).toSet():_vocab.getCatalogTopics(_pair,kind:_kind.isEmpty?null:_kind)).toList()..sort((a,b)=>playlistTopic(a).compareTo(playlistTopic(b)));
    final words=AudioPlaylist.distinct(_pool());
    final pair=_pair.split('_');
    return ListView(padding:const EdgeInsets.all(20),children:[
      Text('Build a playlist',style:Theme.of(context).textTheme.titleLarge),
      const SizedBox(height:12),
      Row(children:[
        Expanded(child:OutlinedButton(onPressed:()=>_chooseLanguage(source:true),child:Text(playlistLanguage(pair.first),overflow:TextOverflow.ellipsis))),
        const Padding(padding:EdgeInsets.symmetric(horizontal:8),child:Icon(Icons.arrow_forward)),
        Expanded(child:OutlinedButton(onPressed:()=>_chooseLanguage(source:false),child:Text(playlistLanguage(pair.last),overflow:TextOverflow.ellipsis))),
      ]),
      const SizedBox(height:10),
      SegmentedButton<String>(segments:const [ButtonSegment(value:'',label:Text('All')),ButtonSegment(value:'word',label:Text('Words')),ButtonSegment(value:'phrase',label:Text('Phrases'))],
        selected:{_kind},onSelectionChanged:(v)=>setState((){_kind=v.first;_topics=null;})),
      SwitchListTile(contentPadding:EdgeInsets.zero,title:const Text('Practiced vocabulary only'),value:_practiced||_states.isNotEmpty,
        onChanged:(v)=>setState((){_practiced=v;if(!v)_states.clear();_topics=null;})),
      Text('Memory status',style:Theme.of(context).textTheme.titleSmall),
      Wrap(spacing:8,children:[
        for(final state in MemoryStatus.values)FilterChip(
          label:Text(switch(state){MemoryStatus.memorized=>'Memorized',MemoryStatus.learning=>'Learning',MemoryStatus.notMemorized=>'Not memorized'}),
          avatar:Icon(Icons.circle,size:10,color:switch(state){MemoryStatus.memorized=>Colors.green,MemoryStatus.learning=>Colors.amber,MemoryStatus.notMemorized=>Colors.red}),
          selected:_states.contains(state),onSelected:(v)=>setState((){if(v){_states.add(state);}else{_states.remove(state);}_topics=null;})),
      ]),
      const SizedBox(height:10),
      OutlinedButton.icon(onPressed:categories.isEmpty?null:()=>_pickTopics(categories),icon:const Icon(Icons.filter_list),
        label:Text(_topics==null?'All topics ('+categories.length.toString()+')':_topics!.length.toString()+' topics selected')),
      const SizedBox(height:20),
      Text(words.length.toString()+' tracks',style:Theme.of(context).textTheme.headlineSmall),
      const Text('Listening is passive practice and does not change your recall classification.'),
      const SizedBox(height:12),
      FilledButton.icon(onPressed:words.isEmpty?null:()=>openAudioPlaylist(context,words,name:playlistPair(_pair)+' · '+(_kind.isEmpty?'Vocabulary':_kind)),
        icon:const Icon(Icons.play_arrow),label:const Text('Open player')),
    ]);
  }
  @override
  Widget build(BuildContext context)=>DefaultTabController(length:3,child:Scaffold(
    appBar:AppBar(title:const Text('Playlists'),bottom:const TabBar(tabs:[Tab(text:'Create'),Tab(text:'Saved'),Tab(text:'Quiz history')])),
    body:!_ready?const Center(child:CircularProgressIndicator()):ListenableBuilder(listenable:_store,builder:(_,__)=>TabBarView(children:[_builder(),_library(false),_library(true)]))));
}

class AudioPlaylistPlayer extends StatefulWidget{
  const AudioPlaylistPlayer({super.key,required this.playlist});
  final AudioPlaylist playlist;
  @override
  State<AudioPlaylistPlayer> createState()=>_AudioPlaylistPlayerState();
}
class _AudioPlaylistPlayerState extends State<AudioPlaylistPlayer> with WidgetsBindingObserver{
  final _tts=FlutterTts();
  late AudioPlaylist _settings=widget.playlist;
  late List<VocabularyWord> _queue=List.of(widget.playlist.words);
  int _index=0,_generation=0;
  bool _playing=false,_changing=false;
  String? _error;
  Future<void> _stopTask=Future.value();
  Timer? _nativePoll;
  bool _nativeStarted=false;
  bool _nativeBusy=false;
  bool _nativeDirty=false;
  VocabularyWord get _word=>_queue[_index];
  @override
  void initState(){super.initState();WidgetsBinding.instance.addObserver(this);if(_settings.shuffle)_queue.shuffle();if(BackgroundPlaylist.supported){_nativePoll=Timer.periodic(const Duration(milliseconds:700),(_)=>unawaited(_pollNative()));}}
  @override
  void dispose(){_nativePoll?.cancel();WidgetsBinding.instance.removeObserver(this);_generation++;_playing=false;if(BackgroundPlaylist.supported){if(_nativeStarted)unawaited(BackgroundPlaylist.command('stop'));}else{unawaited(_tts.stop());}super.dispose();}
  @override
  void didChangeAppLifecycleState(AppLifecycleState state){
    if(BackgroundPlaylist.supported){if(state==AppLifecycleState.resumed)unawaited(_pollNative());return;}
    if(state==AppLifecycleState.paused||state==AppLifecycleState.detached){unawaited(_pause());}
  }
  Future<void> _pollNative()async{
    if(!mounted||!_nativeStarted||_nativeBusy)return;
    try{
      final state=await BackgroundPlaylist.state();
      if(!mounted||_nativeBusy)return;
      if(state['playlistId']!=_settings.id)return;
      setState((){
        _playing=state['playing']==true;
        _index=(state['index'] as int? ?? _index).clamp(0,_queue.length-1).toInt();
        _error=state['error'] as String?;
        if(state['active']!=true)_nativeStarted=false;
      });
    }catch(e){if(mounted)setState(()=>_error=e.toString());}
  }
  Future<void> _nativeCommand(String action,{int? index})async{
    try{await BackgroundPlaylist.command(action,index:index);}
    catch(e){if(mounted)setState(()=>_error=e.toString());}
  }
  Future<void> _pause()async{
    if(BackgroundPlaylist.supported){
      if(_nativeStarted)await _nativeCommand('pause');
      if(mounted)setState(()=>_playing=false);
      return;
    }
    _generation++;
    if(mounted)setState(()=>_playing=false);
    _stopTask=_stopTask.catchError((Object _){}).then((_)async{await _tts.stop();});
    await _stopTask;
  }
  bool _active(int token)=>mounted&&_playing&&token==_generation;
  Future<void> _speak(VocabularyWord word,{required bool source,required int token})async{
    if(!_active(token))return;
    final code=word.languagePairKey.split('_')[source?0:1];
    final text=source?word.sourceWord:word.targetWord;
    final original=ScriptDisplay.original(code,text,rowId:word.id);
    if(ScriptDisplay.nativeCodes.containsKey(code)&&original==null){
      throw StateError('Original script unavailable or ambiguous for '+playlistLanguage(code));
    }
    final lang=ScriptDisplay.locale(code);
    final available=await _tts.isLanguageAvailable(lang);
    if(!_active(token))return;
    if(available!=true)throw StateError('No installed voice for '+playlistLanguage(lang));
    await _tts.setLanguage(lang);
    await _tts.setSpeechRate(_settings.speed);
    if(!_active(token))return;
    final result=await _tts.speak(original??text).timeout(const Duration(minutes:2));
    if(_active(token)&&result==0)throw StateError('Speech synthesis failed for '+playlistLanguage(lang));
  }
  Future<void> _play()async{
    if(_playing||_changing||_queue.isEmpty||_nativeBusy)return;
    if(BackgroundPlaylist.supported){
      _nativeBusy=true;
      try{
        if(_nativeStarted&&!_nativeDirty){await BackgroundPlaylist.command('resume');}
        else {await BackgroundPlaylist.start(_settings,_queue,_index);_nativeStarted=true;_nativeDirty=false;}
        if(mounted)setState((){_playing=true;_error=null;});
      }catch(e){if(mounted)setState(()=>_error=e.toString());}
      finally{_nativeBusy=false;}
      return;
    }
    await _stopTask.catchError((Object _){});
    if(!mounted||_playing||_changing)return;
    final token=++_generation;
    setState((){_playing=true;_error=null;});
    try{
      await _tts.awaitSpeakCompletion(true);
      while(_active(token)){
        final w=_word;
        if(_settings.voice!=PlaylistVoice.target)await _speak(w,source:true,token:token);
        if(!_active(token))break;
        if(_settings.voice==PlaylistVoice.both)await Future<void>.delayed(Duration(seconds:_settings.gap));
        if(!_active(token))break;
        if(_settings.voice!=PlaylistVoice.source)await _speak(w,source:false,token:token);
        if(!_active(token))break;
        await Future<void>.delayed(Duration(milliseconds:500+_settings.gap*1000));
        if(!_active(token))break;
        final next=AudioPlaylist.nextIndex(_index,_queue.length,_settings.repeat);
        if(next==null){setState(()=>_playing=false);break;}
        setState(()=>_index=next);
      }
    }catch(e){
      if(_active(token)){setState(()=>_error=e.toString().replaceFirst('Bad state: ',''));await _pause();}
    }
  }
  Future<void> _jump(int index)async{
    if(_changing||_queue.isEmpty)return;
    if(BackgroundPlaylist.supported&&_nativeStarted&&!_nativeDirty){await _nativeCommand('jump',index:index);if(mounted)setState(()=>_index=index%_queue.length);return;}
    final was=_playing;_changing=true;
    try{await _pause();if(!mounted)return;setState((){_index=index%_queue.length;_error=null;_nativeDirty=true;});}
    finally{_changing=false;}
    if(was&&mounted)unawaited(_play());
  }
  Future<void> _shuffle()async{
    if(_changing||_queue.isEmpty)return;
    final was=_playing;_changing=true;
    try{
      await _pause();if(!mounted)return;final current=_word;
      setState((){
        _settings=_settings.copyWith(shuffle:!_settings.shuffle);_nativeDirty=true;
        _queue=List.of(_settings.words);
        if(_settings.shuffle)_queue.shuffle();
        _index=_queue.indexWhere((w)=>MemoryRecord.keyFor(w)==MemoryRecord.keyFor(current));
        if(_index<0)_index=0;
      });
    }finally{_changing=false;}
    if(was&&mounted)unawaited(_play());
  }
  Future<void> _save()async{
    final controller=TextEditingController(text:_settings.name);
    final name=await showDialog<String>(context:context,builder:(c)=>AlertDialog(title:const Text('Save playlist'),
      content:TextField(controller:controller,autofocus:true,decoration:const InputDecoration(labelText:'Name')),
      actions:[TextButton(onPressed:()=>Navigator.pop(c),child:const Text('Cancel')),FilledButton(onPressed:()=>Navigator.pop(c,controller.text.trim()),child:const Text('Save'))]));
    controller.dispose();
    if(name==null||name.isEmpty||!mounted)return;
    try{
      final saved=_settings.copyWith(name:name,quiz:false,id:_settings.quiz?DateTime.now().microsecondsSinceEpoch.toString():null);
      await PlaylistService().save(saved);
      if(mounted){setState(()=>_settings=saved);ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content:Text('Playlist saved')));}
    }catch(e){if(mounted)ScaffoldMessenger.of(context).showSnackBar(SnackBar(content:Text('Could not save: '+e.toString())));}
  }
  @override
  Widget build(BuildContext context){
    if(_queue.isEmpty)return Scaffold(appBar:AppBar(title:const Text('Player')),body:const Center(child:Text('Empty playlist')));
    final w=_word,theme=Theme.of(context);
    return Scaffold(appBar:AppBar(title:Text(_settings.name,overflow:TextOverflow.ellipsis),actions:[IconButton(onPressed:_save,tooltip:'Save playlist',icon:const Icon(Icons.bookmark_add_outlined))]),
      body:SafeArea(child:Column(children:[
        Expanded(flex:5,child:ListView(padding:const EdgeInsets.fromLTRB(20,8,20,8),children:[
          Card(elevation:0,color:theme.colorScheme.primaryContainer,child:Padding(padding:const EdgeInsets.all(24),child:Column(children:[
            const Icon(Icons.headphones,size:38),const SizedBox(height:12),
            Text(playlistPair(w.languagePairKey),textAlign:TextAlign.center,style:theme.textTheme.labelMedium),
            const SizedBox(height:16),Text(ScriptDisplay.wordLabel(w.languagePairKey,w.sourceWord,source:true),textAlign:TextAlign.center,style:theme.textTheme.titleLarge),
            const SizedBox(height:10),Text(ScriptDisplay.wordLabel(w.languagePairKey,w.targetWord,source:false),textAlign:TextAlign.center,style:theme.textTheme.headlineSmall),
            const SizedBox(height:10),Text(playlistTopic(w.topic),style:theme.textTheme.labelSmall),
          ]))),
          Row(children:[Text((_index+1).toString()+' / '+_queue.length.toString()),Expanded(child:Slider(value:_index.toDouble(),min:0,max:(_queue.length>1?_queue.length-1:1).toDouble(),
            onChanged:_queue.length<2?null:(v)=>unawaited(_jump(v.round()))))]),
          Row(mainAxisAlignment:MainAxisAlignment.spaceEvenly,children:[
            IconButton(tooltip:'Shuffle',color:_settings.shuffle?theme.colorScheme.primary:null,onPressed:_shuffle,icon:const Icon(Icons.shuffle)),
            IconButton(tooltip:'Previous',onPressed:()=>_jump((_index-1+_queue.length)%_queue.length),icon:const Icon(Icons.skip_previous)),
            FilledButton(onPressed:_playing?_pause:_play,style:FilledButton.styleFrom(shape:const CircleBorder(),padding:const EdgeInsets.all(18)),child:Icon(_playing?Icons.pause:Icons.play_arrow,size:32)),
            IconButton(tooltip:'Next',onPressed:()=>_jump((_index+1)%_queue.length),icon:const Icon(Icons.skip_next)),
            IconButton(tooltip:'Repeat: '+_settings.repeat.name,onPressed:_playing&&BackgroundPlaylist.supported?null:()=>setState((){_settings=_settings.copyWith(repeat:PlaylistRepeat.values[(_settings.repeat.index+1)%3]);_nativeDirty=true;}),
              color:_settings.repeat==PlaylistRepeat.off?null:theme.colorScheme.primary,icon:Icon(_settings.repeat==PlaylistRepeat.one?Icons.repeat_one:Icons.repeat)),
          ]),
          if(_error!=null)Padding(padding:const EdgeInsets.all(8),child:Text(_error!,style:TextStyle(color:theme.colorScheme.error))),
          const SizedBox(height:8),
          Text('Repeat: '+_settings.repeat.name+' · '+(_settings.shuffle?'Shuffle on':'Shuffle off'),textAlign:TextAlign.center),
          SegmentedButton<PlaylistVoice>(segments:const [ButtonSegment(value:PlaylistVoice.source,label:Text('Source')),ButtonSegment(value:PlaylistVoice.target,label:Text('Target')),ButtonSegment(value:PlaylistVoice.both,label:Text('Both'))],
            selected:{_settings.voice},onSelectionChanged:(v){if(_playing&&BackgroundPlaylist.supported)return;setState((){_settings=_settings.copyWith(voice:v.first);_nativeDirty=true;});}),
          Row(children:[const Text('Speed'),Expanded(child:Slider(value:_settings.speed,min:.25,max:.65,divisions:8,label:_settings.speed.toStringAsFixed(2),onChanged:_playing&&BackgroundPlaylist.supported?null:(v)=>setState((){_settings=_settings.copyWith(speed:v);_nativeDirty=true;}))),Text(_settings.speed.toStringAsFixed(2))]),
          Row(children:[const Text('Pause'),Expanded(child:Slider(value:_settings.gap.toDouble(),min:0,max:8,divisions:8,label:_settings.gap.toString()+'s',onChanged:_playing&&BackgroundPlaylist.supported?null:(v)=>setState((){_settings=_settings.copyWith(gap:v.round());_nativeDirty=true;}))),Text(_settings.gap.toString()+'s')]),
          Text(BackgroundPlaylist.supported?'Android media service · screen-off playback. Pause to change voice, speed and repeat. Leaving this player stops playback.':'Device text-to-speech · foreground playback',textAlign:TextAlign.center),
        ])),
        const Divider(height:1),
        Expanded(flex:3,child:ListView.builder(itemCount:_queue.length,itemBuilder:(_,i){
          final item=_queue[i];
          return ListTile(selected:i==_index,dense:true,leading:Icon(i==_index?Icons.graphic_eq:Icons.music_note_outlined),
            title:Text(ScriptDisplay.wordLabel(item.languagePairKey,item.targetWord,source:false),maxLines:2,overflow:TextOverflow.ellipsis),
            subtitle:Text(item.sourceWord,maxLines:1,overflow:TextOverflow.ellipsis),onTap:()=>_jump(i));
        })),
      ])));
  }
}
