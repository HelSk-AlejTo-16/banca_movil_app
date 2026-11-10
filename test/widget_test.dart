import 'package:flutter_test/flutter_test.dart';
import 'package:banca_movil_app/main.dart';

void main() {
  testWidgets('Carga inicial de BancaApp muestra pantalla de login', (WidgetTester tester) async {
    await tester.pumpWidget(const BancaApp());
    expect(find.text('Banca Digital'), findsWidgets);
  });
}
