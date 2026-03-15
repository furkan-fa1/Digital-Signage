import 'dart:convert';

import 'package:http/http.dart' as http;

class MediaItem {
  final String url;
  final double duration;
  final String type;
  final String? title;
  final String? description;
  final List<String>? gallery;
  final Map<String, dynamic>? weatherDay;
  final Map<String, dynamic>? weatherForecast;

  MediaItem({
    required this.url,
    required this.duration,
    required this.type,
    this.title,
    this.description,
    this.gallery,
    this.weatherDay,
    this.weatherForecast,
  });
}

Future<List<MediaItem>> getMediaList(String serverId, String sign) async {
  final url = Uri.parse(
    "http://$serverId/restapi"
    "?key=9d92ba40-8f9c-42ae-a2d1-bb8205ee29d4"
    "&method=videoList8"
    "&sign=$sign"
    "&deviceappversion=G001",
  );

  final response = await http.get(url);
  if (response.statusCode != 200) {
    throw Exception("API hata: ${response.statusCode}");
  }

  final json = jsonDecode(response.body);
  final customData = json["customData"];
  final weatherDay = customData?["weatherDay"];
  final weatherForecast = customData?["weather"];
  List<MediaItem> items = [];
  const String baseUrl = "http://161.97.84.17:1050";

  final videoList = customData?["videoList"];
  if (videoList != null && videoList is List) {
    final List<Map<String, dynamic>> sortedList =
        List<Map<String, dynamic>>.from(videoList);
    sortedList.sort((a, b) {
      int aNo = int.tryParse(a["itemNo"]?.toString() ?? "") ?? 9999;
      int bNo = int.tryParse(b["itemNo"]?.toString() ?? "") ?? 9999;
      if (aNo != bNo) return aNo.compareTo(bNo);

      DateTime aDate =
          DateTime.tryParse(
            a["publishingDT"]?.toString().replaceAll("/", "-") ?? "",
          ) ??
          DateTime.fromMillisecondsSinceEpoch(0);
      DateTime bDate =
          DateTime.tryParse(
            b["publishingDT"]?.toString().replaceAll("/", "-") ?? "",
          ) ??
          DateTime.fromMillisecondsSinceEpoch(0);
      return aDate.compareTo(bDate);
    });

    for (var v in sortedList) {
      String rawPath = v["signageSourceFK"].toString();
      double duration = double.tryParse(v["itemDuration"].toString()) ?? 10.0;
      String fullUrl = "";
      String type = "image";

      if (rawPath.contains("http://") || rawPath.contains("https://")) {
        int httpIndex = rawPath.indexOf("http");
        fullUrl = rawPath.substring(httpIndex);
        type = "web";
      } else if (rawPath.toLowerCase().endsWith(".mp4")) {
        int uploadIndex = rawPath.indexOf("/uploads");
        fullUrl = uploadIndex != -1
            ? "$baseUrl${rawPath.substring(uploadIndex)}"
            : "$baseUrl$rawPath";
        type = "video";
      } else {
        int uploadIndex = rawPath.indexOf("/uploads");
        if (uploadIndex != -1) {
          fullUrl = "$baseUrl${rawPath.substring(uploadIndex)}";
          type = "image";
        } else {
          continue;
        }
      }
      items.add(MediaItem(url: fullUrl, duration: duration, type: type));
    }
  }

  final newsList = customData?["newsList"];
  if (newsList != null && newsList is List) {
    for (var n in newsList) {
      List<String> rawGallery = List<String>.from(n["GalleryImages"] ?? []);
      List<String> fullGalleryUrls = rawGallery.map((img) {
        int uploadIndex = img.indexOf("/uploads");
        if (uploadIndex != -1) return "$baseUrl${img.substring(uploadIndex)}";
        return "$baseUrl$img";
      }).toList();

      items.add(
        MediaItem(
          url: "",
          duration: 10.0,
          type: "news",
          title: n["Title"],
          description: n["ShortDescription"],
          gallery: fullGalleryUrls,
          weatherDay: weatherDay,
          weatherForecast: weatherForecast,
        ),
      );
    }
  }

  if (items.isEmpty) {
    throw Exception("Gösterilecek içerik bulunamadı (Liste boş).");
  }

  return items;
}
