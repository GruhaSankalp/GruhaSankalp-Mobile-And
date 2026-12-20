import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../../core/network/api_client.dart';
import '../../data/ai_remote_datasource.dart';

final aiRemoteDataSourceProvider = Provider<AiRemoteDataSource>((ref) {
  final client = ref.watch(apiClientProvider);
  return AiRemoteDataSourceImpl(client: client);
});

/// Set by any "Ask Gruha AI" CTA (Home, Property Detail, etc.) so GruhaAiScreen
/// automatically dispatches the prompt when navigated to.
final pendingAiPromptProvider = StateProvider<String?>((ref) => null);

final quickPromptsProvider = FutureProvider<List<String>>((ref) async {
  final remote = ref.watch(aiRemoteDataSourceProvider);
  try {
    final list = await remote.getQuickPrompts();
    if (list.isNotEmpty) return list;
  } catch (_) {}
  return const [
    'Hyderabad 2BHK under ₹75 Lakhs',
    'Show my saved properties',
    'My scheduled site visits',
    'Rent in Gachibowli',
    'Exclusive deals available now',
    'PG near Kokapet SEZ',
  ];
});
