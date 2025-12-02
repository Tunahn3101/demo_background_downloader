import 'package:flutter/material.dart';
import 'package:get/get.dart';

import '../controllers/download_controller.dart';
import '../services/mock_api_service.dart';
import 'download_page.dart';

class SettingsPage extends StatefulWidget {
  const SettingsPage({super.key});

  @override
  State<SettingsPage> createState() => _SettingsPageState();
}

class _SettingsPageState extends State<SettingsPage> {
  final _apiService = MockApiService();
  bool _isDownloading = false;

  Future<void> _toggleBackgroundDownload() async {
    if (_isDownloading) {
      // Đang tải, không làm gì (có thể thêm logic dừng tải nếu cần)
      return;
    }

    setState(() {
      _isDownloading = true;
    });

    try {
      // Giả lập call API để lấy danh sách file
      final downloadList = await _apiService.getDownloadList();

      // Lấy controller
      final controller = Get.find<DownloadController>();

      // Load và bắt đầu tải ngầm
      await controller.loadAndStartDownload(downloadList);

      // Hiển thị thông báo
      if (mounted) {
        Get.snackbar(
          'Thành công',
          'Đã bắt đầu tải ${downloadList.length} file ngầm',
          snackPosition: SnackPosition.BOTTOM,
          backgroundColor: Colors.green,
          colorText: Colors.white,
          duration: const Duration(seconds: 2),
        );
      }
    } catch (e) {
      if (mounted) {
        Get.snackbar(
          'Lỗi',
          'Không thể bắt đầu tải: $e',
          snackPosition: SnackPosition.BOTTOM,
          backgroundColor: Colors.red,
          colorText: Colors.white,
        );
      }
    } finally {
      if (mounted) {
        setState(() {
          _isDownloading = false;
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final controller = Get.find<DownloadController>();

    return Scaffold(
      appBar: AppBar(
        title: const Text('Settings'),
        actions: [
          IconButton(
            icon: const Icon(Icons.list),
            onPressed: () {
              Get.to(() => const DownloadPage());
            },
            tooltip: 'Xem danh sách download',
          ),
        ],
      ),
      body: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Card(
              elevation: 2,
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text(
                      'Tải file ngầm',
                      style: TextStyle(
                        fontSize: 18,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    const SizedBox(height: 8),
                    const Text(
                      'Bật tính năng này để tự động tải file ngầm khi có kết nối mạng.',
                      style: TextStyle(fontSize: 14),
                    ),
                    const SizedBox(height: 16),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        const Text(
                          'Trạng thái:',
                          style: TextStyle(fontSize: 16),
                        ),
                        if (_isDownloading)
                          const Row(
                            children: [
                              SizedBox(
                                width: 16,
                                height: 16,
                                child: CircularProgressIndicator(strokeWidth: 2),
                              ),
                              SizedBox(width: 8),
                              Text('Đang khởi động...'),
                            ],
                          )
                        else
                          const Text(
                            'Sẵn sàng',
                            style: TextStyle(
                              fontSize: 16,
                              fontWeight: FontWeight.bold,
                              color: Colors.green,
                            ),
                          ),
                      ],
                    ),
                    const SizedBox(height: 16),
                    SizedBox(
                      width: double.infinity,
                      child: ElevatedButton.icon(
                        onPressed: _isDownloading ? null : _toggleBackgroundDownload,
                        icon: Icon(_isDownloading ? Icons.hourglass_empty : Icons.cloud_download),
                        label: Text(_isDownloading ? 'Đang xử lý...' : 'Bật tải file ngầm'),
                        style: ElevatedButton.styleFrom(
                          padding: const EdgeInsets.symmetric(vertical: 16),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 24),
            Card(
              elevation: 2,
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text(
                      'Thông tin',
                      style: TextStyle(
                        fontSize: 18,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    const SizedBox(height: 8),
                    Text('User ID: ${controller.userId}'),
                    const SizedBox(height: 8),
                    ElevatedButton.icon(
                      onPressed: () {
                        Get.to(() => const DownloadPage());
                      },
                      icon: const Icon(Icons.list),
                      label: const Text('Xem danh sách download'),
                      style: ElevatedButton.styleFrom(
                        padding: const EdgeInsets.symmetric(vertical: 12),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
