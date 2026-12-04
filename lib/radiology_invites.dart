const inviteHost='radiology-trivia-invites.vercel.app';
final _code=RegExp(r'^(?:(?:group|invite)-)?[0-9a-f]{8}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{12}$',caseSensitive:false);
String inviteLink(String code)=>Uri.https(inviteHost,'/',{'code':code}).toString();
String? parseInviteCode(String value){
 final raw=value.trim();
 final v=RegExp(r'(?:https://radiology-trivia-invites\.vercel\.app/\?code=|radiologytrivia://duel/)[a-zA-Z0-9-]+').firstMatch(raw)?.group(0)??raw;
 final uri=Uri.tryParse(v);
 final code=uri!=null&&uri.scheme=='https'&&uri.host==inviteHost&&uri.path=='/'?uri.queryParameters['code']:uri!=null&&uri.scheme=='radiologytrivia'&&uri.host=='duel'&&uri.pathSegments.length==1?uri.pathSegments.first:v;
 return code!=null&&_code.hasMatch(code)?code.toLowerCase():null;
}
