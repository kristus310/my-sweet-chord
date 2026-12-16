import 'dart:math';
import 'dart:typed_data';

double midiToFreq(int midi) => 440.0 * pow(2.0, (midi - 69) / 12).toDouble();

/// Karplus-Strong plucked string: a noise burst circulating in a delay line
/// with a tiny low-pass filter, which sounds convincingly like a guitar string.
Float64List _pluck(double freq, int samples, int sampleRate, int seed) {
  final n = max(2, (sampleRate / freq).round());
  final rnd = Random(seed);
  final buf = List<double>.generate(n, (_) => rnd.nextDouble() * 2 - 1);
  for (var i = 1; i < n; i++) {
    buf[i] = (buf[i] + buf[i - 1]) / 2; // soften the initial pick
  }
  final out = Float64List(samples);
  var idx = 0;
  for (var i = 0; i < samples; i++) {
    final cur = buf[idx];
    final next = buf[(idx + 1) % n];
    out[i] = cur;
    buf[idx] = 0.4985 * (cur + next);
    idx = (idx + 1) % n;
  }
  return out;
}

/// Encodes samples in -1..1 as a 16-bit mono WAV file.
Uint8List _encodeWav(Float64List samples, int sampleRate) {
  final total = samples.length;
  final data = ByteData(44 + total * 2);
  void str(int off, String s) {
    for (var i = 0; i < s.length; i++) {
      data.setUint8(off + i, s.codeUnitAt(i));
    }
  }

  str(0, 'RIFF');
  data.setUint32(4, 36 + total * 2, Endian.little);
  str(8, 'WAVE');
  str(12, 'fmt ');
  data.setUint32(16, 16, Endian.little);
  data.setUint16(20, 1, Endian.little); // PCM
  data.setUint16(22, 1, Endian.little); // mono
  data.setUint32(24, sampleRate, Endian.little);
  data.setUint32(28, sampleRate * 2, Endian.little);
  data.setUint16(32, 2, Endian.little);
  data.setUint16(34, 16, Endian.little);
  str(36, 'data');
  data.setUint32(40, total * 2, Endian.little);
  for (var i = 0; i < total; i++) {
    data.setInt16(44 + i * 2, (samples[i] * 32767).round().clamp(-32768, 32767).toInt(), Endian.little);
  }
  return data.buffer.asUint8List();
}

/// Renders notes (MIDI numbers, low to high) as a strummed chord and returns
/// a WAV file. Use strumMs = 0 for all notes at once.
Uint8List renderWav(
  List<int> midiNotes, {
  double strumMs = 35,
  double seconds = 2.5,
  int sampleRate = 44100,
}) {
  final strumSamples = (strumMs * sampleRate / 1000).round();
  final noteSamples = (seconds * sampleRate).round();
  final total = noteSamples + strumSamples * max<int>(0, midiNotes.length - 1);
  final mix = Float64List(total);
  for (var k = 0; k < midiNotes.length; k++) {
    final start = k * strumSamples;
    final note = _pluck(midiToFreq(midiNotes[k]), noteSamples, sampleRate, 1000 + k);
    for (var i = 0; i < noteSamples; i++) {
      mix[start + i] += note[i];
    }
  }
  var peak = 0.0;
  for (final v in mix) {
    if (v.abs() > peak) peak = v.abs();
  }
  final gain = peak > 0 ? 0.85 / peak : 1.0;
  for (var i = 0; i < total; i++) {
    mix[i] *= gain;
  }
  final fade = (0.08 * sampleRate).round();
  for (var i = 0; i < fade && i < total; i++) {
    mix[total - 1 - i] *= i / fade;
  }
  return _encodeWav(mix, sampleRate);
}

/// A short percussive click for the metronome.
Uint8List renderClickWav({double freq = 1000, double ms = 45, int sampleRate = 44100}) {
  final n = (ms * sampleRate / 1000).round();
  final s = Float64List(n);
  for (var i = 0; i < n; i++) {
    final t = i / sampleRate;
    s[i] = 0.45 * sin(2 * pi * freq * t) * exp(-t * 90);
  }
  return _encodeWav(s, sampleRate);
}
