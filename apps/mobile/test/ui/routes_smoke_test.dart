import 'package:flutter_test/flutter_test.dart';
import 'package:onda_pilot/app/screen_tour.dart';

import 'helpers.dart';

/// Pumps every route of the wired app (real AppServices over in-memory
/// fakes) at 390×844 with iPhone 16e insets, at 100 % and 130 % text. Any
/// RenderFlex overflow or exception fails the test.
void main() {
  setUpAll(loadAppFonts);

  for (final scale in [1.0, 1.3]) {
    group('text ${(scale * 100).round()}%', () {
      for (final route in tourRoutes) {
        testWidgets('route $route renders without overflow', (tester) async {
          setPhone(tester, textScale: scale);
          final services = await pumpRoute(tester, route);
          expect(tester.takeException(), isNull);
          await tearDownApp(tester, services);
        });
      }
    });
  }
}
