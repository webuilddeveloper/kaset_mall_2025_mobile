import 'dart:ui';

import 'package:carousel_slider/carousel_slider.dart';
import 'package:flutter/material.dart';
import 'package:kasetmall/component/loading_image_network.dart';
import 'package:kasetmall/services/doae_news_service.dart';
import 'package:kasetmall/doae_news_detail_page.dart';

class DoaeNewsBanner extends StatefulWidget {
  const DoaeNewsBanner({super.key, required this.news, required this.onRetry});

  final Future<List<DoaeNewsItem>> news;
  final VoidCallback onRetry;

  @override
  State<DoaeNewsBanner> createState() => _DoaeNewsBannerState();
}

class _DoaeNewsBannerState extends State<DoaeNewsBanner> {
  int _current = 0;

  @override
  void didUpdateWidget(covariant DoaeNewsBanner oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.news != widget.news) _current = 0;
  }

  void _open(BuildContext context, DoaeNewsItem item) {
    Navigator.push(
        context,
        MaterialPageRoute(
          builder: (_) => DoaeNewsDetailPage(item: item),
        ));
  }

  @override
  Widget build(BuildContext context) {
    return FutureBuilder<List<DoaeNewsItem>>(
      future: widget.news,
      builder: (context, snapshot) {
        if (snapshot.connectionState != ConnectionState.done) {
          return const SizedBox(
              height: 150, child: Center(child: CircularProgressIndicator()));
        }
        final items = snapshot.data ?? const <DoaeNewsItem>[];
        if (snapshot.hasError || items.isEmpty) {
          return SizedBox(
            height: 150,
            child:
                Column(mainAxisAlignment: MainAxisAlignment.center, children: [
              const Text('ยังโหลดข่าวกรมส่งเสริมการเกษตรไม่ได้'),
              TextButton(
                  onPressed: widget.onRetry, child: const Text('ลองใหม่')),
            ]),
          );
        }
        final current = _current.clamp(0, items.length - 1);
        final segmentWidth = 100 / items.length;
        return Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            CarouselSlider(
              key: ObjectKey(widget.news),
              options: CarouselOptions(
                height: MediaQuery.of(context).size.height * 0.145,
                aspectRatio: 16 / 9,
                viewportFraction: 1,
                enlargeCenterPage: false,
                autoPlay: items.length > 1,
                enableInfiniteScroll: items.length > 1,
                onPageChanged: (index, reason) =>
                    setState(() => _current = index),
              ),
              items: items.map((item) {
                return Semantics(
                  button: true,
                  label: 'อ่านข่าว ${item.title}',
                  child: GestureDetector(
                    onTap: () => _open(context, item),
                    child: ClipRRect(
                      borderRadius: BorderRadius.circular(20),
                      child: Stack(
                        fit: StackFit.expand,
                        children: [
                          loadingImageNetwork(item.imageUrl,
                              fit: BoxFit.cover,
                              height: double.infinity,
                              width: double.infinity),
                          BackdropFilter(
                            filter: ImageFilter.blur(sigmaX: 3, sigmaY: 3),
                            child: Container(
                                color: Colors.white.withValues(alpha: 0.28)),
                          ),
                          Center(
                            child: loadingImageNetwork(item.imageUrl,
                                fit: BoxFit.contain,
                                height: double.infinity,
                                width: double.infinity),
                          ),
                        ],
                      ),
                    ),
                  ),
                );
              }).toList(),
            ),
            const SizedBox(height: 10),
            Container(
              width: 100,
              alignment: Alignment.centerLeft,
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(10),
                border: Border.all(width: 1, color: Colors.grey.shade300),
              ),
              child: AnimatedContainer(
                margin: EdgeInsets.only(left: segmentWidth * current),
                duration: const Duration(milliseconds: 500),
                curve: Curves.fastOutSlowIn,
                child: Container(
                  width: (segmentWidth - items.length / 3)
                      .clamp(1.0, segmentWidth),
                  height: 7,
                  decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(5),
                    color: const Color(0xFF09665a),
                  ),
                ),
              ),
            ),
          ],
        );
      },
    );
  }
}
