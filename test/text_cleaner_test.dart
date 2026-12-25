import 'package:flutter_test/flutter_test.dart';
import 'package:gruhasankalp_mobile/core/utils/text_cleaner.dart';

void main() {
  test('removes markdown and link-only lines', () {
    const raw = 'A home at **Arena**.\n\n**[Browse Deals](/deals)** | **[Post](/post-property)**';
    expect(TextCleaner.plain(raw), 'A home at Arena.');
  });

  test('keeps link text inside a sentence', () {
    expect(TextCleaner.plain('See [our guide](/blog) today'), 'See our guide today');
  });

  test('hides plus codes in addresses', () {
    expect(TextCleaner.address('CJ93+XM3, Peerzadiguda'), 'Peerzadiguda');
    expect(TextCleaner.address('CJ93+XM3'), '');
  });

  test('labels plan features', () {
    expect(TextCleaner.feature('priority-support'), 'Priority support');
    expect(TextCleaner.feature('video-tour'), 'Video tour');
  });
}
