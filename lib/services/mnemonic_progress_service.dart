import 'dart:convert';
import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:wordweaver/models/vocabulary_word.dart';
import 'package:wordweaver/services/pattern_engine.dart';

/// Weekly 3/2/1 schedule shared by quiz and mnemonic practice.
class MnemonicProgressService extends ChangeNotifier {
  static final MnemonicProgressService _instance = MnemonicProgressService._();
  factory MnemonicProgressService() => _instance;
  MnemonicProgressService._() { ready = _load(); }
  static const storageKey = 'wordweaver.mnemonic.web.v2';
  late final Future<void> ready;
  final Map<String, Map<String, dynamic>> _records = {};
  Future<void> _writes = Future.value();
  String key(VocabularyWord w) => PatternEngine.identity(w);
  Map<String, dynamic> progress(VocabularyWord w) => Map.of(_records[key(w)] ?? {});
  int count(VocabularyWord w, String field) => (progress(w)[field] as num?)?.toInt() ?? 0;
  bool mastered(VocabularyWord w) => progress(w)['mastered'] == true;
  bool practiced(VocabularyWord w) => count(w, 'c') + count(w, 'w') > 0;
  bool due(VocabularyWord w, [DateTime? now]) {
    final next = DateTime.tryParse((progress(w)['next'] ?? '').toString());
    return !mastered(w) && (next == null || !next.isAfter(now ?? DateTime.now()));
  }
  int priority(VocabularyWord w) => mastered(w) ? 3 : !practiced(w) ? 1 : due(w) ? 0 : 2;
  int compare(VocabularyWord a, VocabularyWord b) {
    final p = priority(a).compareTo(priority(b));
    if (p != 0) return p;
    final wrong = count(b, 'w').compareTo(count(a, 'w'));
    return wrong != 0 ? wrong : a.id.compareTo(b.id);
  }
  Future<void> _load() async {
    final prefs = await SharedPreferences.getInstance();
    try {
      final raw = jsonDecode(prefs.getString(storageKey) ?? '{}') as Map;
      for (final e in raw.entries) {
        if (e.value is Map) _records[e.key.toString()] = Map<String, dynamic>.from(e.value as Map);
      }
    } catch (_) {}
    // Preserve completed legacy milestones; leave the old store untouched.
    try {
      final legacy = jsonDecode(prefs.getString('wordweaver.mnemonic.321.v1') ?? '{}') as Map;
      for (final e in legacy.entries) {
        if (_records.containsKey(e.key) || e.value is! Map) continue;
        final r = e.value as Map;
        final stage = (r['stage'] as num?)?.toInt() ?? 0;
        final hits = (r['hits'] as num?)?.toInt() ?? 0;
        if (stage == 0 && hits == 0) continue;
        final now = DateTime.now();
        final next = DateTime.tryParse((r['due'] ?? '').toString());
        final start = (next ?? now).subtract(Duration(days: stage.clamp(0, 2).toInt() * 7));
        _records[e.key.toString()] = {
          'w1': stage >= 1 ? 3 : hits, 'w2': stage >= 2 ? 2 : stage == 1 ? hits : 0,
          'w3': stage >= 3 ? 1 : 0, 'c': (stage >= 1 ? 3 : 0) + (stage >= 2 ? 2 : 0) + (stage >= 3 ? 1 : 0) + hits,
          'w': 0, 'start': start.toIso8601String(), 'next': r['due'], 'mastered': stage >= 3,
        };
      }
    } catch (_) {}
  }
  static DateTime _day(DateTime d) => DateTime.utc(d.year, d.month, d.day);
  static Map<String, dynamic> advance(Map<String, dynamic> old, bool correct, String rating, DateTime now) {
    final p = <String, dynamic>{'w1':0,'w2':0,'w3':0,'c':0,'w':0,'streak':0,'mastered':false,...old};
    var start = DateTime.tryParse((p['start'] ?? '').toString()) ?? DateTime(now.year,now.month,now.day);
    var week = (_day(now).difference(_day(start)).inDays / 7).floor();
    void restart() {
      start = DateTime(now.year,now.month,now.day);
      p['w1']=0; p['w2']=0; p['w3']=0; p['mastered']=false; week=0;
    }
    if (p['mastered'] == true && !correct) restart();
    if (p['mastered'] != true && (week < 0 || week > 2 || (week >= 1 && (p['w1'] as num) < 3) || (week >= 2 && (p['w2'] as num) < 2))) restart();
    p['start']=start.toIso8601String();
    if (correct && p['mastered'] != true) {
      final field = ['w1','w2','w3'][week];
      p[field]=(p[field] as num)+1;
      p['mastered']=(p['w1'] as num)>=3 && (p['w2'] as num)>=2 && (p['w3'] as num)>=1;
    }
    final field=correct?'c':'w';
    p[field]=(p[field] as num)+1;
    p['streak']=correct?0:(p['streak'] as num)+1;
    DateTime? next;
    if (p['mastered'] != true) {
      final minutes = !correct || rating=='again' ? 5 : rating=='hard' ? 360 : rating=='easy' ? 4320 : 1440;
      next=now.add(Duration(minutes: minutes));
      final end=DateTime(start.year,start.month,start.day+(week+1)*7);
      if ((p[['w1','w2','w3'][week]] as num) >= [3,2,1][week]) { next=end; }
      else if(next.isAfter(end)) { next=end.subtract(const Duration(minutes:1)); }
    }
    p['next']=next?.toIso8601String();
    return p;
  }
  Future<void> record(VocabularyWord w, bool correct, {String rating='good'}) async {
    await ready;
    _records[key(w)] = advance(progress(w), correct, rating, DateTime.now());
    final snapshot = jsonEncode(_records);
    _writes = _writes.catchError((Object _) {}).then((_) async {
      final prefs=await SharedPreferences.getInstance();
      await prefs.setString(storageKey,snapshot);
    });
    notifyListeners();
    await _writes;
  }
}
