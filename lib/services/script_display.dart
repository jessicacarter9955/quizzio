/// Keep pronunciation labels separate from stored answers and recall identity.
class ScriptDisplay {
  static const nativeCodes = {'ru-latn':'ru','zh-latn':'zh','ja-latn':'ja','ko-latn':'ko','ar-latn':'ar'};
  static final _original = <String, Map<String,String>>{};
  static final _ambiguous = <String>{};
  static final _nativeByRow = <String,Map<String,String>>{};
  static String _key(String v)=>v.trim().toLowerCase().replaceAll(RegExp(r'\s+'),' ');
  static void register(Map<String,dynamic> translations,{String? rowId}) {
    for(final e in nativeCodes.entries){
      final latin=translations[e.key]?.toString().trim()??'';
      final native=translations[e.value]?.toString().trim()??'';
      if(latin.isEmpty||native.isEmpty||latin==native)continue;
      if(rowId!=null)_nativeByRow.putIfAbsent(rowId,()=>{})[e.key]=native;
      final k=_key(latin);
      final map=_original.putIfAbsent(e.key,()=>{});
      final prev=map[k];
      if(prev!=null&&prev!=native){_ambiguous.add(e.key+'|'+k);continue;}
      map[k]=native;
    }
  }
  static String? original(String code,String text,{String? rowId}){
    final specific=_nativeByRow[rowId]?[code];
    if(specific!=null)return specific;
    final k=_key(text);
    if(_ambiguous.contains(code+'|'+k))return null;
    return _original[code]?[k];
  }
  static String label(String code,String text){
    final native=original(code,text);
    return native==null?text:'$text ($native)';
  }
  static String audio(String code,String text)=>original(code,text)??text;
  static String locale(String code)=>nativeCodes[code]??code;
  static String wordLabel(String pair,String text,{required bool source}){
    final parts=pair.split('_');
    return parts.length==2?label(parts[source?0:1],text):text;
  }
}
