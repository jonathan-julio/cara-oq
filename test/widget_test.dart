import 'package:cara_oq/main.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  SharedPreferences.setMockInitialValues(<String, Object>{});

  testWidgets('opens the home and navigates to a song details page', (
    WidgetTester tester,
  ) async {
    await tester.pumpWidget(const CaraOqApp());

    expect(find.text('Que bom ter você por aqui.'), findsOneWidget);
    expect(find.text('Sua biblioteca de músicas'), findsOneWidget);
    expect(find.text('Ainda sem progresso'), findsOneWidget);

    for (final String label in [
      'Início',
      'Amigos',
      'Desafios',
      'Eventos',
      'Perfil',
    ]) {
      expect(find.text(label), findsOneWidget);
    }

    await tester.tap(find.text('Abrir biblioteca'));
    await tester.pumpAndSettle();

    expect(find.text('Biblioteca'), findsOneWidget);
    expect(find.text('Babydoll'), findsOneWidget);

    await tester.tap(find.text('Babydoll'));
    await tester.pumpAndSettle();

    expect(find.text('Detalhes da música'), findsOneWidget);
    expect(find.text('Dominic Fike'), findsOneWidget);
    expect(find.text('22 frases disponíveis'), findsOneWidget);
  });
}
