import 'package:wordweaver/screens/audio_playlist_page.dart';
import 'package:wordweaver/services/playlist_service.dart';
import 'package:wordweaver/services/script_display.dart';
import 'package:wordweaver/services/mnemonic_progress_service.dart';
import 'package:wordweaver/screens/widgets/word_rating_chips.dart';
import 'package:flutter/material.dart';
import 'package:wordweaver/models/vocabulary_word.dart';
import 'package:wordweaver/services/grammar_practice_service.dart';
import 'package:wordweaver/services/pattern_engine.dart';
import 'package:wordweaver/services/stats_service.dart';
import 'package:wordweaver/services/quiz_service.dart';
import 'package:wordweaver/services/word_mistake_service.dart';

/// 3·2·1 spaced recall: three successful recalls, then two at the next
/// weekly checkpoint, then one at the final checkpoint. Failed recall restarts.
/// Practice history is stored locally and survives restarts on web and mobile.
class PatternMnemonicPage extends StatefulWidget {
  const PatternMnemonicPage({
    super.key, required this.words, required this.pairKey,
    this.forcePractice = false,
  });
  final List<VocabularyWord> words;
  final String pairKey;
  /// Review selected mistakes now, even if their 3·2·1 due date is later.
  final bool forcePractice;

  @override
  State<PatternMnemonicPage> createState() => _PatternMnemonicPageState();
}

class _PatternMnemonicPageState extends State<PatternMnemonicPage> {
  final _progress = MnemonicProgressService();
  bool _busy = false;
  int _index = 0;
  bool _showAnswer = false;
  bool _loaded = false;
  int _correct = 0, _wrong = 0;
  bool _sessionClosed = false;
  final Stopwatch _stopwatch = Stopwatch()..start();
  final Set<String> _practiceReviewed = {};
  final _reviewedWords=<VocabularyWord>[];

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    await _progress.ready;
    if (mounted) setState(() => _loaded = true);
  }

  String _key(VocabularyWord w) => PatternEngine.identity(w);
  bool _due(VocabularyWord w) => widget.forcePractice ? !_practiceReviewed.contains(_key(w)) : _progress.due(w);

  List<VocabularyWord> get _pending =>
      (widget.words.where(_due).toList()..sort(_progress.compare));

  Future<void> _rate(bool remembered, [String rating = 'good']) async {
    final pending = _pending;
    if (pending.isEmpty) return;
    final word = pending[_index.clamp(0, pending.length - 1)];
    if (_busy) return;
    _busy = true;
    await _progress.record(word, remembered, rating: rating);
    _reviewedWords.add(word);
    if (widget.forcePractice) _practiceReviewed.add(_key(word));
    if (remembered) { _correct++; } else { _wrong++; }
    await StatsService().recordAnswer(
      isCorrect: remembered,
      topicId: word.topic,
      languagePairKey: widget.pairKey,
    );
    await WordMistakeService().recordAnswer(
      word: word, isCorrect: remembered, mode: 'mnemonic');
    if (_pending.isEmpty && !_sessionClosed) {
      _sessionClosed = true;
      _stopwatch.stop();
      await StatsService().recordQuizEnd(
        totalQuestionsInQuiz: _correct + _wrong,
        duration: _stopwatch.elapsed,
      );
      await PlaylistService().archiveQuiz('Mnemonic · '+widget.pairKey,_reviewedWords);
      await QuizService().saveQuizResult(QuizService().createResult(
        languagePairKey: widget.pairKey,
        topics: widget.words.map((w) => w.topic).toSet().toList(),
        correctAnswers: _correct,
        incorrectAnswers: _wrong,
        timeTaken: _stopwatch.elapsed.inSeconds,
      ));
    }
    if (!mounted) return;
    setState(() {
      _busy = false;
      _showAnswer = false;
      final next = _pending;
      if (next.isEmpty) _index = 0;
      else _index = _index % next.length;
    });
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    if (!_loaded) {
      return const Scaffold(body: Center(child: CircularProgressIndicator()));
    }
    final pending = _pending;
    final done = widget.words.where(_progress.mastered).length;
    final waiting = widget.forcePractice
        ? 0 : widget.words.length - pending.length - done;
    final current = pending.isEmpty ? null : pending[_index.clamp(0, pending.length - 1)];
    final stage = current == null ? 0 : _progress.count(current, 'w1') < 3 ? 0 : _progress.count(current, 'w2') < 2 ? 1 : 2;
    final hits = current == null ? 0 : _progress.count(current, ['w1','w2','w3'][stage]);
    return Scaffold(
      appBar: AppBar(title: const Text('Mnemonic · 3·2·1'), centerTitle: true),
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
            Text('$done mastered · $waiting due later',
              style: theme.textTheme.bodySmall?.copyWith(
                  color: theme.colorScheme.onSurfaceVariant)),
            const SizedBox(height: 16),
            if (current == null) ...[
              const Spacer(),
              const Icon(Icons.check_circle_outline, size: 52),
              const SizedBox(height: 16),
              Text(widget.forcePractice ? 'Review complete' : 'All due cards reviewed',
                textAlign: TextAlign.center,
                style: theme.textTheme.titleLarge),
              const SizedBox(height: 8),
              Text(widget.forcePractice
                  ? 'You reviewed all the selected difficult words.'
                  : 'The next 3·2·1 stage becomes available on its review date.',
                textAlign: TextAlign.center),
              if(_reviewedWords.isNotEmpty)OutlinedButton.icon(onPressed:()=>openAudioPlaylist(context,_reviewedWords,name:'Mnemonic · '+widget.pairKey),icon:const Icon(Icons.headphones),label:const Text('Listen to correct answers')),
              const Spacer(),
            ] else ...[
              Text('${_index + 1}/${pending.length} · ${stage + 1}/3 · $hits recalled',
                textAlign: TextAlign.center, style: theme.textTheme.labelLarge),
              const SizedBox(height: 18),
              Expanded(child: Card(
                elevation: 0,
                child: InkWell(
                  borderRadius: BorderRadius.circular(16),
                  onTap: () => setState(() => _showAnswer = true),
                  child: Padding(
                    padding: const EdgeInsets.all(24),
                    child: Column(mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Text(ScriptDisplay.wordLabel(current.languagePairKey,GrammarPracticeService().display(current, source: true),source:true), textAlign: TextAlign.center,
                            style: theme.textTheme.headlineMedium),
                        const SizedBox(height: 24),
                        if (_showAnswer)
                          Text(ScriptDisplay.wordLabel(current.languagePairKey,GrammarPracticeService().display(current, source: false),source:false), textAlign: TextAlign.center,
                            style: theme.textTheme.headlineSmall?.copyWith(
                                color: theme.colorScheme.onSurface))
                        else
                          Text('Tap to reveal translation',
                            style: theme.textTheme.bodySmall),
                      ]),
                  ),
                ),
              )),
              if (_showAnswer) WordRatingChips(word: current),
              const SizedBox(height: 16),
              if (!_showAnswer)
                FilledButton(onPressed: () => setState(() => _showAnswer = true),
                  child: const Text('Reveal answer'))
              else Wrap(alignment: WrapAlignment.center, spacing: 8, runSpacing: 8, children: [
                for (final r in ['Again', 'Hard', 'Good', 'Easy'])
                  OutlinedButton(onPressed: _busy ? null : () => _rate(r != 'Again', r.toLowerCase()), child: Text(r)),
              ]),
              const SizedBox(height: 16),
            ],
          ]),
        ),
      ),
    );
  }
}

