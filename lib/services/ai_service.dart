import 'dart:convert';
import 'package:http/http.dart' as http;

/// Handles all calls to the generative AI backend.
///
/// Swap providers by editing ONLY this file — screens call `AiService.reply()`
/// and never know which vendor is behind it.
class AiService {
  // TODO: move this to a secure location (e.g. a backend proxy or
  // --dart-define at build time) rather than hardcoding it in source.
  static const String _geminiApiKey = 'YOUR_GEMINI_API_KEY';
  static const String _model = 'gemini-1.5-flash';

  static Uri get _endpoint => Uri.parse(
    'https://generativelanguage.googleapis.com/v1beta/models/$_model:generateContent?key=$_geminiApiKey',
  );

  /// Builds the system prompt that steers every response toward the user's
  /// stored interests. This is the core of requirement #3: the same question
  /// ("what should I eat?") yields different advice depending on `interests`.
  static String buildSystemPrompt(List<String> interests) {
    final interestList =
    interests.isEmpty ? 'general topics' : interests.join(', ');

    final buffer = StringBuffer()
      ..writeln(
          'You are a friendly, knowledgeable personal assistant chatbot.')
      ..writeln(
          'This user has told you their interests are: $interestList.')
      ..writeln(
          'Always tailor your answers through the lens of these interests '
              'when it is reasonably relevant, without forcing it awkwardly '
              'into unrelated questions.');

    for (final interest in interests) {
      switch (interest) {
        case 'Fitness':
          buffer.writeln(
              '- For Fitness: frame food/lifestyle questions around workout '
                  'performance, recovery, and nutrition (macros, protein timing, hydration).');
          break;
        case 'Finance':
          buffer.writeln(
              '- For Finance: frame relevant questions around budgeting, '
                  'cost-effectiveness, saving, and long-term value.');
          break;
        case 'Tech':
          buffer.writeln(
              '- For Tech: relate answers to relevant tools, apps, automation, '
                  'or efficient/data-driven approaches where natural.');
          break;
        case 'Travel':
          buffer.writeln(
              '- For Travel: relate answers to portability, on-the-go options, '
                  'and how things adapt to different locations/cultures.');
          break;
        case 'Food':
          buffer.writeln(
              '- For Food: give richer culinary detail — flavor, technique, '
                  'and ingredient choices — when relevant.');
          break;
      }
    }

    buffer.writeln(
        'Keep responses concise (3-6 sentences unless the user asks for more detail).');
    return buffer.toString();
  }

  /// Sends the conversation (with the personalized system prompt prepended)
  /// and returns the assistant's reply text.
  ///
  /// [history] is a list of {"role": "user"|"assistant", "content": "..."}
  /// in chronological order, ending with the newest user message.
  static Future<String> reply({
    required List<String> interests,
    required List<Map<String, String>> history,
  }) async {
    final systemPrompt = buildSystemPrompt(interests);

    // Gemini's REST API takes a single "contents" list of turns; we fold the
    // system prompt in as a leading user/model exchange so it's respected
    // without needing the newer systemInstruction field on every SDK version.
    final contents = [
      {
        'role': 'user',
        'parts': [
          {'text': systemPrompt}
        ]
      },
      {
        'role': 'model',
        'parts': [
          {'text': 'Understood — I will tailor my answers accordingly.'}
        ]
      },
      ...history.map((m) => {
        'role': m['role'] == 'assistant' ? 'model' : 'user',
        'parts': [
          {'text': m['content']}
        ],
      }),
    ];

    final response = await http.post(
      _endpoint,
      headers: {'Content-Type': 'application/json'},
      body: jsonEncode({'contents': contents}),
    );

    if (response.statusCode != 200) {
      throw Exception(
          'AI request failed (${response.statusCode}): ${response.body}');
    }

    final data = jsonDecode(response.body) as Map<String, dynamic>;
    final text = data['candidates']?[0]?['content']?['parts']?[0]?['text'];

    if (text == null) {
      throw Exception('AI response had no text content: ${response.body}');
    }

    return text as String;
  }
}
