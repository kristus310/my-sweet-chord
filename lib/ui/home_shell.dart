import 'package:material_ui/material_ui.dart';

import 'identifier_screen.dart';
import 'learn_screen.dart';
import 'library_screen.dart';
import 'song_screen.dart';
import 'theory_screen.dart';

/// Navigation between the main screens: a side rail on wide windows
/// (desktop) and a bottom bar on narrow ones (phone).
class HomeShell extends StatefulWidget {
  const HomeShell({super.key});

  @override
  State<HomeShell> createState() => _HomeShellState();
}

class _HomeShellState extends State<HomeShell> {
  int _index = 0;

  static const _screens = [
    SongScreen(),
    IdentifierScreen(),
    LibraryScreen(),
    TheoryScreen(),
    LearnScreen(),
  ];
  static const _labels = ['Song', 'Identify', 'Library', 'Theory', 'Learn'];
  static const _icons = [Icons.edit_note, Icons.grid_on, Icons.library_music, Icons.vpn_key, Icons.school];

  @override
  Widget build(BuildContext context) {
    final body = IndexedStack(index: _index, children: _screens);
    final wide = MediaQuery.sizeOf(context).width >= 720;

    if (wide) {
      return Scaffold(
        body: Row(children: [
          NavigationRail(
            selectedIndex: _index,
            labelType: NavigationRailLabelType.all,
            onDestinationSelected: (i) => setState(() => _index = i),
            destinations: [
              for (var i = 0; i < _labels.length; i++)
                NavigationRailDestination(icon: Icon(_icons[i]), label: Text(_labels[i])),
            ],
          ),
          const VerticalDivider(width: 1),
          Expanded(child: body),
        ]),
      );
    }
    return Scaffold(
      body: body,
      bottomNavigationBar: NavigationBar(
        selectedIndex: _index,
        onDestinationSelected: (i) => setState(() => _index = i),
        destinations: [
          for (var i = 0; i < _labels.length; i++)
            NavigationDestination(icon: Icon(_icons[i]), label: _labels[i]),
        ],
      ),
    );
  }
}
