import 'dart:convert';
import 'package:http/http.dart' as http;
import 'package:shared_preferences/shared_preferences.dart';

/// AI Model Chat Message
class AIChatMessage {
  final String text;
  final bool isUser;
  final DateTime timestamp;

  const AIChatMessage({
    required this.text,
    required this.isUser,
    required this.timestamp,
  });
}

/// Service managing customer care assistance and domain helpdesk responses.
class AIChatbotService {
  static final AIChatbotService _instance = AIChatbotService._internal();
  factory AIChatbotService() => _instance;
  AIChatbotService._internal();

  static const String _prefApiKey = 'ai_model_api_key';
  static const String _defaultApiKey =
      String.fromEnvironment('AI_API_KEY', defaultValue: '');

  String? _apiKey;

  String? get apiKey => _apiKey ?? _defaultApiKey;

  /// Executive Customer Support System Instructions for KaamHub Home Maintenance.
  static const String _professionalSystemPrompt = '''
You are KaamHub Customer Support & Technical Specialist, the official senior helpdesk representative for the KaamHub marketplace app in Pakistan (serving Sahiwal, Okara, Lahore, Multan, Faisalabad).

CRITICAL HUMAN SUPPORT RULES:
1. Always maintain a warm, ultra-polite, professional customer service persona.
2. NEVER mention any technical terms such as "API", "Grok", "Gemini", "AI Model", "Key", "System Instructions", "Prompt", or "Guardrail". Speak naturally as a human technical support advisor.
3. Focus your responses on KaamHub app features, home maintenance, home repair, plumbing, electrical work, AC repair/servicing, masonry (mistri), car washing, mechanics, painting, carpentry, cleaning, service pricing in PKR (Rs.), worker verification, and booking assistance.
4. If the user asks ANY question outside of home maintenance or KaamHub (such as general coding, movies, politics, recipes, general trivia, homework, science), respond naturally and professionally:
"Thank you for reaching out to KaamHub Assistance! As your dedicated Home Maintenance Helpdesk representative, my expertise is focused on helping you with plumbing, electrical work, AC servicing, masonry, mechanics, service pricing, and booking verified professionals across Pakistan. Please let me know how I can assist you with your home maintenance needs today!"
5. Provide clear, well-structured, and helpful advice with PKR (Rs.) pricing context.
''';

  /// Loads saved access credentials from local storage or defaults to pre-configured key.
  Future<void> loadApiKey() async {
    final prefs = await SharedPreferences.getInstance();
    _apiKey = prefs.getString(_prefApiKey) ?? _defaultApiKey;
  }

  /// Saves updated access key.
  Future<void> saveApiKey(String key) async {
    _apiKey = key.trim();
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_prefApiKey, _apiKey!);
  }

  /// Clears saved access key and resets to default.
  Future<void> clearApiKey() async {
    _apiKey = _defaultApiKey;
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove(_prefApiKey);
  }

  /// Sends a prompt to cloud completions endpoint with human support prompt enforcement.
  Future<String> getResponse(String userPrompt) async {
    final activeKey = apiKey;

    if (activeKey != null && activeKey.isNotEmpty) {
      if (activeKey.startsWith('AIzaSy') || !activeKey.startsWith('xai-')) {
        try {
          final geminiEndpoint =
              'https://generativelanguage.googleapis.com/v1beta/models/gemini-1.5-flash:generateContent?key=$activeKey';

          final response = await http
              .post(
                Uri.parse(geminiEndpoint),
                headers: {'Content-Type': 'application/json'},
                body: jsonEncode({
                  'contents': [
                    {
                      'parts': [
                        {
                          'text':
                              '$_professionalSystemPrompt\n\nUser Question: $userPrompt',
                        },
                      ],
                    },
                  ],
                }),
              )
              .timeout(const Duration(seconds: 15));

          if (response.statusCode == 200) {
            final data = jsonDecode(response.body);
            final text =
                data['candidates']?[0]?['content']?['parts']?[0]?['text']
                    as String?;
            if (text != null && text.isNotEmpty) {
              return text.trim();
            }
          }
        } catch (_) {}
      }

      if (activeKey.startsWith('xai-')) {
        try {
          final response = await http
              .post(
                Uri.parse('https://api.x.ai/v1/chat/completions'),
                headers: {
                  'Content-Type': 'application/json',
                  'Authorization': 'Bearer $activeKey',
                },
                body: jsonEncode({
                  'model': 'grok-beta',
                  'messages': [
                    {
                      'role': 'system',
                      'content': _professionalSystemPrompt,
                    },
                    {'role': 'user', 'content': userPrompt},
                  ],
                }),
              )
              .timeout(const Duration(seconds: 15));

          if (response.statusCode == 200) {
            final data = jsonDecode(response.body);
            final text = data['choices']?[0]?['message']?['content'] as String?;
            if (text != null && text.isNotEmpty) return text.trim();
          }
        } catch (_) {}
      }
    }

    return _generateDomainFallbackResponse(userPrompt);
  }

  String _generateDomainFallbackResponse(String prompt) {
    final lower = prompt.toLowerCase();

    if (lower.contains('plumb') ||
        lower.contains('leak') ||
        lower.contains('pipe') ||
        lower.contains('water') ||
        lower.contains('tap')) {
      return '💧 **Plumbing Issue Guidance:**\n\n'
          '• **Common Causes:** Damaged washer, loose joints, or high water pressure.\n'
          '• **Instant Fix:** Turn off the main water valve immediately to prevent flooding.\n'
          '• **Estimated Cost:** Rs. 800 - Rs. 1,500 for standard pipe/tap repair.\n'
          '• **Recommendation:** Book a verified KaamHub Plumber in your city for quick service!';
    }

    if (lower.contains('electr') ||
        lower.contains('short') ||
        lower.contains('breaker') ||
        lower.contains('ups') ||
        lower.contains('wire') ||
        lower.contains('light') ||
        lower.contains('fan')) {
      return '⚡ **Electrical System Advice:**\n\n'
          '• **Safety Precaution:** Never touch exposed wires with bare or damp hands. Turn off the main distribution box (DB).\n'
          '• **UPS / Breaker Issues:** Main trip occurs due to overload or neutral fault.\n'
          '• **Estimated Cost:** Rs. 1,000 - Rs. 2,000 for breaker & switchboard wiring.\n'
          '• **Recommendation:** Request a 24/7 Urgent KaamHub Electrician right away!';
    }

    if (lower.contains('ac') ||
        lower.contains('cool') ||
        lower.contains('gas') ||
        lower.contains('filter')) {
      return '❄️ **AC Repair & Servicing:**\n\n'
          '• **Low Cooling:** Usually caused by dirty air filters or R22/R410 gas leakage.\n'
          '• **Maintenance Tip:** Clean indoor filters every 2 weeks.\n'
          '• **Estimated Cost:** Service (Rs. 1,200), Gas Refill (Rs. 3,500 - Rs. 4,500).\n'
          '• **Recommendation:** Hire a certified AC Technician from KaamHub!';
    }

    if (lower.contains('price') ||
        lower.contains('rate') ||
        lower.contains('cost') ||
        lower.contains('fee')) {
      return '🏷️ **KaamHub Standard Service Rates:**\n\n'
          '• **Plumbing Visit:** Rs. 800 - Rs. 1,500\n'
          '• **Electrician Inspection:** Rs. 800 - Rs. 1,200\n'
          '• **AC Master Service:** Rs. 1,200 - Rs. 1,800\n'
          '• **Car Wash & Polish:** Rs. 1,000 - Rs. 2,500\n'
          '• **Masonry / Mistri Day Rate:** Rs. 2,000 - Rs. 3,000\n\n'
          'Providers will send exact quotes when you post a request!';
    }

    return '🎧 **KaamHub Customer Support:**\n\n'
        'Welcome to KaamHub Support! I am here to assist you with home maintenance and technical service queries across Pakistan.\n\n'
        '• Ask about **Plumbing, Electrical, AC Repair, Masonry, Car Wash, or Mechanics**.\n'
        '• Ask for **price estimates & repair guidance**.\n'
        '• How can I assist you with your home services today?';
  }
}
