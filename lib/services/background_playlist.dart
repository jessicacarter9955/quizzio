import 'dart:convert';
import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:wordweaver/models/audio_playlist.dart';
import 'package:wordweaver/models/vocabulary_word.dart';
import 'package:wordweaver/services/script_display.dart';

class BackgroundPlaylist {
  static const _channel=MethodChannel('wordweaver/background_audio');
  static bool get supported=>!kIsWeb&&defaultTargetPlatform==TargetPlatform.android;
  static Future<void> start(AudioPlaylist settings,List<VocabularyWord> queue,int index)async{
    Map<String,String> part(VocabularyWord w,bool source){
      final code=w.languagePairKey.split('_')[source?0:1];
      final value=source?w.sourceWord:w.targetWord;
      final original=ScriptDisplay.original(code,value,rowId:w.id);
      if(ScriptDisplay.nativeCodes.containsKey(code)&&original==null)throw StateError('Original script unavailable: '+value);
      return {'text':original??value,'locale':ScriptDisplay.locale(code)};
    }
    final tracks=queue.map((w)=>{'label':w.targetWord,'parts':[
      if(settings.voice!=PlaylistVoice.target)part(w,true),
      if(settings.voice!=PlaylistVoice.source)part(w,false),
    ]}).toList();
    await _channel.invokeMethod<bool>('start',{'queue':jsonEncode({
      'id':settings.id,'title':settings.name,'tracks':tracks,'index':index,
      'repeat':settings.repeat.name,'speed':settings.speed,'gap':settings.gap,
    })});
  }
  static Future<void> command(String action,{int? index})async{
    await _channel.invokeMethod<bool>('command',{'action':action,'index':index});
  }
  static Future<Map<String,dynamic>> state()async=>
    Map<String,dynamic>.from(await _channel.invokeMapMethod<String,dynamic>('state')??{});
}
