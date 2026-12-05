import 'dart:async';
import 'dart:convert';
import 'package:http/http.dart' as http;
const radApiUrl=String.fromEnvironment('RADQUIZ_API_URL',defaultValue:'https://tvqoztynpxtvfpeanhfv.supabase.co');
const radApiKey=String.fromEnvironment('RADQUIZ_API_KEY',defaultValue:"sb_publishable_Z0CDUW1cm0c3yAIIuv3ntw_sGtPPwZn");

class StudyCloud{
 final http.Client client;
 StudyCloud({http.Client? client}):client=client??http.Client();
 String? owner,token;int revision=0;bool conflict=false;
 Future<void> _tail=Future.value();
 Future<Map<String,dynamic>> _call(String rpc,Map<String,dynamic> body,{String? bearer})async{
 final response=await client.post(Uri.parse('$radApiUrl/rest/v1/rpc/$rpc'),headers:{'apikey':radApiKey,'Content-Type':'application/json',if(bearer!=null)'Authorization':'Bearer $bearer'},body:jsonEncode(body)).timeout(const Duration(seconds:15));
 if(response.statusCode>=400)throw StateError('Cloud request failed (${response.statusCode})');
 return Map<String,dynamic>.from(jsonDecode(response.body) as Map);
 }
 Future<Map<String,dynamic>> publicRead(String rpc)=>_call(rpc,{});
 Future<Map<String,dynamic>?> connect(String id,String access)async{
 await _tail;final data=await _call('radiology_trivia_progress',{'op':'get'},bearer:access);owner=id;token=access;revision=(data['revision'] as num).toInt();conflict=false;return data['snapshot'] is Map?Map<String,dynamic>.from(data['snapshot'] as Map):null;
 }
 Future<void> save(String id,Map<String,dynamic> payload){
 final immutable=Map<String,dynamic>.from(jsonDecode(jsonEncode(payload)) as Map);
 final task=_tail.then((_)async{
 if(owner!=id||token==null||conflict)throw StateError('Cloud account unavailable');
 final access=token!;final expected=revision;
 try{final data=await _call('radiology_trivia_progress',{'op':'put','expected_revision':expected,'snapshot':immutable},bearer:access);if(owner==id)revision=(data['revision'] as num).toInt();}
 catch(_){try{final latest=await _call('radiology_trivia_progress',{'op':'get'},bearer:access);if(owner==id&&latest['revision']!=expected)conflict=true;}catch(_){}rethrow;}
 });
 _tail=task.then<void>((_) {},onError:(Object _){});return task;
 }
 void reset(){owner=null;token=null;revision=0;conflict=false;}
 void close(){client.close();}
}
