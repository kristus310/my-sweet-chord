import 'package:material_ui/material_ui.dart';
import 'theme/app_theme.dart';
import 'ui/home_shell.dart';

void main() => runApp(const MySweetChordApp());

class MySweetChordApp extends StatelessWidget {
  const MySweetChordApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'My Sweet Chord',
      debugShowCheckedModeBanner: false,
      theme: AppTheme.light,
      darkTheme: AppTheme.dark,
      themeMode: ThemeMode.dark,
      home: const HomeShell(),
    );
  }
}
