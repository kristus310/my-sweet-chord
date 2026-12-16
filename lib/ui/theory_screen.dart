import 'package:material_ui/material_ui.dart';

import 'caged_screen.dart';
import 'circle_screen.dart';
import 'key_explorer_screen.dart';
import 'key_finder_screen.dart';
import 'scales_screen.dart';

/// All the theory tools in one place, as tabs.
class TheoryScreen extends StatelessWidget {
  const TheoryScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return DefaultTabController(
      length: 5,
      child: Scaffold(
        appBar: AppBar(
          title: const Text('Theory'),
          bottom: const TabBar(
            isScrollable: true,
            tabs: [
              Tab(text: 'Key explorer'),
              Tab(text: 'Circle of fifths'),
              Tab(text: 'Scales'),
              Tab(text: 'CAGED'),
              Tab(text: 'Key finder'),
            ],
          ),
        ),
        body: const TabBarView(children: [
          KeyExplorerScreen(embedded: true),
          CircleScreen(),
          ScalesScreen(),
          CagedScreen(),
          KeyFinderScreen(embedded: true),
        ]),
      ),
    );
  }
}
