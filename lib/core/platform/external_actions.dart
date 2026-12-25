import 'package:share_plus/share_plus.dart';
import 'package:url_launcher/url_launcher.dart';

/// Hand-offs to other apps on the phone (dialer, WhatsApp, maps, share sheet).
/// Each launcher returns false when no app can handle it.
abstract class ExternalActions {
  static String _digits(String phone) => phone.replaceAll(RegExp(r'[^0-9+]'), '');

  static Future<bool> _open(Uri uri) async {
    try {
      return await launchUrl(uri, mode: LaunchMode.externalApplication);
    } catch (_) {
      return false;
    }
  }

  static Future<bool> call(String phone) =>
      _open(Uri(scheme: 'tel', path: _digits(phone)));

  static Future<bool> whatsApp(String phone, String message) {
    var number = _digits(phone).replaceAll('+', '');
    if (number.length == 10) number = '91$number';
    return _open(Uri.https('wa.me', '/$number', {'text': message}));
  }

  static Future<bool> email(String address) =>
      _open(Uri(scheme: 'mailto', path: address));

  static Future<bool> openUrl(String url) => _open(Uri.parse(url));

  static Future<void> share(String text) async {
    await SharePlus.instance.share(ShareParams(text: text));
  }
}
