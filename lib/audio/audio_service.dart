import 'dart:collection';

import 'package:flutter_soloud/flutter_soloud.dart';

import 'synth.dart';

/// Plays synthesized guitar tones through flutter_soloud. Rendered sounds are
/// cached so repeated chords (song playback) start instantly.
class AudioService {
  AudioService._();
  static final AudioService instance = AudioService._();

  static const int _maxCache = 80;

  bool _ready = false;
  int _counter = 0;
  final LinkedHashMap<String, AudioSource> _cache = LinkedHashMap();
  final Map<String, AudioSource> _clicks = {};

  Future<void> init() async {
    if (_ready) return;
    await SoLoud.instance.init();
    _ready = true;
  }

  Future<AudioSource> _source(List<int> midi, double strumMs, double seconds) async {
    final key = '${midi.join(',')}|$strumMs|$seconds';
    final hit = _cache[key];
    if (hit != null) return hit;
    final src = await SoLoud.instance.loadMem(
      'chord_${_counter++}.wav',
      renderWav(midi, strumMs: strumMs, seconds: seconds),
    );
    _cache[key] = src;
    if (_cache.length > _maxCache) {
      final oldest = _cache.keys.first;
      final old = _cache.remove(oldest);
      if (old != null) await SoLoud.instance.disposeSource(old);
    }
    return src;
  }

  /// Renders a sound ahead of time so playing it later has no delay.
  Future<void> preload(List<int> midiNotes, {double strumMs = 35, double seconds = 2.5}) async {
    if (midiNotes.isEmpty) return;
    await init();
    await _source(midiNotes, strumMs, seconds);
  }

  /// Plays MIDI notes as a strum (strumMs = 0 plays them together).
  Future<void> playNotes(List<int> midiNotes, {double strumMs = 35, double seconds = 2.5}) async {
    if (midiNotes.isEmpty) return;
    await init();
    final src = await _source(midiNotes, strumMs, seconds);
    SoLoud.instance.play(src);
  }

  Future<AudioSource> _click(bool accent) async {
    final key = accent ? 'accent' : 'normal';
    final hit = _clicks[key];
    if (hit != null) return hit;
    final src = await SoLoud.instance.loadMem(
      'click_$key.wav',
      renderClickWav(freq: accent ? 1600 : 1000),
    );
    _clicks[key] = src;
    return src;
  }

  Future<void> preloadClicks() async {
    await init();
    await _click(true);
    await _click(false);
  }

  Future<void> click({bool accent = false}) async {
    await init();
    SoLoud.instance.play(await _click(accent));
  }
}
