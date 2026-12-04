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
 testWidgets('Actual Flutter login, home, leaderboard and practice', (tester) async {
 SharedPreferences.setMockInitialValues({});
 tester.view.physicalSize=const Size(390,844);
 tester.view.devicePixelRatio=1;
 addTearDown(tester.view.resetPhysicalSize);addTearDown(tester.view.resetDevicePixelRatio);
 await tester.pumpWidget(const RepaintBoundary(key:ValueKey('capture'),child:RadQuizApp()));
 await tester.pumpAndSettle();
 await tester.runAsync(() async {
  for(final path in ['assets/images/radquiz_reference_login_art.webp','assets/images/radquiz_reference_avatars.jpg']){
   final bytes=await rootBundle.load(path);
   final codec=await ui.instantiateImageCodec(bytes.buffer.asUint8List());
   final frame=await codec.getNextFrame();
   expect(frame.image.width,greaterThan(80)); frame.image.dispose(); codec.dispose();
   await precacheImage(AssetImage(path),tester.element(find.byType(Scaffold).first));
  }
 });
 await tester.pumpAndSettle();
 expect(find.text('Continue with Apple'),findsOneWidget);
 expect(tester.takeException(),isNull);
 await tester.runAsync(()=>capture(tester,'01-login'));
 await tester.tap(find.text('Continue with Apple'));await tester.pumpAndSettle();
 expect(find.text("Let's Play"),findsOneWidget);
 expect(tester.takeException(),isNull);
 await tester.runAsync(()=>capture(tester,'02-home'));
 await tester.tap(find.byTooltip('Leaderboard'));await tester.pumpAndSettle();
 expect(tester.takeException(),isNull);
 await tester.runAsync(()=>capture(tester,'03-leaderboard'));
 await tester.tap(find.byTooltip("Let's Play"));await tester.pumpAndSettle();
 await tester.tap(find.text('Review mode'));await tester.pumpAndSettle();
 expect(find.text('Which bone is located in the thigh?'),findsOneWidget);
 expect(tester.takeException(),isNull);
 await tester.runAsync(()=>capture(tester,'04-review'));
 await tester.tap(find.text('Femur'));await tester.pumpAndSettle();
 expect(find.text('The femur is the thigh bone.'),findsOneWidget);
 expect(tester.takeException(),isNull);
 await tester.runAsync(()=>capture(tester,'05-feedback'));
 expect(tester.takeException(),isNull);
 });
}
