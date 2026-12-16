import 'package:material_ui/material_ui.dart';

import '../audio/audio_service.dart';

/// Plays MIDI notes and shows a snackbar if audio fails.
Future<void> playMidi(BuildContext context, List<int> midi, {double strumMs = 35}) async {
  try {
    await AudioService.instance.playNotes(midi, strumMs: strumMs);
  } catch (e) {
    if (!context.mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('Audio error: $e')));
  }
}
