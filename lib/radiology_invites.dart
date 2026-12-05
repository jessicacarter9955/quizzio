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
