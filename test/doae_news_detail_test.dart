import 'dart:io';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:kasetmall/banner_detail_page.dart';
import 'package:kasetmall/doae_news_detail_page.dart';
import 'package:kasetmall/services/doae_news_service.dart';

final item = DoaeNewsItem(
    title: 'ข่าว',
    url: Uri.parse('https://www.doae.go.th/news/'),
    imageUrl: '');
const article = '''
<meta property="og:image" content="/cover.jpg">
<article><h1 class="entry-title">หัวข้อข่าว</h1><time datetime="2026-12-08T12:02:14+07:00"></time>
<div class="entry-content"><p>เนื้อหาข่าว <strong>เกษตรกร</strong></p>
<a href="https://example.com">ข้อมูลเพิ่มเติม</a><script>bad()</script>
<img src="/cover.jpg"><img src="/photo.jpg"><img src="/photo.jpg">
<div class="sfsi_sharing"><img src="/share.png">แชร์</div></div></article>
''';

void main() {
  test('Detail fetches only the selected article and extracts content/gallery',
      () async {
    final requests = <Uri>[];
    final detail = await DoaeNewsService.loadDetail(item,
        client: MockClient((request) async {
      requests.add(request.url);
      return http.Response(article, 200,
          headers: {'content-type': 'text/html; charset=utf-8'});
    }));
    expect(requests, [item.url]);
    expect(detail.model['title'], 'หัวข้อข่าว');
    expect(detail.model['createDate'], '20261208');
    expect(detail.model['imageUrl'], 'https://www.doae.go.th/cover.jpg');
    expect(detail.gallery, ['https://www.doae.go.th/photo.jpg']);
    expect(detail.model['description'], contains('<strong>เกษตรกร</strong>'));
    expect(detail.model['description'], isNot(contains('href=')));
    expect(detail.model['description'], isNot(contains('bad()')));
    expect(detail.model['description'], isNot(contains('แชร์')));
    expect(detail.model['linkUrl'], isEmpty);
  });

  test(
      'Missing article and HTTP errors fail instead of showing website navigation',
      () async {
    expect(() => DoaeNewsService.parseDetail('<nav>Menu</nav>', item),
        throwsFormatException);
    await expectLater(
        DoaeNewsService.loadDetail(item,
            client: MockClient((_) async => http.Response('', 404))),
        throwsException);
  });

  testWidgets(
      'Retry opens the original detail page without an external-link button',
      (tester) async {
    var attempts = 0;
    await tester.pumpWidget(MaterialApp(
        home: DoaeNewsDetailPage(
            item: item,
            loadDetail: (_) async {
              attempts++;
              if (attempts == 1) throw Exception('offline');
              return const DoaeNewsDetail(model: {
                'title': 'หัวข้อข่าว',
                'description': '<p>เนื้อหาข่าว</p>',
                'linkUrl': '',
              }, gallery: []);
            })));
    await tester.pumpAndSettle();
    expect(find.text('ลองใหม่'), findsOneWidget);
    await tester.tap(find.text('ลองใหม่'));
    await tester.pumpAndSettle();
    expect(attempts, 2);
    expect(find.byType(BannerDetailPage), findsOneWidget);
    expect(find.text('หัวข้อข่าว'), findsOneWidget);
    expect(find.text('เปิดลิงก์'), findsNothing);
    expect(tester.takeException(), isNull);
  });

  final captured = Platform.environment['DOAE_ARTICLE_HTML'];
  if (captured != null) {
    test('Parses a real DOAE article', () {
      final detail =
          DoaeNewsService.parseDetail(File(captured).readAsStringSync(), item);
      expect((detail.model['description'] as String).length, greaterThan(300));
      expect(detail.gallery, isNotEmpty);
      expect(detail.model['createDate'], matches(RegExp(r'^\d{8}$')));
      print('DOAE article parsed: ${detail.gallery.length} gallery images');
    });
  }
}
