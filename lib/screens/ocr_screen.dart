// lib/screens/ocr_screen.dart
// Màn hình OCR: chọn ảnh → nhận diện → xác nhận in

import 'dart:io';
import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import '../services/ocr_service.dart';
import '../services/order_parser.dart';
import 'print_confirm_screen.dart';

class OcrScreen extends StatefulWidget {
  const OcrScreen({super.key});

  @override
  State<OcrScreen> createState() => _OcrScreenState();
}

class _OcrScreenState extends State<OcrScreen> {
  final _ocrService = OcrService();
  final _picker = ImagePicker();
  File? _selectedImage;
  bool _processing = false;
  String? _status;

  Future<void> _pickImage(ImageSource source) async {
    try {
      final picked = await _picker.pickImage(source: source, imageQuality: 90);
      if (picked == null) return;

      setState(() {
        _selectedImage = File(picked.path);
        _processing = true;
        _status = 'Đang nhận diện text...';
      });

      final result = await _ocrService.recognizeFromFile(_selectedImage!);

      if (!result.success || result.rawText.isEmpty) {
        setState(() {
          _processing = false;
          _status = '❌ Không nhận diện được text. Thử chụp rõ hơn.';
        });
        return;
      }

      setState(() => _status = 'Đang phân tích đơn hàng...');

      // Auto-detect app từ nội dung
      final sourceApp = _detectAppFromText(result.rawText);
      final order = OrderParser.parse(result.rawText, sourceApp);

      setState(() {
        _processing = false;
        _status = null;
      });

      if (order.items.isEmpty) {
        setState(() {
          _status = '⚠️ Không tìm thấy món ăn. '
              'Text đọc được: ${result.rawText.length} ký tự. '
              'Thử chụp rõ hơn hoặc chụp toàn màn hình đơn hàng.';
        });
        return;
      }

      if (mounted) {
        Navigator.of(context).push(
          MaterialPageRoute(
            builder: (_) => PrintConfirmScreen(order: order),
          ),
        );
      }
    } catch (e) {
      setState(() {
        _processing = false;
        _status = '❌ Lỗi: $e';
      });
    }
  }

  String _detectAppFromText(String text) {
    final lower = text.toLowerCase();
    if (lower.contains('grab')) return 'GrabFood';
    if (lower.contains('shopee')) return 'ShopeeFood';
    if (lower.contains('be food') || lower.contains('beamin')) return 'BeFood';
    if (lower.contains('xanh ngon')) return 'Xanh Ngon';
    if (lower.contains('baemin')) return 'Baemin';
    return 'Food App';
  }

  @override
  void dispose() {
    _ocrService.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('In từ ảnh (OCR)',
            style: TextStyle(fontWeight: FontWeight.bold)),
        backgroundColor: Colors.black87,
        foregroundColor: Colors.white,
      ),
      body: Padding(
        padding: const EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            // Instruction
            Container(
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: Colors.blue.shade50,
                borderRadius: BorderRadius.circular(12),
                border: Border.all(color: Colors.blue.shade200),
              ),
              child: const Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text('📱 Cách sử dụng:',
                      style: TextStyle(fontWeight: FontWeight.bold)),
                  SizedBox(height: 8),
                  Text(
                    '1. Mở app Grab/Shopee/Be xem chi tiết đơn hàng\n'
                    '2. Chụp màn hình (nút nguồn + giảm âm lượng)\n'
                    '3. Nhấn "Chọn từ thư viện" bên dưới\n'
                    '4. Xác nhận và in tem',
                    style: TextStyle(fontSize: 13, height: 1.6),
                  ),
                ],
              ),
            ),

            const SizedBox(height: 24),

            // Image preview
            if (_selectedImage != null)
              Expanded(
                child: ClipRRect(
                  borderRadius: BorderRadius.circular(12),
                  child: Image.file(
                    _selectedImage!,
                    fit: BoxFit.contain,
                  ),
                ),
              )
            else
              Expanded(
                child: Container(
                  decoration: BoxDecoration(
                    color: Colors.grey.shade100,
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(color: Colors.grey.shade300, width: 2),
                  ),
                  child: const Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Icon(Icons.image_outlined, size: 64, color: Colors.grey),
                      SizedBox(height: 12),
                      Text('Chưa có ảnh',
                          style: TextStyle(color: Colors.grey, fontSize: 16)),
                    ],
                  ),
                ),
              ),

            const SizedBox(height: 16),

            // Status
            if (_status != null)
              Container(
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: Colors.orange.shade50,
                  borderRadius: BorderRadius.circular(8),
                ),
                child: Row(
                  children: [
                    if (_processing)
                      const SizedBox(
                        width: 16,
                        height: 16,
                        child: CircularProgressIndicator(strokeWidth: 2),
                      )
                    else
                      const Icon(Icons.info_outline, size: 16),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text(_status!,
                          style: const TextStyle(fontSize: 13)),
                    ),
                  ],
                ),
              ),

            const SizedBox(height: 16),

            // Buttons
            ElevatedButton.icon(
              onPressed:
                  _processing ? null : () => _pickImage(ImageSource.gallery),
              icon: const Icon(Icons.photo_library),
              label: const Text('Chọn từ thư viện ảnh',
                  style: TextStyle(fontSize: 16)),
              style: ElevatedButton.styleFrom(
                backgroundColor: Colors.black87,
                foregroundColor: Colors.white,
                padding: const EdgeInsets.symmetric(vertical: 14),
              ),
            ),
            const SizedBox(height: 10),
            OutlinedButton.icon(
              onPressed:
                  _processing ? null : () => _pickImage(ImageSource.camera),
              icon: const Icon(Icons.camera_alt),
              label: const Text('Chụp ảnh màn hình ngay',
                  style: TextStyle(fontSize: 16)),
              style: OutlinedButton.styleFrom(
                padding: const EdgeInsets.symmetric(vertical: 14),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
