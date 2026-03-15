import 'dart:async';
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:staj/login_page.dart';
import 'package:staj/settings_page.dart';
import 'package:video_player/video_player.dart';
import 'package:webview_windows/webview_windows.dart';
import 'package:window_manager/window_manager.dart';

class DisplayPage extends StatefulWidget {
  final List<LocalMediaItem> items;
  const DisplayPage({super.key, required this.items});

  @override
  State<DisplayPage> createState() => _DisplayPageState();
}

class _DisplayPageState extends State<DisplayPage> with WindowListener {
  VideoPlayerController? _videoController;
  final WebviewController _webController = WebviewController();
  Timer? _timer;
  int index = 0;
  bool _isWebviewInitialized = false;
  bool _isHoveringSettings = false;

  @override
  void initState() {
    super.initState();
    windowManager.addListener(this);
    _initWebview();
  }

  @override
  void dispose() {
    windowManager.removeListener(this);
    _videoController?.dispose();
    _webController.dispose();
    _timer?.cancel();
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
  void onWindowResize() async {
    final size = await windowManager.getSize();
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString('saved_width', size.width.toStringAsFixed(0));
    await prefs.setString('saved_height', size.height.toStringAsFixed(0));
  }

  Future<void> _initWebview() async {
    try {
      await _webController.initialize();
      if (mounted) setState(() => _isWebviewInitialized = true);
      _playContent();
    } catch (e) {
      _playContent();
    }
  }

  void _playContent() {
    _videoController?.dispose();
    _videoController = null;
    _timer?.cancel();
    _webController.stop();

    if (widget.items.isEmpty) return;
    final currentItem = widget.items[index];

    if (currentItem.type == 'video' && currentItem.file != null) {
      _videoController = VideoPlayerController.file(currentItem.file!)
        ..initialize().then((_) {
          if (mounted) {
            setState(() {});
            _videoController!.play();
          }
        });

      _videoController!.addListener(() {
        if (_videoController!.value.isInitialized &&
            _videoController!.value.position >=
                _videoController!.value.duration &&
            !_videoController!.value.isPlaying) {
          _next();
        }
      });
    } else if (currentItem.type == 'web') {
      if (_isWebviewInitialized) {
        _webController.loadUrl(currentItem.url);
        setState(() {});
        _startTimer(currentItem.duration);
      } else {
        _next();
      }
    } else {
      setState(() {});
      _startTimer(currentItem.duration);
    }
  }

  void _startTimer(double duration) {
    double time = duration > 0 ? duration : 10.0;
    _timer = Timer(Duration(seconds: time.toInt()), () {
      _next();
    });
  }

  void _next() {
    if (!mounted) return;
    setState(() {
      index++;
      if (index >= widget.items.length) index = 0;
    });
    _playContent();
  }

  @override
  Widget build(BuildContext context) {
    if (widget.items.isEmpty)
      return const Scaffold(backgroundColor: Colors.black);
    final currentItem = widget.items[index];

    return Scaffold(
      backgroundColor: Colors.black,
      body: Stack(
        children: [
          Center(child: _buildContent(currentItem)),
          Positioned(
            top: 40,
            right: 20,
            child: MouseRegion(
              onEnter: (_) => setState(() => _isHoveringSettings = true),
              onExit: (_) => setState(() => _isHoveringSettings = false),
              child: AnimatedOpacity(
                duration: const Duration(milliseconds: 300),
                opacity: _isHoveringSettings ? 1.0 : 0.0,
                child: Material(
                  color: Colors.transparent,
                  child: InkWell(
                    onTap: () {
                      _timer?.cancel();
                      _webController.stop();
                      _videoController?.pause();
                      Navigator.push(
                        context,
                        MaterialPageRoute(
                          builder: (context) => const SettingsPage(),
                        ),
                      ).then((_) {
                        if (mounted) _playContent();
                      });
                    },
                    borderRadius: BorderRadius.circular(50),
                    child: Container(
                      padding: const EdgeInsets.all(12),
                      decoration: BoxDecoration(
                        color: Colors.black.withOpacity(0.5),
                        shape: BoxShape.circle,
                        border: Border.all(color: Colors.white54, width: 1.5),
                      ),
                      child: const Icon(
                        Icons.settings,
                        color: Colors.white,
                        size: 28,
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildContent(LocalMediaItem item) {
    switch (item.type) {
      case 'video':
        return _videoController != null && _videoController!.value.isInitialized
            ? SizedBox.expand(
                child: FittedBox(
                  fit: BoxFit.cover,
                  child: SizedBox(
                    width: _videoController!.value.size.width,
                    height: _videoController!.value.size.height,
                    child: VideoPlayer(_videoController!),
                  ),
                ),
              )
            : const CircularProgressIndicator(color: Colors.white);
      case 'web':
        return _isWebviewInitialized
            ? Webview(_webController)
            : const SizedBox();
      case 'news':
        return NewsSliderWidget(
          key: ValueKey(item.title ?? index.toString()),
          item: item,
        );
      default:
        return item.file != null
            ? Image.file(
                item.file!,
                fit: BoxFit.cover,
                width: double.infinity,
                height: double.infinity,
              )
            : const Icon(Icons.broken_image, color: Colors.white);
    }
  }
}

class NewsSliderWidget extends StatefulWidget {
  final LocalMediaItem item;
  const NewsSliderWidget({super.key, required this.item});

  @override
  State<NewsSliderWidget> createState() => _NewsSliderWidgetState();
}

class _NewsSliderWidgetState extends State<NewsSliderWidget>
    with SingleTickerProviderStateMixin {
  int _currentImageIndex = 0;
  Timer? _sliderTimer;
  late AnimationController _bgController;
  late Animation<Alignment> _topAlignmentAnimation;
  late Animation<Alignment> _bottomAlignmentAnimation;

  @override
  void initState() {
    super.initState();
    _bgController = AnimationController(
      vsync: this,
      duration: const Duration(seconds: 9),
    )..repeat(reverse: true);

    _topAlignmentAnimation = TweenSequence<Alignment>([
      TweenSequenceItem(
        tween: Tween(begin: Alignment.topLeft, end: Alignment.topRight),
        weight: 1,
      ),
      TweenSequenceItem(
        tween: Tween(begin: Alignment.topRight, end: Alignment.bottomRight),
        weight: 1,
      ),
      TweenSequenceItem(
        tween: Tween(begin: Alignment.bottomRight, end: Alignment.bottomLeft),
        weight: 1,
      ),
      TweenSequenceItem(
        tween: Tween(begin: Alignment.bottomLeft, end: Alignment.topLeft),
        weight: 1,
      ),
    ]).animate(_bgController);

    _bottomAlignmentAnimation = TweenSequence<Alignment>([
      TweenSequenceItem(
        tween: Tween(begin: Alignment.bottomRight, end: Alignment.bottomLeft),
        weight: 1,
      ),
      TweenSequenceItem(
        tween: Tween(begin: Alignment.bottomLeft, end: Alignment.topLeft),
        weight: 1,
      ),
      TweenSequenceItem(
        tween: Tween(begin: Alignment.topLeft, end: Alignment.topRight),
        weight: 1,
      ),
      TweenSequenceItem(
        tween: Tween(begin: Alignment.topRight, end: Alignment.bottomRight),
        weight: 1,
      ),
    ]).animate(_bgController);

    if (widget.item.galleryFiles != null &&
        widget.item.galleryFiles!.length > 1) {
      _sliderTimer = Timer.periodic(const Duration(seconds: 5), (_) {
        if (!mounted) return;
        setState(() {
          _currentImageIndex =
              (_currentImageIndex + 1) % widget.item.galleryFiles!.length;
        });
      });
    }
  }

  @override
  void dispose() {
    _sliderTimer?.cancel();
    _bgController.dispose();
    super.dispose();
  }

  Widget _getWeatherIcon(String? iconCode, {double size = 80}) {
    IconData iconData;
    switch (iconCode) {
      case "SY":
        iconData = Icons.wb_sunny;
        break;
      case "PB":
        iconData = Icons.wb_cloudy;
        break;
      case "CB":
        iconData = Icons.cloud;
        break;
      case "AB":
        iconData = Icons.cloud_queue;
        break;
      default:
        iconData = Icons.wb_sunny;
    }
    return Icon(iconData, size: size, color: Colors.yellowAccent);
  }

  Widget _buildSmallForecast(String label, String? temp, String? iconCode) {
    return Column(
      children: [
        Text(
          label,
          style: const TextStyle(color: Colors.white70, fontSize: 12),
        ),
        const SizedBox(height: 5),
        _getWeatherIcon(iconCode, size: 30),
        const SizedBox(height: 5),
        Text(
          "${temp ?? '--'}°",
          style: const TextStyle(
            color: Colors.white,
            fontWeight: FontWeight.bold,
            fontSize: 16,
          ),
        ),
      ],
    );
  }

  String _formatApiDate(String? dateStr) {
    if (dateStr == null || dateStr.length < 6) return "--";
    String day = dateStr.substring(4, 6);
    String month = dateStr.substring(2, 4);
    return "$day.$month";
  }

  String _getWeatherDescription(String? iconCode) {
    switch (iconCode) {
      case "SY":
        return "Açık ve Güneşli";
      case "PB":
        return "Parçalı Bulutlu";
      case "CB":
        return "Çok Bulutlu / Kapalı";
      case "AB":
        return "Az Bulutlu";
      default:
        return "Hava Durumu";
    }
  }

  @override
  Widget build(BuildContext context) {
    File? currentImage;
    if (widget.item.galleryFiles != null &&
        widget.item.galleryFiles!.isNotEmpty) {
      if (_currentImageIndex >= widget.item.galleryFiles!.length) {
        _currentImageIndex = 0;
      }
      currentImage = widget.item.galleryFiles![_currentImageIndex];
    }

    return AnimatedBuilder(
      animation: _bgController,
      builder: (context, child) {
        return Container(
          decoration: BoxDecoration(
            gradient: LinearGradient(
              begin: _topAlignmentAnimation.value,
              end: _bottomAlignmentAnimation.value,
              colors: const [
                Color(0xFF000000),
                Color(0xFFFF0000),
                Color(0xFF00C5FF),
              ],
            ),
          ),
          child: child,
        );
      },
      child: Column(
        children: [
          Expanded(
            child: Row(
              children: [
                Expanded(
                  flex: 3,
                  child: Container(
                    margin: const EdgeInsets.only(left: 7, top: 7),
                    height: double.infinity,
                    decoration: BoxDecoration(
                      borderRadius: BorderRadius.circular(15),
                      gradient: LinearGradient(
                        begin: Alignment.topCenter,
                        end: Alignment.bottomCenter,
                        colors: [
                          Color(0xFF1e3c72).withOpacity(0.6),
                          Color(0xFF2a5298).withOpacity(0.6),
                        ],
                      ),
                    ),
                    padding: const EdgeInsets.all(5),
                    child: FittedBox(
                      fit: BoxFit.scaleDown,
                      alignment: Alignment.center,
                      child: SizedBox(
                        width: 300,
                        child: Column(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            Text(
                              widget.item.weatherDay?['Date']?.split(" ")[0] ??
                                  "İSTANBUL",
                              style: const TextStyle(
                                fontSize: 24,
                                fontWeight: FontWeight.bold,
                                color: Colors.white70,
                              ),
                            ),
                            const SizedBox(height: 25),
                            _getWeatherIcon(
                              widget.item.weatherDay?['t1Image'],
                              size: 54,
                            ),
                            Text(
                              "${widget.item.weatherDay?['t1'] ?? '--'}°C",
                              style: const TextStyle(
                                fontSize: 49,
                                fontWeight: FontWeight.w900,
                                color: Colors.white,
                              ),
                            ),
                            Text(
                              _getWeatherDescription(
                                widget.item.weatherDay?['t1Image'],
                              ),
                              style: const TextStyle(
                                fontSize: 18,
                                color: Colors.white,
                                fontWeight: FontWeight.w500,
                              ),
                            ),
                            const Divider(color: Colors.white24, height: 23),
                            const Text(
                              "GÜN İÇİ",
                              style: TextStyle(
                                color: Colors.white54,
                                fontSize: 14,
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                            const SizedBox(height: 5),
                            Row(
                              mainAxisAlignment: MainAxisAlignment.spaceAround,
                              children: [
                                _buildSmallForecast(
                                  "Öğle",
                                  widget.item.weatherDay?['t2'],
                                  widget.item.weatherDay?['t2Image'],
                                ),
                                _buildSmallForecast(
                                  "İkindi",
                                  widget.item.weatherDay?['t3'],
                                  widget.item.weatherDay?['t3Image'],
                                ),
                                _buildSmallForecast(
                                  "Akşam",
                                  widget.item.weatherDay?['t4'],
                                  widget.item.weatherDay?['t4Image'],
                                ),
                                _buildSmallForecast(
                                  "Gece",
                                  widget.item.weatherDay?['t5'],
                                  widget.item.weatherDay?['t5Image'],
                                ),
                              ],
                            ),
                            const Divider(color: Colors.white24, height: 23),
                            const Text(
                              "3 GÜNLÜK TAHMİN",
                              style: TextStyle(
                                color: Colors.white54,
                                fontSize: 14,
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                            const SizedBox(height: 5),
                            Row(
                              mainAxisAlignment: MainAxisAlignment.spaceAround,
                              children: [
                                _buildSmallForecast(
                                  _formatApiDate(
                                    widget.item.weatherForecast?['Date1'],
                                  ),
                                  widget.item.weatherForecast?['1'],
                                  widget.item.weatherForecast?['Image1'],
                                ),
                                _buildSmallForecast(
                                  _formatApiDate(
                                    widget.item.weatherForecast?['Date3'],
                                  ),
                                  widget.item.weatherForecast?['3'],
                                  widget.item.weatherForecast?['Image3'],
                                ),
                                _buildSmallForecast(
                                  _formatApiDate(
                                    widget.item.weatherForecast?['Date2'],
                                  ),
                                  widget.item.weatherForecast?['2'],
                                  widget.item.weatherForecast?['Image2'],
                                ),
                              ],
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                ),
                const SizedBox(width: 7),
                Expanded(
                  flex: 7,
                  child: Container(
                    margin: const EdgeInsets.only(top: 7, right: 7),
                    height: double.infinity,
                    decoration: BoxDecoration(
                      color: Colors.black,
                      borderRadius: BorderRadius.circular(15),
                    ),
                    child: ClipRRect(
                      borderRadius: BorderRadius.circular(15),
                      child: currentImage != null
                          ? AnimatedSwitcher(
                              duration: const Duration(milliseconds: 800),
                              child: Image.file(
                                currentImage,
                                key: ValueKey(currentImage.path),
                                fit: BoxFit.cover,
                                width: double.infinity,
                                height: double.infinity,
                              ),
                            )
                          : const Center(
                              child: Icon(
                                Icons.image,
                                size: 80,
                                color: Colors.white54,
                              ),
                            ),
                    ),
                  ),
                ),
              ],
            ),
          ),
          Container(
            height: 200,
            width: double.infinity,
            margin: const EdgeInsets.all(7),
            decoration: BoxDecoration(borderRadius: BorderRadius.circular(15)),
            child: ClipRRect(
              borderRadius: BorderRadius.circular(15),
              child: Column(
                children: [
                  Expanded(
                    flex: 9,
                    child: Container(
                      width: double.infinity,
                      decoration: BoxDecoration(
                        color: const Color(0xFFB50000).withOpacity(0.66),
                      ),
                      padding: const EdgeInsets.symmetric(horizontal: 7),
                      alignment: Alignment.centerLeft,
                      child: Text(
                        widget.item.title ?? "Başlık Yok",
                        style: const TextStyle(
                          fontSize: 25,
                          fontWeight: FontWeight.w900,
                          color: Colors.white,
                          height: 1.0,
                        ),
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                  ),
                  Expanded(
                    flex: 16,
                    child: Container(
                      width: double.infinity,
                      decoration: BoxDecoration(
                        color: const Color(0xFF001245).withOpacity(0.65),
                      ),
                      padding: const EdgeInsets.all(7),
                      alignment: Alignment.topLeft,
                      child: Text(
                        widget.item.description ?? "",
                        style: const TextStyle(
                          fontSize: 19,
                          color: Colors.white,
                          fontWeight: FontWeight.w500,
                          height: 1.1,
                        ),
                        maxLines: 4,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}
