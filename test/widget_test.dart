import 'package:flutter_test/flutter_test.dart';
import 'package:totem_mobile/app.dart';

void main() {
  testWidgets('shows setup guidance when Supabase configuration is missing',
      (tester) async {
    await tester.pumpWidget(const TotemApp(configurationMissing: true));

    expect(
      find.textContaining('Configura SUPABASE_URL y SUPABASE_ANON_KEY'),
      findsOneWidget,
    );
  });
}
