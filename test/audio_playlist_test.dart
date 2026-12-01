import 'dart:convert';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:wordweaver/models/audio_playlist.dart';
import 'package:wordweaver/models/vocabulary_word.dart';
import 'package:wordweaver/services/playlist_service.dart';
void main(){
  TestWidgetsFlutterBinding.ensureInitialized();
  final word=VocabularyWord(id:'1',sourceWord:'house',targetWord:'casa',languagePairKey:'en_it',topic:'home',createdAt:DateTime.utc(2026));
  test('repeat behavior and exact playlist serialization',(){
    final p=AudioPlaylist.draft('Words',[word,word]).copyWith(repeat:PlaylistRepeat.one,voice:PlaylistVoice.target,speed:.35,gap:3,shuffle:true);
    final restored=AudioPlaylist.fromJson(jsonDecode(jsonEncode(p.toJson())) as Map<String,dynamic>);
    expect(restored.words.length,1);expect(restored.words.single.targetWord,'casa');
    expect(restored.repeat,PlaylistRepeat.one);expect(restored.voice,PlaylistVoice.target);
    expect(restored.speed,.35);expect(restored.gap,3);expect(restored.shuffle,true);
    expect(AudioPlaylist.nextIndex(1,2,PlaylistRepeat.one),1);
    expect(AudioPlaylist.nextIndex(1,2,PlaylistRepeat.all),0);
    expect(AudioPlaylist.nextIndex(1,2,PlaylistRepeat.off),isNull);
    expect(AudioPlaylist.nextIndex(0,2,PlaylistRepeat.off),1);
  });
  test('archive quiz keeps correct vocabulary snapshots and persists',()async{
    SharedPreferences.setMockInitialValues({});
    final store=PlaylistService();await store.ready;
    final p=await store.archiveQuiz('Quiz',[word]);
    expect(p!.quiz,true);expect(store.items.single.words.single.targetWord,'casa');
    final prefs=await SharedPreferences.getInstance();
    expect(prefs.getString(PlaylistService.storageKey),contains('casa'));
    await store.remove(p.id);expect(store.items,isEmpty);
  });
}
