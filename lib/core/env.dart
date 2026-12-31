/// Public client configuration, passed with --dart-define-from-file=.env.
/// Only the project URL and the publishable key belong here. The OpenAI key and
/// the service-role key live on the server and must never reach the app.
abstract final class Env {
  static const supabaseUrl = String.fromEnvironment('SUPABASE_URL');
  static const supabaseKey = String.fromEnvironment('SUPABASE_PUBLISHABLE_KEY');

  /// Answers from the server function instead of the user's own ChatGPT.
  static const aiServer = bool.fromEnvironment('AI_SERVER');
  static bool get hasCloud => supabaseUrl != '' && supabaseKey != '';
}
