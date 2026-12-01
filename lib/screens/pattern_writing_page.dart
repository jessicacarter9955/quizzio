import 'package:wordweaver/screens/audio_playlist_page.dart';
import 'package:wordweaver/services/playlist_service.dart';
import 'package:wordweaver/services/script_display.dart';
import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:wordweaver/models/vocabulary_word.dart';
import 'package:wordweaver/services/quiz_service.dart';
import 'package:wordweaver/services/stats_service.dart';
import 'package:wordweaver/services/word_mistake_service.dart';
import 'package:wordweaver/services/grammar_practice_service.dart';

/// Pattern-driven written quiz. Recall hides the answer; Copy displays it.
/// Records are local, tied to the Wordweaver language direction and stable word identity.
class PatternWritingPage extends StatefulWidget {
  const PatternWritingPage({
    super.key, required this.words, required this.pairKey,
  });
  final List<VocabularyWord> words;
  final String pairKey;

  @override
  State<PatternWritingPage> createState() => _PatternWritingPageState();
}

class _PatternWritingPageState extends State<PatternWritingPage> {
  final TextEditingController _entry = TextEditingController();
  bool _copy = false, _checked = false;
  int _index = 0, _correct = 0, _wrong = 0;
  String _answer = '';
  final Stopwatch _stopwatch = Stopwatch()..start();
  bool _finished = false;
  bool _checking = false;

  @override
  void dispose() { _entry.dispose(); super.dispose(); }

  String _normalize(String s) => s.trim().toLowerCase()
    .replaceAll(RegExp(r'\s+'), ' ');

  Future<void> _check() async {
    if (_checked || _checking || _index >= widget.words.length) return;
    _checking = true;
    final copy = _copy;
    final mistakes = WordMistakeService();
    // Import old writing attempts before appending this new one.
    await mistakes.ready;
    final w = widget.words[_index];
    final answer = _entry.text.trim();
    final correct = _normalize(answer) == _normalize(
      GrammarPracticeService().display(w, source: false));
    final prefs = await SharedPreferences.getInstance();
    final key = 'wordweaver.pattern.writing.v1';
    List<dynamic> history;
    try { history = jsonDecode(prefs.getString(key) ?? '[]') as List<dynamic>; }
    catch (_) { history = []; }
    history.add({
      'pair': widget.pairKey, 'word': w.id, 'source': w.sourceWord,
      'target': w.targetWord, 'typed': answer, 'correct': correct,
      'mode': copy ? 'copy' : 'recall',
      'at': DateTime.now().toIso8601String(),
    });
    if (history.length > 30000) history = history.sublist(history.length - 30000);
    await prefs.setString(key, jsonEncode(history));
    await StatsService().recordAnswer(
      isCorrect: correct,
      topicId: w.topic,
      languagePairKey: widget.pairKey,
    );
    await mistakes.recordAnswer(word: w, isCorrect: correct, mode: copy ? 'copy' : 'writing', assisted: copy);
    if (!mounted) return;
    setState(() {
      _checking = false;
      _checked = true;
      _answer = GrammarPracticeService().display(w, source: false);
      if (correct) { _correct++; } else { _wrong++; }
    });
  }

  Future<void> _next() async {
    if (_index == widget.words.length - 1 && !_finished) {
      _finished = true;
      _stopwatch.stop();
      await StatsService().recordQuizEnd(
        totalQuestionsInQuiz: _correct + _wrong,
        duration: _stopwatch.elapsed,
      );
      await PlaylistService().archiveQuiz('Pattern writing · '+widget.pairKey,widget.words);
      await QuizService().saveQuizResult(QuizService().createResult(
        languagePairKey: widget.pairKey,
        topics: widget.words.map((w) => w.topic).toSet().toList(),
        correctAnswers: _correct,
        incorrectAnswers: _wrong,
        timeTaken: _stopwatch.elapsed.inSeconds,
      ));
    }
    if (!mounted) return;
    setState(() { _index++; _entry.clear(); _checked = false; });
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    if (_index >= widget.words.length) {
      return Scaffold(appBar: AppBar(title: const Text('Writing')),
        body: Center(child: Padding(
          padding: const EdgeInsets.all(28),
          child: Column(mainAxisSize: MainAxisSize.min, children: [
            const Icon(Icons.check_circle_outline, size: 54),
            const SizedBox(height: 18),
            Text('Session complete', style: theme.textTheme.headlineSmall),
            const SizedBox(height: 10),
            Text('$_correct correct · $_wrong to review'),
            const SizedBox(height: 24),
            OutlinedButton.icon(onPressed:()=>openAudioPlaylist(context,widget.words,name:'Pattern writing · '+widget.pairKey),icon:const Icon(Icons.headphones),label:const Text('Listen to correct answers')),
            FilledButton(onPressed: () => Navigator.pop(context),
              child: const Text('Back to Patterns')),
          ]),
        )));
    }
    final w = widget.words[_index];
    return Scaffold(
      appBar: AppBar(title: const Text('Writing'), centerTitle: true),
      body: SafeArea(child: Padding(
        padding: const EdgeInsets.fromLTRB(24, 18, 24, 28),
        child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
          Text('${_index + 1} / ${widget.words.length}', textAlign: TextAlign.center,
            style: theme.textTheme.labelMedium),
          const SizedBox(height: 10),
          LinearProgressIndicator(value: _index / widget.words.length),
          const SizedBox(height: 20),
          Wrap(alignment: WrapAlignment.center, spacing: 8, children: [
            ChoiceChip(label: const Text('Recall'), selected: !_copy,
              onSelected: _checked ? null : (_) => setState(() => _copy = false)),
            ChoiceChip(label: const Text('Copy'), selected: _copy,
              onSelected: _checked ? null : (_) => setState(() => _copy = true)),
          ]),
          const Spacer(),
          Text(ScriptDisplay.wordLabel(w.languagePairKey,GrammarPracticeService().display(w, source: true),source:true), textAlign: TextAlign.center,
            style: theme.textTheme.headlineMedium),
          if (_copy) ...[
            const SizedBox(height: 12),
            Text(ScriptDisplay.wordLabel(w.languagePairKey,GrammarPracticeService().display(w, source: false),source:false), textAlign: TextAlign.center,
              style: theme.textTheme.titleLarge?.copyWith(
                color: theme.colorScheme.primary)),
          ],
          const SizedBox(height: 28),
          TextField(
            controller: _entry,
            readOnly: _checked,
            autofocus: false,
            enableSuggestions: false,
            autocorrect: false,
            textInputAction: TextInputAction.done,
            decoration: const InputDecoration(
              labelText: 'Your translation',
              border: OutlineInputBorder(),
            ),
            onSubmitted: (_) => _check(),
          ),
          if (_checked) ...[
            const SizedBox(height: 10),
            Container(
              padding: const EdgeInsets.all(14),
              decoration: BoxDecoration(
                color: _normalize(_entry.text) == _normalize(_answer)
                    ? const Color(0xFFB8F76B)
                    : const Color(0xFFFFB8BC),
                borderRadius: BorderRadius.circular(12),
              ),
              child: Text(
                _normalize(_entry.text) == _normalize(_answer)
                    ? 'Correct!' : 'Incorrect · Answer: $_answer',
                textAlign: TextAlign.center,
                style: theme.textTheme.bodyLarge?.copyWith(
                  color: const Color(0xFF17240B),
                  fontWeight: FontWeight.bold,
                ),
              ),
            ),
          ],
          const Spacer(),
          FilledButton(
            onPressed: _checked ? _next : _check,
            child: Text(_checked ? 'Next' : 'Check answer'),
          ),
        ]),
      )),
    );
  }
}

