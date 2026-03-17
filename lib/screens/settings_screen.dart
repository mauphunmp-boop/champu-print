// lib/screens/settings_screen.dart
import 'package:flutter/material.dart';
import '../services/settings_service.dart';
import '../services/print_service.dart';
import '../services/accessibility_service.dart';

class SettingsScreen extends StatefulWidget {
  const SettingsScreen({super.key});

  @override
  State<SettingsScreen> createState() => _SettingsScreenState();
}

class _SettingsScreenState extends State<SettingsScreen> {
  late SettingsService _settings;
  final _ipController = TextEditingController();
  final _portController = TextEditingController();
  bool _autoPrompt = true;
  bool _loaded = false;
  bool _testingConnection = false;
  String? _connectionStatus;
  bool? _connectionOk;
  bool _a11yEnabled = false;
  bool _overlayEnabled = false;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    _settings = await SettingsService.getInstance();
    _a11yEnabled = await AccessibilityBridge.isEnabled();
    _overlayEnabled = await AccessibilityBridge.hasOverlayPermission();
    setState(() {
      _ipController.text = _settings.printerIp;
      _portController.text = _settings.printerPort.toString();
      _autoPrompt = _settings.autoPrompt;
      _loaded = true;
    });
  }

  Future<void> _save() async {
    await _settings.setPrinterIp(_ipController.text.trim());
    await _settings.setPrinterPort(int.tryParse(_portController.text) ?? 9100);
    await _settings.setAutoPrompt(_autoPrompt);
    if (mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('✅ Đã lưu cài đặt')),
      );
    }
  }

  Future<void> _testPrinter() async {
    setState(() {
      _testingConnection = true;
      _connectionStatus = null;
    });
    final ip = _ipController.text.trim();
    if (ip.isEmpty) {
      setState(() {
        _testingConnection = false;
        _connectionStatus = 'Chưa nhập IP máy in';
        _connectionOk = false;
      });
      return;
    }
    final printer = PrintService(
      printerIp: ip,
      printerPort: int.tryParse(_portController.text) ?? 9100,
    );
    final ok = await printer.testConnection();
    setState(() {
      _testingConnection = false;
      _connectionOk = ok;
      _connectionStatus = ok
          ? '✅ Kết nối thành công tới $ip'
          : '❌ Không kết nối được. Kiểm tra IP và mạng WiFi.';
    });
  }

  @override
  Widget build(BuildContext context) {
    if (!_loaded) {
      return const Scaffold(body: Center(child: CircularProgressIndicator()));
    }

    return Scaffold(
      appBar: AppBar(
        title: const Text('Cài đặt', style: TextStyle(fontWeight: FontWeight.bold)),
        backgroundColor: Colors.black87,
        foregroundColor: Colors.white,
        actions: [
          TextButton(
            onPressed: _save,
            child: const Text('Lưu', style: TextStyle(color: Colors.white, fontSize: 16)),
          ),
        ],
      ),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          // ── Máy in ──
          _SectionHeader(title: '🖨️ Máy in XP-365B'),
          Card(
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  TextField(
                    controller: _ipController,
                    decoration: const InputDecoration(
                      labelText: 'IP máy in',
                      hintText: 'Ví dụ: 192.168.1.100',
                      prefixIcon: Icon(Icons.wifi),
                      border: OutlineInputBorder(),
                    ),
                    keyboardType: TextInputType.number,
                  ),
                  const SizedBox(height: 12),
                  TextField(
                    controller: _portController,
                    decoration: const InputDecoration(
                      labelText: 'Port (mặc định 9100)',
                      prefixIcon: Icon(Icons.settings_ethernet),
                      border: OutlineInputBorder(),
                    ),
                    keyboardType: TextInputType.number,
                  ),
                  const SizedBox(height: 12),
                  SizedBox(
                    width: double.infinity,
                    child: OutlinedButton.icon(
                      onPressed: _testingConnection ? null : _testPrinter,
                      icon: _testingConnection
                          ? const SizedBox(
                              width: 16,
                              height: 16,
                              child: CircularProgressIndicator(strokeWidth: 2),
                            )
                          : const Icon(Icons.network_check),
                      label: Text(_testingConnection ? 'Đang kiểm tra...' : 'Kiểm tra kết nối'),
                    ),
                  ),
                  if (_connectionStatus != null)
                    Padding(
                      padding: const EdgeInsets.only(top: 8),
                      child: Text(
                        _connectionStatus!,
                        style: TextStyle(
                          color: _connectionOk == true ? Colors.green : Colors.red,
                          fontSize: 13,
                        ),
                      ),
                    ),
                ],
              ),
            ),
          ),

          const SizedBox(height: 16),

          // ── Quyền Accessibility ──
          _SectionHeader(title: '🔐 Quyền Accessibility'),
          Card(
            child: Column(
              children: [
                ListTile(
                  leading: Icon(
                    Icons.accessibility_new,
                    color: _a11yEnabled ? Colors.green : Colors.orange,
                  ),
                  title: const Text('Accessibility Service'),
                  subtitle: Text(
                    _a11yEnabled
                        ? '✅ Đang hoạt động - tự động detect đơn hàng'
                        : '⚠️ Chưa bật - cần bật để tự động phát hiện đơn',
                  ),
                  trailing: _a11yEnabled
                      ? const Icon(Icons.check_circle, color: Colors.green)
                      : ElevatedButton(
                          onPressed: () async {
                            await AccessibilityBridge.openSettings();
                            await Future.delayed(const Duration(seconds: 2));
                            final enabled = await AccessibilityBridge.isEnabled();
                            setState(() => _a11yEnabled = enabled);
                          },
                          style: ElevatedButton.styleFrom(
                            backgroundColor: Colors.orange,
                            foregroundColor: Colors.white,
                          ),
                          child: const Text('Bật'),
                        ),
                ),
                const Divider(height: 1),
                ListTile(
                  leading: Icon(
                    Icons.layers,
                    color: _overlayEnabled ? Colors.green : Colors.orange,
                  ),
                  title: const Text('Hiển thị overlay'),
                  subtitle: Text(
                    _overlayEnabled
                        ? '✅ Có thể hiện popup khi mở app food'
                        : '⚠️ Cần bật để hiện popup hỏi in tự động',
                  ),
                  trailing: _overlayEnabled
                      ? const Icon(Icons.check_circle, color: Colors.green)
                      : ElevatedButton(
                          onPressed: () async {
                            await AccessibilityBridge.requestOverlayPermission();
                            await Future.delayed(const Duration(seconds: 2));
                            final ok = await AccessibilityBridge.hasOverlayPermission();
                            setState(() => _overlayEnabled = ok);
                          },
                          style: ElevatedButton.styleFrom(
                            backgroundColor: Colors.orange,
                            foregroundColor: Colors.white,
                          ),
                          child: const Text('Bật'),
                        ),
                ),
              ],
            ),
          ),

          const SizedBox(height: 16),

          // ── Tự động ──
          _SectionHeader(title: '⚙️ Tự động hóa'),
          Card(
            child: SwitchListTile(
              value: _autoPrompt,
              onChanged: (v) => setState(() => _autoPrompt = v),
              title: const Text('Tự động hỏi in khi mở đơn'),
              subtitle: const Text(
                'Popup xuất hiện khi phát hiện trang chi tiết đơn hàng',
              ),
              secondary: const Icon(Icons.notifications_active_outlined),
            ),
          ),

          const SizedBox(height: 16),

          // ── Hướng dẫn ──
          _SectionHeader(title: '📋 Hướng dẫn cài IP máy in'),
          Card(
            color: Colors.blue.shade50,
            child: const Padding(
              padding: EdgeInsets.all(12),
              child: Text(
                '1. Cắm máy in XP-365B vào router qua cáp LAN\n'
                '2. In trang test bằng cách giữ nút Feed lúc bật máy\n'
                '3. Trang test in ra có địa chỉ IP\n'
                '4. Nhập IP đó vào ô "IP máy in" ở trên\n'
                '5. Hoặc set IP tĩnh trên router để IP không đổi',
                style: TextStyle(fontSize: 13, height: 1.6),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _SectionHeader extends StatelessWidget {
  final String title;
  const _SectionHeader({required this.title});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: Text(
        title,
        style: const TextStyle(
          fontSize: 15,
          fontWeight: FontWeight.bold,
          color: Colors.black87,
        ),
      ),
    );
  }
}
