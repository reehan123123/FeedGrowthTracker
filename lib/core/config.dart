import 'package:supabase_flutter/supabase_flutter.dart';

class AppConfig {
  const AppConfig({required this.url, required this.key});

  const AppConfig.fromEnvironment()
    : url = const String.fromEnvironment('SUPABASE_URL'),
      key = const String.fromEnvironment('SUPABASE_PUBLISHABLE_KEY');

  final String url;
  final String key;

  bool get isConfigured {
    final parsed = Uri.tryParse(url);
    return url.isNotEmpty &&
        key.isNotEmpty &&
        parsed != null &&
        (parsed.scheme == 'https' || parsed.scheme == 'http') &&
        parsed.host.isNotEmpty;
  }

  Future<SupabaseClient?> initialize() async {
    if (!isConfigured) return null;
    await Supabase.initialize(url: url, publishableKey: key);
    return Supabase.instance.client;
  }
}
