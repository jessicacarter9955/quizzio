import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:wordweaver/services/vocabulary_service.dart';
void main(){
  TestWidgetsFlutterBinding.ensureInitialized();
  test('published words and phrases remain distinct, not a single literal key',()async{
    SharedPreferences.setMockInitialValues({});
    final v=VocabularyService();
    await v.ready;
    final words=v.getCatalogWords('en_it',kind:'word');
    final phrases=v.getCatalogWords('en_it',kind:'phrase');
    expect(words.length,greaterThan(100));
    expect(phrases.length,greaterThan(20));
    expect(words.every((w)=>w.kind=='word'),isTrue);
    expect(phrases.every((w)=>w.kind=='phrase'),isTrue);
  });
}
