import 'package:background_downloader/background_downloader.dart';
import 'package:flutter/material.dart';
import 'package:get/get.dart';

import '../controllers/download_controller.dart';
import '../models/download_item.dart';
import '../services/mock_api_service.dart';
import 'pdf_viewer_page.dart';

class DownloadPage extends StatefulWidget {
  const DownloadPage({super.key});

  @override
  State<DownloadPage> createState() => _DownloadPageState();
}

class _DownloadPageState extends State<DownloadPage> {
  final _apiService = MockApiService();
  bool _isLoading = false;

  @override
  void initState() {
    super.initState();
    // Giả lập call API và đồng bộ status khi vào màn hình
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _loadDownloadList();
    });
  }

  /// Giả lập call API để lấy danh sách và đồng bộ status
  Future<void> _loadDownloadList() async {
    setState(() {
      _isLoading = true;
    });

    try {
      final controller = Get.find<DownloadController>();

      // Giả lập call API lấy danh sách
      final downloadList = await _apiService.getDownloadList();

      // Nếu items rỗng, load list từ API
      if (controller.items.isEmpty) {
        // Tạo items từ API response (không bắt đầu tải)
        for (final data in downloadList) {
          final url = data['url'] ?? '';
          final filename = data['filename'] ?? '';

          controller.items.add(
            DownloadItem(
              url: url,
              filename: filename,
            ),
          );
        }
        controller.items.refresh();
      }

      // Đồng bộ status của các task đang chạy
      await controller.syncDownloadStatus();
    } catch (e) {
      Get.snackbar(
        'Lỗi',
        'Không thể tải danh sách: $e',
        snackPosition: SnackPosition.BOTTOM,
        backgroundColor: Colors.red,
        colorText: Colors.white,
      );
    } finally {
      if (mounted) {
        setState(() {
          _isLoading = false;
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final controller = Get.find<DownloadController>();

    return Scaffold(
      appBar: AppBar(
        title: Text('Downloads - user: ${controller.userId}'),
        actions: [
          IconButton(
            onPressed: _isLoading
                ? null
                : () async {
                    await _loadDownloadList();
                  },
            icon: _isLoading
                ? const SizedBox(
                    width: 20,
                    height: 20,
                    child: CircularProgressIndicator(strokeWidth: 2),
                  )
                : const Icon(Icons.refresh),
            tooltip: 'Làm mới danh sách',
          ),
          IconButton(
            onPressed: controller.startDownloadAll,
            icon: const Icon(Icons.cloud_download),
            tooltip: 'Tải tất cả',
          ),
          IconButton(
            onPressed: controller.retryFailed,
            icon: const Icon(Icons.refresh),
            tooltip: 'Retry failed',
          ),
        ],
      ),
      body: _isLoading
          ? const Center(child: CircularProgressIndicator())
          : Obx(
              () => ListView.separated(
                padding: const EdgeInsets.all(16),
                itemCount: controller.items.length,
                separatorBuilder: (_, __) => const SizedBox(height: 12),
                itemBuilder: (context, index) {
                  final item = controller.items[index];
                  return Card(
                    elevation: 2,
                    child: Padding(
                      padding: const EdgeInsets.all(12),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            item.filename,
                            style: const TextStyle(
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                          const SizedBox(height: 4),
                          Text(
                            item.url,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(fontSize: 12),
                          ),
                          const SizedBox(height: 8),
                          LinearProgressIndicator(
                            value: (item.status == TaskStatus.running ||
                                    item.status == TaskStatus.enqueued ||
                                    item.status == TaskStatus.paused)
                                ? item.progress // 0 -> 1
                                : (item.status == TaskStatus.complete ? 1 : 0),
                            minHeight: 6,
                          ),
                          const SizedBox(height: 8),
                          Row(
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            children: [
                              Text(
                                'Status: ${item.status.name}',
                                style: const TextStyle(fontSize: 12),
                              ),
                              if (item.isEncrypted)
                                const Row(
                                  children: [
                                    Icon(Icons.lock, size: 14, color: Colors.green),
                                    SizedBox(width: 4),
                                    Text(
                                      'Encrypted',
                                      style: TextStyle(
                                        fontSize: 12,
                                        color: Colors.green,
                                      ),
                                    ),
                                  ],
                                ),
                            ],
                          ),
                          if (item.errorMessage != null) ...[
                            const SizedBox(height: 4),
                            Text(
                              item.errorMessage!,
                              style: const TextStyle(
                                fontSize: 12,
                                color: Colors.red,
                              ),
                            ),
                          ],
                          const SizedBox(height: 4),
                          Row(
                            mainAxisAlignment: MainAxisAlignment.end,
                            children: [
                              if (item.isEncrypted && item.status == TaskStatus.complete)
                                Padding(
                                  padding: const EdgeInsets.only(right: 8),
                                  child: ElevatedButton.icon(
                                    onPressed: () async {
                                      try {
                                        // Hiển thị loading
                                        Get.dialog(
                                          const Center(child: CircularProgressIndicator()),
                                          barrierDismissible: false,
                                        );

                                        // Giải mã file
                                        final decryptedPath =
                                            await controller.getDecryptedFilePath(item.filename);

                                        // Đóng loading
                                        Get.back();

                                        // Mở PDF viewer
                                        Get.to(
                                          () => PdfViewerPage(
                                            filePath: decryptedPath,
                                            filename: item.filename,
                                          ),
                                        );
                                      } catch (e) {
                                        // Đóng loading nếu có lỗi
                                        if (Get.isDialogOpen ?? false) {
                                          Get.back();
                                        }
                                        // Hiển thị lỗi
                                        Get.snackbar(
                                          'Lỗi',
                                          'Không thể mở file: $e',
                                          snackPosition: SnackPosition.BOTTOM,
                                          backgroundColor: Colors.red,
                                          colorText: Colors.white,
                                        );
                                      }
                                    },
                                    icon: const Icon(Icons.open_in_new),
                                    label: const Text('Mở file'),
                                  ),
                                ),
                              TextButton.icon(
                                onPressed: () => controller.startSingleDownloadFromUi(item),
                                icon: const Icon(Icons.download),
                                label: const Text('Tải lại file này'),
                              ),
                            ],
                          ),
                        ],
                      ),
                    ),
                  );
                },
              ),
            ),
    );
  }
}
