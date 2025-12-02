import 'package:flutter/material.dart';
import 'package:flutter_pdfview/flutter_pdfview.dart';

class PdfViewerPage extends StatelessWidget {
  const PdfViewerPage({
    super.key,
    required this.filePath,
    required this.filename,
  });

  final String filePath;
  final String filename;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text(filename),
      ),
      body: PDFView(
        filePath: filePath,
        enableSwipe: true,
        swipeHorizontal: false,
        autoSpacing: false,
        pageFling: true,
        pageSnap: true,
        defaultPage: 0,
        fitPolicy: FitPolicy.BOTH,
        preventLinkNavigation: false,
        onRender: (pages) {
          // Callback khi PDF đã render xong
        },
        onError: (error) {
          // Xử lý lỗi
          debugPrint('PDF Error: $error');
        },
        onPageError: (page, error) {
          // Xử lý lỗi khi load trang
          debugPrint('PDF Page Error: $page - $error');
        },
        onViewCreated: (PDFViewController pdfViewController) {
          // Callback khi PDF view đã được tạo
        },
        onLinkHandler: (String? uri) {
          // Xử lý link trong PDF
        },
        onPageChanged: (int? page, int? total) {
          // Callback khi chuyển trang
        },
      ),
    );
  }
}
