import 'dart:io';

import 'package:http/http.dart' as http;
import 'package:path_provider/path_provider.dart';

class FileService {
  static Future<File?> downloadFile(String url, String fileName) async {
    try {
      final directory = await getApplicationDocumentsDirectory();
      final saveDir = Directory('${directory.path}\\İndirilenIcerik');

      if (!await saveDir.exists()) {
        await saveDir.create(recursive: true);
      }

      final filePath = '${saveDir.path}\\$fileName';
      final file = File(filePath);

      if (await file.exists()) return file;

      final response = await http.get(Uri.parse(url));

      if (response.statusCode == 200) {
        await file.writeAsBytes(response.bodyBytes);
        return file;
      } else {
        return null;
      }
    } catch (e) {
      return null;
    }
  }

  static Future<List<File>> getLocalFiles() async {
    final directory = await getApplicationDocumentsDirectory();
    final saveDir = Directory('${directory.path}\\İndirilenIcerik');

    if (!await saveDir.exists()) {
      throw Exception("Yerel klasör bulunamadı.");
    }

    return saveDir.listSync().whereType<File>().toList();
  }
}
