import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:seporsee/app/app.dart';
import 'package:seporsee/core/auth/auth_session.dart';
import 'package:seporsee/core/auth/session_storage.dart';
import 'package:seporsee/core/network/network_providers.dart';

void main() {
  testWidgets('restart dengan token valid memuat catatan dan tren akun dari API', (tester) async {
    final today = DateTime.utc(2026, 12, 12, 5).toIso8601String();
    final sessionStorage = InMemorySessionStorage(
      initialSession: AuthSession(
        accountId: 'fixture-account',
        accessToken: 'valid-fixture-token',
        refreshToken: 'fixture-refresh',
        accessExpiresAt: DateTime.now().add(const Duration(hours: 1)),
        refreshExpiresAt: DateTime.now().add(const Duration(days: 2)),
      ),
    );
    final day = {
      'date': '2026-12-12',
      'entryCount': 1,
      'energyEntryCount': 1,
      'energyKcal': '310',
    };
    final paths = <String>[];
    final client = MockClient((request) async {
      paths.add(request.url.path);
      expect(request.headers['Authorization'], 'Bearer valid-fixture-token');
      final body = switch (request.url.path) {
        '/v1/me' => {'onboardingStep': 4},
        '/v1/home' => {
          'date': '2026-12-12',
          'summary': day,
          'trend': [day],
          'latestEntries': [
            {
              'entryId': 'saved-meal',
              'productName': 'Sup tahu',
              'mealType': 'lunch',
              'consumedAt': today,
              'savedAt': today,
              'photoExpiresAt': today,
              'consumed': {'energyKcal': '310'},
            },
          ],
        },
        _ => throw StateError('Unexpected API operation.'),
      };
      return http.Response(jsonEncode(body), 200);
    });
    addTearDown(client.close);

    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          sessionStorageProvider.overrideWithValue(sessionStorage),
          httpClientProvider.overrideWithValue(client),
        ],
        child: const SeporseeApp(),
      ),
    );
    await tester.pumpAndSettle();

    expect(paths, ['/v1/me', '/v1/home']);
    expect(find.text('Sup tahu'), findsOneWidget);
    expect(find.text('Nasi Ayam Goreng & Tumis'), findsNothing);
    expect(find.text('Belum ada data'), findsNothing);
    expect(find.byKey(const Key('home_weekly_trend_chart')), findsOneWidget);
  });
}
