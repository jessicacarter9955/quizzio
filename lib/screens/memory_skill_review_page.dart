import 'package:wordweaver/screens/audio_playlist_page.dart';
import 'package:wordweaver/services/playlist_service.dart';
import 'package:wordweaver/services/script_display.dart';
import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter_tts/flutter_tts.dart';
import 'package:wordweaver/models/memory_record.dart';
import 'package:wordweaver/models/vocabulary_word.dart';
import 'package:wordweaver/services/speech_service.dart';
import 'package:wordweaver/services/vocabulary_service.dart';
import 'package:wordweaver/services/word_mistake_service.dart';
import 'package:wordweaver/services/stats_service.dart';
import 'package:wordweaver/services/mnemonic_progress_service.dart';

class MemorySkillReviewPage extends StatefulWidget {
  const MemorySkillReviewPage({super.key,required this.words,required this.initialSkill});
  final List<VocabularyWord> words;
  final MemorySkill initialSkill;
  @override
  State<MemorySkillReviewPage> createState()=>_MemorySkillReviewPageState();
}
class _MemorySkillReviewPageState extends State<MemorySkillReviewPage> {
  late MemorySkill _skill=widget.initialSkill;
  final _text=TextEditingController();
  final _speech=SpeechService();
  final _tts=FlutterTts();
  final _watch=Stopwatch()..start();
  int _index=0,_correct=0;
  final _reviewedWords=<VocabularyWord>[];
  bool _revealed=false,_busy=false,_listening=false,_played=false,_ready=false;
  bool? _result;
  String _given='';
  List<String> _options=[];
  VocabularyWord get _word=>widget.words[_index];
  bool get _selfRated=>_skill==MemorySkill.recall||_skill==MemorySkill.mnemonic;
  String get _expected=>_skill==MemorySkill.listening?_word.sourceWord:_word.targetWord;
  String get _mode=>switch(_skill){
    MemorySkill.quiz=>'quiz-touch',MemorySkill.writing=>'writing',
    MemorySkill.speaking=>'speaking',MemorySkill.listening=>'listening',
    MemorySkill.mnemonic=>'mnemonic',MemorySkill.recall=>'memory-recall',
  };
  @override
  void initState(){
    super.initState();
    Future.wait([VocabularyService().ready,WordMistakeService().ready]).then((_){
      if(!mounted)return;
      setState((){_ready=true;_prepare();});
    });
  }
  @override
  void dispose(){
    _watch.stop();_text.dispose();unawaited(_speech.cancel());unawaited(_tts.stop());super.dispose();
  }
  void _prepare(){
    _text.clear();_revealed=false;_result=null;_given='';_listening=false;_played=false;_options=[];
    if(_index>=widget.words.length)return;
    if(_skill==MemorySkill.quiz){
      final distractors=VocabularyService().getCatalogWords(_word.languagePairKey,kind:_word.kind)
        .map((w)=>w.targetWord).where((v)=>MemoryRecord.normalize(v)!=MemoryRecord.normalize(_word.targetWord)).toSet().toList()..shuffle();
      if(distractors.isNotEmpty){_options=[_word.targetWord,...distractors.take(3)]..shuffle();}
    }
  }
  Future<void> _play() async{
    final index=_index;
    try{
      final lang=_word.languagePairKey.split('_').last.split('-').first;
      final supported=await _tts.isLanguageAvailable(lang);
      if(supported!=true){_message('No installed audio voice for this language.');return;}
      await _tts.setLanguage(lang);await _tts.awaitSpeakCompletion(true);
      await _tts.speak(ScriptDisplay.audio(_word.languagePairKey.split('_').last,_word.targetWord));
      if(mounted&&index==_index)setState(()=>_played=true);
    }catch(_){_message('Audio unavailable on this device.');}
  }
  void _message(String message){
    if(mounted)ScaffoldMessenger.of(context).showSnackBar(SnackBar(content:Text(message)));
  }
  Future<void> _speak() async{
    if(_listening||_busy||_result!=null)return;
    final index=_index;
    if(!await _speech.ensureInitialized()){_message('Microphone or speech recognition unavailable.');return;}
    if(!mounted||index!=_index)return;
    setState(()=>_listening=true);
    try{
      await _speech.listen(localeId:_word.languagePairKey.split('_').last.split('-').first,onResult:(text,finalResult){
        if(!mounted||!finalResult||index!=_index||_skill!=MemorySkill.speaking)return;
        setState(()=>_listening=false);
        if(text.trim().isEmpty){_message('No speech recognized. Try again.');return;}
        unawaited(_submit(text));
      });
    }catch(_){if(mounted)setState(()=>_listening=false);_message('Speech recognition failed. Try again.');}
  }
  Future<void> _stopSpeech() async{
    await _speech.stop();
    if(mounted)setState(()=>_listening=false);
  }
  Future<void> _submit(String given) async{
    if(given.trim().isEmpty)return;
    final native=ScriptDisplay.original(_word.languagePairKey.split('_').last,_word.targetWord);
    await _answer(MemoryRecord.normalize(given)==MemoryRecord.normalize(_expected)||(_skill==MemorySkill.speaking&&native!=null&&MemoryRecord.normalize(given)==MemoryRecord.normalize(native)),given:given);
  }
  Future<void> _answer(bool correct,{String given=''}) async{
    if(_busy||_result!=null||(_selfRated&&!_revealed)||(_skill==MemorySkill.listening&&!_played))return;
    setState(()=>_busy=true);
    final word=_word;
    try{
      await WordMistakeService().recordAnswer(word:word,isCorrect:correct,mode:_mode);
      _reviewedWords.add(word);
      await StatsService().recordAnswer(isCorrect:correct,topicId:word.topic,languagePairKey:word.languagePairKey);
      await MnemonicProgressService().record(word,correct);
      if(!mounted)return;
      setState((){_result=correct;_given=given;_revealed=true;if(correct)_correct++;});
    }finally{if(mounted)setState(()=>_busy=false);}
  }
  Future<void> _next() async{
    if(_busy||_result==null)return;
    if(_index+1==widget.words.length){
      _watch.stop();
      await StatsService().recordQuizEnd(totalQuestionsInQuiz:widget.words.length,duration:_watch.elapsed);
      await PlaylistService().archiveQuiz(_skill.label+' review',_reviewedWords);
    }
    if(mounted)setState((){_index++;_prepare();});
  }
  @override
  Widget build(BuildContext context){
    final done=_index>=widget.words.length;
    return Scaffold(appBar:AppBar(title:Text(_skill.label),centerTitle:true),body:SafeArea(child:Padding(
      padding:const EdgeInsets.all(20),child:!_ready?const Center(child:CircularProgressIndicator()):done?
      Center(child:Column(mainAxisSize:MainAxisSize.min,children:[
        const Icon(Icons.check_circle_outline,size:48),const SizedBox(height:12),
        Text('Review complete',style:Theme.of(context).textTheme.titleLarge),
        Text(_correct.toString()+' / '+widget.words.length.toString()+' correct'),
        if(_reviewedWords.isNotEmpty)OutlinedButton.icon(onPressed:()=>openAudioPlaylist(context,_reviewedWords,name:_skill.label+' review'),icon:const Icon(Icons.headphones),label:const Text('Listen to correct answers')),
        const SizedBox(height:16),FilledButton(onPressed:()=>Navigator.pop(context),child:const Text('Done')),
      ])):
      ListView(children:[
        if(_index==0&&_result==null&&!_busy&&!_listening)DropdownButton<MemorySkill>(isExpanded:true,value:_skill,
          items:MemorySkill.values.map((s)=>DropdownMenuItem(value:s,child:Text(s.label))).toList(),
          onChanged:(s){if(s!=null)setState((){_skill=s;_prepare();});}),
        Text((_index+1).toString()+' / '+widget.words.length.toString(),textAlign:TextAlign.center),
        const SizedBox(height:8),LinearProgressIndicator(value:_index/widget.words.length),
        const SizedBox(height:16),
        Card(elevation:0,child:Padding(padding:const EdgeInsets.symmetric(vertical:40,horizontal:20),child:Column(children:[
          if(_skill==MemorySkill.listening) ...[
            const Text('Listen and translate'),const SizedBox(height:12),
            FilledButton.tonalIcon(onPressed:_play,icon:const Icon(Icons.volume_up),label:const Text('Play audio')),
          ]else Text(ScriptDisplay.wordLabel(_word.languagePairKey,_word.sourceWord,source:true),textAlign:TextAlign.center,style:Theme.of(context).textTheme.headlineMedium),
          if(_revealed||_result!=null)...[
            const SizedBox(height:20),Text(_skill==MemorySkill.listening?ScriptDisplay.wordLabel(_word.languagePairKey,_word.targetWord,source:false)+' → '+ScriptDisplay.wordLabel(_word.languagePairKey,_expected,source:true):ScriptDisplay.wordLabel(_word.languagePairKey,_expected,source:false),
              textAlign:TextAlign.center,style:Theme.of(context).textTheme.titleLarge),
          ],
        ]))),
        const SizedBox(height:16),
        if(_result!=null)...[
          Text(_result==true?'Correct':'Incorrect',style:TextStyle(color:_result==true?const Color(0xFF30815D):const Color(0xFFC74755),fontWeight:FontWeight.w600)),
          if(_given.isNotEmpty)Text('Your answer: '+_given),
          const SizedBox(height:12),FilledButton(onPressed:_next,child:const Text('Next')),
        ]else if(_selfRated)...[
          if(!_revealed)FilledButton(onPressed:()=>setState(()=>_revealed=true),child:const Text('Reveal answer'))
          else Row(children:[Expanded(child:OutlinedButton(onPressed:_busy?null:()=>_answer(false),child:const Text('Again'))),
            const SizedBox(width:8),Expanded(child:FilledButton(onPressed:_busy?null:()=>_answer(true),child:const Text('Remembered')))]),
        ]else if(_skill==MemorySkill.quiz)...[
          if(_options.isEmpty)const Text('No alternative translations for this item. Choose another skill.'),
          for(final option in _options) Padding(padding:const EdgeInsets.only(bottom:8),child:OutlinedButton(onPressed:_busy?null:()=>_submit(option),child:Text(ScriptDisplay.wordLabel(_word.languagePairKey,option,source:false)))),
          if(_options.isEmpty)TextButton(onPressed:()=>setState((){_index++;_prepare();}),child:const Text('Skip item')),
        ]else if(_skill==MemorySkill.speaking)...[
          const Text('Say the translation aloud. Speech recognition checks the recognized words, not accent quality.'),
          const SizedBox(height:12),FilledButton.icon(onPressed:_busy?null:_listening?_stopSpeech:_speak,icon:Icon(_listening?Icons.stop:Icons.mic),label:Text(_listening?'Stop':'Speak')),
        ]else ...[
          TextField(controller:_text,enabled:!_busy&&(_skill!=MemorySkill.listening||_played),
            decoration:const InputDecoration(hintText:'Type translation',border:OutlineInputBorder()),
            onSubmitted:(_)=>_submit(_text.text)),
          const SizedBox(height:12),
          FilledButton(onPressed:_busy||(_skill==MemorySkill.listening&&!_played)?null:()=>_submit(_text.text),child:const Text('Check')),
        ],
      ]),
    )));
  }
}
