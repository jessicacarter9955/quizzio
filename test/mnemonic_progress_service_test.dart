import 'package:flutter_test/flutter_test.dart';
import 'package:wordweaver/services/mnemonic_progress_service.dart';
void main() {
  test('weekly 3/2/1 mastery and reset match web schedule', () {
    final start = DateTime(2026,1,1,10);
    Map<String,dynamic> p = {};
    for(var i=0;i<3;i++) {
      p=MnemonicProgressService.advance(p,true,'good',start.add(Duration(days:i)));
    }
    expect(p['w1'],3);
    expect(DateTime.parse(p['next'] as String),DateTime(2026,1,8));
    p=MnemonicProgressService.advance(p,true,'good',DateTime(2026,1,8,10));
    p=MnemonicProgressService.advance(p,true,'good',DateTime(2026,1,9,10));
    expect(p['w2'],2);
    p=MnemonicProgressService.advance(p,true,'good',DateTime(2026,1,15,10));
    expect(p['mastered'],true);
    expect(p['next'],isNull);
    p=MnemonicProgressService.advance(p,false,'again',DateTime(2026,1,16,10));
    expect(p['mastered'],false);
    expect(p['w1'],0);
    expect(DateTime.parse(p['next'] as String),DateTime(2026,1,16,10,5));
  });
}
