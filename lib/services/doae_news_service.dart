import 'dart:convert';

import 'package:html/parser.dart' as html;
import 'package:http/http.dart' as http;

class DoaeNewsItem {
  const DoaeNewsItem(
      {required this.title, required this.url, required this.imageUrl});

  final String title;
  final Uri url;
  final String imageUrl;
}

class DoaeNewsService {
  static final firstPage =
      Uri.parse('https://www.doae.go.th/category/doaenews/');

  static Future<List<DoaeNewsItem>> load({http.Client? client}) async {
    final connection = client ?? http.Client();
    try {
      // Read only the category's first page; never follow pagination links.
      final response =
          await connection.get(firstPage).timeout(const Duration(seconds: 20));
      if (response.statusCode != 200) {
        throw Exception('DOAE news HTTP ${response.statusCode}');
      }
      final items = parse(utf8.decode(response.bodyBytes));
      if (items.isEmpty)
        throw const FormatException('No DOAE news articles found');
      return items;
    } finally {
      if (client == null) connection.close();
    }
  }

  static Future<DoaeNewsDetail> loadDetail(DoaeNewsItem item,
      {http.Client? client}) async {
    if (item.url.scheme != 'https' || item.url.host != firstPage.host) {
      throw const FormatException('Invalid DOAE article URL');
    }
    final connection = client ?? http.Client();
    try {
      final response =
          await connection.get(item.url).timeout(const Duration(seconds: 20));
      if (response.statusCode != 200) {
        throw Exception('DOAE article HTTP ${response.statusCode}');
      }
      return parseDetail(utf8.decode(response.bodyBytes), item);
    } finally {
      if (client == null) connection.close();
    }
  }

  static DoaeNewsDetail parseDetail(String source, DoaeNewsItem item) {
    final document = html.parse(source);
    final article = document.querySelector('article');
    final content = article?.querySelector('.entry-content');
    if (content == null) throw const FormatException('Missing article content');
    for (final node in content.querySelectorAll(
        'script, style, iframe, form, noscript, .entry-author, [class*="sfsi"], .sharedaddy')) {
      node.remove();
    }
    String resolveImage(String? path) {
      if (path == null || path.trim().isEmpty) return '';
      final uri = item.url.resolve(path.trim());
      return ['https', 'http'].contains(uri.scheme) ? uri.toString() : '';
    }

    final cover = resolveImage(document
        .querySelector('meta[property="og:image"]')
        ?.attributes['content']);
    final images = <String>{};
    for (final image in content.querySelectorAll('img')) {
      final url =
          resolveImage(image.attributes['data-src'] ?? image.attributes['src']);
      if (url.isNotEmpty && url != cover) images.add(url);
      image.remove();
    }
    // Render article text only; no embedded scripts, navigation or external links.
    for (final node in content.querySelectorAll('*')) {
      node.attributes.clear();
    }
    if (content.text.trim().isEmpty && images.isEmpty && cover.isEmpty) {
      throw const FormatException('Empty article content');
    }
    final title = article?.querySelector('.entry-title')?.text.trim();
    final date = DateTime.tryParse(
        article?.querySelector('time[datetime]')?.attributes['datetime'] ?? '');
    final createDate = date == null
        ? ''
        : '${date.year.toString().padLeft(4, '0')}${date.month.toString().padLeft(2, '0')}${date.day.toString().padLeft(2, '0')}';
    return DoaeNewsDetail(
      model: {
        'title': title == null || title.isEmpty ? item.title : title,
        'imageUrl': cover.isNotEmpty ? cover : item.imageUrl,
        'description': '${content.innerHtml}<p>ที่มา: กรมส่งเสริมการเกษตร</p>',
        'createDate': createDate,
        'linkUrl': '',
      },
      gallery: images
          .where((url) => url != (cover.isNotEmpty ? cover : item.imageUrl))
          .toList(),
    );
  }

  static List<DoaeNewsItem> parse(String source) {
    final document = html.parse(source);
    final items = <DoaeNewsItem>[];
    final seen = <String>{};
    for (final article
        in document.querySelectorAll('article.category-doaenews')) {
      final anchor = article.querySelector('.entry-title a');
      final title = anchor?.text.trim() ?? '';
      final href = anchor?.attributes['href']?.trim() ?? '';
      if (title.isEmpty || href.isEmpty) continue;
      final url = firstPage.resolve(href);
      if (url.scheme != 'https' ||
          url.host != firstPage.host ||
          !seen.add(url.toString())) continue;
      final image = article.querySelector('img.wp-post-image');
      final imagePath =
          image?.attributes['data-src'] ?? image?.attributes['src'] ?? '';
      final imageUri = imagePath.isEmpty ? null : firstPage.resolve(imagePath);
      items.add(DoaeNewsItem(
        title: title,
        url: url,
        imageUrl:
            imageUri != null && ['https', 'http'].contains(imageUri.scheme)
                ? imageUri.toString()
                : '',
      ));
    }
    return items;
  }
}

class DoaeNewsDetail {
  const DoaeNewsDetail({required this.model, required this.gallery});

  final Map<String, dynamic> model;
  final List<String> gallery;
}
