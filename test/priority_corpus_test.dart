import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:wordweaver/services/vocabulary_service.dart';
import 'package:wordweaver/services/script_display.dart';
void main(){
  TestWidgetsFlutterBinding.ensureInitialized();
  test('priority corpus contains distinct words and aligned phrase coverage',()async{
    SharedPreferences.setMockInitialValues({});
    final v=VocabularyService();await v.ready;
    for(final source in ['en','it']){
      for(final target in ['en','it','es','fr','de','pt','ru','ru-latn']){
        if(source==target)continue;
        final words=v.getCatalogWords(source+'_'+target,kind:'word');
        expect(words.map((w)=>w.sourceWord.toLowerCase()).toSet().length,greaterThanOrEqualTo(2000),reason:'$source → $target words');
      }
      for(final target in ['en','it','es','fr','de','pt','ru','ru-latn','zh','zh-latn','ja','ja-latn','ko','ko-latn','ar','ar-latn']){
        if(source==target)continue;
        final rows=v.getCatalogWords(source+'_'+target,kind:'phrase');
        expect(rows.map((w)=>w.sourceWord.toLowerCase()).toSet().length,greaterThanOrEqualTo(1000),reason:'$source → $target phrases');
      }
    }
  });
  test('script annotation never changes underlying answer',(){
    ScriptDisplay.register({'ru-latn':'primer-test','ru':'пример-тест'});
    expect(ScriptDisplay.label('ru-latn','Primer-test'),'Primer-test (пример-тест)');
    expect(ScriptDisplay.audio('ru-latn','primer-test'),'пример-тест');
    expect(ScriptDisplay.label('en','example'),'example');
    ScriptDisplay.register({'zh-latn':'shi-test','zh':'试'},rowId:'r1');
    ScriptDisplay.register({'zh-latn':'shi-test','zh':'事'},rowId:'r2');
    expect(ScriptDisplay.original('zh-latn','shi-test'),isNull);
    expect(ScriptDisplay.original('zh-latn','shi-test',rowId:'r1'),'试');
  });
}
