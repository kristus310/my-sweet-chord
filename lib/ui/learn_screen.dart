import 'package:material_ui/material_ui.dart';

import '../learn/explain.dart';
import '../learn/lessons.dart';
import '../learn/quiz.dart';
import '../theory/chord.dart';
import '../theory/note.dart';
import '../theory/voicing.dart';
import 'audio_helpers.dart';
import 'library_screen.dart';
import 'widgets/piano_view.dart';

/// Lessons, chord explainer, quizzes and ear training.
class LearnScreen extends StatelessWidget {
  const LearnScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return DefaultTabController(
      length: 4,
      child: Scaffold(
        appBar: AppBar(
          title: const Text('Learn'),
          bottom: const TabBar(
            isScrollable: true,
            tabs: [
              Tab(text: 'Lessons'),
              Tab(text: 'Chord explainer'),
              Tab(text: 'Quiz'),
              Tab(text: 'Ear training'),
            ],
          ),
        ),
        body: const TabBarView(children: [
          _LessonsTab(),
          _ExplainerTab(),
          QuizTab(ear: false),
          QuizTab(ear: true),
        ]),
      ),
    );
  }
}

class _LessonsTab extends StatelessWidget {
  const _LessonsTab();

  @override
  Widget build(BuildContext context) {
    final tt = Theme.of(context).textTheme;
    return ListView(
      padding: const EdgeInsets.all(12),
      children: [
        for (final l in lessons)
          Card(
            child: ExpansionTile(
              title: Text(l.title),
              subtitle: Text(l.summary),
              childrenPadding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
              expandedCrossAxisAlignment: CrossAxisAlignment.start,
              children: [
                for (final p in l.paragraphs)
                  Padding(
                    padding: const EdgeInsets.only(bottom: 10),
                    child: Text(p, style: tt.bodyLarge),
                  ),
              ],
            ),
          ),
      ],
    );
  }
}

class _ExplainerTab extends StatefulWidget {
  const _ExplainerTab();

  @override
  State<_ExplainerTab> createState() => _ExplainerTabState();
}

class _ExplainerTabState extends State<_ExplainerTab> {
  int _root = 0;
  ChordQuality _q = chordQualities[1]; // minor

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final tt = Theme.of(context).textTheme;
    final ex = explainChord(_root, _q);

    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        Wrap(spacing: 8, runSpacing: 4, children: [
          for (var i = 0; i < 12; i++)
            ChoiceChip(
              label: Text(rootLabels[i]),
              selected: _root == i,
              onSelected: (_) => setState(() => _root = i),
            ),
        ]),
        const SizedBox(height: 8),
        DropdownButton<ChordQuality>(
          isExpanded: true,
          value: _q,
          items: [
            for (final q in chordQualities)
              DropdownMenuItem(value: q, child: Text('${q.symbol.isEmpty ? 'maj' : q.symbol}  -  ${q.name}')),
          ],
          onChanged: (q) => setState(() => _q = q!),
        ),
        const SizedBox(height: 12),
        Row(children: [
          Expanded(child: Text('${ex.match.rootName}${_q.symbol}', style: tt.displaySmall)),
          IconButton.filledTonal(
            icon: const Icon(Icons.volume_up),
            tooltip: 'Play',
            onPressed: () => playMidi(context, rootPositionMidi(_root, _q.intervals)),
          ),
          IconButton.filledTonal(
            icon: const Icon(Icons.library_music),
            tooltip: 'See voicings',
            onPressed: () => Navigator.of(context).push(MaterialPageRoute(
              builder: (_) => LibraryScreen(initialRoot: _root, initialQuality: _q),
            )),
          ),
        ]),
        Text(_q.name, style: tt.titleMedium?.copyWith(color: cs.onSurfaceVariant)),
        const SizedBox(height: 12),
        SingleChildScrollView(
          scrollDirection: Axis.horizontal,
          child: PianoView(
            labels: {for (final t in ex.match.tones) t.pc: t.note},
            rootPc: _root,
            height: 110,
            onKey: (m) => playMidi(context, [m], strumMs: 0),
          ),
        ),
        const SizedBox(height: 16),
        Card(
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text('Recipe: ${ex.formula}', style: tt.titleMedium),
              const SizedBox(height: 8),
              Table(
                columnWidths: const {0: FixedColumnWidth(56), 1: FixedColumnWidth(56), 2: FlexColumnWidth()},
                children: [
                  for (final t in ex.tones)
                    TableRow(children: [
                      Padding(
                        padding: const EdgeInsets.symmetric(vertical: 4),
                        child: Text(t.note, style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 16)),
                      ),
                      Padding(padding: const EdgeInsets.symmetric(vertical: 4), child: Text(t.degree)),
                      Padding(
                        padding: const EdgeInsets.symmetric(vertical: 4),
                        child: Text('${t.intervalName} (${t.semitones} semitones)'),
                      ),
                    ]),
                ],
              ),
            ]),
          ),
        ),
        const SizedBox(height: 8),
        Card(
          child: ListTile(
            leading: const Icon(Icons.label_outline),
            title: const Text('Why this name?'),
            subtitle: Text(ex.why),
          ),
        ),
        if (ex.character.isNotEmpty)
          Card(
            child: ListTile(
              leading: const Icon(Icons.hearing),
              title: const Text('How it sounds'),
              subtitle: Text(ex.character),
            ),
          ),
      ],
    );
  }
}

/// Multiple-choice quiz. With [ear] = true the question is a sound to identify.
class QuizTab extends StatefulWidget {
  final bool ear;
  const QuizTab({super.key, required this.ear});

  @override
  State<QuizTab> createState() => _QuizTabState();
}

class _QuizTabState extends State<QuizTab> with AutomaticKeepAliveClientMixin {
  final QuizGenerator _gen = QuizGenerator();
  late QuizQuestion _q = _gen.next(ear: widget.ear, level: _level);
  int? _picked;
  int _right = 0;
  int _total = 0;
  int _streak = 0;
  int _level = 0;

  @override
  bool get wantKeepAlive => true;

  void _next({bool autoplay = true}) {
    setState(() {
      _q = _gen.next(ear: widget.ear, level: _level);
      _picked = null;
    });
    if (autoplay && _q.isAudio) _play();
  }

  Future<void> _play() async {
    final q = _q;
    if (q.chord != null) {
      await playMidi(context, q.chord!);
    } else if (q.sequence != null) {
      for (final n in q.sequence!) {
        if (!mounted) return;
        await playMidi(context, [n], strumMs: 0);
        await Future.delayed(const Duration(milliseconds: 700));
      }
    }
  }

  void _pick(int i) {
    if (_picked != null) return;
    setState(() {
      _picked = i;
      _total++;
      if (i == _q.answer) {
        _right++;
        _streak++;
      } else {
        _streak = 0;
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    super.build(context);
    final cs = Theme.of(context).colorScheme;
    final tt = Theme.of(context).textTheme;
    final answered = _picked != null;

    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        Row(children: [
          Text('Score: $_right / $_total', style: tt.titleMedium),
          const SizedBox(width: 16),
          Text('Streak: $_streak', style: tt.titleMedium),
        ]),
        if (widget.ear) ...[
          const SizedBox(height: 8),
          SegmentedButton<int>(
            segments: const [
              ButtonSegment(value: 0, label: Text('Easy')),
              ButtonSegment(value: 1, label: Text('Medium')),
              ButtonSegment(value: 2, label: Text('Hard')),
            ],
            selected: {_level},
            onSelectionChanged: (s) {
              _level = s.first;
              _next(autoplay: false);
            },
          ),
        ],
        const SizedBox(height: 16),
        Card(
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text(_q.prompt, style: tt.titleLarge),
              if (_q.isAudio) ...[
                const SizedBox(height: 12),
                FilledButton.icon(
                  icon: const Icon(Icons.volume_up),
                  label: const Text('Play sound'),
                  onPressed: _play,
                ),
              ],
            ]),
          ),
        ),
        const SizedBox(height: 8),
        for (var i = 0; i < _q.options.length; i++)
          Padding(
            padding: const EdgeInsets.symmetric(vertical: 4),
            child: OutlinedButton(
              style: OutlinedButton.styleFrom(
                alignment: Alignment.centerLeft,
                padding: const EdgeInsets.all(16),
                backgroundColor: !answered
                    ? null
                    : i == _q.answer
                        ? cs.primaryContainer
                        : i == _picked
                            ? cs.errorContainer
                            : null,
              ),
              onPressed: answered ? null : () => _pick(i),
              child: Row(children: [
                Expanded(child: Text(_q.options[i], style: const TextStyle(fontSize: 16))),
                if (answered && i == _q.answer) const Icon(Icons.check),
                if (answered && i == _picked && i != _q.answer) const Icon(Icons.close),
              ]),
            ),
          ),
        if (answered) ...[
          const SizedBox(height: 8),
          Card(
            color: _picked == _q.answer ? cs.primaryContainer : cs.errorContainer,
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Text(_picked == _q.answer ? 'Correct!' : 'Not quite. The answer is ${_q.correct}.', style: tt.titleMedium),
                const SizedBox(height: 4),
                Text(_q.explanation),
                if (_q.isAudio) ...[
                  const SizedBox(height: 8),
                  TextButton.icon(icon: const Icon(Icons.replay), label: const Text('Hear it again'), onPressed: _play),
                ],
              ]),
            ),
          ),
          const SizedBox(height: 8),
          FilledButton(onPressed: _next, child: const Text('Next question')),
        ],
      ],
    );
  }
}
