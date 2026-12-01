import 'dart:convert';
import 'package:http/http.dart' as http;
import 'package:shared_preferences/shared_preferences.dart';
import 'package:wordweaver/models/learning_event.dart';
import 'package:wordweaver/services/word_mistake_service.dart';

class LearningSync {
  static final LearningSync _instance=LearningSync._();
  factory LearningSync()=>_instance;
  LearningSync._();
  static const base='https://tvqoztynpxtvfpeanhfv.supabase.co';
  static const publishableKey='sb_publishable_Z0CDUW1cm0c3yAIIuv3ntw_sGtPPwZn';
  static const ownerKey='wordweaver.learning.sync.owner.v1';
  String? _access,_owner,email;
  bool get signedIn=>_owner!=null&&_access!=null;
  bool _busy=false;
  Future<http.Response> _request(String path,{Object? data,Map<String,String>? extra,bool authenticated=false})async{
    if(authenticated&&!signedIn)throw StateError('Sign in first.');
    final headers={'apikey':publishableKey,'Content-Type':'application/json',
      if(authenticated)'Authorization':'Bearer $_access',...?extra};
    final uri=Uri.parse(base+path);
    final client=http.Client();
    try{
      final r=await (data==null?client.get(uri,headers:headers):
        client.post(uri,headers:headers,body:jsonEncode(data))).timeout(const Duration(seconds:30));
      if(r.statusCode<200||r.statusCode>=300){
        if(r.statusCode==401&&authenticated){_access=null;_owner=null;email=null;}
        throw StateError('Cloud request failed (HTTP '+r.statusCode.toString()+'). Check credentials or sign in again.');
      }
      return r;
    }finally{client.close();}
  }
  Future<bool> signIn(String address,String password,{bool create=false})async{
    if(_busy)throw StateError('Sync in progress.');
    final result=await _request(create?'/auth/v1/signup':'/auth/v1/token?grant_type=password',
      data:{'email':address,'password':password});
    final data=jsonDecode(result.body) as Map;
    if(data['access_token'] is! String){return false;}
    final user=data['user'] as Map;
    final id=user['id'].toString();
    if(!RegExp(r'^[a-f0-9-]{36}$').hasMatch(id))throw StateError('Invalid account.');
    final prefs=await SharedPreferences.getInstance();
    final owner=prefs.getString(ownerKey);
    if(owner!=null&&owner!=id)throw StateError('This local journal is linked to another account. No data uploaded.');
    _access=data['access_token'] as String;_owner=id;email=user['email']?.toString();
    return true;
  }
  void signOut(){if(_busy)throw StateError('Sync in progress.');_access=null;_owner=null;email=null;}
  Future<int> sync()async{
    if(_busy||!signedIn)throw StateError('Sign in first or wait for current sync.');
    _busy=true;
    final owner=_owner!;
    try{
      final prefs=await SharedPreferences.getInstance();
      final previous=prefs.getString(ownerKey);
      if(previous!=null&&previous!=owner)throw StateError('Local journal belongs to another account.');
      // Bind BEFORE first transmission. Never silently upload to a second account.
      await prefs.setString(ownerKey,owner);
      final memory=WordMistakeService();await memory.ready;
      final rows=<String,Map<String,dynamic>>{};
      for(final r in memory.memoryRecords){
        for(final a in r.attempts){
          final event=LearningEvent(r.word,a);rows[event.id]=event.toRow(owner);
        }
      }
      final values=rows.values.toList();
      for(var i=0;i<values.length;i+=200){
        await _request('/rest/v1/wordweaver_learning_events?on_conflict=user_id,event_id',
          data:values.skip(i).take(200).toList(),authenticated:true,
          extra:{'Prefer':'resolution=ignore-duplicates,return=minimal'});
      }
      final remote=<LearningEvent>[];
      for(var offset=0;;offset+=500){
        final result=await _request('/rest/v1/wordweaver_learning_events?user_id=eq.'+owner+
          '&select=event_id,word,attempt&order=occurred_at.asc,event_id.asc&limit=500&offset='+offset.toString(),authenticated:true);
        final data=jsonDecode(result.body) as List;
        for(final item in data){remote.add(LearningEvent.fromRow(Map<String,dynamic>.from(item as Map)));}
        if(data.length<500)break;
        if(offset>=100000)throw StateError('Journal too large for this preview; no partial import.');
      }
      if(_owner!=owner)throw StateError('Account changed; import cancelled.');
      return await memory.mergeLearningEvents(remote);
    }finally{_busy=false;}
  }
}
