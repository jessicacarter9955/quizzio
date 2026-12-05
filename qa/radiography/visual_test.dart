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
import 'package:wordweaver/radiology_online.dart';
import 'package:wordweaver/radiology_invites.dart';
import 'package:wordweaver/radiology_avatar.dart';
import 'package:wordweaver/radiology_theme.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
Future<void> capture(WidgetTester tester,String name) async {
 final boundary=tester.renderObject<RenderRepaintBoundary>(find.byKey(const ValueKey('capture')));
 final image=await boundary.toImage(pixelRatio:2);
 final raw=(await image.toByteData(format:ui.ImageByteFormat.rawRgba))!;
 final modal=name=='33-personal-invite';
 for(final y in modal?[0.12,0.25]:[0.35,0.65]){final row=(image.height*y).round();final offset=(row*image.width+6)*4;final red=raw.getUint8(offset),green=raw.getUint8(offset+1),blue=raw.getUint8(offset+2);expect(modal?blue>red+35&&blue>green+20&&blue<180:blue>red+90&&blue>green+60,isTrue,reason:'Expected ${modal?'dimmed ':''}blue background at $name y=$y: $red,$green,$blue');}
 if(name=='33-personal-invite'){expect(find.text('Personal invitation'),findsWidgets);expect(find.text('Share invitation'),findsOneWidget);expect(find.text('Copy personal link'),findsOneWidget);final offset=((image.height*.87).round()*image.width+12)*4;expect(raw.getUint8(offset),greaterThan(220),reason:'White invitation sheet missing');}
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
 test('Custom quiz JSON round trips with mixed answer counts',(){final a=StudyQuiz('x','Anatomy',[Q('a','Two',['Yes','No'],0,'Explanation'),Q('b','Three',['A','B','C'],2,'Explanation')]);final b=StudyQuiz.fromJson(Map<String,dynamic>.from(jsonDecode(jsonEncode(a.toJson())) as Map));expect(b.title,a.title);expect(b.questions.map((q)=>q.options.length).toList(),[2,3]);});
 test('Expanded bank has unique valid questions and 2–4 answers round-trip',(){expect(defaultQuestions.length,greaterThanOrEqualTo(50));expect(defaultQuestions.map((q)=>q.id).toSet().length,defaultQuestions.length);for(final q in defaultQuestions){expect(Q.fromJson(q.toJson()).answer,q.answer);}for(final n in [2,3,4]){final q=Q('x','Test',List.generate(n,(i)=>'Answer $i'),n-1,'Explanation');expect(Q.fromJson(q.toJson()).options.length,n);}});
 test('Opaque invitations round trip and reject arbitrary hosts',(){const code='t-0123456789abcdef01234567';expect(parseInviteCode(inviteLink(code)),code);expect(parseInviteCode(code.substring(2)),code);expect(parseInviteCode('https://untrusted.example/i/0123456789abcdef01234567'),isNull);});
 test('HTTPS invitation links round-trip and reject malformed codes',(){const code='group-11111111-1111-4111-8111-111111111111';expect(parseInviteCode(inviteLink(code)),code);expect(parseInviteCode('Join me!\n${inviteLink(code)}\nSee you!'),code);expect(parseInviteCode('radiologytrivia://duel/$code'),code);expect(parseInviteCode('https://evil.example/?code=$code'),isNull);expect(parseInviteCode('group-invalid'),isNull);});
 test('Supabase invitations replace Vercel and retain legacy compatibility',(){
  const code='t-0123456789abcdef01234567';
  expect(Uri.parse(inviteLink(code)).host,inviteHost);
  expect(Uri.parse(inviteLink(code)).path,'/functions/v1/radquiz-invite/0123456789abcdef01234567');
  expect(inviteLink(code),isNot(contains('vercel.app')));
  expect(parseInviteCode('https://radiology-trivia-invites.vercel.app/i/0123456789abcdef01234567'),code);
  expect(parseInviteCode('https://$inviteHost/functions/v1/radquiz-invite/0123456789abcdef01234567?next=evil'),isNull);
  expect(parseInviteCode('radiologytrivia://duel/$code'),code);
 });
 test('Shortener outage preserves code; foreign destination is rejected',() async{
  const code='t-0123456789abcdef01234567';
  final offline=MockClient((_)async=>http.Response('Error: unavailable',503));
  expect(await shortenInvite(offline,code),code);
  expect(await resolveSharedInvite(offline,'Join my challenge!\nhttps://is.gd/RadInv\nInvitation code: $code\nPaste the code.'),code);
  final foreign=MockClient((_)async=>http.Response('https://evil.example/i/0123456789abcdef01234567',200));
  expect(await resolveSharedInvite(foreign,'https://is.gd/RadInv'),isNull);
  offline.close();foreign.close();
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
 Future<void> shot(String name)async{expect(tester.takeException(),isNull);
  if(['05-review-feedback','38-wrong-feedback','12-exam-question','13-exam-timeout-next','16-player-one','18-player-two'].contains(name)){
   final buttons=tester.widgetList<OutlinedButton>(find.byType(OutlinedButton));
   final colors=buttons.map((b)=>b.style?.disabledBackgroundColor?.resolve({WidgetState.disabled})).toList();
   expect(colors,contains(const Color(0xff009e48)),reason:'Correct answer must be green in $name');
   expect(colors,isNot(contains(const Color(0xff2873d9))),reason:'No blue correct-answer regression');
   if(['38-wrong-feedback','13-exam-timeout-next','18-player-two'].contains(name))expect(colors,contains(const Color(0xffd92338)),reason:'Incorrect answer must be red in $name');
  }
  await tester.runAsync(()=>capture(tester,name));}
 await tester.pumpWidget(const RepaintBoundary(key:ValueKey('capture'),child:RadQuizApp()));
 await tester.pumpAndSettle();
 await tester.pumpAndSettle();
 expect(find.text('RADIOLOGY'),findsWidgets);await shot('01-login');
 await tap(find.text('Continue with Apple'));await shot('02-home');
 await tap(find.text('Review mode'));await shot('03-review-setup');
 expect(find.byType(SwitchListTile),findsOneWidget);
 expect(tester.widget<SwitchListTile>(find.byType(SwitchListTile)).value,isFalse);
 await tap(find.text('3 questions'));await tap(find.text('Start quiz'));await shot('04-review-question');
 expect(find.byKey(const ValueKey('countdown')),findsNothing);
 await tap(find.byTooltip('Save question'));
 expect(find.byTooltip('Remove saved question'),findsOneWidget);
 await tap(find.text('Femur'));expect(find.text('The femur is the thigh bone.'),findsOneWidget);await shot('05-review-feedback');
 await tap(find.text('Next'));await tap(find.text('Coronal'));expect(find.byIcon(Icons.cancel),findsOneWidget);await shot('38-wrong-feedback');await tap(find.text('Next'));await tap(find.text('Patella'));await tap(find.text('Finish'));await shot('06-review-results');
 await tap(find.text('Back to home'));
 await tap(find.byTooltip('Saved questions'));expect(find.text(starter.first.question),findsOneWidget);await shot('07-saved-questions');
 await tap(find.text('Incorrect answers'));expect(find.text(starter[1].question),findsOneWidget);await shot('08-incorrect-answers');
 await tap(find.byTooltip("Let's Play"));await tap(find.text('Exam practice'));await shot('09-exam-setup');
 await tap(find.byType(SwitchListTile));expect(find.text('60 sec'),findsOneWidget);await shot('10-timer-default');
 await tap(find.text('5s'));await shot('11-timer-minimum');
 await tap(find.text('3 questions'));await tap(find.text('Start quiz'));expect(find.text('5s'),findsOneWidget);await tap(find.text('Femur'));expect(find.byIcon(Icons.check_circle),findsOneWidget);expect(find.text('The femur is the thigh bone.'),findsNothing);await shot('12-exam-question');await tap(find.text('Next'));await tap(find.text('Coronal'));expect(find.byIcon(Icons.cancel),findsOneWidget);await shot('13-exam-timeout-next');await tap(find.text('Next'));await tap(find.text('Pectoral girdle'));await tap(find.text('Finish'));await shot('14-exam-results');
 await tap(find.text('Back to home'));await tap(find.text('Competitive'));expect(find.text('60 sec'),findsOneWidget);await shot('15-competitive-setup');
 await tap(find.text('5s'));await tap(find.text('3 questions'));await tap(find.text('Start quiz'));await tap(find.text('Femur'));expect(find.byIcon(Icons.check_circle),findsOneWidget);await shot('16-player-one');await tap(find.text('Next'));await tap(find.text('Sagittal'));await tap(find.text('Next'));await tap(find.text('Pectoral girdle'));await tap(find.text('Finish'));await shot('17-player-handoff');
 await tap(find.text('Ready to play'));await tap(find.text('Ulna'));expect(find.byIcon(Icons.cancel),findsOneWidget);await shot('18-player-two');await tap(find.text('Next'));await tap(find.text('Coronal'));await tap(find.text('Next'));await tap(find.text('Patella'));await tap(find.text('Finish'));
 expect(find.text('Winner: Player 1'),findsOneWidget);await shot('19-competitive-results');
 await tap(find.text('Back to home'));await tap(find.byTooltip('Leaderboard'));await tester.runAsync(()async{for(int i=0;i<8;i++){await precacheImage(AssetImage('assets/images/rad_sample_$i.jpg'),tester.element(find.byKey(const ValueKey('capture'))));}});await tester.pumpAndSettle();await shot('20-leaderboard');
 await tap(find.byTooltip('Profile'));await shot('21-profile-history');await tap(find.text('Statistics'));await shot('25-statistics');await tap(find.text('Memory & spaced repetition'));await shot('39-memory-stages');await tap(find.text('See all'));await shot('40-missed-page');await tester.pageBack();await tester.pumpAndSettle();if(find.text('Most missed • 2').evaluate().isEmpty)await tester.scrollUntilVisible(find.text('Most missed • 2'),-180,scrollable:find.byType(Scrollable).first);expect(find.text('Most missed • 2'),findsOneWidget);await tap(find.text('Most missed • 2'));await shot('26-targeted-review-setup');await tester.pageBack();await tester.pumpAndSettle();await tester.pageBack();await tester.pumpAndSettle();
 await tap(find.byTooltip('Question packs'));await shot('22-question-bank');
 await tap(find.text('Create question'));await shot('23-question-editor');await tap(find.text('2 options'));expect(find.byKey(const ValueKey('editor-field-3')),findsNothing);await shot('45-two-options-editor');await tap(find.text('4 options'));
 for(int i=0;i<5;i++){final f=find.byKey(ValueKey('editor-field-$i'));if(f.evaluate().isEmpty)await tester.scrollUntilVisible(f,100,scrollable:find.byType(Scrollable).first);await tester.ensureVisible(f);await tester.enterText(f,['Test question','One','Two','Three','Four'][i]);await tester.pumpAndSettle();}
 await tester.testTextInput.receiveAction(TextInputAction.done);await tester.pumpAndSettle();
 await tap(find.text('Add to question bank'));final savedPrefs=await SharedPreferences.getInstance();expect(jsonDecode(savedPrefs.getString('rad.pack')!)['questions'],hasLength(defaultQuestions.length+1));if(find.text('${defaultQuestions.length+1}').evaluate().isEmpty)await tester.scrollUntilVisible(find.text('${defaultQuestions.length+1}'),-180,scrollable:find.byType(Scrollable).first);expect(find.text('${defaultQuestions.length+1}'),findsOneWidget);await shot('24-question-created');await tap(find.text('My quizzes'));await shot('41-my-quizzes');await tap(find.text('Create quiz'));await tester.enterText(find.byType(TextField).first,'Anatomy practice');await tester.testTextInput.receiveAction(TextInputAction.done);await tester.pumpAndSettle();await shot('46-quiz-title');await tap(find.byType(CheckboxListTile).first);await shot('42-create-quiz');if(find.text('Save quiz').evaluate().isEmpty)await tester.scrollUntilVisible(find.text('Save quiz'),-180,scrollable:find.byType(Scrollable).first);await tap(find.text('Save quiz'));await shot('43-created-quiz');expect(jsonDecode((await SharedPreferences.getInstance()).getString('rad.quizzes')!),hasLength(1));await tap(find.text('Practice quiz'));await shot('44-custom-quiz-review');await tester.pageBack();await tester.pumpAndSettle();await tester.pageBack();await tester.pumpAndSettle();await tap(find.byTooltip("Let's Play"));await tap(find.text('Competitive'));await tap(find.text('Online challenge'));expect(find.text('Continue with Apple'),findsOneWidget);await shot('27-online-sign-in');await tap(find.text('or sign in with email'));expect(find.text('Sign in to play online.'),findsOneWidget);await shot('28-email-sign-in');await tap(find.text('Create account'));expect(find.text('Create your account'),findsOneWidget);await shot('29-create-account');
 final prefs=await SharedPreferences.getInstance();
 expect(jsonDecode(prefs.getString('rad.bookmarks')!),hasLength(1));
 expect(jsonDecode(prefs.getString('rad.scores')!),hasLength(3));
 expect(jsonDecode(prefs.getString('rad.pack')!)['questions'],hasLength(defaultQuestions.length+1));
 });

 testWidgets('Group challenge UI contract: create, share, accept, resume and finish', (tester) async {
  tester.view.physicalSize=const Size(390,844);tester.view.devicePixelRatio=1;
  addTearDown(tester.view.resetPhysicalSize);addTearDown(tester.view.resetDevicePixelRatio);
  const mid='11111111-1111-4111-8111-111111111111',iid='22222222-2222-4222-8222-222222222222',groupToken='0123456789abcdef01234567',personalToken='abcdef0123456789abcdef01';
  final hostPhoto=base64Encode(File('assets/images/rad_sample_0.jpg').readAsBytesSync());final guestPhoto=base64Encode(File('assets/images/rad_sample_1.jpg').readAsBytesSync());
  var host=true,created=false,invited=false,done=false,idx=0;var joined=1;
  final pack=starter.map((q)=>q.toJson()).toList();
  Map<String,dynamic> lobby()=>{'id':mid,'title':'Radiographic Anatomy','total':2,'seconds':60,'capacity':5,'host':host,'joined':joined,'completed':done?2:0,'done':done,'index':idx,
   'invites':host&&invited?[{'id':iid,'label':'Alex','status':joined>1?'accepted':'pending'}]:[],
   'host_name':'Sophia','host_photo':hostPhoto,'participants':[{'name':'Sophia','photo':hostPhoto,'you':host,'player_code':'host','status':done?'completed':'accepted','score':done?2:null,'answered':host?idx:0},if(joined>1){'name':'Alex','photo':guestPhoto,'you':!host,'player_code':'guest','status':done?'completed':idx>0?'in_progress':'accepted','score':done?1:null,'answered':idx}],
   'results':done?[{'rank':2,'you':!host,'player_code':'guest','score':1,'elapsed_ms':5000},{'rank':1,'you':host,'player_code':'host','score':2,'elapsed_ms':4000}]:[]};
  final client=MockClient((request)async{
   if(request.url.host=='is.gd'){
    expect(request.headers.containsKey('Authorization'),isFalse);
    if(request.url.path=='/create.php'){
     final target=request.url.queryParameters['url'];
     expect(target,anyOf(inviteLink('t-$groupToken'),inviteLink('t-$personalToken')));
     return http.Response(target==inviteLink('t-$groupToken')?'https://is.gd/RadGrp':'https://is.gd/RadInv',200);
    }
    expect(request.url.path,'/forward.php');expect(request.url.queryParameters['shorturl'],'https://is.gd/RadInv');
    return http.Response(inviteLink('t-$personalToken'),200);
   }
   final body=jsonDecode(request.body) as Map;final op=body['op'];final path=request.url.path;
   dynamic res;
   if(path.contains('/auth/')){res={'access_token':'widget-test','expires_in':3600};}
   else if(path.endsWith('_leaderboard')){res=[{'player_code':'guest','name':'Alex','score':1,'photo':guestPhoto,'you':!host},{'player_code':'host','name':'Sophia','score':2,'photo':hostPhoto,'you':host}];}
   else if(path.endsWith('_profile')){res={'display_name':host?'Sophia':'Alex','avatar_png':host?hostPhoto:guestPhoto};}
   else if(path.endsWith('_short_invite')){if(op=='create'){res={'code':body['kind']=='invite'?personalToken:groupToken};}else{expect(body['code'],personalToken);res={'target_code':'invite-$iid'};}}
   else if(path.endsWith('_lobby')){
    if(op=='list'){res={'groups':created?[{'id':mid,'title':'Radiographic Anatomy','host':host,'joined':joined,'completed':done?1:0}]:[]};}
    else if(op=='invite'){expect(body['payload']['label'],'Alex');invited=true;res={'invite_id':iid};}
    else if(op=='preview_invite'){expect(body['mid'],iid);res=lobby();}
    else if(op=='accept'){expect(body['mid'],iid);joined=2;res=lobby();}
    else {res=lobby();}
   }else if(op=='create'){expect((body['payload']['questions'] as List).length,2);expect(body['payload']['seconds'],60);created=true;res=lobby();}
   else if(op=='question'){res={'index':idx,'total':2,'seconds':60,'remaining_ms':60000,'question':{'question':pack[idx]['question'],'option_a':pack[idx]['option_a'],'option_b':pack[idx]['option_b'],'option_c':pack[idx]['option_c'],'option_d':pack[idx]['option_d']}};}
   else if(op=='answer'){expect(body['payload']['index'],idx);idx++;done=idx==2;res=lobby();}
   else {res=lobby();}
   return http.Response(jsonEncode(res),200,headers:{'content-type':'application/json'});
  });
  String tr(String k)=>{'online':'Online challenge','apple':'Continue with Apple','google':'Continue with Google','facebook':'Continue with Facebook','continue':'Continue with','phone':'or sign in via phone number','terms':'Terms and privacy policy'}[k]??k;
  Widget app(String? link,{bool accountOnly=false})=>RepaintBoundary(key:const ValueKey('capture'),child:MaterialApp(debugShowCheckedModeBanner:false,theme:ThemeData(fontFamily:'Poppins',scaffoldBackgroundColor:Colors.transparent,appBarTheme:const AppBarTheme(backgroundColor:Colors.transparent,foregroundColor:Colors.white)),builder:(_,child)=>DecoratedBox(decoration:const BoxDecoration(gradient:radiologyBackground),child:child),home:OnlineScreen(key:ValueKey(accountOnly?'account':link??'host'),questions:pack,t:tr,testClient:client,initialInvite:link,accountOnly:accountOnly)));
  Future<void> tap(Finder f)async{if(f.evaluate().isEmpty)await tester.scrollUntilVisible(f,180,scrollable:find.byType(Scrollable).first);await tester.ensureVisible(f);await tester.pumpAndSettle();await tester.tap(f);await tester.pumpAndSettle();}
  Future<void> shot(String n)async{expect(tester.takeException(),isNull);if(['33-personal-invite','34-accept-invitation','36-group-ranking','47-participants','49-online-leaderboard'].contains(n)){await tester.runAsync(()async{for(final photo in [hostPhoto,guestPhoto]){await precacheImage(MemoryImage(base64Decode(photo)),tester.element(find.byKey(const ValueKey('capture'))));}});await tester.pumpAndSettle();}await tester.runAsync(()=>capture(tester,n));}
  Future<void> login()async{await tap(find.text('or sign in with email'));await tester.enterText(find.byType(TextField).first,'qa@example.com');await tester.enterText(find.byType(TextField).at(1),'widget-test');await tester.testTextInput.receiveAction(TextInputAction.done);await tester.pumpAndSettle();await tap(find.text('Sign in'));}
  await tester.pumpWidget(app(null));await tester.pumpAndSettle();await login();expect(find.text('Sign out'),findsNothing);await tester.runAsync(()=>precacheImage(const AssetImage('assets/images/rad_trophy.webp'),tester.element(find.byType(RadTrophy).first)));await tester.pumpAndSettle();final trophyImage=find.descendant(of:find.byType(RadTrophy),matching:find.byType(Image));expect(trophyImage,findsOneWidget);expect(tester.getSize(trophyImage),const Size(72,72));await shot('30-my-challenges');await tap(find.text('Create a challenge'));
  await tester.enterText(find.widgetWithText(TextField,'Quiz title'),'Radiographic Anatomy');await tester.testTextInput.receiveAction(TextInputAction.done);await tester.pumpAndSettle();
  await tap(find.byIcon(Icons.remove_circle_outline));await shot('31-create-group');
  await tap(find.text('Create challenge & generate link'));expect(find.text('Invite classmates'),findsOneWidget);await shot('32-group-lobby');expect(find.text('Generate personal invite'),findsNothing);await tap(find.text('Participants'));await shot('47-participants');await tap(find.text('Challenge overview'));await tap(find.text('Invite classmates'));await shot('48-invitations');await tap(find.text('View link'));expect(find.text('https://is.gd/RadGrp'),findsOneWidget);expect(find.textContaining('vercel.app'),findsNothing);
  await tester.enterText(find.widgetWithText(TextField,'Participant name'),'Alex');await tester.testTextInput.receiveAction(TextInputAction.done);await tester.pumpAndSettle();await tap(find.text('Generate personal invite'));expect(find.text('Invited • awaiting acceptance'),findsOneWidget);await tap(find.byTooltip('Share personal invitation'));await shot('33-personal-invite');await tester.pageBack();await tester.pumpAndSettle();expect(find.text('Share invitation'),findsNothing);
  host=false;await tester.pumpWidget(app('https://is.gd/RadInv'));await tester.pumpAndSettle();await login();expect(find.text('You are invited!'),findsOneWidget);expect(find.text('Sign out'),findsNothing);await shot('34-accept-invitation');await tap(find.text('Accept invitation'));await tap(find.text('Start group quiz'));await shot('35-online-question');
  await tap(find.text(pack[0]['option_a'].toString()));await tap(find.text(pack[1]['option_a'].toString()));expect(done,isTrue);expect(find.text('Quiz leaderboard'),findsOneWidget);expect(find.text('1'),findsOneWidget);expect(find.text('2'),findsOneWidget);expect(tester.getTopLeft(find.byWidgetPredicate((w)=>w is Text&&w.data=='1'&&w.style?.fontWeight==FontWeight.bold)).dy,lessThan(tester.getTopLeft(find.byWidgetPredicate((w)=>w is Text&&w.data=='2'&&w.style?.fontWeight==FontWeight.bold)).dy));await shot('36-group-ranking');
  await tap(find.text('Back to challenges'));expect(find.text('Radiographic Anatomy'),findsOneWidget);await shot('37-challenge-history');await tap(find.text('Online leaderboard'));expect(find.text('Top player'),findsOneWidget);expect(find.text('2 points'),findsOneWidget);expect(tester.getTopLeft(find.byWidgetPredicate((w)=>w is Text&&w.data=='1'&&w.style?.fontWeight==FontWeight.bold)).dy,lessThan(tester.getTopLeft(find.byWidgetPredicate((w)=>w is Text&&w.data=='2'&&w.style?.fontWeight==FontWeight.bold)).dy));await shot('49-online-leaderboard');await tester.pumpWidget(app(null,accountOnly:true));await tester.pumpAndSettle();await login();await tap(find.text('Edit profile'));expect(find.text('Choose profile photo'),findsOneWidget);await tester.runAsync(()=>precacheImage(MemoryImage(base64Decode(guestPhoto)),tester.element(find.byKey(const ValueKey('capture')))));await tester.pumpAndSettle();await tester.runAsync(()=>capture(tester,'50-edit-profile'));await tester.pumpWidget(const SizedBox.shrink());client.close();
 });
}
