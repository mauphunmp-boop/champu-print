// lib/services/print_service.dart
// Gửi lệnh ZPL đến máy in Xprinter XP-365B qua TCP port 9100
// Khổ nhãn: 50x30mm

import 'dart:io';
import 'dart:convert';
import '../models/order_item.dart';

class PrintService {
  final String printerIp;
  final int printerPort;
  final int labelWidthMm;
  final int labelHeightMm;

  // Dots per mm cho máy in 203dpi: 203/25.4 ≈ 8 dots/mm
  static const int dpm = 8; // dots per mm

  PrintService({
    required this.printerIp,
    this.printerPort = 9100,
    this.labelWidthMm = 50,
    this.labelHeightMm = 30,
  });

  int get labelWidthDots => labelWidthMm * dpm;   // 400 dots
  int get labelHeightDots => labelHeightMm * dpm; // 240 dots

  /// Test kết nối máy in
  Future<bool> testConnection() async {
    try {
      final socket = await Socket.connect(
        printerIp,
        printerPort,
        timeout: const Duration(seconds: 5),
      );
      await socket.close();
      return true;
    } catch (e) {
      return false;
    }
  }

  /// In tất cả tem của một đơn hàng
  Future<PrintResult> printOrder(Order order) async {
    final labels = <LabelData>[];
    int labelIndex = 1;
    int totalLabels = order.items.fold(0, (sum, item) => sum + item.quantity);

    for (final item in order.items) {
      for (int q = 0; q < item.quantity; q++) {
        labels.add(LabelData(
          sourceApp: order.sourceApp,
          orderId: order.orderId,
          printedAt: DateTime.now(),
          item: item,
          itemIndex: labelIndex++,
          totalItems: totalLabels,
        ));
      }
    }

    return await _sendLabels(labels);
  }

  /// In lại 1 tem cụ thể
  Future<PrintResult> printSingleLabel(LabelData label) async {
    return await _sendLabels([label]);
  }

  Future<PrintResult> _sendLabels(List<LabelData> labels) async {
    Socket? socket;
    try {
      socket = await Socket.connect(
        printerIp,
        printerPort,
        timeout: const Duration(seconds: 8),
      );

      final StringBuffer zplBuffer = StringBuffer();
      for (final label in labels) {
        zplBuffer.write(_buildZpl(label));
      }

      socket.write(zplBuffer.toString());
      await socket.flush();
      await Future.delayed(const Duration(milliseconds: 500));
      await socket.close();

      return PrintResult(
        success: true,
        labelCount: labels.length,
        message: 'Đã in ${labels.length} tem thành công',
      );
    } catch (e) {
      return PrintResult(
        success: false,
        labelCount: 0,
        message: 'Lỗi kết nối máy in: $e',
        error: e.toString(),
      );
    } finally {
      socket?.destroy();
    }
  }

  // ─────────────────────────────────────────────────────
  // Tạo ZPL cho 1 tem nhãn 50x30mm
  // Layout:
  //   [CHAMPU]  [App]  [HH:MM]
  //   ─────────────────────────
  //   Tên món (in đậm, lớn)
  //   • Option 1
  //   • Option 2
  //   ─────────────────────────
  //   #Mã đơn          X/Y
  // ─────────────────────────────────────────────────────
  String _buildZpl(LabelData label) {
    final w = labelWidthDots;   // 400
    final h = labelHeightDots;  // 240

    final timeStr = _formatTime(label.printedAt);
    final appShort = _shortAppName(label.sourceApp);
    final orderId = label.orderId ?? '';
    final itemName = label.item.name;
    final options = label.item.optionLines;
    final itemCounter = '${label.itemIndex}/${label.totalItems}';

    // Font sizes (ZPL font A: 9x5 dot per char / scale)
    // Dùng font ^A0 (scalable)
    final sb = StringBuffer();

    sb.write('^XA'); // Start label

    // ── Label size & gap ──
    sb.write('^PW$w');          // Print width
    sb.write('^LL$h');          // Label length
    sb.write('^LH0,0');         // Label home
    sb.write('^CI28');          // UTF-8 encoding

    // ── Header: CHAMPU | App | Giờ ──
    sb.write('^FO4,4^A0N,16,16^FDCHAMPU^FS');
    sb.write('^FO${w ~/ 2 - 20},4^A0N,16,16^FD$appShort^FS');
    sb.write('^FO${w - 80},4^A0N,16,16^FD$timeStr^FS');

    // ── Divider ──
    sb.write('^FO0,22^GB$w,1,1^FS');

    // ── Tên món (lớn, đậm) ──
    // Nếu tên dài > 18 ký tự, dùng font nhỏ hơn
    int nameFontSize = itemName.length > 16 ? 18 : 22;
    String nameWrapped = _wrapText(itemName, nameFontSize == 22 ? 18 : 22);
    int nameLines = nameWrapped.split('\n').length;

    int y = 28;
    for (final nameLine in nameWrapped.split('\n')) {
      sb.write('^FO4,$y^A0N,$nameFontSize,$nameFontSize^FD$nameLine^FS');
      y += nameFontSize + 2;
    }

    // ── Options ──
    int optFontSize = 14;
    for (final opt in options) {
      if (y > h - 20) break; // Không tràn viền dưới
      final optWrapped = _wrapText('• $opt', 28);
      for (final optLine in optWrapped.split('\n')) {
        if (y > h - 20) break;
        sb.write('^FO4,$y^A0N,$optFontSize,$optFontSize^FD$optLine^FS');
        y += optFontSize + 1;
      }
    }

    // ── Divider ──
    sb.write('^FO0,${h - 20}^GB$w,1,1^FS');

    // ── Footer: Mã đơn | Số thứ tự ──
    if (orderId.isNotEmpty) {
      sb.write('^FO4,${h - 16}^A0N,13,13^FD#$orderId^FS');
    }
    sb.write('^FO${w - 48},${h - 16}^A0N,13,13^FDMon $itemCounter^FS');

    sb.write('^XZ'); // End label

    return sb.toString();
  }

  String _formatTime(DateTime dt) {
    final h = dt.hour.toString().padLeft(2, '0');
    final m = dt.minute.toString().padLeft(2, '0');
    return '$h:$m';
  }

  String _shortAppName(String app) {
    if (app.toLowerCase().contains('grab')) return 'Grab';
    if (app.toLowerCase().contains('shopee')) return 'Shopee';
    if (app.toLowerCase().contains('be')) return 'Be';
    if (app.toLowerCase().contains('xanh')) return 'XanhNgon';
    return app.length > 8 ? app.substring(0, 8) : app;
  }

  /// Wrap text thô theo số ký tự tối đa mỗi dòng
  String _wrapText(String text, int maxChars) {
    if (text.length <= maxChars) return text;
    final words = text.split(' ');
    final lines = <String>[];
    String current = '';
    for (final word in words) {
      if ((current + (current.isEmpty ? '' : ' ') + word).length <= maxChars) {
        current += (current.isEmpty ? '' : ' ') + word;
      } else {
        if (current.isNotEmpty) lines.add(current);
        current = word.length > maxChars ? word.substring(0, maxChars) : word;
      }
    }
    if (current.isNotEmpty) lines.add(current);
    return lines.take(2).join('\n'); // Tối đa 2 dòng
  }
}

class PrintResult {
  final bool success;
  final int labelCount;
  final String message;
  final String? error;

  PrintResult({
    required this.success,
    required this.labelCount,
    required this.message,
    this.error,
  });
}
