// lib/services/order_parser.dart
// Parser linh hoạt - KHÔNG hard-code layout của từng app
// Nguyên tắc: lấy toàn bộ text → nhóm theo món → giữ nguyên nội dung

import '../models/order_item.dart';

class OrderParser {
  /// Parse raw text (từ Accessibility hoặc OCR) thành Order
  /// sourceApp: tên app đã detect được
  static Order parse(String rawText, String sourceApp) {
    final lines = _splitLines(rawText);
    final orderId = _extractOrderId(lines);
    final items = _parseItems(lines);

    return Order(
      orderId: orderId,
      sourceApp: sourceApp,
      receivedAt: DateTime.now(),
      items: items,
      rawText: rawText,
    );
  }

  // ─────────────────────────────────────────────────────
  // BƯỚC 1: Tách dòng & làm sạch
  // ─────────────────────────────────────────────────────
  static List<String> _splitLines(String text) {
    return text
        .split('\n')
        .map((l) => l.trim())
        .where((l) => l.isNotEmpty)
        .toList();
  }

  // ─────────────────────────────────────────────────────
  // BƯỚC 2: Tìm mã đơn hàng
  // Pattern: GF-205, SF-123, BE-456, hoặc số thuần
  // ─────────────────────────────────────────────────────
  static String? _extractOrderId(List<String> lines) {
    final patterns = [
      RegExp(r'\b([A-Z]{1,4}-\d{2,6})\b'),        // GF-205, SF-123
      RegExp(r'[Mm][ã\u00e3]\s+[đĐ]\w*[:\s]+(\S+)'), // Mã đơn: ...
      RegExp(r'[Oo]rder\s*[#:]?\s*(\S+)'),           // Order #123
      RegExp(r'[Đđ][oơ]n\s*[#:]?\s*(\d+\S*)'),       // Đơn #123
    ];

    for (final line in lines) {
      for (final pattern in patterns) {
        final match = pattern.firstMatch(line);
        if (match != null) {
          return match.group(1) ?? match.group(0);
        }
      }
    }
    return null;
  }

  // ─────────────────────────────────────────────────────
  // BƯỚC 3: Parse danh sách món
  // Chiến lược: tìm dòng "Nx Tên món" → gom tất cả dòng
  // tiếp theo cho đến khi gặp món kế tiếp hoặc kết thúc
  // ─────────────────────────────────────────────────────
  static List<OrderItem> _parseItems(List<String> lines) {
    final items = <OrderItem>[];
    
    // Các dòng cần bỏ qua (footer, tổng tiền, phí...)
    final skipPatterns = [
      RegExp(r'[Gg]i[áa]\s+tr[ị]'),          // Giá trị đơn hàng
      RegExp(r'[Tt]h[uú]ế'),                   // Thuế
      RegExp(r'[Pp]h[íi]\s+[Dd][Vv]'),         // Phí DV
      RegExp(r'[Tt]ổng'),                       // Tổng
      RegExp(r'[Gg]i[aả]m\s+gi[áa]'),          // Giảm giá
      RegExp(r'[Gg]iao\s+h[àa]ng'),             // Giao hàng
      RegExp(r'[Tt]hu\s+nh[aậ]p'),              // Thu nhập quán
      RegExp(r'[Bb]ao\s+g[oồ]m'),               // Bao gồm thuế
      RegExp(r'^\d+[đd]$'),                     // Chỉ là số tiền
      RegExp(r'^[\d,.]+[đd]?$'),                // Chỉ là số
      RegExp(r'[Cc]hi\s+ti[eế]t\s+[mM][oó]n'), // Chi tiết món ăn (N món)
      RegExp(r'[Ll][àa]m\s+xong'),              // Làm xong đơn
      RegExp(r'[Đđ][áa]\s+l[àa]m\s+xong'),     // Đã làm xong
    ];

    // Pattern nhận dạng dòng bắt đầu của 1 món
    // Hỗ trợ: "1x", "1 x", "1×", "1 ×", hoặc dòng có giá cuối
    final itemStartPattern = RegExp(
      r'^(\d+)\s*[xXxX×✕]\s+(.+?)(?:\s+[\d.,]+[đd]?\s*)?$',
    );
    // Pattern phụ: dòng có giá ở cuối (dùng cho ShopeeFood/Be không có "1x")
    final itemWithPricePattern = RegExp(
      r'^(.{3,40}?)\s+([\d.,]{4,})\s*$',
    );

    int i = 0;
    while (i < lines.length) {
      final line = lines[i];

      // Kiểm tra skip
      if (_shouldSkip(line, skipPatterns)) {
        i++;
        continue;
      }

      // Thử match pattern "1x Tên món"
      final m = itemStartPattern.firstMatch(line);
      if (m != null) {
        final qty = int.tryParse(m.group(1)!) ?? 1;
        final name = _cleanItemName(m.group(2)!);
        
        // Gom các dòng option tiếp theo
        final options = <OrderOption>[];
        String? note;
        i++;
        
        while (i < lines.length) {
          final optLine = lines[i];
          
          // Dừng nếu gặp món mới
          if (itemStartPattern.hasMatch(optLine)) break;
          // Dừng nếu gặp footer
          if (_shouldSkip(optLine, skipPatterns)) break;
          // Dừng nếu gặp separator rõ ràng
          if (optLine.startsWith('---') || optLine.startsWith('===')) break;

          // Parse option line
          final opt = _parseOptionLine(optLine);
          if (opt != null) {
            if (opt.label.toLowerCase().contains('ghi chú') ||
                opt.label.toLowerCase().contains('note')) {
              note = opt.value;
            } else {
              options.add(opt);
            }
          }
          i++;
        }

        items.add(OrderItem(
          quantity: qty,
          name: name,
          options: options,
          note: note,
        ));
        continue;
      }

      i++;
    }

    // Nếu không parse được gì → thử fallback bằng price pattern
    if (items.isEmpty) {
      return _fallbackParse(lines, itemWithPricePattern, skipPatterns);
    }

    return items;
  }

  // ─────────────────────────────────────────────────────
  // Parse 1 dòng option
  // Hỗ trợ nhiều format:
  //   "• 500ml"               → Size: 500ml
  //   "SIZE 2:"               → (header, bỏ qua)
  //   "• 70% Ngọt (ngọt vừa)" → Độ ngọt: 70% Ngọt
  //   "TOPPING"               → (header)
  //   "Trân châu trắng"       → (value của header trước)
  //   "Size: 500ml"           → Size: 500ml
  // ─────────────────────────────────────────────────────
  static String? _lastHeader; // Track header hiện tại

  static OrderOption? _parseOptionLine(String line) {
    // Dòng header thuần (ALL CAPS hoặc kết thúc bằng ":")
    final headerPattern = RegExp(r'^([A-ZĐỘÀÁẢÃẠĂẮẶẲẴẰÂẤẬẨẪÀÉÈẺẼẸÊẾỀỂỄỆÍÌỈĨỊÓÒỎÕỌÔỐỒỔỖỘƠỚỜỞỠỢÚÙỦŨỤƯỨỪỬỮỰÝỲỶỸỴ\s]+):?\s*$');
    if (headerPattern.hasMatch(line) && !line.startsWith('•')) {
      _lastHeader = _normalizeHeader(line.replaceAll(':', '').trim());
      return null; // Header line, không tạo option
    }

    // Dòng có format "Label: Value"
    final colonPattern = RegExp(r'^(.+?):\s+(.+)$');
    final cm = colonPattern.firstMatch(line);
    if (cm != null) {
      final label = _normalizeHeader(cm.group(1)!.replaceAll('•', '').trim());
      final value = cm.group(2)!.trim();
      _lastHeader = null;
      return OrderOption(label: label, value: value);
    }

    // Dòng bắt đầu bằng "•" (bullet value)
    if (line.startsWith('•') || line.startsWith('-') || line.startsWith('–')) {
      final value = line.replaceFirst(RegExp(r'^[•\-–]\s*'), '').trim();
      // Loại bỏ giá tiền ở cuối nếu có
      final valueClean = value.replaceAll(RegExp(r'\s+[\d.,]+[đd]?\s*$'), '').trim();
      if (valueClean.isEmpty) return null;
      
      final label = _lastHeader ?? _inferLabel(valueClean);
      return OrderOption(label: label, value: valueClean);
    }

    // Dòng value thuần (theo sau header)
    if (_lastHeader != null) {
      final valueClean = line.replaceAll(RegExp(r'\s+[\d.,]+[đd]?\s*$'), '').trim();
      if (valueClean.isNotEmpty && !_looksLikePrice(line)) {
        final opt = OrderOption(label: _lastHeader!, value: valueClean);
        _lastHeader = null;
        return opt;
      }
    }

    return null;
  }

  // ─────────────────────────────────────────────────────
  // Fallback: Parse khi không có "1x" prefix
  // Dùng cho các app có format khác
  // ─────────────────────────────────────────────────────
  static List<OrderItem> _fallbackParse(
    List<String> lines,
    RegExp pricePattern,
    List<RegExp> skipPatterns,
  ) {
    final items = <OrderItem>[];
    // Tìm dòng có text và giá ở cuối → coi là tên món
    for (int i = 0; i < lines.length; i++) {
      final line = lines[i];
      if (_shouldSkip(line, skipPatterns)) continue;
      
      final m = pricePattern.firstMatch(line);
      if (m != null) {
        final name = _cleanItemName(m.group(1)!);
        if (name.length >= 3) {
          // Gom options
          final options = <OrderOption>[];
          int j = i + 1;
          while (j < lines.length && j < i + 10) {
            final opt = lines[j];
            if (pricePattern.hasMatch(opt) && !opt.startsWith('•')) break;
            if (_shouldSkip(opt, skipPatterns)) break;
            final o = _parseOptionLine(opt);
            if (o != null) options.add(o);
            j++;
          }
          items.add(OrderItem(
            quantity: 1,
            name: name,
            options: options,
          ));
          i = j - 1;
        }
      }
    }
    return items;
  }

  // ─────────────────────────────────────────────────────
  // Helpers
  // ─────────────────────────────────────────────────────

  static bool _shouldSkip(String line, List<RegExp> patterns) {
    return patterns.any((p) => p.hasMatch(line));
  }

  static bool _looksLikePrice(String line) {
    return RegExp(r'^[\d.,]+[đd]?\s*$').hasMatch(line.trim());
  }

  static String _cleanItemName(String name) {
    // Bỏ giá tiền cuối: "Cà phê kem muối  38.000đ" → "Cà phê kem muối"
    return name
        .replaceAll(RegExp(r'\s+[\d.,]+\.?\d*[đd]?\s*$'), '')
        .replaceAll(RegExp(r'^\d+\s*[xX×]\s*'), '')
        .trim();
  }

  static String _normalizeHeader(String header) {
    final map = {
      RegExp(r'[Ss][Ii][Zz][Ee]\s*\d*'): 'Size',
      RegExp(r'[Tt][Oo][Pp][Pp][Ii][Nn][Gg]'): 'Topping',
      RegExp(r'[Nn][Gg][Ọo][Tt]|[Ss][Ww][Ee][Ee][Tt]'): 'Độ ngọt',
      RegExp(r'[Đđ][Áá]'): 'Đá',
      RegExp(r'[Gg][Hh][Ii]\s+[Cc][Hh][Úú]'): 'Ghi chú',
      RegExp(r'[Nn][Oo][Tt][Ee]'): 'Ghi chú',
    };
    for (final entry in map.entries) {
      if (entry.key.hasMatch(header)) return entry.value;
    }
    // Capitalize first letter
    if (header.isEmpty) return header;
    return header[0].toUpperCase() + header.substring(1).toLowerCase();
  }

  static String _inferLabel(String value) {
    // Đoán nhãn dựa vào giá trị
    if (RegExp(r'\d+\s*ml').hasMatch(value)) return 'Size';
    if (RegExp(r'\d+%').hasMatch(value)) return 'Độ ngọt';
    if (RegExp(r'[Nn]g[oọ]t|[íi]t\s+ng[oọ]t|[Kk]h[oô]ng\s+ng[oọ]t').hasMatch(value)) return 'Độ ngọt';
    if (RegExp(r'[íi]t\s+[đĐd][áa]|[Kk]h[oô]ng\s+[đĐd][áa]|[Nn]hi[eề]u\s+[đĐd][áa]').hasMatch(value)) return 'Đá';
    if (RegExp(r'[Cc]h[aâ]u|[Pp]udding|[Jj]elly|[Kk]onjac').hasMatch(value)) return 'Topping';
    return 'Tùy chọn';
  }
}
