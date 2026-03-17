// lib/services/settings_service.dart
import 'package:shared_preferences/shared_preferences.dart';

class SettingsService {
  static const _keyPrinterIp = 'printer_ip';
  static const _keyPrinterPort = 'printer_port';
  static const _keyAutoPrompt = 'auto_prompt';
  static const _keyLabelWidth = 'label_width';
  static const _keyLabelHeight = 'label_height';

  static SettingsService? _instance;
  static SharedPreferences? _prefs;

  static Future<SettingsService> getInstance() async {
    _instance ??= SettingsService._();
    _prefs ??= await SharedPreferences.getInstance();
    return _instance!;
  }

  SettingsService._();

  String get printerIp => _prefs?.getString(_keyPrinterIp) ?? '';
  int get printerPort => _prefs?.getInt(_keyPrinterPort) ?? 9100;
  bool get autoPrompt => _prefs?.getBool(_keyAutoPrompt) ?? true;
  int get labelWidth => _prefs?.getInt(_keyLabelWidth) ?? 50;
  int get labelHeight => _prefs?.getInt(_keyLabelHeight) ?? 30;

  bool get isConfigured => printerIp.isNotEmpty;

  Future<void> setPrinterIp(String ip) async =>
      await _prefs?.setString(_keyPrinterIp, ip);

  Future<void> setPrinterPort(int port) async =>
      await _prefs?.setInt(_keyPrinterPort, port);

  Future<void> setAutoPrompt(bool value) async =>
      await _prefs?.setBool(_keyAutoPrompt, value);

  Future<void> setLabelSize(int w, int h) async {
    await _prefs?.setInt(_keyLabelWidth, w);
    await _prefs?.setInt(_keyLabelHeight, h);
  }
}
