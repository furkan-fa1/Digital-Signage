import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:window_manager/window_manager.dart';

class SettingsPage extends StatefulWidget {
  const SettingsPage({super.key});

  @override
  State<SettingsPage> createState() => _SettingsPageState();
}

class _SettingsPageState extends State<SettingsPage> {
  bool _showTitleBar = true;

  @override
  void initState() {
    super.initState();
    _loadSettings();
  }

  Future<void> _loadSettings() async {
    final prefs = await SharedPreferences.getInstance();
    setState(() {
      _showTitleBar = prefs.getBool('show_title_bar') ?? true;
    });
  }

  Future<void> _toggleTitleBar(bool value) async {
    final prefs = await SharedPreferences.getInstance();

    setState(() {
      _showTitleBar = value;
    });

    await prefs.setBool('show_title_bar', value);

    if (value) {
      await windowManager.setTitleBarStyle(TitleBarStyle.normal);
    } else {
      await windowManager.setTitleBarStyle(TitleBarStyle.hidden);
    }
  }

  Future<void> _clearSavedData() async {
    final prefs = await SharedPreferences.getInstance();

    await prefs.remove('saved_user');
    await prefs.remove('saved_pass');
    await prefs.remove('saved_width');
    await prefs.remove('saved_height');
    await prefs.remove('show_title_bar');
    await prefs.remove('saved_x');
    await prefs.remove('saved_y');

    setState(() {
      _showTitleBar = true;
    });

    await windowManager.setTitleBarStyle(TitleBarStyle.normal);
    await windowManager.setSize(const Size(1280, 720));
    await windowManager.center();

    if (mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text(
            "Tüm ayarlar sıfırlandı, pencere varsayılan hale döndü.",
          ),
          backgroundColor: Colors.green,
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFF1E1E1E),
      appBar: AppBar(
        title: const Text("Ayarlar"),
        backgroundColor: Colors.black,
        foregroundColor: Colors.white,
      ),
      body: ListView(
        padding: const EdgeInsets.all(20),
        children: [
          const Text(
            "Görünüm",
            style: TextStyle(
              color: Colors.blueAccent,
              fontWeight: FontWeight.bold,
              fontSize: 18,
            ),
          ),
          const Divider(color: Colors.grey),
          SwitchListTile(
            title: const Text(
              "Pencere Başlığını Göster",
              style: TextStyle(color: Colors.white),
            ),
            subtitle: const Text(
              "Kapatıldığında pencere çerçevesiz görünür.",
              style: TextStyle(color: Colors.white54),
            ),
            value: _showTitleBar,
            activeColor: Colors.blueAccent,
            onChanged: _toggleTitleBar,
            secondary: const Icon(Icons.window, color: Colors.white),
          ),
          const SizedBox(height: 30),
          const Text(
            "Veri Yönetimi",
            style: TextStyle(
              color: Colors.blueAccent,
              fontWeight: FontWeight.bold,
              fontSize: 18,
            ),
          ),
          const Divider(color: Colors.grey),
          ListTile(
            leading: const Icon(
              Icons.restore_page,
              color: Colors.white,
              size: 30,
            ),
            title: const Text(
              "Kayıtlı Bilgileri Sıfırla",
              style: TextStyle(color: Colors.white),
            ),
            subtitle: const Text(
              "Hatırlanan kullanıcı adı, şifre ve boyutları siler.",
              style: TextStyle(color: Colors.white54),
            ),
            tileColor: Colors.white10,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(10),
            ),
            onTap: _clearSavedData,
          ),
        ],
      ),
    );
  }
}
