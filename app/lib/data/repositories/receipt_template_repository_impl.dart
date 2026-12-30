import 'dart:async';
import 'dart:convert';

import 'package:shared_preferences/shared_preferences.dart';

import '../../core/network/dio_client.dart';
import '../../domain/entities/receipt_template.dart';
import '../../domain/repositories/receipt_template_repository.dart';

class ReceiptTemplateRepositoryImpl implements ReceiptTemplateRepository {
  /// How long a first receipt waits for the server.
  static const patience = Duration(seconds: 2);

  final DioClient _dioClient;
  final SharedPreferences _prefs;

  ReceiptTemplateRepositoryImpl({
    required DioClient dioClient,
    required SharedPreferences prefs,
  })  : _dioClient = dioClient,
        _prefs = prefs;

  static String _path(String storeId) => '/stores/$storeId/receipt-template';
  static String _key(String storeId) => 'receipt_template_$storeId';

  @override
  Future<ReceiptTemplate> load(String storeId) async {
    final response = await _dioClient.get(_path(storeId));
    final json = response.data as Map<String, dynamic>? ?? const {};
    await _prefs.setString(_key(storeId), jsonEncode(json));
    return _fromJson(json);
  }

  @override
  Future<void> save(String storeId, ReceiptTemplate template) async {
    final json = _toJson(template);
    await _dioClient.put(_path(storeId), data: json);
    await _prefs.setString(_key(storeId), jsonEncode(json));
  }

  @override
  Future<ReceiptTemplate> current(String storeId) async {
    final fresh = load(storeId);
    final known = _prefs.getString(_key(storeId));
    if (known != null) {
      // For the next receipt, in case another phone changed it.
      fresh.ignore();
      return _fromJson(jsonDecode(known) as Map<String, dynamic>);
    }
    try {
      return await fresh.timeout(patience);
    } catch (_) {
      return const ReceiptTemplate();
    }
  }

  static Map<String, dynamic> _toJson(ReceiptTemplate template) => {
        'header': template.header,
        'footer': template.footer,
        'fontSize': template.fontSize.name,
        'paperWidth': template.paper == ReceiptPaper.mm58 ? '58mm' : '80mm',
        'showDate': template.showDate,
        'showCashier': template.showCashier,
        'showDiscount': template.showDiscount,
      };

  static ReceiptTemplate _fromJson(Map<String, dynamic> json) =>
      ReceiptTemplate(
        header: json['header'] as String? ?? '',
        footer: json['footer'] as String? ?? '',
        fontSize: ReceiptFontSize.values.asNameMap()[json['fontSize']] ??
            ReceiptFontSize.medium,
        paper: json['paperWidth'] == '58mm'
            ? ReceiptPaper.mm58
            : ReceiptPaper.mm80,
        showDate: json['showDate'] as bool? ?? true,
        showCashier: json['showCashier'] as bool? ?? true,
        showDiscount: json['showDiscount'] as bool? ?? true,
      );
}
