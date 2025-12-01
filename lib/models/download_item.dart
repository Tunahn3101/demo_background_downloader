import 'package:background_downloader/background_downloader.dart';

class DownloadItem {
  DownloadItem({
    required this.url,
    required this.filename,
  });

  final String url;
  final String filename;

  double progress = 0;
  TaskStatus status = TaskStatus.enqueued;
  String? errorMessage;
  bool isEncrypted = false;
}

