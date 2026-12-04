import 'dart:async';
import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:http/http.dart' as http;

const _url='https://tvqoztynpxtvfpeanhfv.supabase.co';
const _key="sb_publishable_Z0CDUW1cm0c3yAIIuv3ntw_sGtPPwZn";
class OnlineScreen extends StatefulWidget {
 final List<Map<String,dynamic>> questions;final String Function(String) t;final String? initialInvite;final Map<String,dynamic> Function()? exportProgress;final Future<void> Function(Map<String,dynamic>)? restoreProgress;
 const OnlineScreen({super.key,required this.questions,required this.t,this.initialInvite,this.exportProgress,this.restoreProgress});
 @override State<OnlineScreen> createState()=>_OnlineState();
}
class _OnlineState extends State<OnlineScreen>{
 final email=TextEditingController(),password=TextEditingController(),invite=TextEditingController();
 String? token,id,error;Map<String,dynamic>? data;bool busy=false;int seconds=60,remaining=0,period=7;List<dynamic>? leaderboard;Map<String,dynamic>? backup;Timer? ticker;DateTime? deadline;
 bool get question=>data?['question'] is Map;
 @override void initState(){super.initState();invite.text=widget.initialInvite??'';}
 @override void dispose(){ticker?.cancel();email.dispose();password.dispose();invite.dispose();super.dispose();}
 Future<Map<String,dynamic>> post(String path,Map<String,dynamic> body,{bool auth=true})async{
 final res=await http.post(Uri.parse('$_url$path'),headers:{'apikey':_key,'Content-Type':'application/json',if(auth&&token!=null)'Authorization':'Bearer $token'},body:jsonEncode(body)).timeout(const Duration(seconds:15));
 if(res.statusCode>=400)throw Exception('Request failed (${res.statusCode}). Check account or invite.');
 return Map<String,dynamic>.from(jsonDecode(res.body) as Map);
 }
 Future<void> run(Future<void> Function() f)async{if(busy)return;setState((){busy=true;error=null;});try{await f();}catch(e){if(mounted)setState(()=>error=e.toString());}finally{if(mounted)setState(()=>busy=false);}}
 Future<void> signIn()async{final v=await post('/auth/v1/token?grant_type=password',{'email':email.text.trim(),'password':password.text},auth:false);token=v['access_token'] as String;password.clear();}
 Future<void> signUp()async{final v=await post('/auth/v1/signup',{'email':email.text.trim(),'password':password.text},auth:false);token=v['access_token'] as String?;password.clear();if(token==null)error='Confirm your email, then sign in.';}
 Future<Map<String,dynamic>> rpc(String op,[Map<String,dynamic> payload=const {}])=>post('/rest/v1/rpc/radiology_trivia_play',{'op':op,'mid':id,'payload':payload});
 Future<void> loadLeaderboard()async{final res=await http.post(Uri.parse('$_url/rest/v1/rpc/radiology_trivia_leaderboard'),headers:{'apikey':_key,'Content-Type':'application/json','Authorization':'Bearer $token'},body:jsonEncode({'window_days':period})).timeout(const Duration(seconds:15));if(res.statusCode>=400)throw Exception('Leaderboard unavailable');leaderboard=jsonDecode(res.body) as List;}
 Future<void> loadBackup()async{backup=await post('/rest/v1/rpc/radiology_trivia_progress',{'op':'get'});}
 Future<void> putBackup()async{if(backup==null||widget.exportProgress==null)return;final yes=await confirm('Replace cloud backup?','Only share de-identified study material. This replaces the inspected cloud version with this device’s progress.');if(!yes)return;backup=await post('/rest/v1/rpc/radiology_trivia_progress',{'op':'put','expected_revision':backup!['revision'],'snapshot':widget.exportProgress!()});}
 Future<void> restoreBackup()async{final snap=backup?['snapshot'];if(snap is! Map||widget.restoreProgress==null)return;if(await confirm('Restore backup?','This replaces local questions, favorites and study history.'))await widget.restoreProgress!(Map<String,dynamic>.from(snap));}
 Future<bool> confirm(String title,String message)async{if(!mounted)return false;return await showDialog<bool>(context:context,builder:(c)=>AlertDialog(title:Text(title),content:Text(message),actions:[TextButton(onPressed:()=>Navigator.pop(c,false),child:const Text('Cancel')),FilledButton(onPressed:()=>Navigator.pop(c,true),child:const Text('Confirm'))]))??false;}
 Future<void> create()async{data=await rpc('create',{'seconds':seconds,'questions':widget.questions.take(100).toList()});id=data!['id'] as String;}
 Future<void> join()async{final v=invite.text.trim();final uri=Uri.tryParse(v);final code=uri!=null&&uri.scheme=='radiologytrivia'&&uri.host=='duel'&&uri.pathSegments.length==1?uri.pathSegments.first:v;if(!RegExp(r'^[0-9a-fA-F-]{36}$').hasMatch(code))throw Exception('Invalid invitation code');id=code;try{data=await rpc('join');}catch(_){id=null;rethrow;}}
 Future<void> next()async{data=await rpc('question');if(!question)return;deadline=DateTime.now().add(Duration(milliseconds:(data!['remaining_ms'] as num).toInt()));remaining=((data!['remaining_ms'] as num)/1000).ceil();ticker?.cancel();ticker=Timer.periodic(const Duration(milliseconds:200),(_){if(!mounted)return;final n=(deadline!.difference(DateTime.now()).inMilliseconds/1000).ceil().clamp(0,300).toInt();setState(()=>remaining=n);if(n==0){ticker?.cancel();if(!busy)run(()=>answer(-1));}});}
 Future<void> answer(int choice)async{ticker?.cancel();data=await rpc('answer',{'index':data!['index'],'choice':choice});}
 Widget action(String label,VoidCallback f)=>Padding(padding:const EdgeInsets.only(bottom:12),child:SizedBox(height:52,child:FilledButton(onPressed:busy?null:f,style:FilledButton.styleFrom(backgroundColor:Colors.white,foregroundColor:const Color(0xff5264df),disabledBackgroundColor:Colors.white38,shape:RoundedRectangleBorder(borderRadius:BorderRadius.circular(14))),child:Text(label))));
 Widget field(TextEditingController c,String label,{bool secret=false})=>Padding(padding:const EdgeInsets.only(bottom:12),child:TextField(controller:c,obscureText:secret,decoration:InputDecoration(labelText:label,filled:true,fillColor:Colors.white,border:OutlineInputBorder(borderRadius:BorderRadius.circular(14)))));
 @override Widget build(BuildContext context){final results=data?['results'] as List?;final q=question?Map<String,dynamic>.from(data!['question'] as Map):null;
 return Scaffold(appBar:AppBar(title:Text(widget.t('online'))),body:SafeArea(child:DefaultTextStyle.merge(style:const TextStyle(color:Colors.white),child:ListView(padding:const EdgeInsets.all(24),children:[
 Text('Radiology Trivia',style:const TextStyle(fontSize:26,fontWeight:FontWeight.bold,color:Colors.white)),
 const SizedBox(height:16),
 if(token==null)...[const Text('Sign in with a real account to play online.'),const SizedBox(height:12),field(email,'Email'),field(password,'Password',secret:true),action('Sign in',()=>run(signIn)),action('Create account',()=>run(signUp))]
 else if(id==null)...[const Text('Time per question'),DropdownButton<int>(dropdownColor:const Color(0xff405dcb),style:const TextStyle(color:Colors.white,fontFamily:'Poppins'),iconEnabledColor:Colors.white,value:seconds,items:[5,10,15,30,60,90,120,180,300].map((v)=>DropdownMenuItem(value:v,child:Text('$v s'))).toList(),onChanged:busy?null:(v)=>setState(()=>seconds=v!)),action('Create challenge',()=>run(create)),field(invite,'Invitation link or code'),action('Join challenge',()=>run(join)),action('Online leaderboard',()=>run(loadLeaderboard)),if(widget.exportProgress!=null)...[const Divider(),const Text('Cloud progress',style:TextStyle(fontSize:21,fontWeight:FontWeight.w600,color:Colors.white)),action('Inspect cloud backup',()=>run(loadBackup)),if(backup!=null)...[Text('Backup revision: ${backup!['revision']}'),action('Back up this device',()=>run(putBackup)),if(backup!['snapshot']!=null)action('Restore cloud backup',()=>run(restoreBackup))]],if(leaderboard!=null)...[Wrap(spacing:8,children:[for(final v in [1,7,0])ChoiceChip(label:Text(v==1?'24 hours':v==7?'7 days':'All time'),selected:period==v,onSelected:(_){period=v;run(loadLeaderboard);})]),if(leaderboard!.isEmpty)const Text('No completed online matches'),for(int i=0;i<leaderboard!.length;i++)ListTile(tileColor:Colors.white,shape:RoundedRectangleBorder(borderRadius:BorderRadius.circular(14)),leading:Text('${i+1}'),title:Text(leaderboard![i]['you']==true?'You':'Student ${leaderboard![i]['player_code']}'),trailing:Text('${leaderboard![i]['score']}'))]]
 else if(q!=null)...[Text('${(data!['index'] as int)+1} / ${data!['total']} • ${remaining}s',style:const TextStyle(color:Colors.white,fontWeight:FontWeight.bold)),const SizedBox(height:14),Text(q['question'].toString(),style:const TextStyle(fontSize:23,fontWeight:FontWeight.w600)),const SizedBox(height:24),for(int i=0;i<4;i++)action(q['option_${'abcd'[i]}'].toString(),()=>run(()=>answer(i)))]
 else ...[if(data?['done']!=true)...[SelectableText('radiologytrivia://duel/$id'),const SizedBox(height:12),action('Copy invitation link',(){Clipboard.setData(ClipboardData(text:'radiologytrivia://duel/$id'));ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content:Text('Link copied')));}),action('Play next question',()=>run(next))]else if(results==null)...[const Text('Waiting for the other player to finish.'),action('Refresh result',()=>run(()async{data=await rpc('status');}))]else ...[Text(results.length==2&&results[0]['score']==results[1]['score']&&results[0]['elapsed_ms']==results[1]['elapsed_ms']?'Tie':results.first['you']==true?'You won!':'Classmate won!',style:const TextStyle(fontSize:24,fontWeight:FontWeight.bold)),for(final row in results)ListTile(tileColor:Colors.white,shape:RoundedRectangleBorder(borderRadius:BorderRadius.circular(14)),title:Text(row['you']==true?'You':'Classmate'),trailing:Text('${row['score']} / ${data!['total']}'))],action('Back to challenges',(){setState((){id=null;data=null;});})],
 if(busy)const Center(child:CircularProgressIndicator(color:Colors.white)),if(error!=null)Container(padding:const EdgeInsets.all(12),decoration:BoxDecoration(color:Colors.white,borderRadius:BorderRadius.circular(14)),child:Text(error!,style:const TextStyle(color:Color(0xffc33140))))
 ]))));
 }
}
