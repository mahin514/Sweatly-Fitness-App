import 'dart:convert';
import 'package:http/http.dart' as http;
import 'package:flutter_dotenv/flutter_dotenv.dart';

class ExerciseDbCard {
  final String id;
  final String name;
  final String bodyPart;
  final String target;
  final String equipment;

  const ExerciseDbCard({
    required this.id,
    required this.name,
    required this.bodyPart,
    required this.target,
    required this.equipment,
  });

  factory ExerciseDbCard.fromJson(Map<String, dynamic> json) {
    return ExerciseDbCard(
      id: (json['id'] ?? '').toString(),
      name: (json['name'] ?? 'Exercise').toString(),
      bodyPart: (json['bodyPart'] ?? 'body').toString(),
      target: (json['target'] ?? 'muscle').toString(),
      equipment: (json['equipment'] ?? 'body weight').toString(),
    );
  }

  /// Image API (v2): construit l’URL du GIF
  /// Résolutions: 180, 360, 720, 1080
  String gifUrl({int resolution = 360}) {
    final key = dotenv.env['EXERCISEDB_KEY'] ?? '';
    final res = [180, 360, 720, 1080].contains(resolution) ? resolution : 180;
    return 'https://exercisedb.p.rapidapi.com/image'
        '?exerciseId=$id&resolution=$res&rapidapi-key=$key';
  }
}

class ExerciseDbApi {
  static const _base = 'https://exercisedb.p.rapidapi.com';
  static String get _apiKey => dotenv.env['EXERCISEDB_KEY'] ?? '';

  static Map<String, String> get _headers => {
        'X-RapidAPI-Key': _apiKey,
        'X-RapidAPI-Host': 'exercisedb.p.rapidapi.com',
      };

  static Future<List<ExerciseDbCard>> fetchExercises({
    int limit = 12,
    int offset = 0,
    String sortMethod = 'id',
    String sortOrder = 'ascending',
  }) async {
    final uri = Uri.parse(
      '$_base/exercises?limit=$limit&offset=$offset'
      '&sortMethod=$sortMethod&sortOrder=$sortOrder',
    );

    final res = await http.get(uri, headers: _headers);
    if (res.statusCode != 200) {
      throw Exception('HTTP ${res.statusCode}: ${res.body}');
    }

    final data = json.decode(res.body);
    if (data is! List) {
      throw Exception('Réponse inattendue: ${res.body.substring(0, 200)}');
    }

    return data.map<ExerciseDbCard>((e) => ExerciseDbCard.fromJson(e)).toList();
  }
}
