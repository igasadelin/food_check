import 'dart:convert';
import 'dart:io';
import 'package:http/http.dart' as http;

Future<Map<String, dynamic>> analyzeIngredientWithBackend({
  required File imageFile,
}) async {
  const baseUrl = String.fromEnvironment(
    'API_BASE_URL',
    defaultValue: 'http://10.0.2.2:3000', // Android emulator
  );

  final bytes = await imageFile.readAsBytes();
  final imageBase64 = base64Encode(bytes);

  final uri = Uri.parse('$baseUrl/analyze-ingredient');

  final response = await http.post(
    uri,
    headers: {'Content-Type': 'application/json'},
    body: jsonEncode({'imageBase64': imageBase64}),
  );

  if (response.statusCode < 200 || response.statusCode >= 300) {
    throw Exception('Backend error ${response.statusCode}: ${response.body}');
  }

  final data = jsonDecode(response.body) as Map<String, dynamic>;
  return data;
}
