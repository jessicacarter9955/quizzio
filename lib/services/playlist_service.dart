import 'dart:convert';
import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:wordweaver/models/audio_playlist.dart';
import 'package:wordweaver/models/vocabulary_word.dart';

class PlaylistService extends ChangeNotifier {
  static final _instance=PlaylistService._();
  factory PlaylistService()=>_instance;
  PlaylistService._(){ready=_load();}
  late final Future<void> ready;
  static const storageKey='wordweaver.audio.playlists.v1';
  final _items=<AudioPlaylist>[];
  Future<void> _writes=Future.value();
  List<AudioPlaylist> get items=>List.unmodifiable(_items);
  Future<void> _load() async {
    final prefs=await SharedPreferences.getInstance();
    try{
      final rows=jsonDecode(prefs.getString(storageKey)??'[]') as List;
      for(final r in rows){try{_items.add(AudioPlaylist.fromJson(Map<String,dynamic>.from(r as Map)));}catch(e){debugPrint('Invalid playlist: $e');}}
    }catch(e){debugPrint('Playlist load failed: $e');}
    notifyListeners();
  }
  Future<void> _persist(){
    final json=jsonEncode(_items.map((p)=>p.toJson()).toList());
    _writes=_writes.catchError((Object e){debugPrint('Playlist write failed: $e');}).then((_)async{
      final prefs=await SharedPreferences.getInstance();
      if(!await prefs.setString(storageKey,json))throw StateError('Unable to save playlists');
    });
    notifyListeners();
    return _writes;
  }
  Future<void> save(AudioPlaylist playlist) async{
    await ready;
    final i=_items.indexWhere((p)=>p.id==playlist.id);
    if(i<0){_items.insert(0,playlist);}else{_items[i]=playlist;}
    await _persist();
  }
  Future<void> remove(String id)async{
    await ready;_items.removeWhere((p)=>p.id==id);await _persist();
  }
  Future<AudioPlaylist?> archiveQuiz(String title,Iterable<VocabularyWord> words)async{
    final playlist=AudioPlaylist.draft(title,words,quiz:true);
    if(playlist.words.isEmpty)return null;
    await save(playlist);return playlist;
  }
}
