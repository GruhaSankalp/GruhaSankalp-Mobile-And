/// Tidies free text coming from the server (often AI-written) for plain display.
abstract class TextCleaner {
  static final _link = RegExp(r'\[([^\]]*)\]\(([^)]*)\)');
  static final _plusCode =
      RegExp(r'\b[23456789CFGHJMPQRVWX]{4,8}\+[23456789CFGHJMPQRVWX]{2,3}\b,?\s*');

  /// Removes markdown symbols and drops lines that are only navigation links.
  static String plain(String raw) {
    final lines = <String>[];
    for (var line in raw.replaceAll('\r\n', '\n').split('\n')) {
      final hadLink = _link.hasMatch(line);
      final rest = line.replaceAll(_link, '').replaceAll(RegExp(r'[*|_#\-\s]'), '');
      if (hadLink && rest.isEmpty) continue;
      line = line
          .replaceAllMapped(_link, (m) => m[1] ?? '')
          .replaceAll('**', '')
          .replaceAll('__', '')
          .replaceFirst(RegExp(r'^\s*#{1,6}\s+'), '')
          .replaceFirst(RegExp(r'^\s*[*-]\s+'), '• ');
      lines.add(line.trimRight());
    }
    return lines.join('\n').replaceAll(RegExp(r'\n{3,}'), '\n\n').trim();
  }

  /// Hides map "plus codes" such as `CJ93+XM3` from addresses.
  static String address(String raw) => raw.replaceAll(_plusCode, '').trim();

  static const _planFeatures = {
    'search': 'Search all listings',
    'save': 'Save favourite homes',
    'alerts': 'New listing alerts',
    'priority-support': 'Priority support',
    'advisor': 'Property advisor',
    'site-visits': 'Assisted site visits',
    'verification': 'Listing verification',
    'pipeline': 'Lead pipeline',
    'projects': 'Project pages',
    'microsite': 'Project microsite',
  };
  static const _countedFeatures = {
    'listings': 'listings',
    'mandates': 'client mandates',
  };

  static const _listingStatuses = {
    'Draft': 'Paused',
    'Pending': 'Waiting for first review',
    'DocumentsPending': 'Upload documents',
    'AwaitingDocReview': 'Documents being checked',
    'AwaitingApproval': 'Waiting for final approval',
    'Verified': 'Live',
    'Rejected': 'Not approved',
  };

  /// Same wording as the website for each listing status.
  static String listingStatus(String name) =>
      _listingStatuses[name] ?? words(name);

  /// Splits server names: `VisitScheduled` becomes "Visit scheduled".
  static String words(String name) => name.replaceAllMapped(
      RegExp(r'(?<=[a-z])[A-Z]'), (m) => ' ${m[0]!.toLowerCase()}');

  /// Turns server keys like `priority-support` into readable benefits.
  static String feature(String key) {
    final known = _planFeatures[key.trim().toLowerCase()];
    if (known != null) return known;
    final parts = key.trim().toLowerCase().split(':');
    final counted = parts.length == 2 ? _countedFeatures[parts[0]] : null;
    if (counted != null) return 'Up to ${parts[1]} $counted';
    final words = key.replaceAll(RegExp(r'[-_]+'), ' ').trim();
    return words.isEmpty ? words : words[0].toUpperCase() + words.substring(1);
  }
}
