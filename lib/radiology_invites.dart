import 'package:http/http.dart' as http;
import 'radiology_study_cloud.dart';

final inviteHost=Uri.parse(radApiUrl).host;
const _legacyHost=String.fromEnvironment('RADQUIZ_INVITE_HOST',defaultValue:'radiology-trivia-invites.vercel.app');
const _invitePath='/functions/v1/radquiz-invite';
final _legacy=RegExp(r'^(?:(?:group|invite)-)?[0-9a-f]{8}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{12}$',caseSensitive:false);
final _short=RegExp(r'^t-[0-9a-f]{24}$',caseSensitive:false);
final _rawToken=RegExp(r'^[0-9a-f]{24}$',caseSensitive:false);
final _urlPattern=RegExp(r'(?:https://|radiologytrivia://)[^\s<>]+',caseSensitive:false);
final _shortenerPattern=RegExp(r'https://is\.gd/[A-Za-z0-9_]{5,30}(?![A-Za-z0-9_/?#])',caseSensitive:false);

String inviteLink(String code)=>_short.hasMatch(code)
 ? Uri.https(inviteHost,'$_invitePath/'+code.substring(2).toLowerCase()).toString()
 : Uri(scheme:'radiologytrivia',host:'duel',path:'/'+code).toString();

String? _normalize(String? code){
 if(code==null)return null;
 if(_rawToken.hasMatch(code))code='t-$code';
 return _short.hasMatch(code)||_legacy.hasMatch(code)?code.toLowerCase():null;
}
String? _parseOne(String value){
 final direct=_normalize(value);if(direct!=null)return direct;
 final u=Uri.tryParse(value);
 if(u==null||u.userInfo.isNotEmpty||u.hasFragment)return null;
 if(u.scheme=='radiologytrivia'&&u.host=='duel'&&u.pathSegments.length==1&&!u.hasQuery&&!u.hasPort)return _normalize(u.pathSegments.single);
 if(u.scheme!='https'||u.port!=443)return null;
 if(u.host==inviteHost&&!u.hasQuery&&u.pathSegments.length==4&&u.path.startsWith('$_invitePath/')&&_rawToken.hasMatch(u.pathSegments.last))return _normalize(u.pathSegments.last);
 if(u.host==_legacyHost||u.host=='radiology-trivia-invites.vercel.app'){
  if(!u.hasQuery&&u.pathSegments.length==2&&u.pathSegments.first=='i'&&_rawToken.hasMatch(u.pathSegments.last))return _normalize(u.pathSegments.last);
  if(u.path=='/'&&u.queryParameters.length==1)return _normalize(u.queryParameters['code']);
 }
 return null;
}
String? parseInviteCode(String value){
 final raw=value.trim();
 final direct=_parseOne(raw);if(direct!=null)return direct;
 for(final match in _urlPattern.allMatches(raw)){
  final code=_parseOne(match.group(0)!);if(code!=null)return code;
 }
 return null;
}
bool _validShortenerUri(Uri? u)=>u!=null&&u.scheme=='https'&&u.host=='is.gd'&&u.userInfo.isEmpty&&u.port==443&&!u.hasQuery&&!u.hasFragment&&u.pathSegments.length==1&&RegExp(r'^[A-Za-z0-9_]{5,30}$').hasMatch(u.pathSegments.single);

/// Optional presentation-only shortener; no authentication or student data.
Future<String> shortenInvite(http.Client client,String code) async {
 if(!_short.hasMatch(code))throw const FormatException('Invalid invitation code');
 // A private local QA backend must never send its invitation token to an external shortener.
 if(Uri.parse(radApiUrl).scheme!='https')return code;
 try {
  final response=await client.get(Uri.https('is.gd','/create.php',{'format':'simple','url':inviteLink(code)})).timeout(const Duration(seconds:8));
  final url=response.body.trim();
  if(response.statusCode==200&&_validShortenerUri(Uri.tryParse(url)))return url;
 } catch (_) { /* A shareable in-app code remains available offline. */ }
 return code;
}

Future<String?> resolveSharedInvite(http.Client client,String value) async {
 final raw=value.trim();
 final direct=parseInviteCode(raw);if(direct!=null)return direct;
 // Sharing includes a backend code, so joining does not depend on is.gd or a browser.
 final fallback=RegExp(r'(?:^|\n)Invitation code:\s*(t-[0-9a-f]{24})(?:\s|$)',caseSensitive:false).firstMatch(raw)?.group(1);
 if(fallback!=null)return fallback.toLowerCase();
 final match=_shortenerPattern.firstMatch(raw);
 if(match==null)return null;
 final url=Uri.tryParse(match.group(0)!);
 if(!_validShortenerUri(url))return null;
 try{
  final response=await client.get(Uri.https('is.gd','/forward.php',{'format':'simple','shorturl':url.toString()})).timeout(const Duration(seconds:8));
  if(response.statusCode!=200)return null;
  final destination=Uri.tryParse(response.body.trim());
  if(destination==null||destination.scheme!='https')return null;
  final code=_parseOne(destination.toString());
  return code!=null&&_short.hasMatch(code)?code:null;
 }catch(_){return null;}
}
