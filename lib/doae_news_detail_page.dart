import 'package:flutter/material.dart';
import 'package:kasetmall/banner_detail_page.dart';
import 'package:kasetmall/services/doae_news_service.dart';

class DoaeNewsDetailPage extends StatefulWidget {
  const DoaeNewsDetailPage({super.key, required this.item, this.loadDetail});

  final DoaeNewsItem item;
  final Future<DoaeNewsDetail> Function(DoaeNewsItem)? loadDetail;

  @override
  State<DoaeNewsDetailPage> createState() => _DoaeNewsDetailPageState();
}

class _DoaeNewsDetailPageState extends State<DoaeNewsDetailPage> {
  late Future<DoaeNewsDetail> _detail;

  @override
  void initState() {
    super.initState();
    _load();
  }

  void _load() {
    _detail = (widget.loadDetail ?? DoaeNewsService.loadDetail)(widget.item);
  }

  @override
  Widget build(BuildContext context) {
    return FutureBuilder<DoaeNewsDetail>(
      future: _detail,
      builder: (context, snapshot) {
        if (snapshot.connectionState == ConnectionState.done &&
            snapshot.hasData) {
          return BannerDetailPage(
              model: snapshot.data!.model, gallery: snapshot.data!.gallery);
        }
        return Scaffold(
          backgroundColor: Colors.white,
          appBar: AppBar(
            backgroundColor: Colors.white,
            foregroundColor: Colors.black87,
            elevation: 0,
            title: const Text('รายละเอียด',
                style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
          ),
          body: Center(
            child: snapshot.hasError
                ? Column(mainAxisSize: MainAxisSize.min, children: [
                    const Text('ไม่สามารถโหลดรายละเอียดข่าวได้'),
                    TextButton(
                        onPressed: () => setState(_load),
                        child: const Text('ลองใหม่')),
                  ])
                : const CircularProgressIndicator(),
          ),
        );
      },
    );
  }
}
