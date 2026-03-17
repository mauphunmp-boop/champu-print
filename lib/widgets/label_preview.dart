// lib/widgets/label_preview.dart
// Hiển thị preview tem nhãn 50x30mm trên màn hình để xác nhận trước khi in

import 'package:flutter/material.dart';
import '../models/order_item.dart';

class LabelPreviewCard extends StatelessWidget {
  final LabelData label;
  final VoidCallback? onReprint;

  const LabelPreviewCard({
    super.key,
    required this.label,
    this.onReprint,
  });

  @override
  Widget build(BuildContext context) {
    final timeStr = _formatTime(label.printedAt);
    final appName = _shortApp(label.sourceApp);
    final options = label.item.optionLines;

    return Container(
      // Tỉ lệ 50:30 = 5:3
      width: 280,
      height: 168,
      decoration: BoxDecoration(
        color: Colors.white,
        border: Border.all(color: Colors.black87, width: 1.5),
        borderRadius: BorderRadius.circular(4),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.15),
            blurRadius: 4,
            offset: const Offset(2, 2),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Header
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 3),
            decoration: const BoxDecoration(
              border: Border(bottom: BorderSide(color: Colors.black45)),
            ),
            child: Row(
              children: [
                const Text(
                  'CHAMPU',
                  style: TextStyle(
                    fontSize: 10,
                    fontWeight: FontWeight.w900,
                    letterSpacing: 0.5,
                  ),
                ),
                const Spacer(),
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 1),
                  decoration: BoxDecoration(
                    color: _appColor(label.sourceApp),
                    borderRadius: BorderRadius.circular(3),
                  ),
                  child: Text(
                    appName,
                    style: const TextStyle(
                      fontSize: 8,
                      color: Colors.white,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ),
                const SizedBox(width: 4),
                Text(
                  timeStr,
                  style: const TextStyle(fontSize: 9, color: Colors.black54),
                ),
              ],
            ),
          ),

          // Tên món
          Padding(
            padding: const EdgeInsets.fromLTRB(6, 4, 6, 2),
            child: Text(
              label.item.name,
              style: const TextStyle(
                fontSize: 13,
                fontWeight: FontWeight.w800,
                height: 1.2,
              ),
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
            ),
          ),

          // Options
          Expanded(
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 6),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: options
                    .take(4) // Hiển thị tối đa 4 options
                    .map((opt) => Text(
                          '• $opt',
                          style: const TextStyle(
                            fontSize: 9,
                            color: Colors.black87,
                            height: 1.3,
                          ),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ))
                    .toList(),
              ),
            ),
          ),

          // Footer
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 3),
            decoration: const BoxDecoration(
              border: Border(top: BorderSide(color: Colors.black45)),
            ),
            child: Row(
              children: [
                if (label.orderId != null)
                  Text(
                    '#${label.orderId}',
                    style: const TextStyle(
                      fontSize: 8,
                      color: Colors.black54,
                      fontFamily: 'monospace',
                    ),
                  ),
                const Spacer(),
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 5, vertical: 1),
                  decoration: BoxDecoration(
                    color: Colors.black87,
                    borderRadius: BorderRadius.circular(3),
                  ),
                  child: Text(
                    'Món ${label.itemIndex}/${label.totalItems}',
                    style: const TextStyle(
                      fontSize: 9,
                      color: Colors.white,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  String _formatTime(DateTime dt) {
    final h = dt.hour.toString().padLeft(2, '0');
    final m = dt.minute.toString().padLeft(2, '0');
    return '$h:$m';
  }

  String _shortApp(String app) {
    if (app.toLowerCase().contains('grab')) return 'Grab';
    if (app.toLowerCase().contains('shopee')) return 'Shopee';
    if (app.toLowerCase().contains('be')) return 'Be';
    if (app.toLowerCase().contains('xanh')) return 'XN';
    if (app.toLowerCase().contains('baemin')) return 'Baemin';
    return app.length > 6 ? app.substring(0, 6) : app;
  }

  Color _appColor(String app) {
    if (app.toLowerCase().contains('grab')) return const Color(0xFF00B14F);
    if (app.toLowerCase().contains('shopee')) return const Color(0xFFEE4D2D);
    if (app.toLowerCase().contains('be')) return const Color(0xFF1A73E8);
    if (app.toLowerCase().contains('baemin')) return const Color(0xFF3AC5C9);
    return Colors.grey.shade700;
  }
}
