import 'dart:convert';
import 'dart:io';
import 'package:flutter/foundation.dart';
import '../models/prospect_model.dart';

class JsonService {
  // Parse JSON file in a separate isolate
  static Future<List<Prospect>> parseJsonFile(String filePath) async {
    return await compute(_parseJsonInIsolate, filePath);
  }

  static Future<List<Prospect>> _parseJsonInIsolate(String filePath) async {
    final file = File(filePath);
    final jsonString = await file.readAsString();
    final List<dynamic> jsonList = jsonDecode(jsonString);

    return jsonList.map((json) => Prospect.fromJson(json)).toList();
  }
}
