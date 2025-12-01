import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import 'package:background_downloader/background_downloader.dart';
import 'package:crypto/crypto.dart';
import 'package:encrypt/encrypt.dart' as encrypt;
import 'package:get/get.dart';
import 'package:path_provider/path_provider.dart';

import '../models/download_item.dart';

class DownloadController extends GetxController {
  DownloadController({required this.userId});

  final String userId;

  final items = <DownloadItem>[].obs;
  final _downloader = FileDownloader();

  @override
  void onInit() {
    super.onInit();

    // Demo: 7 file PDF
    items.addAll([
      DownloadItem(
        url: 'https://www.w3.org/WAI/ER/tests/xhtml/testfiles/resources/pdf/dummy.pdf',
        filename: 'dummy1.pdf',
      ),
      DownloadItem(
        url: 'https://www.hq.nasa.gov/alsj/a17/A17_FlightPlan.pdf',
        filename: 'apollo17.pdf',
      ),
      DownloadItem(
        url: 'https://unec.edu.az/application/uploads/2014/12/pdf-sample.pdf',
        filename: 'sample1.pdf',
      ),
      DownloadItem(
        url: 'https://www.orimi.com/pdf-test.pdf',
        filename: 'test1.pdf',
      ),
      DownloadItem(
        url:
            'https://www.adobe.com/support/products/enterprise/knowledgecenter/media/c4611_sample_explain.pdf',
        filename: 'adobe_explain.pdf',
      ),
      DownloadItem(
        url: 'https://www.ets.org/Media/Tests/TOEFL/pdf/SampleQuestions.pdf',
        filename: 'toefl_sample.pdf',
      ),
      DownloadItem(
        url: 'https://www.pdf995.com/samples/pdf.pdf',
        filename: 'pdf995_sample.pdf',
      ),
    ]);
  }

  /// Tạo key AES-256 từ userId (SHA-256 -> 32 bytes)
  encrypt.Key _buildKey() {
    final hash = sha256.convert(utf8.encode(userId));
    return encrypt.Key(Uint8List.fromList(hash.bytes));
  }

  encrypt.IV _buildIv() {
    // IV 16 bytes từ hash(userId + 'iv')
    final hash = sha256.convert(utf8.encode('$userId-iv'));
    return encrypt.IV(Uint8List.fromList(hash.bytes.sublist(0, 16)));
  }

  /// Tải tất cả file (song song), có retry khi lỗi
  Future<void> startDownloadAll() async {
    for (final item in items) {
      _startSingleDownload(item);
    }
  }

  Future<void> retryFailed() async {
    for (final item in items) {
      if (item.status == TaskStatus.failed) {
        _startSingleDownload(item);
      }
    }
  }

  /// Cho UI gọi để tải lại 1 file
  Future<void> startSingleDownloadFromUi(DownloadItem item) async {
    await _startSingleDownload(item);
  }

  Future<void> _startSingleDownload(DownloadItem item) async {
    final tempFilename = '${item.filename}.tmp';

    final task = DownloadTask(
      url: item.url,
      filename: tempFilename,
      // Lưu file tạm vào thư mục applicationDocuments/encrypted_pdfs
      directory: 'encrypted_pdfs',
      baseDirectory: BaseDirectory.applicationDocuments,
      updates: Updates.statusAndProgress,
      retries: 3,
      allowPause: true,
    );

    // reset state
    item.progress = 0;
    item.status = TaskStatus.enqueued;
    item.errorMessage = null;
    item.isEncrypted = false;
    items.refresh();

    _downloader.download(
      task,
      onProgress: (progress) {
        item.progress = progress;
        items.refresh();
      },
      onStatus: (status) async {
        item.status = status;
        items.refresh();

        if (status == TaskStatus.failed) {
          item.errorMessage = 'Tải lỗi, nhấn Retry để tải lại';
          items.refresh();
        }

        if (status == TaskStatus.complete) {
          try {
            await _encryptDownloadedFile(
              tempFilename: tempFilename,
              finalFilename: item.filename,
            );
            item.isEncrypted = true;
            items.refresh();
          } catch (e) {
            item.errorMessage = 'Mã hoá lỗi: $e';
            items.refresh();
          }
        }
      },
    );
  }

  Future<void> _encryptDownloadedFile({
    required String tempFilename,
    required String finalFilename,
  }) async {
    final docsDir = await getApplicationDocumentsDirectory();
    final basePath = '${docsDir.path}/encrypted_pdfs';

    final tempFile = File('$basePath/$tempFilename');
    if (!await tempFile.exists()) {
      throw Exception('Temp file not found');
    }

    final bytes = await tempFile.readAsBytes();

    final key = _buildKey();
    final iv = _buildIv();
    final aes = encrypt.Encrypter(
      encrypt.AES(key, mode: encrypt.AESMode.cbc),
    );
    final encrypted = aes.encryptBytes(bytes, iv: iv);

    final encryptedFile = File('$basePath/$finalFilename.aes');
    await encryptedFile.writeAsBytes(encrypted.bytes, flush: true);

    // xoá file gốc chưa mã hoá
    await tempFile.delete();
  }
}
