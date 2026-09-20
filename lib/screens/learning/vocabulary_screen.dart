import 'package:flutter/material.dart';
import 'package:just_audio/just_audio.dart';
import 'package:provider/provider.dart';
import '../../models/vocabulary.dart';
import '../../providers/content_provider.dart';
import '../../providers/learn_path_provider.dart';
import '../../theme/duolingo_theme.dart';
import '../../widgets/media/duo_image.dart';
import 'package:daybook_app/widgets/db/db.dart';

class VocabularyScreen extends StatefulWidget {
  const VocabularyScreen({super.key, this.courseId});
  final String? courseId;

  @override
  State<VocabularyScreen> createState() => _VocabularyScreenState();
}

class _VocabularyScreenState extends State<VocabularyScreen> {
  final AudioPlayer _player = AudioPlayer();
  String? _cid;
  String _query = '';

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      final lp = context.read<LearnPathProvider>();
      _cid = widget.courseId ?? lp.path.active?.id;
      if (_cid != null) {
        context.read<ContentProvider>().loadVocab(_cid!);
      }
    });
  }

  @override
  void dispose() {
    _player.dispose();
    super.dispose();
  }

  Future<void> _play(String? url) async {
    if (url == null || url.isEmpty) return;
    try {
      final fullUrl =
          url.startsWith('http') ? url : 'https://realtime.erydu.com/api$url';
      await _player.setUrl(fullUrl);
      await _player.play();
    } catch (e) {
      debugPrint('play error: $e');
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.white,
      appBar: AppBar(
        backgroundColor: Colors.white,
        elevation: 0,
        leading: IconButton(
          icon: const Icon(Icons.arrow_back_rounded,
              color: DuoPalette.neutral700),
          onPressed: () => Navigator.pop(context),
        ),
        title: const Text(
          'Vocabulary',
          style: TextStyle(
            fontSize: 22,
            fontWeight: FontWeight.w800,
            color: DuoPalette.neutral700,
            letterSpacing: -0.5,
          ),
        ),
      ),
      body: Consumer<ContentProvider>(
        builder: (context, cp, _) {
          if (_cid == null) {
            return const Center(child: Text('No active course'));
          }

          if (cp.loadingVocab && cp.vocabFor(_cid!).isEmpty) {
            return const Center(
              child: CircularProgressIndicator(color: DuoPalette.green),
            );
          }

          final all = cp.vocabFor(_cid!);
          final items = _query.isEmpty
              ? all
              : all
                  .where((v) =>
                      v.word.toLowerCase().contains(_query.toLowerCase()) ||
                      v.translation
                          .toLowerCase()
                          .contains(_query.toLowerCase()))
                  .toList();

          return Column(
            children: [
              // Search
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 8, 16, 8),
                child: TextField(
                  onChanged: (v) => setState(() => _query = v),
                  decoration: InputDecoration(
                    hintText: 'Search words...',
                    hintStyle: const TextStyle(color: DuoPalette.neutral400),
                    prefixIcon: const Icon(Icons.search_rounded,
                        color: DuoPalette.neutral400),
                    filled: true,
                    fillColor: const Color(0xFFF7F7F7),
                    contentPadding: const EdgeInsets.symmetric(vertical: 14),
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(14),
                      borderSide: BorderSide.none,
                    ),
                  ),
                ),
              ),

              // List
              Expanded(
                child: items.isEmpty
                    ? const Center(
                        child: Text(
                          'No vocabulary yet',
                          style: TextStyle(color: DuoPalette.neutral500),
                        ),
                      )
                    : ListView.separated(
                        padding: const EdgeInsets.all(16),
                        itemCount: items.length,
                        separatorBuilder: (_, __) => const SizedBox(height: 10),
                        itemBuilder: (context, i) {
                          return _VocabTile(
                            item: items[i],
                            onPlay: () => _play(items[i].audioUrl),
                          );
                        },
                      ),
              ),
            ],
          );
        },
      ),
    );
  }
}

class _VocabTile extends StatelessWidget {
  const _VocabTile({required this.item, required this.onPlay});
  final VocabularyItem item;
  final VoidCallback onPlay;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(14),
        border: Border(
          top: BorderSide(color: DuoPalette.slate200, width: 2),
          left: BorderSide(color: DuoPalette.slate200, width: 2),
          right: BorderSide(color: DuoPalette.slate200, width: 2),
          bottom: BorderSide(color: DuoPalette.slate200, width: 4),
        ),
      ),
      child: Row(
        children: [
          if (item.imageUrl != null)
            Padding(
              padding: const EdgeInsets.only(right: 12),
              child: DuoImage(
                src: item.imageUrl,
                width: 56,
                height: 56,
                radius: BorderRadius.circular(10),
              ),
            ),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  item.word,
                  style: const TextStyle(
                    fontSize: 17,
                    fontWeight: FontWeight.w800,
                    letterSpacing: -0.3,
                    color: DuoPalette.neutral700,
                  ),
                ),
                if (item.pronunciation != null)
                  Text(
                    item.pronunciation!,
                    style: const TextStyle(
                      fontSize: 12,
                      fontStyle: FontStyle.italic,
                      color: DuoPalette.neutral500,
                    ),
                  ),
                const SizedBox(height: 4),
                Text(
                  item.translation,
                  style: const TextStyle(
                    fontSize: 14,
                    color: DuoPalette.neutral600,
                  ),
                ),
                if (item.exampleSentence != null) ...[
                  const SizedBox(height: 6),
                  Text(
                    '"${item.exampleSentence}"',
                    style: const TextStyle(
                      fontSize: 12,
                      fontStyle: FontStyle.italic,
                      color: DuoPalette.neutral400,
                    ),
                  ),
                ],
              ],
            ),
          ),
          if (item.audioUrl != null)
            IconButton(
              onPressed: onPlay,
              icon: const Icon(Icons.volume_up_rounded,
                  color: DuoPalette.skyText),
            ),
        ],
      ),
    );
  }
}
