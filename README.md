# SignPage - Digital Signage Player 🖥️

Modern masaüstü donanımları ve Kiosk cihazları için geliştirilmiş, otonom çalışan bir dijital bilgilendirme (Digital Signage) ekranı uygulamasıdır. İnternet bağlantısı ile merkezi sunucudan (REST API) aldığı medya içeriklerini sırayla oynatır ve bağlantı koptuğunda yerel diskteki dosyalarla kesintisiz yayına devam eder.

## 🚀 Öne Çıkan Özellikler

* **Otonom Medya Döngüsü:** Videolar (MP4), resimler (JPG/PNG) ve web sayfaları (WebView) dinamik zamanlayıcılar ile sonsuz bir döngüde oynatılır.
* **Akıllı Çevrimdışı (Offline) Mod:** API bağlantısı sağlanamadığında sistem çökmez; önbelleğe alınmış yerel medya dosyalarını tarayarak yayını sürdürür.
* **Dinamik Haber ve Hava Durumu:** Sunucudan çekilen JSON verilerini ayrıştırarak, güncel hava durumu ve kayan haber içeriklerini animasyonlu (AnimatedGradient) bir arayüzle sunar.
* **Gelişmiş Bellek Yönetimi:** Geçişler sırasında çalışan `Timer` ve `VideoController` nesneleri otomatik olarak temizlenerek bellek sızıntıları (Memory Leak) engellenir.
* **Özelleştirilebilir Pencere Yapısı:** Çerçevesiz (Borderless) tam ekran veya title-bar destekli modlar arasında geçiş yapılabilir; çözünürlük ve konum ayarları yerel hafızada (SharedPreferences) tutulur.

## 🛠️ Kullanılan Teknolojiler

* **Framework:** Flutter (Masaüstü/Windows)
* **Dil:** Dart
* **Durum ve Veri Yönetimi:** SharedPreferences
* **Önemli Paketler:** `window_manager`, `video_player`, `webview_windows`, `http`, `path_provider`

## ⚙️ Kurulum ve Çalıştırma

Projeyi yerel makinenizde çalıştırmak için aşağıdaki adımları izleyebilirsiniz:

1. Depoyu bilgisayarınıza klonlayın:
   ```bash
   git clone https://github.com/furkan-fa1/Digital-Signage.git

2. Gerekli kütüphaneleri indirin:
    ```bash 
    flutter pub get

3. `lib/media_list.dart` dosyasını açın.

4. `YOUR_API_KEY` yazan parametreyi, kurumun sağladığı geçerli bir REST API anahtarı ile değiştirin.

5. Sunucu IP adresi (`serverId`) ve yetkilendirme şifresi (`sign`) kod içine sabitlenmemiştir; bu bilgiler uygulama başlatıldığında açılan giriş ekranından kullanıcı tarafından dinamik olarak girilmelidir.

6. Uygulamayı Windows ortamında derleyin ve çalıştırın:
   ```bash
   flutter run -d windows

📂 Proje Mimarisi
login_page.dart: Sunucu doğrulama ve önbellek/offline kontrol modülü.

display_page.dart: Ana oynatma motoru (State Machine) ve medya zamanlayıcısı.

file_service.dart: API üzerinden dosya indirme ve yerel disk okuma servisi.

media_list.dart: Ham JSON verilerinin ayrıştırıldığı modelleme katmanı.
