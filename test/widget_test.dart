import 'package:flutter_test/flutter_test.dart';
import 'package:sesli_sehir/main.dart';

void main() {
  testWidgets('Uygulama yükleniyor ve başlık görünüyor', (
    WidgetTester tester,
  ) async {
    await tester.pumpWidget(const MyApp(textScaleFactor: 1.0));

    expect(find.text('Isar Test'), findsOneWidget);
    expect(find.text('Veritabanı hazır!'), findsOneWidget);
  });
}
