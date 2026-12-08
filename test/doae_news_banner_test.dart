import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:kasetmall/component/doae_news_banner.dart';
import 'package:kasetmall/services/doae_news_service.dart';

void main() {
  testWidgets('Loading failure exposes a working retry action', (tester) async {
    final result = Completer<List<DoaeNewsItem>>();
    var retried = false;
    await tester.pumpWidget(MaterialApp(
        home: Scaffold(
            body: DoaeNewsBanner(
      news: result.future,
      onRetry: () => retried = true,
    ))));
    expect(find.byType(CircularProgressIndicator), findsOneWidget);
    result.completeError(Exception('offline'));
    await tester.pumpAndSettle();
    expect(find.byType(CircularProgressIndicator), findsNothing);
    await tester.tap(find.text('ลองใหม่'));
    expect(retried, isTrue);
    expect(tester.takeException(), isNull);
  });

  testWidgets('Original image-only layout fits a narrow screen',
      (tester) async {
    tester.view.physicalSize = const Size(320, 640);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    final title = List.filled(10, 'ข่าวส่งเสริมการเกษตร').join(' ');
    await tester.pumpWidget(MaterialApp(
        home: Scaffold(
            body: DoaeNewsBanner(
      news: Future.value([
        DoaeNewsItem(
            title: title,
            url: Uri.parse('https://www.doae.go.th/news/'),
            imageUrl: '')
      ]),
      onRetry: () {},
    ))));
    await tester.pumpAndSettle();
    expect(find.text(title), findsNothing);
    expect(find.byType(BackdropFilter), findsOneWidget);
    expect(find.text('กรมส่งเสริมการเกษตร'), findsNothing);
    expect(find.text('1/1'), findsNothing);
    expect(tester.takeException(), isNull);
  });
}
