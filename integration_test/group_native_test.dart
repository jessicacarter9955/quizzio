import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:integration_test/integration_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:wordweaver/radiology_online.dart';
import 'package:wordweaver/radiology_invites.dart';
import 'package:wordweaver/radiology_theme.dart';

void main(){
 IntegrationTestWidgetsFlutterBinding.ensureInitialized();
 testWidgets('Native Android share sheet receives a real HTTPS invitation from the rendered lobby', (tester) async{
 const mid='11111111-1111-4111-8111-111111111111';
 final pack=[<String,dynamic>{'question':'Which bone is in the thigh?','option_a':'Femur','option_b':'Ulna','option_c':'Radius','option_d':'Scapula','correct_option':'A','category':'Anatomy'}];
 final group={'id':mid,'title':'Radiographic Anatomy','total':1,'seconds':60,'capacity':5,'host':true,'joined':1,'completed':0,'done':false,'index':0,'invites':[],'participants':[],'results':[]};
 final client=MockClient((request)async{
 final body=jsonDecode(request.body) as Map;final op=body['op'];
 final res=request.url.path.contains('/auth/')?{'access_token':'fixture-only','expires_in':3600}:op=='list'?{'groups':[]}:group;
 return http.Response(jsonEncode(res),200,headers:{'content-type':'application/json'});
 });
 String tr(String k)=>{'online':'Online challenge','apple':'Continue with Apple','google':'Continue with Google','facebook':'Continue with Facebook','continue':'Continue with','phone':'or sign in via phone number','terms':'Terms and privacy policy'}[k]??k;
 await tester.pumpWidget(MaterialApp(theme:ThemeData(fontFamily:'Poppins',scaffoldBackgroundColor:Colors.transparent),builder:(_,child)=>DecoratedBox(decoration:const BoxDecoration(gradient:radiologyBackground),child:child),home:OnlineScreen(questions:pack,t:tr,testClient:client)));
 Future<void> tap(Finder f)async{if(f.evaluate().isEmpty)await tester.scrollUntilVisible(f,180,scrollable:find.byType(Scrollable).first);await tester.ensureVisible(f);await tester.pumpAndSettle();await tester.tap(f);await tester.pumpAndSettle();}
 await tester.pumpAndSettle();
 await tap(find.text('or sign in with email'));
 await tester.enterText(find.byType(TextField).first,'qa@example.com');await tester.enterText(find.byType(TextField).at(1),'fixture-password');
 await tester.testTextInput.receiveAction(TextInputAction.done);await tester.pumpAndSettle();await tap(find.text('Sign in'));
 await tap(find.text('Create a challenge'));await tap(find.text('Create challenge & generate link'));await tap(find.text('Invite classmates'));
 await tap(find.byTooltip('Copy invitation link'));final copied=await Clipboard.getData(Clipboard.kTextPlain);expect(copied?.text,inviteLink('group-$mid'));
 final share=find.text('Share group link');await tester.ensureVisible(share);await tester.pumpAndSettle();await tester.tap(share);await tester.pump(const Duration(seconds:1));
 // The external ADB monitor observes the native chooser, captures it and dismisses it.
 await tester.runAsync(()=>Future<void>.delayed(const Duration(seconds:8)));
 await tester.pumpAndSettle();
 expect(tester.takeException(),isNull);await tester.pumpWidget(const SizedBox.shrink());client.close();
 });
}
