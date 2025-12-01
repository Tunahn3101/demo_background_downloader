import 'package:background_downloader/background_downloader.dart';
import 'package:flutter/material.dart';
import 'package:get/get.dart';

import '../controllers/download_controller.dart';

class DownloadPage extends StatelessWidget {
  const DownloadPage({super.key});

  @override
  Widget build(BuildContext context) {
    final controller = Get.find<DownloadController>();

    return Scaffold(
      appBar: AppBar(
        title: Text('Downloads - user: ${controller.userId}'),
        actions: [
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
      body: Obx(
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
                    Align(
                      alignment: Alignment.centerRight,
                      child: TextButton.icon(
                        onPressed: () => controller.startSingleDownloadFromUi(item),
                        icon: const Icon(Icons.download),
                        label: const Text('Tải lại file này'),
                      ),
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
