// This is a basic Flutter widget test.
//
// To perform an interaction with a widget in your test, use the WidgetTester
// utility in the flutter_test package. For example, you can send tap and scroll
// gestures. You can also use WidgetTester to find child widgets in the widget
// tree, read text, and verify that the values of widget properties are correct.

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:satwalens/core/di.dart';
import 'package:satwalens/features/auth/presentation/pages/login_page.dart';
import 'package:satwalens/features/auth/presentation/pages/profile_page.dart';
import 'package:satwalens/features/scan/data/animal_info_repository.dart';
import 'package:satwalens/main.dart';

void main() {
  testWidgets('SatwaLensApp smoke test', (WidgetTester tester) async {
    // Build our app and trigger a frame.
    await tester.pumpWidget(const SatwaLensApp());
    await tester.tap(find.text('Kenali Satwa di Sekitarmu'));
    await tester.pumpAndSettle();

    expect(find.text('Selamat datang!'), findsOneWidget);
  });

  testWidgets('Login form validates required fields', (
    WidgetTester tester,
  ) async {
    await tester.binding.setSurfaceSize(const Size(400, 900));
    addTearDown(() => tester.binding.setSurfaceSize(null));

    await tester.pumpWidget(const MaterialApp(home: LoginPage()));
    await tester.tap(find.text('Masuk'));
    await tester.pump();

    expect(find.text('Email wajib diisi'), findsOneWidget);
    expect(find.text('Kata sandi wajib diisi'), findsOneWidget);
  });

  testWidgets('Signup link fits on a compact phone screen', (
    WidgetTester tester,
  ) async {
    await tester.binding.setSurfaceSize(const Size(360, 640));
    addTearDown(() => tester.binding.setSurfaceSize(null));

    await tester.pumpWidget(const MaterialApp(home: LoginPage()));

    expect(find.textContaining('Belum punya akun?'), findsOneWidget);
    expect(find.text('Jelajahi sebagai tamu'), findsNothing);
    expect(tester.getRect(find.text('Daftar')).bottom, lessThanOrEqualTo(640));
  });

  testWidgets('Register opens profile and logout returns to login', (
    WidgetTester tester,
  ) async {
    await tester.binding.setSurfaceSize(const Size(400, 900));
    addTearDown(() => tester.binding.setSurfaceSize(null));
    sl.registerSingleton<AnimalInfoRepository>(AnimalInfoRepository());
    addTearDown(sl.reset);

    await tester.pumpWidget(const MaterialApp(home: LoginPage()));
    await tester.tap(find.text('Daftar'));
    await tester.pumpAndSettle();

    expect(find.byType(TextFormField), findsNWidgets(3));
    await tester.enterText(find.byType(TextFormField).at(0), 'Ayu');
    await tester.enterText(find.byType(TextFormField).at(1), 'ayu@example.com');
    await tester.enterText(find.byType(TextFormField).at(2), 'password');
    await tester.tap(find.text('Daftar'));
    await tester.pumpAndSettle();

    expect(find.byType(ProfilePage), findsOneWidget);
    expect(find.text('Ayu'), findsOneWidget);

    await tester.tap(find.byTooltip('Keluar'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Keluar').last);
    await tester.pumpAndSettle();

    expect(find.text('Selamat datang!'), findsOneWidget);
  });
}
