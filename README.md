# My Sweet Chord

A guitar chord and music theory app for writing songs. Made with Flutter, runs on Linux and Android.

I'm learning music theory and wanted one place to work out strange chords, find ways to play them, see what key a progression is in, and write songs without switching between five different tools.

## What's in it

### Identify
- Tap frets on a six string fretboard (12, 15, 19 or 24 frets, X for muted, O for open) and get the chord name
- Results are ranked, and the bass note counts, so C6 and Am7/C are told apart
- Knows 54 chord types, slash chords, chords over a bass note that isn't in the chord (C/D), jazz voicings without the root, and chords with no 5th
- 8 tunings (standard, drop D, half step down, DADGAD, open G, open D and more) and a capo
- Shows a chord diagram of what you entered, plays it, and can copy the chord name or build a list of chords to paste elsewhere

### Library
- Pick a root and a chord type and see every playable voicing as a chord diagram, with barres and finger count
- Filters for number of strings, fret stretch, root in the bass, open strings and muted gaps (for jazz shapes)
- Works with the tunings and capo, shows the notes on a piano, tap a voicing to hear it

### Theory
- Key explorer: notes, triads and seventh chords with roman numerals for 12 scales
- Circle of fifths: tap a key to see its chords, plus borrowed chords and secondary dominants with a short explanation of each
- Scales: any scale or mode drawn on the fretboard or a piano, as note names or degrees
- CAGED: the five shapes for any major chord, on the neck and as diagrams
- Key finder: type a chord progression and get the most likely keys, with roman numerals, chords outside the key marked, and optionally modes

### Song
- Sections (verse, chorus, bridge and so on) with chords, lyrics and repeats
- Tempo, 2/4 to 7/4, loop, metronome, and playback using real guitar voicings
- Quick add for the chords in the key, and suggestions for what could come next, with a reason for each
- Key changes per section, with ideas for where to go and the pivot chords the two keys share
- Chords outside the key are highlighted but you can use any chord
- Transpose the whole song or one section, and a capo helper that finds easy shapes
- Move, duplicate, insert, copy and paste chords, add chords by typing or pasting text ("Am F C G"), undo and redo
- Saves automatically
- Export to PDF (with chord diagrams), MIDI, ChordPro, plain text or JSON

### Learn
- 9 short lessons, from notes and intervals up to borrowed chords and capos
- Chord explainer: every note of a chord, what interval it is, and why the chord has that name
- Quizzes and ear training (chord quality and intervals) with three levels

## Things to know
- All sounds are synthesized in the app, there are no recordings
- Playback and CAGED use standard tuning
- Time signatures are limited to 2/4 through 7/4
- Songs can be exported but not imported
- The PDF only handles Latin letters unless you add a font (see below)

## Building

Tested with Flutter 3.50.3 on Fedora 45 (KDE) and on a Pixel 9a.

Linux needs the usual Flutter desktop tools plus the ALSA headers for the audio library.

Fedora:

    sudo dnf install clang cmake ninja-build gtk3-devel alsa-lib-devel

Debian:

    sudo apt install clang cmake ninja-build pkg-config libgtk-3-dev libasound2-dev liblzma-dev

Then:

    flutter pub get
    flutter run -d linux

To install it for your user with a launcher and icon:

    tool/apply_identity.sh
    tool/install_linux.sh

`tool/uninstall_linux.sh` removes it again. Your songs are not touched.

On Fedora the audio library can fail to build because of the ccache shims in `/usr/lib64/ccache`. The install scripts take them out of PATH. For other commands do the same:

    PATH=$(echo "$PATH" | tr ':' '\n' | grep -v ccache | paste -sd:) flutter run -d linux

Android:

    tool/apply_android_identity.sh
    flutter run --release -d <device id>

Release builds are signed with the debug key, which is fine for installing on your own phone.

Tests:

    flutter test

## Where things are saved
- Songs: `~/Documents/my_sweet_chord/songs` (one JSON file per song)
- Exports: `~/Documents/my_sweet_chord/exports`
- On Android the files are in the app's private folder, and exporting opens the share sheet

## PDF font
To get accents and Cyrillic in PDFs, put a Unicode font in `assets/fonts/` as `pdf_font.ttf` and `pdf_font_bold.ttf` (DejaVu Sans works) and add `assets/fonts/` to the assets in `pubspec.yaml`.

## Code layout
- `lib/theory` chord, scale, key, voicing and CAGED logic, plain Dart with tests
- `lib/song` the song model, playback, saving, MIDI and PDF export
- `lib/learn` lessons and quiz questions
- `lib/audio` the guitar sound synthesizer
- `lib/ui` screens and widgets
- `tool` install scripts
- `test` tests for everything except the screens

Built with Flutter. Audio is played with flutter_soloud, theming uses flex_color_scheme.
