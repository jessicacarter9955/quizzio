import 'package:wordweaver/screens/audio_playlist_page.dart';
import 'package:wordweaver/services/script_display.dart';
import 'package:flutter/material.dart';
import 'package:wordweaver/models/language.dart';
import 'package:wordweaver/models/language_pair.dart';
import 'package:wordweaver/models/vocabulary_word.dart';
import 'package:wordweaver/models/quiz_question.dart';
import 'package:wordweaver/services/language_service.dart';
import 'package:wordweaver/services/vocabulary_service.dart';
import 'package:wordweaver/services/topic_service.dart';
import 'package:wordweaver/services/saved_words_service.dart';
import 'package:wordweaver/services/word_difficulty_service.dart';
import 'package:wordweaver/screens/widgets/word_rating_chips.dart';
import 'package:wordweaver/screens/quiz_page.dart';
import 'package:wordweaver/screens/pattern_mnemonic_page.dart';
import 'package:wordweaver/screens/pattern_writing_page.dart';

class CollectionPage extends StatefulWidget {
  const CollectionPage({super.key, this.phrases = false});
  final bool phrases;
  @override
  State<CollectionPage> createState() => _CollectionPageState();
}

class _Entry {
  const _Entry(this.display, this.original);
  final VocabularyWord display;
  final VocabularyWord original;
}

class _CollectionPageState extends State<CollectionPage> {
  final saved = SavedWordsService();
  final ratings = WordDifficultyService();
  final vocabulary = VocabularyService();
  final topics = TopicService();
  String _search = '', _sort = 'alphabetical', _pair = '', _category = '';
  final Set<WordDifficulty?> _filters = {};
  final Set<String> _collapsed = {};
  bool _ready = false;

  @override
  void initState() {
    super.initState();
    _load();
  }
  Future<void> _load() async {
    await Future.wait([saved.ready, ratings.ready, vocabulary.ready, topics.ready,
      LanguageService().initialize()]);
    if (!mounted) return;
    setState(() {
      _pair = LanguageService().currentLanguagePairKey;
      _ready = true;
    });
  }
  LanguagePair? _parsePair(String key) {
    final codes = key.split('_');
    if (codes.length != 2) return null;
    final a = Language.supported.where((l) => l.code == codes[0]);
    final b = Language.supported.where((l) => l.code == codes[1]);
    return a.isEmpty || b.isEmpty ? null : LanguagePair(source: a.first, target: b.first);
  }
  String _pairLabel(String key) {
    final p = _parsePair(key);
    return p == null ? key : '${p.source.flag} ${p.source.name} → ${p.target.flag} ${p.target.name}';
  }
  String _reverse(String key) => key.split('_').reversed.join('_');
  String _topic(String id) {
    for (final t in topics.topics) { if (t.id == id) return t.name; }
    return id;
  }
  List<String> _pairs() {
    if (widget.phrases) {
      final source = LanguageService().sourceLanguage.code;
      final available = Language.supported.where((l) => l.code != source && vocabulary.getCatalogWords('${source}_${l.code}', kind: 'phrase').isNotEmpty);
      return available.map((l) => '${source}_${l.code}').toList();
    }
    final result = <String>{};
    for (final w in saved.savedWords.where((w) => w.kind != 'phrase')) {
      result.add(w.languagePairKey); result.add(_reverse(w.languagePairKey));
    }
    return result.where((p) => _parsePair(p) != null).toList()..sort();
  }
  List<_Entry> _entries(String pair) {
    if (widget.phrases) {
      return vocabulary.getCatalogWords(pair, kind: 'phrase').map((w) => _Entry(w, w)).toList();
    }
    final out = <String, _Entry>{};
    for (final w in saved.savedWords.where((w) => w.kind != 'phrase')) {
      if (w.languagePairKey != pair && _reverse(w.languagePairKey) != pair) continue;
      final original = VocabularyWord(id: w.id, sourceWord: w.sourceWord, targetWord: w.targetWord,
        languagePairKey: w.languagePairKey, topic: w.topic, createdAt: w.addedAt, kind: w.kind);
      final reverse = w.languagePairKey != pair;
      final display = reverse ? VocabularyWord(id: w.id, sourceWord: w.targetWord, targetWord: w.sourceWord,
        languagePairKey: pair, topic: w.topic, createdAt: w.addedAt, kind: w.kind) : original;
      final key = '${display.sourceWord.toLowerCase()}\u0001${display.targetWord.toLowerCase()}';
      final entry = _Entry(display, original);
      if (!reverse) { out[key] = entry; } else { out.putIfAbsent(key, () => entry); }
    }
    return out.values.toList();
  }
  int _rank(WordDifficulty? d) => switch(d) {
    WordDifficulty.hard => 0, WordDifficulty.medium => 1, WordDifficulty.easy => 2, null => 3,
  };
  Future<void> _study(List<_Entry> entries, String pairKey) async {
    final pair = _parsePair(pairKey);
    if (pair == null || entries.isEmpty) return;
    final words = entries.map((e) => e.display).toList();
    final mode = await showModalBottomSheet<String>(context: context, showDragHandle: true,
      builder: (context) => SafeArea(child: Column(mainAxisSize: MainAxisSize.min, children: [
        for (final mode in ['Quiz', 'Mnemonic', 'Writing'])
          ListTile(title: Text(mode), onTap: () => Navigator.pop(context, mode)),
        const SizedBox(height: 12),
      ])));
    if (!mounted || mode == null) return;
    if (mode == 'Mnemonic' || mode == 'Writing') {
      await Navigator.push(context, MaterialPageRoute(builder: (_) => mode == 'Mnemonic'
        ? PatternMnemonicPage(words: words, pairKey: pairKey)
        : PatternWritingPage(words: words, pairKey: pairKey)));
      return;
    }
    final pool = vocabulary.getCatalogWords(pairKey, kind: widget.phrases ? 'phrase' : 'word');
    final questions = <QuizQuestion>[];
    for (final word in words) {
      final candidates = [...words, ...pool].map((w) => w.targetWord)
        .where((v) => v != word.targetWord).toSet().toList()..shuffle();
      final wrong = candidates.take(3).toList();
      if (wrong.isEmpty) continue;
      final options = [word.targetWord, ...wrong]..shuffle();
      questions.add(QuizQuestion(word: word, options: options, correctIndex: options.indexOf(word.targetWord),
        wrongAnswers: wrong, topic: word.topic));
    }
    if (questions.isEmpty) return;
    questions.shuffle();
    await Navigator.push(context, MaterialPageRoute(builder: (_) => QuizPage(
      languagePair: pair, selectedTopics: topics.topics.where((t) => words.any((w) => w.topic == t.id)).toList(),
      questionCount: questions.length, answerOptionCount: 3, initialQuestions: questions)));
  }
  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: Text(widget.phrases ? 'Phrases' : 'Saved'), centerTitle: true),
      body: !_ready ? const Center(child: CircularProgressIndicator()) : ListenableBuilder(
        listenable: Listenable.merge([saved, ratings]), builder: (context, _) {
          final pairs = _pairs();
          final pair = pairs.contains(_pair) ? _pair : pairs.isEmpty ? '' : pairs.first;
          final all = _entries(pair);
          final categories = all.map((e) => e.display.topic).toSet().toList()
            ..sort((a,b) => _topic(a).compareTo(_topic(b)));
          final entries = all.where((e) {
            final w = e.display;
            return (_category.isEmpty || w.topic == _category) &&
              (_filters.isEmpty || _filters.contains(ratings.getDifficulty(e.original))) &&
              (_search.isEmpty || w.sourceWord.toLowerCase().contains(_search) ||
                w.targetWord.toLowerCase().contains(_search) || _topic(w.topic).toLowerCase().contains(_search) || w.subtopic.toLowerCase().contains(_search));
          }).toList();
          entries.sort((a,b) {
            final x = a.display.sourceWord.toLowerCase(), y = b.display.sourceWord.toLowerCase();
            final compare = switch(_sort) {
              'length' => RegExp(r'\p{L}', unicode:true).allMatches(x).length.compareTo(RegExp(r'\p{L}', unicode:true).allMatches(y).length),
              'difficulty' => _rank(ratings.getDifficulty(a.original)).compareTo(_rank(ratings.getDifficulty(b.original))),
              _ => x.compareTo(y),
            };
            return compare == 0 ? x.compareTo(y) : compare;
          });
          final grouped = <String,List<_Entry>>{};
          for (final e in entries) { grouped.putIfAbsent(e.display.topic, () => []).add(e); }
          final rows = <Object>[];
          for (final category in categories) {
            if (!grouped.containsKey(category)) continue;
            rows.add(category);
            if (!_collapsed.contains(category)) rows.addAll(grouped[category]!);
          }
          return SafeArea(child: Padding(padding: const EdgeInsets.fromLTRB(20, 8, 20, 12),
            child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
              if (pairs.isNotEmpty) DropdownButton<String>(isExpanded: true, value: pair,
                items: pairs.map((p) => DropdownMenuItem(value: p, child: Text(_pairLabel(p), overflow: TextOverflow.ellipsis))).toList(),
                onChanged: (p) => setState(() { _pair = p ?? ''; _category = ''; _collapsed.clear(); })),
              TextField(decoration: const InputDecoration(prefixIcon: Icon(Icons.search), hintText: 'Search', isDense: true,
                border: OutlineInputBorder()), onChanged: (v) => setState(() => _search = v.trim().toLowerCase())),
              const SizedBox(height: 8),
              Wrap(spacing: 10, runSpacing: 4, children: [for (final d in WordDifficulty.values) Text('${d.name}: ${all.where((e) => ratings.getDifficulty(e.original)==d).length}', style: Theme.of(context).textTheme.labelSmall)]),
              Wrap(spacing: 5, runSpacing: 3, children: [
                FilterChip(label: const Text('All'), selected: _filters.isEmpty, onSelected: (_) => setState(() => _filters.clear())),
                for (final d in [WordDifficulty.hard, WordDifficulty.medium, WordDifficulty.easy, null])
                  FilterChip(visualDensity: VisualDensity.compact,
                    avatar: Icon(Icons.circle, size: 10, color: d == null ? Colors.grey : WordRatingChips.color(d)),
                    label: Text(switch(d) { WordDifficulty.hard => 'Hard', WordDifficulty.medium => 'Medium', WordDifficulty.easy => 'Easy', null => 'Unrated'}),
                    selected: _filters.contains(d), onSelected: (v) => setState(() { if (v) { _filters.add(d); } else { _filters.remove(d); } })),
              ]),
              Row(children: [
                Expanded(child: DropdownButton<String>(isExpanded: true, value: categories.contains(_category) ? _category : '',
                  items: [const DropdownMenuItem(value: '', child: Text('All topics')),
                    for(final c in categories) DropdownMenuItem(value: c, child: Text(_topic(c), overflow: TextOverflow.ellipsis))],
                  onChanged: (v) => setState(() => _category = v ?? ''))),
                const SizedBox(width: 12),
                Expanded(child: DropdownButton<String>(isExpanded: true, value: _sort,
                  items: const [DropdownMenuItem(value:'alphabetical', child:Text('A–Z')),
                    DropdownMenuItem(value:'length',child:Text('Length')), DropdownMenuItem(value:'difficulty',child:Text('Difficulty'))],
                  onChanged: (v) => setState(() => _sort = v ?? 'alphabetical'))),
              ]),
              Text('${entries.length} ${widget.phrases ? 'phrases' : 'words'}', style: Theme.of(context).textTheme.labelMedium),
              const SizedBox(height: 4),
              Expanded(child: rows.isEmpty ? const Center(child: Text('No matching items')) :
                ListView.builder(itemCount: rows.length, itemBuilder: (context,i) {
                  final item = rows[i];
                  if (item is String) return ListTile(contentPadding: EdgeInsets.zero, dense: true,
                    title: Text(_topic(item), style: const TextStyle(fontWeight: FontWeight.w600)),
                    trailing: Text('${grouped[item]!.length}  ${_collapsed.contains(item) ? '▸' : '▾'}'),
                    onTap: () => setState(() { if (!_collapsed.add(item)) _collapsed.remove(item); }));
                  final e = item as _Entry;
                  return Card(elevation: 0, margin: const EdgeInsets.only(bottom: 8),
                    child: Padding(padding: const EdgeInsets.all(12), child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                      Row(children: [
                        Expanded(child: Text(ScriptDisplay.wordLabel(e.display.languagePairKey,e.display.sourceWord,source:true), style: const TextStyle(fontWeight: FontWeight.w600))),
                        const SizedBox(width: 8),
                        Expanded(child: Text(ScriptDisplay.wordLabel(e.display.languagePairKey,e.display.targetWord,source:false), textAlign: TextAlign.end)),
                        IconButton(tooltip: 'Save or remove', onPressed: () => saved.toggleWord(e.original),
                          icon: Icon(saved.isSavedWord(e.original) ? Icons.star : Icons.star_border, color: Colors.amber)),
                      ]),
                      WordRatingChips(word: e.original),
                    ])));
                })),
              OutlinedButton.icon(onPressed:entries.isEmpty?null:()=>openAudioPlaylist(context,entries.map((e)=>e.display),name:widget.phrases?'Phrases':'Saved words'),icon:const Icon(Icons.headphones),label:const Text('Listen to selection')),
              FilledButton(onPressed: entries.isEmpty ? null : () => _study(entries, pair), child: Text('Study (${entries.length})')),
            ])));
        }));
  }
}
