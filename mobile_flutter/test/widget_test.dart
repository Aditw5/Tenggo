import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:tenggo/features/auth/presentation/screens/splash_screen.dart';

void main() {
  testWidgets('renders Tenggo splash branding', (tester) async {
    await tester.pumpWidget(const MaterialApp(home: SplashScreen()));

    expect(find.text('Tenggo'), findsOneWidget);
    expect(find.byType(Image), findsOneWidget);
  });
}
