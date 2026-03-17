// lib/screens/home_screen.dart
import 'package:flutter/material.dart';
import '../services/accessibility_service.dart';
import '../services/order_parser.dart';
import '../services/settings_service.dart';
import 'print_confirm_screen.dart';
import 'ocr_screen.dart';
import 'settings_screen.dart';

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> with WidgetsBindingObserver {
  bool _a11yEnabled = false;
  bool _printerConfigured = false;
  bool _listening = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _checkStatus();
    _startListening();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) {
      _checkStatus(); // Re-check khi quay về app
    }
  }

  Future<void> _checkStatus() async {
    final a11y = await AccessibilityBridge.isEnabled();
    final settings = await SettingsService.getInstance();
    setState(() {
      _a11yEnabled = a11y;
      _printerConfigured = settings.isConfigured;
    });
  }

  void _startListening() {
    if (_listening) return;
    _listening = true;
    AccessibilityBridge.orderStream.listen((event) {
      _onOrderDetected(event);
    });
  }

  void _onOrderDetected(OrderDetectedEvent event) async {
    final settings = await SettingsService.getInstance();
    if (!settings.autoPrompt) return;
    if (!mounted) return;

    final order = OrderParser.parse(event.rawText, event.sourceApp);
    if (order.items.isEmpty) return;

    // Hiện dialog hỏi in
    showModalBottomSheet(
      context: context,
      isDismissible: true,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (_) => _PrintPromptSheet(
        order: order,
        onPrint: () {
          Navigator.pop(context);
          Navigator.push(
            context,
            MaterialPageRoute(
              builder: (_) => PrintConfirmScreen(order: order),
            ),
          );
        },
      ),
    );
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF5F5F5),
      appBar: AppBar(
        backgroundColor: Colors.black87,
        foregroundColor: Colors.white,
        title: const Row(
          children: [
            Text('☕', style: TextStyle(fontSize: 22)),
            SizedBox(width: 8),
            Text('CHAMPU Print',
                style: TextStyle(fontWeight: FontWeight.w900, letterSpacing: 1)),
          ],
        ),
        actions: [
          IconButton(
            icon: const Icon(Icons.settings),
            onPressed: () async {
              await Navigator.push(
                context,
                MaterialPageRoute(builder: (_) => const SettingsScreen()),
              );
              _checkStatus();
            },
          ),
        ],
      ),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          // Status card
          _StatusCard(
            a11yEnabled: _a11yEnabled,
            printerConfigured: _printerConfigured,
            onFixA11y: () async {
              await AccessibilityBridge.openSettings();
              await Future.delayed(const Duration(seconds: 2));
              _checkStatus();
            },
            onFixPrinter: () async {
              await Navigator.push(
                context,
                MaterialPageRoute(builder: (_) => const SettingsScreen()),
              );
              _checkStatus();
            },
          ),

          const SizedBox(height: 20),

          // Active indicator
          if (_a11yEnabled)
            Container(
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: Colors.green.shade50,
                borderRadius: BorderRadius.circular(12),
                border: Border.all(color: Colors.green.shade200),
              ),
              child: const Row(
                children: [
                  Icon(Icons.sensors, color: Colors.green),
                  SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          '🟢 Đang theo dõi đơn hàng',
                          style: TextStyle(
                            fontWeight: FontWeight.bold,
                            color: Colors.green,
                          ),
                        ),
                        Text(
                          'Mở app Grab/Shopee/Be và xem đơn — '
                          'popup in sẽ tự hiện',
                          style: TextStyle(fontSize: 12, color: Colors.black54),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),

          const SizedBox(height: 20),

          // Quick actions
          const Text(
            'Công cụ thủ công',
            style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
          ),
          const SizedBox(height: 10),

          _ActionCard(
            icon: Icons.image_search,
            title: 'In từ ảnh (OCR)',
            subtitle: 'Chụp screenshot đơn hàng → nhận diện → in tem',
            color: Colors.blue,
            onTap: () => Navigator.push(
              context,
              MaterialPageRoute(builder: (_) => const OcrScreen()),
            ),
          ),

          const SizedBox(height: 10),

          _ActionCard(
            icon: Icons.edit_note,
            title: 'Nhập tay',
            subtitle: 'Tạo đơn thủ công khi các phương án trên không khả dụng',
            color: Colors.purple,
            onTap: () => _showManualEntry(),
          ),
        ],
      ),
    );
  }

  void _showManualEntry() {
    // Tạo đơn test để demo
    showDialog(
      context: context,
      builder: (_) => AlertDialog(
        title: const Text('Nhập tay'),
        content: const Text(
          'Tính năng nhập tay đang phát triển.\n'
          'Hiện tại hãy dùng OCR hoặc Accessibility Service.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('OK'),
          ),
        ],
      ),
    );
  }
}

class _StatusCard extends StatelessWidget {
  final bool a11yEnabled;
  final bool printerConfigured;
  final VoidCallback onFixA11y;
  final VoidCallback onFixPrinter;

  const _StatusCard({
    required this.a11yEnabled,
    required this.printerConfigured,
    required this.onFixA11y,
    required this.onFixPrinter,
  });

  @override
  Widget build(BuildContext context) {
    final allGood = a11yEnabled && printerConfigured;

    return Card(
      color: allGood ? Colors.green.shade50 : Colors.orange.shade50,
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Icon(
                  allGood ? Icons.check_circle : Icons.warning_amber,
                  color: allGood ? Colors.green : Colors.orange,
                ),
                const SizedBox(width: 8),
                Text(
                  allGood ? 'Sẵn sàng in' : 'Cần cấu hình thêm',
                  style: TextStyle(
                    fontWeight: FontWeight.bold,
                    color: allGood ? Colors.green : Colors.orange,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 12),
            _StatusRow(
              ok: a11yEnabled,
              label: 'Accessibility Service',
              onFix: onFixA11y,
            ),
            const SizedBox(height: 6),
            _StatusRow(
              ok: printerConfigured,
              label: 'IP máy in đã cấu hình',
              onFix: onFixPrinter,
            ),
          ],
        ),
      ),
    );
  }
}

class _StatusRow extends StatelessWidget {
  final bool ok;
  final String label;
  final VoidCallback onFix;

  const _StatusRow({
    required this.ok,
    required this.label,
    required this.onFix,
  });

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Icon(
          ok ? Icons.check : Icons.close,
          size: 16,
          color: ok ? Colors.green : Colors.red,
        ),
        const SizedBox(width: 8),
        Expanded(child: Text(label, style: const TextStyle(fontSize: 13))),
        if (!ok)
          TextButton(
            onPressed: onFix,
            style: TextButton.styleFrom(
              padding: const EdgeInsets.symmetric(horizontal: 8),
              minimumSize: const Size(0, 28),
            ),
            child: const Text('Sửa', style: TextStyle(fontSize: 12)),
          ),
      ],
    );
  }
}

class _ActionCard extends StatelessWidget {
  final IconData icon;
  final String title;
  final String subtitle;
  final Color color;
  final VoidCallback onTap;

  const _ActionCard({
    required this.icon,
    required this.title,
    required this.subtitle,
    required this.color,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return Card(
      child: ListTile(
        onTap: onTap,
        leading: Container(
          width: 44,
          height: 44,
          decoration: BoxDecoration(
            color: color.withOpacity(0.1),
            borderRadius: BorderRadius.circular(10),
          ),
          child: Icon(icon, color: color),
        ),
        title: Text(title, style: const TextStyle(fontWeight: FontWeight.w600)),
        subtitle: Text(subtitle, style: const TextStyle(fontSize: 12)),
        trailing: const Icon(Icons.arrow_forward_ios, size: 14),
      ),
    );
  }
}

class _PrintPromptSheet extends StatelessWidget {
  final order;
  final VoidCallback onPrint;

  const _PrintPromptSheet({required this.order, required this.onPrint});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.all(24),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            width: 40,
            height: 4,
            decoration: BoxDecoration(
              color: Colors.grey.shade300,
              borderRadius: BorderRadius.circular(2),
            ),
          ),
          const SizedBox(height: 20),
          const Icon(Icons.print, size: 40, color: Colors.black87),
          const SizedBox(height: 12),
          Text(
            'In tem cho đơn ${order.sourceApp}?',
            style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
          ),
          if (order.orderId != null)
            Text(
              '#${order.orderId}',
              style: const TextStyle(color: Colors.black54),
            ),
          const SizedBox(height: 8),
          Text(
            '${order.totalItems} tem nhãn',
            style: const TextStyle(fontSize: 16, color: Colors.black87),
          ),
          const SizedBox(height: 24),
          Row(
            children: [
              Expanded(
                child: OutlinedButton(
                  onPressed: () => Navigator.pop(context),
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
                  onPressed: onPrint,
                  icon: const Icon(Icons.print),
                  label: const Text('In ngay',
                      style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold)),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: Colors.black87,
                    foregroundColor: Colors.white,
                    padding: const EdgeInsets.symmetric(vertical: 14),
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
        ],
      ),
    );
  }
}
