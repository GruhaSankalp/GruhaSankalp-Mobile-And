/// Areas offered in Hyderabad. Same list and spelling as the web app
/// (`src/constants/search-filters.ts`), so a listing is found from both.
const hyderabadLocalities = <String>[
  'Gachibowli',
  'Kokapet',
  'Madhapur',
  'Financial District',
  'Kondapur',
  'Mokila',
  'Kukatpally',
  'Miyapur',
  'Hitec City',
  'Tellapur',
  'Manikonda',
  'Nanakramguda',
  'Banjara Hills',
  'Jubilee Hills',
];

String _plain(String s) => s
    .toLowerCase()
    .replaceFirst(RegExp(r'hi-?\s*tech?'), 'hitec')
    .replaceAll(RegExp(r'[^a-z0-9]'), '');

/// "hi-tech city" and "HITEC City" both become "Hitec City".
String knownLocality(String text) {
  final typed = _plain(text);
  for (final l in hyderabadLocalities) {
    if (_plain(l) == typed) return l;
  }
  return text.trim();
}
