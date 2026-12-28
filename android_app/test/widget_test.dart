import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:bucktjra_app/main.dart';

void main() {
  testWidgets('renders BUCKTJRA storefront and author credit', (tester) async {
    await tester.pumpWidget(const ProviderScope(child: BucktjraApp()));

    expect(find.text('BUCKTJRA'), findsOneWidget);
    expect(
      find.text('Desenvolvido por Jefferson Rhuan de Andrade'),
      findsOneWidget,
    );
  });
}
