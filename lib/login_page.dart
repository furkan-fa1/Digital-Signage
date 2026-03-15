import 'dart:io';
import 'dart:ui';

import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:staj/display_page.dart';
import 'package:staj/media_list.dart';
import 'package:staj/services/file_service.dart';
import 'package:staj/settings_page.dart';
import 'package:staj/widgets/custom_text_field.dart';
import 'package:window_manager/window_manager.dart';

class LocalMediaItem {
  final File? file;
  final String url;
  final double duration;
  final String type;
  final String? title;
  final String? description;
  final List<File>? galleryFiles;
  final Map<String, dynamic>? weatherDay;
  final Map<String, dynamic>? weatherForecast;

  LocalMediaItem({
    this.file,
    required this.url,
    required this.duration,
    required this.type,
    this.title,
    this.description,
    this.galleryFiles,
    this.weatherDay,
    this.weatherForecast,
  });
}

class LoginPage extends StatefulWidget {
  const LoginPage({super.key});
  @override
  State<LoginPage> createState() => _LoginPageState();
}

class _LoginPageState extends State<LoginPage> with WindowListener {
  final userController = TextEditingController();
  final passController = TextEditingController();
  final widthController = TextEditingController(text: "1280");
  final heightController = TextEditingController(text: "720");

  bool isLoading = false;
  String statusMessage = "";

  @override
  void initState() {
    super.initState();
    windowManager.addListener(this);
    _loadSavedData();
  }

  @override
  void dispose() {
    windowManager.removeListener(this);
    userController.dispose();
    passController.dispose();
    widthController.dispose();
    heightController.dispose();
    super.dispose();
  }

  @override
  void onWindowMove() async {
    final position = await windowManager.getPosition();
    final prefs = await SharedPreferences.getInstance();
    await prefs.setDouble('saved_x', position.dx);
    await prefs.setDouble('saved_y', position.dy);
  }

  @override
  void onWindowMaximize() async {
    final size = await windowManager.getSize();
    setState(() {
      widthController.text = size.width.toStringAsFixed(0);
      heightController.text = size.height.toStringAsFixed(0);
    });
  }

  @override
  void onWindowUnmaximize() async {
    final size = await windowManager.getSize();
    setState(() {
      widthController.text = size.width.toStringAsFixed(0);
      heightController.text = size.height.toStringAsFixed(0);
    });
  }

  @override
  void onWindowResize() async {
    final size = await windowManager.getSize();
    final prefs = await SharedPreferences.getInstance();
    String w = size.width.toStringAsFixed(0);
    String h = size.height.toStringAsFixed(0);
    await prefs.setString('saved_width', w);
    await prefs.setString('saved_height', h);
    if (mounted) {
      setState(() {
        widthController.text = w;
        heightController.text = h;
      });
    }
  }

  Future<void> _loadSavedData() async {
    final prefs = await SharedPreferences.getInstance();
    bool showTitleBar = prefs.getBool('show_title_bar') ?? true;
    await windowManager.setTitleBarStyle(
      showTitleBar ? TitleBarStyle.normal : TitleBarStyle.hidden,
    );

    double? x = prefs.getDouble('saved_x');
    double? y = prefs.getDouble('saved_y');
    if (x != null && y != null) await windowManager.setPosition(Offset(x, y));

    String? savedW = prefs.getString('saved_width');
    String? savedH = prefs.getString('saved_height');
    if (savedW != null && savedH != null) {
      await windowManager.setSize(
        Size(double.parse(savedW), double.parse(savedH)),
      );
    }

    setState(() {
      widthController.text = savedW ?? "1280";
      heightController.text = savedH ?? "720";
      userController.text = prefs.getString('saved_user') ?? "";
      passController.text = prefs.getString('saved_pass') ?? "";
    });
  }

  Future<void> _saveData() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString('saved_user', userController.text);
    await prefs.setString('saved_pass', passController.text);
    await prefs.setString('saved_width', widthController.text);
    await prefs.setString('saved_height', heightController.text);
  }

  Future<void> _resizeWindow() async {
    double? w = double.tryParse(widthController.text);
    double? h = double.tryParse(heightController.text);
    if (w != null && h != null) {
      if (w < 200) w = 200;
      if (h < 200) h = 200;
      await windowManager.setSize(Size(w, h));
    }
  }

  Future<void> _playOfflineContent(String errorMsg) async {
    setState(
      () =>
          statusMessage = "API Hatası: $errorMsg\nYerel dosyalar taranıyor...",
    );
    try {
      final files = await FileService.getLocalFiles();
      List<LocalMediaItem> localItems = [];

      for (var file in files) {
        String path = file.path.toLowerCase();
        String fileName = file.uri.pathSegments.last.toLowerCase();

        if (fileName.startsWith('news_')) {
          continue;
        }

        if (path.endsWith('.mp4')) {
          localItems.add(
            LocalMediaItem(file: file, url: '', duration: 10.0, type: 'video'),
          );
        } else if (path.endsWith('.jpg') ||
            path.endsWith('.jpeg') ||
            path.endsWith('.png')) {
          localItems.add(
            LocalMediaItem(file: file, url: '', duration: 10.0, type: 'image'),
          );
        }
      }

      if (localItems.isEmpty) {
        throw Exception("Oynatılacak ana içerik bulunamadı.");
      }

      if (!mounted) return;

      Navigator.push(
        context,
        MaterialPageRoute(builder: (_) => DisplayPage(items: localItems)),
      ).then((_) {
        if (mounted) {
          setState(() {
            isLoading = false;
            statusMessage = "";
          });
        }
      });
    } catch (e) {
      setState(() {
        isLoading = false;
        statusMessage = "Kritik Hata";
      });
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text("Hata: $e"), backgroundColor: Colors.red),
      );
    }
  }

  Future<void> _startProcess() async {
    if (userController.text.isEmpty || passController.text.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text("Lütfen bilgileri giriniz."),
          backgroundColor: Colors.orange,
        ),
      );
      return;
    }

    await _saveData();

    setState(() {
      isLoading = true;
      statusMessage = "Giriş yapılıyor...";
    });

    try {
      final mediaList = await getMediaList(
        userController.text.trim(),
        passController.text.trim(),
      );
      List<LocalMediaItem> localItems = [];

      for (int i = 0; i < mediaList.length; i++) {
        var item = mediaList[i];

        if (item.type == 'web') {
          localItems.add(
            LocalMediaItem(
              file: null,
              url: item.url,
              duration: item.duration,
              type: 'web',
            ),
          );
        } else if (item.type == 'news') {
          setState(
            () => statusMessage =
                "Haber görselleri indiriliyor (${i + 1}/${mediaList.length})...",
          );
          List<File> downloadedGallery = [];

          if (item.gallery != null) {
            for (int j = 0; j < item.gallery!.length; j++) {
              String imgUrl = item.gallery![j];
              File? imgFile = await FileService.downloadFile(
                imgUrl,
                "news_${i}_img_$j.jpg",
              );
              if (imgFile != null) downloadedGallery.add(imgFile);
            }
          }
          double calculatedDuration = (downloadedGallery.isNotEmpty)
              ? downloadedGallery.length * 5.0
              : 10.0;

          localItems.add(
            LocalMediaItem(
              file: null,
              url: "",
              duration: calculatedDuration,
              type: 'news',
              title: item.title,
              description: item.description,
              galleryFiles: downloadedGallery,
              weatherDay: item.weatherDay,
              weatherForecast: item.weatherForecast,
            ),
          );
        } else {
          setState(
            () =>
                statusMessage = "İndiriliyor (${i + 1}/${mediaList.length})...",
          );
          String extension = item.type == 'video' ? '.mp4' : '.jpeg';
          File? downloadedFile = await FileService.downloadFile(
            item.url,
            "media_$i$extension",
          );

          if (downloadedFile != null) {
            localItems.add(
              LocalMediaItem(
                file: downloadedFile,
                url: item.url,
                duration: item.duration,
                type: item.type,
              ),
            );
          }
        }
      }

      if (localItems.isEmpty)
        throw Exception("İçerik yok veya indirme başarısız.");

      if (!mounted) return;

      Navigator.push(
        context,
        MaterialPageRoute(builder: (_) => DisplayPage(items: localItems)),
      ).then((_) {
        if (mounted) {
          setState(() {
            isLoading = false;
            statusMessage = "";
          });
        }
      });
    } catch (e) {
      await _playOfflineContent(e.toString());
    }
  }

  @override
  Widget build(BuildContext context) {
    final glassRadius = BorderRadius.circular(30);

    final glassShadows = [
      BoxShadow(
        color: Colors.black.withOpacity(0.3),
        blurRadius: 15,
        offset: const Offset(5, 5),
      ),
      const BoxShadow(
        color: Colors.white24,
        blurRadius: 6,
        offset: Offset(-3, -3),
      ),
    ];

    final glassGradient = LinearGradient(
      begin: Alignment.topLeft,
      end: Alignment.bottomRight,
      colors: [Colors.white.withOpacity(0.25), Colors.white.withOpacity(0.05)],
    );

    final glassBorder = Border.all(
      color: Colors.white.withOpacity(0.3),
      width: 1.5,
    );

    return Scaffold(
      resizeToAvoidBottomInset: false,
      body: Stack(
        children: [
          Container(
            height: double.infinity,
            width: double.infinity,
            decoration: const BoxDecoration(
              gradient: LinearGradient(
                colors: [Color(0xFF002B6C), Color(0xFF131313)],
                begin: Alignment.topCenter,
                end: Alignment.bottomCenter,
              ),
            ),
            child: Center(
              child: FittedBox(
                fit: BoxFit.scaleDown,
                child: Container(
                  padding: const EdgeInsets.all(20),
                  width: 350,
                  decoration: BoxDecoration(
                    color: Colors.white.withOpacity(0.05),
                    borderRadius: BorderRadius.circular(20),
                    border: Border.all(color: Colors.white30),
                  ),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      if (isLoading) ...[
                        const CircularProgressIndicator(color: Colors.white),
                        const SizedBox(height: 15),
                        Text(
                          statusMessage,
                          style: const TextStyle(
                            color: Colors.white,
                            fontSize: 14,
                          ),
                          textAlign: TextAlign.center,
                        ),
                      ] else ...[
                        CustomTextField(
                          icon: Icons.perm_identity,
                          controller: userController,
                          hint: "Server ID",
                        ),
                        const SizedBox(height: 10),
                        CustomTextField(
                          icon: Icons.lock,
                          controller: passController,
                          hint: "Sign",
                          isPassword: true,
                        ),
                        const SizedBox(height: 20),
                        Row(
                          children: [
                            Expanded(
                              child: CustomTextField(
                                icon: Icons.width_full_outlined,
                                controller: widthController,
                                hint: "Genişlik",
                                isNumber: true,
                              ),
                            ),
                            const SizedBox(width: 10),
                            Expanded(
                              child: CustomTextField(
                                icon: Icons.height_outlined,
                                controller: heightController,
                                hint: "Yükseklik",
                                isNumber: true,
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 30),
                        Container(
                          width: double.infinity,
                          height: 55,
                          decoration: BoxDecoration(
                            borderRadius: glassRadius,
                            boxShadow: glassShadows,
                          ),
                          child: ClipRRect(
                            borderRadius: glassRadius,
                            child: BackdropFilter(
                              filter: ImageFilter.blur(sigmaX: 70, sigmaY: 70),
                              child: Container(
                                decoration: BoxDecoration(
                                  borderRadius: glassRadius,
                                  gradient: glassGradient,
                                  border: glassBorder,
                                ),
                                child: ElevatedButton.icon(
                                  onPressed: _resizeWindow,
                                  icon: const Icon(
                                    Icons.aspect_ratio,
                                    color: Colors.white70,
                                  ),
                                  label: const Text(
                                    "Boyutu Önizle",
                                    style: TextStyle(
                                      color: Colors.white,
                                      fontWeight: FontWeight.w600,
                                      fontSize: 16,
                                    ),
                                  ),
                                  style: ElevatedButton.styleFrom(
                                    backgroundColor: Colors.transparent,
                                    shadowColor: Colors.transparent,
                                    shape: RoundedRectangleBorder(
                                      borderRadius: glassRadius,
                                    ),
                                  ),
                                ),
                              ),
                            ),
                          ),
                        ),
                        const SizedBox(height: 15),
                        Container(
                          width: double.infinity,
                          height: 55,
                          decoration: BoxDecoration(
                            borderRadius: glassRadius,
                            boxShadow: glassShadows,
                          ),
                          child: ClipRRect(
                            borderRadius: glassRadius,
                            child: BackdropFilter(
                              filter: ImageFilter.blur(sigmaX: 70, sigmaY: 70),
                              child: Container(
                                decoration: BoxDecoration(
                                  borderRadius: glassRadius,
                                  gradient: glassGradient,
                                  border: glassBorder,
                                ),
                                child: ElevatedButton.icon(
                                  onPressed: _startProcess,
                                  icon: const Icon(
                                    Icons.login,
                                    color: Colors.white70,
                                  ),
                                  label: const Text(
                                    "Giriş Yap",
                                    style: TextStyle(
                                      color: Colors.white,
                                      fontWeight: FontWeight.w600,
                                      fontSize: 16,
                                    ),
                                  ),
                                  style: ElevatedButton.styleFrom(
                                    backgroundColor: Colors.transparent,
                                    shadowColor: Colors.transparent,
                                    shape: RoundedRectangleBorder(
                                      borderRadius: glassRadius,
                                    ),
                                  ),
                                ),
                              ),
                            ),
                          ),
                        ),
                      ],
                    ],
                  ),
                ),
              ),
            ),
          ),
          Positioned(
            top: 20,
            right: 20,
            child: IconButton(
              icon: const Icon(Icons.settings, color: Colors.white, size: 30),
              onPressed: () async {
                await _saveData();
                if (!mounted) return;
                Navigator.push(
                  context,
                  MaterialPageRoute(builder: (context) => const SettingsPage()),
                ).then((_) => _loadSavedData());
              },
            ),
          ),
        ],
      ),
    );
  }
}
