import 'package:flutter/material.dart';
import 'screens/home_screen.dart';
import 'theme/totem_theme.dart';

class TotemApp extends StatelessWidget {
  const TotemApp({super.key, this.configurationMissing = false});
  final bool configurationMissing;

  @override
  Widget build(BuildContext context) => MaterialApp(
    title: 'TOTEM',
    debugShowCheckedModeBanner: false,
    theme: TotemTheme.dark,
    home: configurationMissing ? const Scaffold(
      body: Center(child: Padding(
        padding: EdgeInsets.all(24),
        child: Text('Configura SUPABASE_URL y SUPABASE_ANON_KEY con --dart-define. Consulta README.md.'),
      )),
    ) : const HomeScreen(),
  );
}
