import 'package:flutter/material.dart';
import 'package:wordweaver/services/learning_sync.dart';
class CloudSyncPage extends StatefulWidget {
  const CloudSyncPage({super.key});
  @override State<CloudSyncPage> createState()=>_CloudSyncPageState();
}
class _CloudSyncPageState extends State<CloudSyncPage>{
  final _sync=LearningSync(),_email=TextEditingController(),_password=TextEditingController();
  bool _busy=false;String? _status;
  @override void dispose(){_email.dispose();_password.dispose();super.dispose();}
  Future<void> _run(Future<void> Function() task)async{
    setState((){_busy=true;_status=null;});
    try{await task();}catch(e){if(mounted)setState(()=>_status=e.toString());}
    finally{if(mounted)setState(()=>_busy=false);}
  }
  Future<void> _login(bool create)=>_run(()async{
    final signed=await _sync.signIn(_email.text.trim(),_password.text,create:create);_password.clear();
    if(mounted)setState(()=>_status=signed?'Signed in. Press Sync to share your learning journal.':'Check your email confirmation, then sign in.');
  });
  Future<void> _send()async{
    final ok=await showDialog<bool>(context:context,builder:(c)=>AlertDialog(
      title:const Text('Sync learning history?'),
      content:const Text('This sends the vocabulary and dated answer history stored on this device to your private account, and imports new answers from the same account. This device journal will be linked to this account. No social credentials are sent.'),
      actions:[TextButton(onPressed:()=>Navigator.pop(c,false),child:const Text('Cancel')),FilledButton(onPressed:()=>Navigator.pop(c,true),child:const Text('Sync'))]));
    if(ok!=true||!mounted)return;
    await _run(()async{
      final count=await _sync.sync();
      if(mounted)setState(()=>_status='Synced · '+count.toString()+' new attempts imported.');
    });
  }
  @override Widget build(BuildContext context)=>Scaffold(appBar:AppBar(title:const Text('Cloud progress')),body:SafeArea(child:ListView(padding:const EdgeInsets.all(20),children:[
    const Text('Private cross-device learning journal. Real quiz, writing, listening, speaking, mnemonic and recall attempts are merged without overwriting existing history.'),
    const SizedBox(height:16),
    if(!_sync.signedIn)...[
      TextField(controller:_email,keyboardType:TextInputType.emailAddress,decoration:const InputDecoration(labelText:'Email')),
      TextField(controller:_password,obscureText:true,autocorrect:false,enableSuggestions:false,decoration:const InputDecoration(labelText:'Password')),
      const SizedBox(height:12),FilledButton(onPressed:_busy?null:()=>_login(false),child:const Text('Sign in')),
      OutlinedButton(onPressed:_busy?null:()=>_login(true),child:const Text('Create account')),
    ]else...[
      Text('Connected: '+(_sync.email??'Account')),
      FilledButton.icon(onPressed:_busy?null:_send,icon:const Icon(Icons.sync),label:const Text('Sync now')),
      OutlinedButton(onPressed:_busy?null:(){_sync.signOut();setState(()=>_status='Signed out. Local progress retained.');},child:const Text('Sign out')),
    ],
    if(_busy)const LinearProgressIndicator(),
    if(_status!=null)Text(_status!),
    const SizedBox(height:12),const Text('Manual sync preview. Sign-in token lives in memory; no password is saved. Saved word ratings, playlists and legacy aggregate statistics are not yet synchronized.'),
  ])));
}
