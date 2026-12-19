import 'package:flutter_test/flutter_test.dart';
import 'package:my_sweet_chord/theory/chord.dart';
import 'package:my_sweet_chord/theory/chord_text.dart';

void main() {
  test('B F A (no 3rd) gets names, like other chord apps give', () {
    bool has(List<String> names, String start) => names.any((n) => n.startsWith(start));
    final names = identifyChord({11, 5, 9}, bass: 11).map((m) => m.name).toList();
    expect(has(names, 'F(b5)'), true);
    expect(names, contains('Asus2#5/B'));
    expect(has(names, 'B7b5(no3)'), true);
    expect(has(names, 'Fadd#11(no5)'), true);
    // without a bass note (the default "simple names" mode) there is no slash
    expect(identifyChord({11, 5, 9}).map((m) => m.name), contains('F(b5)'));
  });

  test('shell voicings without the 3rd', () {
    expect(identifyChord({0, 7, 10}, bass: 0).map((m) => m.name), contains('C7(no3,no5)'.replaceAll(',no5', '')));
    expect(plainChordName('C7(no3,no5)'), 'C7');
    expect(ChordInput.parse(plainChordName('F(b5)/B')), isNotNull);
  });
}
