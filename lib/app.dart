import 'package:material_ui/material_ui.dart';
import 'screens/home_screen.dart';

class TotemApp extends StatelessWidget {
  const TotemApp({super.key, this.configurationMissing = false});
  final bool configurationMissing;

  @override
  Widget build(BuildContext context) => MaterialApp(
    title: 'TOTEM',
    debugShowCheckedModeBanner: false,
    theme: ThemeData(
      brightness: Brightness.dark,
      scaffoldBackgroundColor: const Color(0xFF10131C),
      colorScheme: const ColorScheme.dark(
        primary: Color(0xFFB8F34A),
        secondary: Color(0xFF8C7CFF),
        surface: Color(0xFF1A2030),
      ),
      useMaterial3: true,
    ),
    home: configurationMissing ? const Scaffold(
      body: Center(child: Padding(
        padding: EdgeInsets.all(24),
        child: Text('Configura SUPABASE_URL y SUPABASE_ANON_KEY con --dart-define. Consulta README.md.'),
      )),
    ) : const HomeScreen(),
  );
}
