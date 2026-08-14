import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:food_flow/main.dart';

void main() {
  testWidgets('FoodFlow app boots into the home shell', (WidgetTester tester) async {
    // In the offline test sandbox google_fonts cannot fetch its web fonts and
    // emits async load errors. Swallow those so the structural checks below run;
    // re-throw anything else.
    final previous = FlutterError.onError;
    FlutterError.onError = (FlutterErrorDetails details) {
      final text = details.exceptionAsString().toLowerCase();
      final isFontFetch = text.contains('google_fonts') ||
          text.contains('socketexception') ||
          text.contains('failed host lookup') ||
          text.contains('font');
      if (!isFontFetch) previous?.call(details);
    };
    addTearDown(() => FlutterError.onError = previous);

    // Phone-sized surface so the design lays out as intended.
    tester.view.physicalSize = const Size(414 * 3, 896 * 3);
    tester.view.devicePixelRatio = 3.0;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    SharedPreferences.setMockInitialValues({});
    final prefs = await SharedPreferences.getInstance();

    await tester.pumpWidget(FoodFlowApp(prefs: prefs));
    await tester.pump();

    expect(find.byType(MaterialApp), findsOneWidget);
    expect(find.byType(Scaffold), findsOneWidget);
  });
}
