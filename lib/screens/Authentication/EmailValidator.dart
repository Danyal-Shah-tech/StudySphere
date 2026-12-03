import 'package:http/http.dart' as http;
import 'dart:convert';

class EmailValidator {
  static const List<String> _commonDomains = [
    'gmail.com',
    'yahoo.com',
    'hotmail.com',
    'outlook.com',
    'icloud.com',
    'aol.com',
    'protonmail.com',
    'zoho.com',
    'mail.com',
    'gmx.com',
    'studysphere.com',
    'ciitwah.edu.pk',
  ];

  static bool isValidFormat(String email) {
    return RegExp(r'^[\w-\.]+@([\w-]+\.)+[\w-]{2,4}$').hasMatch(email);
  }

  static Future<bool> domainExists(String email) async {
    try {
      final domain = email.split('@').last.toLowerCase();
      if (_commonDomains.contains(domain)) return true;
      final uri = Uri.parse('https://dns.google/resolve?name=$domain&type=MX');
      final response = await http.get(uri).timeout(const Duration(seconds: 6));
      if (response.statusCode == 200) {
        final Map<String, dynamic> jsonBody = json.decode(response.body);
        // Google DNS API may return 'Answer' or 'Authority' arrays when records exist
        if ((jsonBody['Answer'] is List &&
                (jsonBody['Answer'] as List).isNotEmpty) ||
            (jsonBody['Authority'] is List &&
                (jsonBody['Authority'] as List).isNotEmpty)) {
          return true;
        }
      }
      return false;
    } catch (_) {
      return false;
    }
  }
}
