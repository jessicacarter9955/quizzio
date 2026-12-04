import 'dart:io';
import 'dart:convert';
import 'package:excel/excel.dart' as xls;
import 'dart:ui' as ui;
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:wordweaver/main.dart';
Future<void> capture(WidgetTester tester,String name) async {
 final boundary=tester.renderObject<RenderRepaintBoundary>(find.byKey(const ValueKey('capture')));
 final image=await boundary.toImage(pixelRatio:2);
 final raw=(await image.toByteData(format:ui.ImageByteFormat.rawRgba))!;
 for(final y in [0.35,0.65]){final row=(image.height*y).round();final offset=(row*image.width+6)*4;final red=raw.getUint8(offset),green=raw.getUint8(offset+1),blue=raw.getUint8(offset+2);expect(blue>red+90&&blue>green+60,isTrue,reason:'Blue background missing at $name y=$y: $red,$green,$blue');}
 final bytes=await image.toByteData(format:ui.ImageByteFormat.png);
 await Directory('qa-output').create(recursive:true);
 await File('qa-output/$name.png').writeAsBytes(bytes!.buffer.asUint8List());
 image.dispose();
}
void main(){
 setUpAll(() async {
  final poppins=FontLoader('Poppins');
  for(final weight in ['Regular','Medium','SemiBold','Bold']){poppins.addFont(rootBundle.load('assets/fonts/Poppins-$weight.ttf'));}
  await poppins.load();
  final icons=FontLoader('MaterialIcons')..addFont(rootBundle.load('fonts/MaterialIcons-Regular.otf'));
  await icons.load();
 });
 test('Excel question pack imports with matching schema',(){
 final workbook=xls.Excel.createExcel();
 final sheet=workbook['Questions'];
 sheet.appendRow(['question_id','question','option_a','option_b','option_c','option_d','correct_option','explanation'].map((v)=>xls.TextCellValue(v)).toList());
 sheet.appendRow(['example','What is the thigh bone?','Femur','Ulna','Radius','Tibia','A','Femur'].map((v)=>xls.TextCellValue(v)).toList());
 final raw=xlsxToJson(workbook.encode()!);
 final q=Q.fromJson(Map<String,dynamic>.from((jsonDecode(raw)['questions'] as List).single as Map));
 expect(q.answer,0);expect(q.options.first,'Femur');
 });
 test('Spaced recall does not advance on massed correct repetitions',(){final t=DateTime(2026,1,1);var v=Recall.fresh(t).record(false,t);expect(v.errors,1);expect(v.due,t.add(const Duration(minutes:10)));v=v.record(true,t.add(const Duration(minutes:1)));expect(v.stage,0);v=v.record(true,t.add(const Duration(minutes:10)));expect(v.stage,1);v=v.record(true,t.add(const Duration(minutes:11)));expect(v.stage,1);v=v.record(true,t.add(const Duration(days:2)));expect(v.stage,2);v=v.record(false,t.add(const Duration(days:3)));expect(v.stage,0);expect(v.errors,2);expect(v.attempts,6);});
 testWidgets('All real Radiology Trivia flows and persistence', (tester) async {
 SharedPreferences.setMockInitialValues({});
 tester.view.physicalSize=const Size(390,844);
 tester.view.devicePixelRatio=1;
 addTearDown(tester.view.resetPhysicalSize);addTearDown(tester.view.resetDevicePixelRatio);
 Future<void> tap(Finder f)async{if(f.evaluate().isEmpty){await tester.scrollUntilVisible(f,180,scrollable:find.byType(Scrollable).first);}await tester.ensureVisible(f);await tester.pumpAndSettle();await tester.tap(f);await tester.pumpAndSettle();}
 Future<void> shot(String name)async{expect(tester.takeException(),isNull);await tester.runAsync(()=>capture(tester,name));}
 await tester.pumpWidget(const RepaintBoundary(key:ValueKey('capture'),child:RadQuizApp()));
 await tester.pumpAndSettle();
 await tester.runAsync(() async {await precacheImage(const AssetImage('assets/images/radquiz_reference_avatars.jpg'),tester.element(find.byType(Scaffold).first));});
 await tester.pumpAndSettle();
 expect(find.text('RADIOLOGY'),findsWidgets);await shot('01-login');
 await tap(find.text('Continue with Apple'));await shot('02-home');
 await tap(find.text('Review mode'));await shot('03-review-setup');
 expect(find.byType(SwitchListTile),findsOneWidget);
 expect(tester.widget<SwitchListTile>(find.byType(SwitchListTile)).value,isFalse);
 await tap(find.text('Start quiz'));await shot('04-review-question');
 expect(find.byKey(const ValueKey('countdown')),findsNothing);
 await tap(find.byTooltip('Save question'));
 expect(find.byTooltip('Remove saved question'),findsOneWidget);
 await tap(find.text('Femur'));expect(find.text('The femur is the thigh bone.'),findsOneWidget);await shot('05-review-feedback');
 await tap(find.text('Next'));await tap(find.text('Coronal'));await tap(find.text('Next'));await tap(find.text('Patella'));await tap(find.text('Finish'));await shot('06-review-results');
 await tap(find.text('Back to home'));
 await tap(find.byTooltip('Saved questions'));expect(find.text(starter.first.question),findsOneWidget);await shot('07-saved-questions');
 await tap(find.text('Incorrect answers'));expect(find.text(starter[1].question),findsOneWidget);await shot('08-incorrect-answers');
 await tap(find.byTooltip("Let's Play"));await tap(find.text('Exam practice'));await shot('09-exam-setup');
 await tap(find.byType(SwitchListTile));expect(find.text('60 sec'),findsOneWidget);await shot('10-timer-default');
 await tap(find.text('5s'));await shot('11-timer-minimum');
 await tap(find.text('Start quiz'));expect(find.text('5s'),findsOneWidget);await shot('12-exam-question');
 await tap(find.text('Femur'));expect(find.text('The femur is the thigh bone.'),findsNothing);
 await tester.pump(const Duration(seconds:5));await tester.pumpAndSettle();
 expect(find.text(starter[1].question),findsOneWidget);await shot('13-exam-timeout-next');
 await tap(find.text('Sagittal'));await tap(find.text('Next'));await tap(find.text('Pectoral girdle'));await tap(find.text('Finish'));await shot('14-exam-results');
 await tap(find.text('Back to home'));await tap(find.text('Competitive'));expect(find.text('60 sec'),findsOneWidget);await shot('15-competitive-setup');
 await tap(find.text('5s'));await tap(find.text('Start quiz'));await shot('16-player-one');
 await tap(find.text('Femur'));await tap(find.text('Next'));await tap(find.text('Sagittal'));await tap(find.text('Next'));await tap(find.text('Pectoral girdle'));await tap(find.text('Finish'));await shot('17-player-handoff');
 await tap(find.text('Ready to play'));await shot('18-player-two');
 await tap(find.text('Ulna'));await tap(find.text('Next'));await tap(find.text('Coronal'));await tap(find.text('Next'));await tap(find.text('Patella'));await tap(find.text('Finish'));
 expect(find.text('Winner: Player 1'),findsOneWidget);await shot('19-competitive-results');
 await tap(find.text('Back to home'));await tap(find.byTooltip('Leaderboard'));await shot('20-leaderboard');
 await tap(find.byTooltip('Profile'));await shot('21-profile-history');await tap(find.text('Statistics'));await shot('25-statistics');expect(find.text('Most missed • 2'),findsOneWidget);await tap(find.text('Most missed • 2'));await shot('26-targeted-review-setup');await tester.pageBack();await tester.pumpAndSettle();await tester.pageBack();await tester.pumpAndSettle();
 await tap(find.byTooltip('Question packs'));await shot('22-question-bank');
 await tap(find.text('Create question'));await shot('23-question-editor');
 for(int i=0;i<5;i++){final f=find.byKey(ValueKey('editor-field-$i'));if(f.evaluate().isEmpty)await tester.scrollUntilVisible(f,100,scrollable:find.byType(Scrollable).first);await tester.ensureVisible(f);await tester.enterText(f,['Test question','One','Two','Three','Four'][i]);await tester.pumpAndSettle();}
 await tester.testTextInput.receiveAction(TextInputAction.done);await tester.pumpAndSettle();
 await tap(find.text('Add to question bank'));expect(find.text('4'),findsOneWidget);await shot('24-question-created');await tap(find.byTooltip("Let's Play"));await tap(find.text('Competitive'));await tap(find.text('Online challenge'));expect(find.text('Continue with Apple'),findsOneWidget);await shot('27-online-sign-in');await tap(find.text('or sign in with email'));expect(find.text('Sign in with a real account to play online.'),findsOneWidget);await shot('28-email-sign-in');await tap(find.text('Create account'));expect(find.text('Create your account'),findsOneWidget);await shot('29-create-account');
 final prefs=await SharedPreferences.getInstance();
 expect(jsonDecode(prefs.getString('rad.bookmarks')!),hasLength(1));
 expect(jsonDecode(prefs.getString('rad.scores')!),hasLength(3));
 expect(jsonDecode(prefs.getString('rad.pack')!)['questions'],hasLength(4));
 });
}
