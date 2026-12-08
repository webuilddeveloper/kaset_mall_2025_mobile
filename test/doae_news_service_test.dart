import 'dart:io';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:kasetmall/services/doae_news_service.dart';

const page = '''
<article class="category-other"><h2 class="entry-title"><a href="/other/">Other</a></h2></article>
<article class="category-doaenews"><img class="wp-post-image" src="/uploads/news.jpg"><h2 class="entry-title"><a href="/news/">ข่าว &amp; เกษตร</a></h2><img class="avatar" src="/avatar.jpg"></article>
<article class="category-doaenews"><h2 class="entry-title"><a href="/second/">ข่าวสอง</a></h2></article>
<a class="next page-numbers" href="/category/doaenews/page/2/">Next</a>
''';

void main() {
  test('Reads page one once, preserves Thai titles and article order',
      () async {
    final requests = <Uri>[];
    final client = MockClient((request) async {
      requests.add(request.url);
      return http.Response(page, 200,
          headers: {'content-type': 'text/html; charset=utf-8'});
    });
    final items = await DoaeNewsService.load(client: client);
    expect(requests, [DoaeNewsService.firstPage]);
    expect(items.map((e) => e.title), ['ข่าว & เกษตร', 'ข่าวสอง']);
    expect(items.first.imageUrl, 'https://www.doae.go.th/uploads/news.jpg');
    expect(items.last.imageUrl, isEmpty);
    expect(items.first.url.toString(), 'https://www.doae.go.th/news/');
  });

  test('Deduplicates articles and excludes foreign or invalid links', () {
    final items = DoaeNewsService.parse(page +
        page +
        '''
      <article class="category-doaenews"><h2 class="entry-title"><a href="https://example.com/">Outside</a></h2></article>
      <article class="category-doaenews"><h2 class="entry-title"><a href="javascript:alert(1)">Invalid</a></h2></article>
    ''');
    expect(items.length, 2);
  });

  test('HTTP failure and changed HTML produce retryable failures', () async {
    await expectLater(
        DoaeNewsService.load(
            client: MockClient((_) async => http.Response('', 503))),
        throwsException);
    await expectLater(
        DoaeNewsService.load(
            client:
                MockClient((_) async => http.Response('<html></html>', 200))),
        throwsFormatException);
  });

  final capturedPage = Platform.environment['DOAE_HTML'];
  if (capturedPage != null) {
    test('Parses the captured real first page', () {
      final source = File(capturedPage).readAsStringSync();
      final items = DoaeNewsService.parse(source);
      expect(items.length, RegExp('<article ').allMatches(source).length);
      expect(items.every((item) => item.imageUrl.isNotEmpty), isTrue);
      // ignore: avoid_print
      print('DOAE first page: ${items.length} articles with images');
    });
  }
}
