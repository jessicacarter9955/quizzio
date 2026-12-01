import 'dart:convert';
import 'package:http/http.dart' as http;

class SocialStudioApi {
  SocialStudioApi(String endpoint, this._token)
      : base = Uri.parse(endpoint.trim().replaceAll(RegExp(r'/+$'), '')) {
    if (base.scheme != 'https' || base.host.isEmpty ||
        base.userInfo.isNotEmpty || base.hasQuery || base.hasFragment) {
      throw ArgumentError('Use the private backend HTTPS address.');
    }
    if (_token.trim().length < 24) throw ArgumentError('Enter your Studio access token.');
  }
  final Uri base;
  final String _token;
  Map<String,String> get headers => {
    'Authorization':'Bearer $_token',
    'Content-Type':'application/json',
  };
  Uri uri(String path) => Uri.parse(base.toString()+path);
  Future<dynamic> _request(String path,{Map<String,dynamic>? data}) async {
    final client=http.Client();
    try {
      final result=await (data==null?client.get(uri(path),headers:headers):
        client.post(uri(path),headers:headers,body:jsonEncode(data)))
        .timeout(const Duration(minutes:4));
      final body=jsonDecode(utf8.decode(result.bodyBytes));
      if(result.statusCode<200||result.statusCode>=300) {
        throw StateError('Studio '+result.statusCode.toString()+': '+(body is Map?(body['detail']??body).toString():body.toString()));
      }
      return body;
    }finally{client.close();}
  }
  Future<List<Map<String,dynamic>>> jobs() async =>
    (await _request('/v1/jobs') as List).map((r)=>Map<String,dynamic>.from(r as Map)).toList();
  Future<Map<String,dynamic>> create(Map<String,dynamic> payload) async =>
    Map<String,dynamic>.from(await _request('/v1/jobs',data:payload) as Map);
  Future<Map<String,dynamic>> action(String id,String action) async =>
    Map<String,dynamic>.from(await _request('/v1/jobs/'+Uri.encodeComponent(id)+'/'+action,data:{}) as Map);
  Uri asset(String id,String name)=>uri('/v1/jobs/'+Uri.encodeComponent(id)+'/assets/'+Uri.encodeComponent(name));
}
