import 'package:background_downloader/background_downloader.dart';

class DownloadItem {
  DownloadItem({
    required this.url,
    required this.filename,
    this.taskId,
  });

  final String url;
  final String filename;

  // TaskId để track download task (lưu để query lại status)
  String? taskId;

  double progress = 0;
  TaskStatus status = TaskStatus.enqueued;
  String? errorMessage;
  bool isEncrypted = false;
}
