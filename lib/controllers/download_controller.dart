import 'dart:convert';
import 'dart:io';
import 'dart:math';
import 'dart:typed_data';

import 'package:background_downloader/background_downloader.dart';
import 'package:encrypt/encrypt.dart' as encrypt;
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:get/get.dart';
import 'package:path_provider/path_provider.dart';

import '../models/download_item.dart';

class DownloadController extends GetxController {
  DownloadController({required this.userId});

  final String userId;

  final items = <DownloadItem>[].obs;
  final _downloader = FileDownloader();
  final _secureStorage = const FlutterSecureStorage();

  // Key names trong secure storage (dựa trên userId)
  String get _keyStorageName => 'encryption_key_$userId';
  String get _ivStorageName => 'encryption_iv_$userId';

  @override
  void onInit() {
    super.onInit();

    // Khởi tạo key và IV nếu chưa có
    _initializeEncryptionKeys();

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
        url: 'https://www.pdf995.com/samples/pdf.pdf',
        filename: 'pdf995_sample.pdf',
      ),
    ]);
  }

  /// Khởi tạo key và IV ngẫu nhiên, lưu vào secure storage
  /// Nếu đã có key trong storage thì không tạo mới
  Future<void> _initializeEncryptionKeys() async {
    try {
      // Kiểm tra xem đã có key chưa
      final existingKey = await _secureStorage.read(key: _keyStorageName);
      final existingIv = await _secureStorage.read(key: _ivStorageName);

      // Nếu đã có key và IV thì không tạo mới
      if (existingKey != null && existingIv != null) {
        return;
      }

      // Sinh key ngẫu nhiên 32 bytes (AES-256)
      final random = Random.secure();
      final keyBytes = Uint8List(32);
      for (int i = 0; i < 32; i++) {
        keyBytes[i] = random.nextInt(256);
      }

      // Sinh IV ngẫu nhiên 16 bytes
      final ivBytes = Uint8List(16);
      for (int i = 0; i < 16; i++) {
        ivBytes[i] = random.nextInt(256);
      }

      // Lưu vào secure storage dưới dạng base64
      await _secureStorage.write(
        key: _keyStorageName,
        value: base64Encode(keyBytes),
      );
      await _secureStorage.write(
        key: _ivStorageName,
        value: base64Encode(ivBytes),
      );
    } catch (e) {
      // Xử lý lỗi nếu không thể lưu key
      throw Exception('Không thể khởi tạo encryption keys: $e');
    }
  }

  /// Lấy key từ secure storage
  Future<encrypt.Key> _getKey() async {
    final keyBase64 = await _secureStorage.read(key: _keyStorageName);
    if (keyBase64 == null) {
      throw Exception('Encryption key không tồn tại. Vui lòng khởi tạo lại.');
    }
    final keyBytes = base64Decode(keyBase64);
    return encrypt.Key(keyBytes);
  }

  /// Lấy IV từ secure storage
  Future<encrypt.IV> _getIv() async {
    final ivBase64 = await _secureStorage.read(key: _ivStorageName);
    if (ivBase64 == null) {
      throw Exception('Encryption IV không tồn tại. Vui lòng khởi tạo lại.');
    }
    final ivBytes = base64Decode(ivBase64);
    return encrypt.IV(ivBytes);
  }

  /// Load danh sách file từ API và bắt đầu tải ngầm
  /// [downloadUrls] là list các URL cần tải (từ API)
  Future<void> loadAndStartDownload(List<Map<String, String>> downloadUrls) async {
    // Clear items cũ
    items.clear();

    // Tạo items từ API response
    for (final data in downloadUrls) {
      final url = data['url'] ?? '';
      final filename = data['filename'] ?? _extractFilenameFromUrl(url);

      items.add(DownloadItem(
        url: url,
        filename: filename,
      ));
    }

    items.refresh();

    // Bắt đầu tải tất cả
    await startDownloadAll();
  }

  /// Extract filename từ URL nếu không có trong API
  String _extractFilenameFromUrl(String url) {
    try {
      final uri = Uri.parse(url);
      final pathSegments = uri.pathSegments;
      if (pathSegments.isNotEmpty) {
        return pathSegments.last;
      }
    } catch (e) {
      // ignore
    }
    return 'download_${DateTime.now().millisecondsSinceEpoch}.pdf';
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

    // Lưu taskId để track task
    item.taskId = task.taskId;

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

    // Lấy key và IV từ secure storage
    final key = await _getKey();
    final iv = await _getIv();
    final aes = encrypt.Encrypter(
      encrypt.AES(key, mode: encrypt.AESMode.cbc),
    );
    final encrypted = aes.encryptBytes(bytes, iv: iv);

    final encryptedFile = File('$basePath/$finalFilename.aes');
    await encryptedFile.writeAsBytes(encrypted.bytes, flush: true);

    // xoá file gốc chưa mã hoá
    await tempFile.delete();
  }

  /// Giải mã file và trả về đường dẫn file đã giải mã (tạm thời)
  /// File tạm sẽ được xóa khi app đóng hoặc khi không cần dùng nữa
  Future<String> getDecryptedFilePath(String filename) async {
    final docsDir = await getApplicationDocumentsDirectory();
    final basePath = '${docsDir.path}/encrypted_pdfs';

    final encryptedFile = File('$basePath/$filename.aes');
    if (!await encryptedFile.exists()) {
      throw Exception('File đã mã hóa không tồn tại: $filename.aes');
    }

    // Đọc file đã mã hóa
    final encryptedBytes = await encryptedFile.readAsBytes();

    // Lấy key và IV từ secure storage để giải mã
    final key = await _getKey();
    final iv = await _getIv();
    final aes = encrypt.Encrypter(
      encrypt.AES(key, mode: encrypt.AESMode.cbc),
    );
    final encrypted = encrypt.Encrypted(encryptedBytes);
    final decryptedBytes = aes.decryptBytes(encrypted, iv: iv);

    // Lưu file đã giải mã vào thư mục tạm
    final tempDir = await getTemporaryDirectory();
    final decryptedFile = File('${tempDir.path}/$filename');
    await decryptedFile.writeAsBytes(decryptedBytes, flush: true);

    return decryptedFile.path;
  }

  /// Đồng bộ status của các task khi vào màn hình
  /// Gọi method này khi vào màn hình để cập nhật status và progress
  ///
  /// Cách hoạt động:
  /// 1. Kiểm tra file đã được mã hóa chưa (file.aes) → Complete
  /// 2. Kiểm tra file tạm đang tải (.tmp) → Running
  /// 3. Nếu không có cả 2 → Enqueued hoặc chưa bắt đầu
  Future<void> syncDownloadStatus() async {
    try {
      final docsDir = await getApplicationDocumentsDirectory();
      final basePath = '${docsDir.path}/encrypted_pdfs';

      for (final item in items) {
        final encryptedFile = File('$basePath/${item.filename}.aes');
        final tempFile = File('$basePath/${item.filename}.tmp');

        // Kiểm tra file đã được mã hóa chưa (đã tải và mã hóa xong)
        if (await encryptedFile.exists()) {
          item.isEncrypted = true;
          item.status = TaskStatus.complete;
          item.progress = 1.0;
        }
        // Kiểm tra file tạm đang tải
        else if (await tempFile.exists()) {
          // File đang được tải, nhưng không biết progress chính xác
          // Có thể set status là running, progress sẽ được update khi có callback
          if (item.status != TaskStatus.complete && item.status != TaskStatus.failed) {
            item.status = TaskStatus.running;
            // Progress sẽ được update bởi callback khi task chạy
          }
        }
        // Nếu không có cả 2 file, có thể task chưa bắt đầu hoặc đã fail
        else {
          // Nếu status không phải complete/failed, set về enqueued
          if (item.status != TaskStatus.complete && item.status != TaskStatus.failed) {
            item.status = TaskStatus.enqueued;
            item.progress = 0;
          }
        }
      }

      items.refresh();
    } catch (e) {
      // Xử lý lỗi
      print('Error syncing download status: $e');
    }
  }
}
