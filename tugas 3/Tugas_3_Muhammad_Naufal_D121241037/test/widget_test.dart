import 'package:cuaca_kita/main.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  testWidgets('CuacaKita renders app title and popular cities', (tester) async {
    await tester.pumpWidget(const CuacaKitaApp());

    expect(find.text('CuacaKita'), findsOneWidget);
    expect(find.text('Makassar'), findsOneWidget);
    expect(find.text('Jakarta'), findsOneWidget);
  });
}
