import 'package:wordweaver/screens/social_studio_page.dart';
import 'package:wordweaver/screens/audio_playlist_page.dart';
import 'package:wordweaver/models/audio_playlist.dart';
import 'package:flutter/material.dart';
import 'package:wordweaver/models/quiz_result.dart';

class QuizResultsPage extends StatelessWidget {
  final QuizResult result;

  final AudioPlaylist? playlist;
  const QuizResultsPage({super.key, required this.result,this.playlist});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Quiz Results'), centerTitle: true),
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: ListView(
            shrinkWrap: true,
            children: [
              Container(
                padding: const EdgeInsets.all(32),
                decoration: BoxDecoration(
                  color: Theme.of(context).colorScheme.primaryContainer,
                  borderRadius: BorderRadius.circular(20),
                ),
                child: Column(
                  children: [
                    Icon(
                      result.accuracy >= 0.7 ? Icons.emoji_events : Icons.quiz,
                      size: 80,
                      color: Theme.of(context).colorScheme.primary,
                    ),
                    const SizedBox(height: 16),
                    Text(
                      'Quiz Complete!',
                      style: Theme.of(context).textTheme.headlineMedium
                          ?.copyWith(
                            fontWeight: FontWeight.bold,
                            color: Theme.of(
                              context,
                            ).colorScheme.onPrimaryContainer,
                          ),
                    ),
                    const SizedBox(height: 24),
                    _buildStatRow(
                      context,
                      'Accuracy',
                      '${(result.accuracy * 100).toStringAsFixed(1)}%',
                    ),
                    _buildStatRow(
                      context,
                      'Correct Answers',
                      '${result.correctAnswers}',
                    ),
                    _buildStatRow(
                      context,
                      'Total Questions',
                      '${result.totalQuestions}',
                    ),
                  ],
                ),
              ),
              if(playlist!=null)...[
                const SizedBox(height:16),
                FilledButton.icon(onPressed:()=>openAudioPlaylist(context,playlist!.words,saved:playlist),icon:const Icon(Icons.headphones),label:const Text('Listen to correct answers')),
                OutlinedButton.icon(onPressed:()=>Navigator.push(context,MaterialPageRoute(builder:(_)=>SocialStudioPage(seedWords:playlist!.words))),icon:const Icon(Icons.campaign_outlined),label:const Text('Create social content')),
              ],
              const SizedBox(height: 20),
              Row(
                children: [
                  Expanded(
                    child: OutlinedButton(
                      onPressed: () => Navigator.pop(context),
                      style: OutlinedButton.styleFrom(
                        padding: const EdgeInsets.symmetric(vertical: 18),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(16),
                        ),
                      ),
                      child: const Text('Back to Home'),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: ElevatedButton(
                      onPressed: () {
                        Navigator.pop(context);
                        // Optionally trigger another quiz
                      },
                      style: ElevatedButton.styleFrom(
                        backgroundColor: Theme.of(context).colorScheme.primary,
                        foregroundColor: Theme.of(
                          context,
                        ).colorScheme.onPrimary,
                        padding: const EdgeInsets.symmetric(vertical: 18),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(16),
                        ),
                      ),
                      child: const Text('Try Again'),
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildStatRow(BuildContext context, String label, String value) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 8),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(
            label,
            style: Theme.of(context).textTheme.bodyLarge?.copyWith(
              color: Theme.of(context).colorScheme.onPrimaryContainer,
            ),
          ),
          Text(
            value,
            style: Theme.of(context).textTheme.bodyLarge?.copyWith(
              fontWeight: FontWeight.bold,
              color: Theme.of(context).colorScheme.onPrimaryContainer,
            ),
          ),
        ],
      ),
    );
  }
}
