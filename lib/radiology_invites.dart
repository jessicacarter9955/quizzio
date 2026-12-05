import 'package:http/http.dart' as http;
const inviteHost=String.fromEnvironment('RADQUIZ_INVITE_HOST',defaultValue:'radiology-trivia-invites.vercel.app');
final _legacy=RegExp(r'^(?:(?:group|invite)-)?[0-9a-f]{8}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{12}$',caseSensitive:false);
final _short=RegExp(r'^t-[0-9a-f]{24}$',caseSensitive:false);
String inviteLink(String code)=>_short.hasMatch(code)?Uri.https(inviteHost,'/i/${code.substring(2)}').toString():Uri.https(inviteHost,'/',{'code':code}).toString();
String? parseInviteCode(String value){
 final raw=value.trim();
 final v=RegExp(r'(?:https://[^\s/]+/(?:i/|\?code=)|radiologytrivia://duel/)[a-zA-Z0-9-]+').firstMatch(raw)?.group(0)??raw;
 final uri=Uri.tryParse(v);String? code=v;
 if(uri!=null&&uri.hasScheme){
 if(uri.scheme=='https'&&uri.host==inviteHost){if(uri.pathSegments.length==2&&uri.pathSegments.first=='i')code='t-${uri.pathSegments.last}';else if(uri.path=='/')code=uri.queryParameters['code'];else return null;}
 else if(uri.scheme=='radiologytrivia'&&uri.host=='duel'&&uri.pathSegments.length==1){code=uri.pathSegments.first;}else{return null;}}
 if(code!=null&&RegExp(r'^[0-9a-f]{24}$',caseSensitive:false).hasMatch(code))code='t-$code';
 return code!=null&&(_short.hasMatch(code)||_legacy.hasMatch(code))?code.toLowerCase():null;
}

final _shortenerPattern=RegExp(r'https://is\.gd/[A-Za-z0-9_]{5,30}(?![A-Za-z0-9_/?#])',caseSensitive:false);
bool _validShortenerUri(Uri? u)=>u!=null&&u.scheme=='https'&&u.host=='is.gd'&&u.userInfo.isEmpty&&u.port==443&&!u.hasQuery&&!u.hasFragment&&u.pathSegments.length==1&&RegExp(r'^[A-Za-z0-9_]{5,30}$').hasMatch(u.pathSegments.single);

/// Public invitations contain only the opaque, expiring backend token.
/// Never send account credentials or student details to the shortener.
Future<String> shortenInvite(http.Client client,String code) async {
 if(!_short.hasMatch(code))throw const FormatException('Invalid invitation code');
 try {
  final response=await client.get(Uri.https('is.gd','/create.php',{'format':'simple','url':inviteLink(code)})).timeout(const Duration(seconds:8));
  final url=response.body.trim();
  if(response.statusCode==200&&_validShortenerUri(Uri.tryParse(url)))return url;
 } catch (_) { /* A shareable in-app code remains available offline. */ }
 return code;
}

Future<String?> resolveSharedInvite(http.Client client,String value) async {
 final raw=value.trim();
 final direct=parseInviteCode(raw);
 if(direct!=null)return direct;
 final match=_shortenerPattern.firstMatch(raw);
 if(match==null){
  final code=RegExp(r'(?:^|\n)Invitation code:\s*(t-[0-9a-f]{24})(?:\s|$)',caseSensitive:false).firstMatch(raw)?.group(1);
  return code?.toLowerCase();
 }
 final url=Uri.tryParse(match.group(0)!);
 if(!_validShortenerUri(url))return null;
 final response=await client.get(Uri.https('is.gd','/forward.php',{'format':'simple','shorturl':url.toString()})).timeout(const Duration(seconds:8));
 if(response.statusCode!=200)return null;
 final destination=Uri.tryParse(response.body.trim());
 if(destination==null||destination.scheme!='https'||destination.host!=inviteHost||destination.userInfo.isNotEmpty||destination.port!=443||destination.pathSegments.length!=2||destination.pathSegments.first!='i'||destination.hasQuery||destination.hasFragment)return null;
 final code=parseInviteCode(destination.toString());
 return code!=null&&_short.hasMatch(code)?code:null;
}
