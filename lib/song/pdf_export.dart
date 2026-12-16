import 'dart:typed_data';

import 'package:flutter/services.dart' show rootBundle;
import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;

import '../theory/note.dart';
import '../theory/voicing.dart';
import 'song.dart';

/// The built-in PDF fonts only cover Latin-1, so anything else becomes "?".
String _clean(String s) {
  final out = StringBuffer();
  for (final r in s.runes) {
    if (r == 9) {
      out.write('    ');
    } else if (r == 10 || (r >= 32 && r < 127) || (r >= 160 && r <= 255)) {
      out.writeCharCode(r);
    } else {
      out.write('?');
    }
  }
  return out.toString();
}

/// Keeps all text (for use with a Unicode font); only drops control characters.
String _keepText(String s) {
  final out = StringBuffer();
  for (final r in s.runes) {
    if (r == 9) {
      out.write('    ');
    } else if (r == 10 || r >= 32) {
      out.writeCharCode(r);
    }
  }
  return out.toString();
}

/// Loads assets/fonts/pdf_font.ttf (and the bold one) if they are bundled.
/// Returns null if not, and the PDF then uses the built-in Latin-1 fonts.
Future<pw.ThemeData?> _loadTheme() async {
  try {
    final base = pw.Font.ttf(await rootBundle.load('assets/fonts/pdf_font.ttf'));
    final bold = pw.Font.ttf(await rootBundle.load('assets/fonts/pdf_font_bold.ttf'));
    return pw.ThemeData.withFont(base: base, bold: bold);
  } catch (_) {
    return null;
  }
}

/// One chord box: its name, the fingering and the barre.
class _Shape {
  final String label;
  final String sub;
  final List<int?>? frets;
  final int base;
  final int? barreFret;
  final int barreFrom;
  final int barreTo;
  const _Shape(this.label, this.sub, this.frets, this.base, this.barreFret, this.barreFrom, this.barreTo);

  String get fretText => frets == null ? '-' : frets!.map((f) => f ?? 'x').join(' ');
}

/// Draws a chord box (low string on the left, X = muted, O = open).
void _paintDiagram(PdfGraphics g, PdfPoint size, _Shape s) {
  final frets = s.frets;
  if (frets == null) return;
  const left = 8.0, right = 8.0, top = 14.0, bottom = 3.0;
  final n = frets.length;
  final w = size.x - left - right;
  final h = size.y - top - bottom;
  final dx = w / (n - 1);
  final dy = h / 5;
  double sx(int i) => left + i * dx;
  double ry(double r) => size.y - top - r * dy;

  g.setStrokeColor(PdfColors.black);
  g.setLineWidth(0.5);
  for (var i = 0; i < n; i++) {
    g.drawLine(sx(i), ry(0), sx(i), ry(5));
  }
  for (var r = 1; r <= 5; r++) {
    g.drawLine(sx(0), ry(r.toDouble()), sx(n - 1), ry(r.toDouble()));
  }
  if (s.base != 1) g.drawLine(sx(0), ry(0), sx(n - 1), ry(0));
  g.strokePath();
  if (s.base == 1) {
    g.setLineWidth(2.2); // the nut
    g.drawLine(sx(0), ry(0), sx(n - 1), ry(0));
    g.strokePath();
    g.setLineWidth(0.5);
  }

  g.setFillColor(PdfColors.black);
  if (s.barreFret != null) {
    final row = s.barreFret! - s.base;
    if (row >= 0 && row < 5) {
      final y = ry(row + 0.5);
      g.drawRRect(sx(s.barreFrom) - 3.2, y - 3.2, sx(s.barreTo) - sx(s.barreFrom) + 6.4, 6.4, 3.2, 3.2);
      g.fillPath();
    }
  }
  for (var i = 0; i < n; i++) {
    final f = frets[i];
    final x = sx(i);
    if (f == null) {
      g.drawLine(x - 2.5, ry(0) + 4, x + 2.5, ry(0) + 9);
      g.drawLine(x + 2.5, ry(0) + 4, x - 2.5, ry(0) + 9);
      g.strokePath();
    } else if (f == 0) {
      g.drawEllipse(x, ry(0) + 6.5, 2.6, 2.6);
      g.strokePath();
    } else {
      final row = f - s.base;
      if (row >= 0 && row < 5) {
        g.drawEllipse(x, ry(row + 0.5), 3.2, 3.2);
        g.fillPath();
      }
    }
  }
}

/// A printable chord sheet: title, key and tempo, a box diagram for every
/// chord used (with the fret numbers under it), then every section with its
/// chords and lyrics.
Future<Uint8List> songToPdf(Song song) async {
  final theme = await _loadTheme();
  String clean(String s) => theme == null ? _clean(s) : _keepText(s);
  final doc = pw.Document(title: clean(song.title));
  final bold = pw.TextStyle(fontWeight: pw.FontWeight.bold);
  final mono = pw.TextStyle(font: pw.Font.courier(), fontSize: 8);
  final key = song.key;

  // Guitar shape for each distinct chord. With a capo these are the shapes
  // played below the capo; the sounding chord is noted underneath.
  final shapes = <String, _Shape>{};
  for (final s in song.sections) {
    final sk = song.keyFor(s);
    for (final c in s.chords) {
      final sounding = clean(c.nameIn(sk));
      if (shapes.containsKey(sounding)) continue;
      final q = c.quality;
      final shapeRoot = pc(c.root - song.capo);
      final label = song.capo > 0 ? clean('${tonicName(shapeRoot, minor: q.isMinorish)}${q.symbol}') : sounding;
      final sub = song.capo > 0 ? 'sounds $sounding' : '';
      final v = generateVoicings(root: shapeRoot, quality: q, minStrings: 4, limit: 1);
      if (v.isEmpty) {
        shapes[sounding] = _Shape(label, sub, null, 1, null, 0, 0);
        continue;
      }
      final fretted = v.first.frets.whereType<int>().where((f) => f > 0).toList();
      var base = 1;
      if (fretted.isNotEmpty && fretted.reduce((a, b) => a > b ? a : b) > 5) {
        base = fretted.reduce((a, b) => a < b ? a : b);
      }
      shapes[sounding] = _Shape(label, sub, v.first.frets, base, v.first.barreFret, v.first.barreFrom, v.first.barreTo);
    }
  }

  pw.Widget shapeCard(_Shape s) => pw.Container(
        width: 84,
        padding: pw.EdgeInsets.all(3),
        child: pw.Column(children: [
          pw.Text(s.label, style: pw.TextStyle(fontSize: 12, fontWeight: pw.FontWeight.bold)),
          if (s.sub.isNotEmpty) pw.Text(s.sub, style: pw.TextStyle(fontSize: 7, color: PdfColors.grey700)),
          pw.SizedBox(height: 2),
          if (s.frets != null)
            pw.CustomPaint(size: PdfPoint(70, 78), painter: (g, size) => _paintDiagram(g, size, s))
          else
            pw.SizedBox(height: 78, child: pw.Center(child: pw.Text('no shape', style: pw.TextStyle(fontSize: 8)))),
          pw.SizedBox(height: 2),
          pw.Text(s.fretText, style: mono),
          if (s.base > 1) pw.Text('fret ${s.base}', style: pw.TextStyle(fontSize: 7)),
        ]),
      );

  final info = '${key.name}   |   ${song.bpm} BPM   |   ${song.beatsPerBar}/4'
      '${song.capo > 0 ? '   |   Capo ${song.capo}' : ''}';

  doc.addPage(pw.MultiPage(
    pageFormat: PdfPageFormat.a4,
    theme: theme,
    margin: pw.EdgeInsets.all(40),
    build: (ctx) => [
      pw.Text(clean(song.title), style: pw.TextStyle(fontSize: 26, fontWeight: pw.FontWeight.bold)),
      pw.SizedBox(height: 4),
      pw.Text(clean(info), style: pw.TextStyle(fontSize: 11, color: PdfColors.grey700)),
      pw.SizedBox(height: 14),
      if (shapes.isNotEmpty) ...[
        pw.Text(
          song.capo > 0
              ? 'Chord shapes (play these with the capo on fret ${song.capo})'
              : 'Chord shapes (low string on the left, x = muted, o = open)',
          style: bold,
        ),
        pw.SizedBox(height: 6),
        pw.Wrap(spacing: 6, runSpacing: 6, children: [for (final s in shapes.values) shapeCard(s)]),
        pw.SizedBox(height: 18),
      ],
      for (final s in song.sections) ...[
        pw.Text(
          clean('${s.name}${s.repeats > 1 ? '  (x${s.repeats})' : ''}'
              '${s.keyTonic != null ? '   - key of ${song.keyFor(s).name}' : ''}'),
          style: pw.TextStyle(fontSize: 14, fontWeight: pw.FontWeight.bold),
        ),
        pw.SizedBox(height: 6),
        pw.Wrap(spacing: 8, runSpacing: 8, children: [
          for (final c in s.chords)
            pw.Container(
              padding: pw.EdgeInsets.symmetric(horizontal: 10, vertical: 6),
              decoration: pw.BoxDecoration(
                border: pw.Border.all(width: 0.8),
                borderRadius: pw.BorderRadius.circular(5),
              ),
              child: pw.Text(clean(c.nameIn(song.keyFor(s))), style: pw.TextStyle(fontSize: 15, fontWeight: pw.FontWeight.bold)),
            ),
        ]),
        if (s.lyrics.trim().isNotEmpty) ...[
          pw.SizedBox(height: 8),
          pw.Text(clean(s.lyrics.trimRight()), style: pw.TextStyle(fontSize: 11)),
        ],
        pw.SizedBox(height: 16),
      ],
    ],
  ));
  return doc.save();
}
