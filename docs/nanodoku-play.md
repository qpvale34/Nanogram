# Nanodoku Premium Shop

Uygulama kimliği `com.nanodoku.app`. Her ücretli ürün tek seferlik, kalıcı bir satın alma sunar. Bu liste Play Console’a otomatik aktarılmaz.

## 1. Ürünler

[Mağaza kataloğundaki](../lib/nanodoku/shop_catalog.dart) test fiyatları aşağıdadır. Ücretsiz ürünler için Play kaydı gerekmez. Sonsuz mod kedileri 49, 61, 73, 85, 97 ve 109. bölümlerde ücretsiz açılır. Erken satın alma bölüm ilerlemesini değiştirmez.

| Ürün ID | Türkçe Ad | Kategori | Geçici Fiyat (TRY) |
| :--- | :--- | :--- | :---: |
| `nano_bundle_0` | Tüm Koleksiyon | Paket (`bundle`) | 249 |
| `nano_cat_1` | Bulut | Kedi (`cat`) | 39 |
| `nano_cat_2` | Tarçın | Kedi (`cat`) | 39 |
| `nano_cat_3` | Boncuk | Kedi (`cat`) | 39 |
| `nano_cat_4` | Luna | Kedi (`cat`) | 39 |
| `nano_cat_5` | Sultan | Kedi (`cat`) | 39 |
| `nano_cat_6` | Mocha | Kedi (`cat`) | 39 |
| `nano_cat_7` | Şimşek | Kedi (`cat`) | 39 |
| `nano_cat_8` | Vanilya | Kedi (`cat`) | 39 |
| `nano_cat_9` | Benek | Kedi (`cat`) | 39 |
| `nano_cat_10` | Pus | Kedi (`cat`) | 39 |
| `nano_cat_11` | Sakura | Kedi (`cat`) | 39 |
| `nano_mask_1` | Venedik | Maske (`mask`) | 29 |
| `nano_mask_2` | Kelebek | Maske (`mask`) | 29 |
| `nano_mask_3` | Tavus | Maske (`mask`) | 29 |
| `nano_mask_4` | Gece | Maske (`mask`) | 29 |
| `nano_mask_5` | Kutup | Maske (`mask`) | 29 |
| `nano_mask_6` | Anka | Maske (`mask`) | 29 |
| `nano_mask_7` | Orkide | Maske (`mask`) | 29 |
| `nano_wing_2` | Altın | Kanat (`wing`) | 39 |
| `nano_wing_3` | Ametist | Kanat (`wing`) | 39 |
| `nano_wing_4` | Buzul | Kanat (`wing`) | 39 |
| `nano_wing_5` | Sakura | Kanat (`wing`) | 39 |
| `nano_charm_1` | Kalp | Kolye / Charm (`charm`) | 19 |
| `nano_charm_2` | Kar tanesi | Kolye / Charm (`charm`) | 19 |
| `nano_charm_3` | Çiçek | Kolye / Charm (`charm`) | 19 |
| `nano_charm_4` | Hilal | Kolye / Charm (`charm`) | 19 |
| `nano_charm_5` | Elmas | Kolye / Charm (`charm`) | 19 |
| `nano_earring_1` | İnci | Küpe (`earring`) | 19 |
| `nano_earring_2` | Altın halka | Küpe (`earring`) | 19 |
| `nano_earring_3` | Zümrüt | Küpe (`earring`) | 19 |
| `nano_earring_4` | Yıldız | Küpe (`earring`) | 19 |
| `nano_earring_5` | Yakut | Küpe (`earring`) | 19 |
| `nano_skin_2` | Altın | Blok kaplaması (`skin`) | 39 |
| `nano_skin_3` | Şeker | Blok kaplaması (`skin`) | 39 |
| `nano_skin_4` | Yıldız | Blok kaplaması (`skin`) | 39 |
| `nano_theme_1` | Aurora Yeşili | Tema (`theme`) | 29 |
| `nano_theme_2` | Menekşe | Tema (`theme`) | 29 |
| `nano_theme_3` | Gün Batımı | Tema (`theme`) | 29 |
| `nano_theme_4` | Buzul Mavisi | Tema (`theme`) | 29 |
| `nano_theme_5` | Yakut Kırmızısı | Tema (`theme`) | 29 |
| `nano_theme_6` | Altın Kehribar | Tema (`theme`) | 29 |
| `nano_theme_7` | Kobalt Okyanus | Tema (`theme`) | 29 |
| `nano_timer_1` | Süreyi gizle | Zamanlayıcı (`timer`) | 19 |

## 2. Ücretsiz deneme

GitHub profil APK’sında bir ürüne dokunup **Test alımı** seçin. Para çekilmez. Test hakları sadece o oyuncuya verilir. Mağaza altındaki geliştirici bölümünde 123456 koduyla tüm koleksiyonu açabilir veya test alımlarını temizleyebilirsiniz. Release sürümünde bu seçenekler yoktur.

## 3. Google Play kurulumu

1. Play Console’da uygulama lisansının Base64 açık anahtarını alın. GitHub Actions deposuna NANODOKU_PLAY_PUBLIC_KEY değişkeni olarak ekleyin. Aynı ortam değişkenini imzalı sürüm derlerken de sağlayın. Özel anahtar gerekmez.
2. com.nanodoku.app için imzalı AAB’yi dahili teste yükleyin. Tablodaki ürünleri tek satın alma seçeneğiyle etkinleştirin. Play fiyatları yerel test fiyatlarının yerini alır.
3. Lisans test hesabı ekleyin. Play’den yükleyerek onay, ret, bekleyen kart, iptal, iade ve yeniden yükleme sonrası geri yüklemeyi sınayın. Bekleyen işlem hak vermemelidir.
4. Play hakları cihazdaki oyuncular arasında ortaktır. Bu sürümde imza cihazda doğrulanır. Üretim öncesi satın alma belirtecini güvenli sunucuda doğrulayın ve iadeleri takip edin.

## 4. GitHub Actions ile imzalı paket

GitHub Actions gizli değerleri olarak ANDROID_KEYSTORE_BASE64, ANDROID_KEYSTORE_PASSWORD, ANDROID_KEY_ALIAS ve ANDROID_KEY_PASSWORD tanımlayın. Android derlemesini başlatırken play_version_code alanına mevcut Play sürümünden büyük bir sayı girin. İş akışı nanodoku-play-bundle çıktısını üretir. Mağazaya yükleme yapmaz. Alan boşsa yalnızca APK ve testler çalışır.

## 5. Resmi Dokümantasyon

- [Google Play Billing Test Rehberi](https://developer.android.com/google/play/billing/test)
- [Google Play Billing Güvenlik ve İmza Doğrulama](https://developer.android.com/google/play/billing/security)

## 6. AdMob test reklamları

Android sürümünde Google’ın örnek uygulama kimliği `ca-app-pub-3940256099942544~3347511713` kullanılır.

- Tüm ekranlarda üst banner `ca-app-pub-3940256099942544/6300978111`
- İsteğe bağlı ödüllü reklam `ca-app-pub-3940256099942544/5224354917`

2. bölümden 3. bölüme geçişle başlayarak her yeni bölüm geçişinde destek seçeneği sunulur. Ada sonları ve sonsuz mod dahildir. Günlük bulmacalar, tekrarlar ve başarısız denemeler kapsam dışındadır. Tamamlanan her ödüllü reklam için günlük görevlerden bağımsız 1 bonus yumak verilir. Tekil ürünler reklamları kaldırmaz. Tam paket ve geliştirici Premium erişimi tüm reklamları kapatır.

Test reklamları gelir sağlamaz. Yayından önce gerekli gizlilik ve kullanıcı onayı akışını kurun, uygulama kimliğini ve her iki reklam birimi kimliğini değiştirin.
