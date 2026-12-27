import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:gymlog/features/workout/rest_timer.dart';
import 'package:gymlog/l10n/app_localizations.dart';

void main() {
  test('clock formatea m:ss', () {
    expect(clock(0), '0:00');
    expect(clock(90), '1:30');
    expect(clock(185), '3:05');
  });

  testWidgets('cuenta regresiva llega a ¡Listo! y se detiene', (t) async {
    await t.pumpWidget(
      MaterialApp(
        locale: const Locale('es'),
        localizationsDelegates: const [
          AppLocalizations.delegate,
          ...GlobalMaterialLocalizations.delegates,
        ],
        supportedLocales: AppLocalizations.supportedLocales,
        home: Builder(
          builder: (c) => TextButton(
            onPressed: () => showRestTimer(c),
            child: const Text('abrir'),
          ),
        ),
      ),
    );
    await t.tap(find.text('abrir'));
    await t.pumpAndSettle();
    await t.tap(find.text('1:00'));
    await t.pump(const Duration(seconds: 10));
    expect(find.text('0:50'), findsOneWidget);
    await t.pump(const Duration(seconds: 50));
    expect(find.text('¡Listo!'), findsOneWidget);
    expect(find.text('Detener'), findsNothing);
  });
}
