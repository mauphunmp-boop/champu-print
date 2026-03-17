// lib/screens/print_confirm_screen.dart
// Màn hình xác nhận và preview trước khi in

import 'package:flutter/material.dart';
import '../models/order_item.dart';
import '../services/print_service.dart';
import '../services/settings_service.dart';
import '../widgets/label_preview.dart';

class PrintConfirmScreen extends StatefulWidget {
  final Order order;

  const PrintConfirmScreen({super.key, required this.order});

  @override
  State<PrintConfirmScreen> createState() => _PrintConfirmScreenState();
}

class _PrintConfirmScreenState extends State<PrintConfirmScreen> {
  bool _isPrinting = false;
  String? _printStatus;
  bool _printSuccess = false;
  late List<LabelData> _labels;

  @override
  void initState() {
    super.initState();
    _buildLabels();
  }

  void _buildLabels() {
    _labels = [];
    int idx = 1;
    int total = widget.order.items.fold(0, (s, i) => s + i.quantity);
    for (final item in widget.order.items) {
      for (int q = 0; q < item.quantity; q++) {
        _labels.add(LabelData(
          sourceApp: widget.order.sourceApp,
          orderId: widget.order.orderId,
          printedAt: DateTime.now(),
          item: item,
          itemIndex: idx++,
          totalItems: total,
        ));
      }
    }
  }

  Future<void> _doPrint() async {
    setState(() {
      _isPrinting = true;
      _printStatus = 'Đang kết nối máy in...';
    });

    final settings = await SettingsService.getInstance();
    if (!settings.isConfigured) {
      setState(() {
        _isPrinting = false;
        _printStatus = '⚠️ Chưa cấu hình IP máy in. Vào Cài đặt để nhập IP.';
      });
      return;
    }

    final printer = PrintService(
      printerIp: settings.printerIp,
      printerPort: settings.printerPort,
      labelWidthMm: settings.labelWidth,
      labelHeightMm: settings.labelHeight,
    );

    setState(() => _printStatus = 'Đang in ${_labels.length} tem...');

    final result = await printer.printOrder(widget.order);

    setState(() {
      _isPrinting = false;
      _printSuccess = result.success;
      _printStatus = result.message;
    });

    if (result.success) {
      await Future.delayed(const Duration(seconds: 2));
      if (mounted) Navigator.of(context).pop(true);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF5F5F5),
      appBar: AppBar(
        backgroundColor: Colors.black87,
        foregroundColor: Colors.white,
        title: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'In tem: ${widget.order.sourceApp}',
              style: const TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
            ),
            if (widget.order.orderId != null)
              Text(
                '#${widget.order.orderId} • ${_labels.length} tem',
                style: const TextStyle(fontSize: 12, color: Colors.white70),
              ),
          ],
        ),
        actions: [
          IconButton(
            icon: const Icon(Icons.close),
            onPressed: () => Navigator.of(context).pop(false),
          ),
        ],
      ),
      body: Column(
        children: [
          // Status bar
          if (_printStatus != null)
            Container(
              width: double.infinity,
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
              color: _printSuccess
                  ? Colors.green.shade100
                  : _isPrinting
                      ? Colors.blue.shade50
                      : Colors.orange.shade100,
              child: Row(
                children: [
                  if (_isPrinting)
                    const SizedBox(
                      width: 16,
                      height: 16,
                      child: CircularProgressIndicator(strokeWidth: 2),
                    )
                  else
                    Icon(
                      _printSuccess ? Icons.check_circle : Icons.info_outline,
                      size: 16,
                      color: _printSuccess ? Colors.green : Colors.orange,
                    ),
                  const SizedBox(width: 8),
                  Text(_printStatus!, style: const TextStyle(fontSize: 13)),
                ],
              ),
            ),

          // Preview tem
          Expanded(
            child: ListView(
              padding: const EdgeInsets.all(16),
              children: [
                // Raw text debug (collapsible)
                _RawTextDebug(rawText: widget.order.rawText),
                const SizedBox(height: 12),

                // Preview từng tem
                ..._labels.map((label) => Padding(
                      padding: const EdgeInsets.only(bottom: 16),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Padding(
                            padding: const EdgeInsets.only(bottom: 6),
                            child: Text(
                              'Tem ${label.itemIndex}/${label.totalItems}',
                              style: const TextStyle(
                                fontSize: 12,
                                fontWeight: FontWeight.w600,
                                color: Colors.black54,
                              ),
                            ),
                          ),
                          LabelPreviewCard(label: label),
                        ],
                      ),
                    )),
              ],
            ),
          ),

          // Bottom buttons
          Container(
            padding: const EdgeInsets.fromLTRB(16, 12, 16, 24),
            decoration: const BoxDecoration(
              color: Colors.white,
              border: Border(top: BorderSide(color: Color(0xFFE0E0E0))),
            ),
            child: Row(
              children: [
                Expanded(
                  child: OutlinedButton(
                    onPressed: _isPrinting
                        ? null
                        : () => Navigator.of(context).pop(false),
                    style: OutlinedButton.styleFrom(
                      padding: const EdgeInsets.symmetric(vertical: 14),
                    ),
                    child: const Text('Bỏ qua'),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  flex: 2,
                  child: ElevatedButton.icon(
                    onPressed: _isPrinting ? null : _doPrint,
                    icon: _isPrinting
                        ? const SizedBox(
                            width: 18,
                            height: 18,
                            child: CircularProgressIndicator(
                              strokeWidth: 2,
                              color: Colors.white,
                            ),
                          )
                        : const Icon(Icons.print),
                    label: Text(
                      _isPrinting ? 'Đang in...' : 'In ${_labels.length} tem',
                      style: const TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
                    ),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: Colors.black87,
                      foregroundColor: Colors.white,
                      padding: const EdgeInsets.symmetric(vertical: 14),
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
}

/// Widget hiển thị raw text để debug (có thể thu gọn)
class _RawTextDebug extends StatefulWidget {
  final String rawText;
  const _RawTextDebug({required this.rawText});

  @override
  State<_RawTextDebug> createState() => _RawTextDebugState();
}

class _RawTextDebugState extends State<_RawTextDebug> {
  bool _expanded = false;

  @override
  Widget build(BuildContext context) {
    return Card(
      child: Column(
        children: [
          ListTile(
            dense: true,
            leading: const Icon(Icons.text_snippet_outlined, size: 18),
            title: const Text('Raw text từ app food',
                style: TextStyle(fontSize: 13)),
            subtitle: Text('${widget.rawText.length} ký tự',
                style: const TextStyle(fontSize: 11)),
            trailing: Icon(_expanded ? Icons.expand_less : Icons.expand_more),
            onTap: () => setState(() => _expanded = !_expanded),
          ),
          if (_expanded)
            Container(
              width: double.infinity,
              padding: const EdgeInsets.fromLTRB(12, 0, 12, 12),
              child: SelectableText(
                widget.rawText,
                style: const TextStyle(
                    fontSize: 10,
                    fontFamily: 'monospace',
                    color: Colors.black54),
              ),
            ),
        ],
      ),
    );
  }
}
