# Nanodoku — Google Play Billing Kurulum ve Test Rehberi

- **Uygulama Kimliği:** `com.nanodoku.app`
- **Ürün Tipi:** Tüm ürünler tek seferlik, tüketilemeyen (**non-consumable / one-time product**) olarak tanımlanır; her ürün için tek satın alma seçeneği sunulur.
- **Not:** Bu belge kurulum ve test kontrol listesidir; henüz Play Console'da canlıya alınmış veya dağıtılmış bir sürüm olduğu iddia edilmez.

## 1. Ücretli Play Ürünleri (`nano_<kind>_<index>`)

Aşağıdaki tablo [lib/nanodoku/shop_catalog.dart](file:///C:/Users/Admin/reklam_getirisi_uygulamasi/lib/nanodoku/shop_catalog.dart) dosyasındaki `lira > 0` olan tüm ücretli ürünleri ve geçici TRY fiyatlarını içerir (0 TRY olan ücretsiz ürünler hariç tutulmuştur):

| Ürün ID | Türkçe Ad | Kategori | Geçici Fiyat (TRY) |
| :--- | :--- | :--- | :---: |
| `nano_bundle_0` | Tüm Koleksiyon | Paket (`bundle`) | 249 |
| `nano_cat_1` | Bulut | Kedi (`cat`) | 39 |
| `nano_cat_2` | Tarçın | Kedi (`cat`) | 39 |
| `nano_cat_3` | Boncuk | Kedi (`cat`) | 39 |
| `nano_cat_4` | Luna | Kedi (`cat`) | 39 |
| `nano_cat_5` | Sultan | Kedi (`cat`) | 39 |
| `nano_mask_1` | Venedik | Maske (`mask`) | 29 |
| `nano_mask_2` | Kelebek | Maske (`mask`) | 29 |
| `nano_mask_3` | Tavus | Maske (`mask`) | 29 |
| `nano_mask_4` | Gece | Maske (`mask`) | 29 |
| `nano_wing_2` | Altın | Kanat (`wing`) | 39 |
| `nano_wing_3` | Ametist | Kanat (`wing`) | 39 |
| `nano_wing_4` | Buzul | Kanat (`wing`) | 39 |
| `nano_wing_5` | Sakura | Kanat (`wing`) | 39 |
| `nano_charm_1` | Kalp | Kolye / Charm (`charm`) | 19 |
| `nano_charm_2` | Kar tanesi | Kolye / Charm (`charm`) | 19 |
| `nano_charm_3` | Çiçek | Kolye / Charm (`charm`) | 19 |
| `nano_charm_4` | Hilal | Kolye / Charm (`charm`) | 19 |
| `nano_charm_5` | Elmas | Kolye / Charm (`charm`) | 19 |
| `nano_skin_2` | Altın | Blok kaplaması (`skin`) | 39 |
| `nano_skin_3` | Şeker | Blok kaplaması (`skin`) | 39 |
| `nano_skin_4` | Yıldız | Blok kaplaması (`skin`) | 39 |
| `nano_theme_1` | Aurora Yeşili | Tema (`theme`) | 29 |
| `nano_theme_2` | Menekşe | Tema (`theme`) | 29 |
| `nano_theme_3` | Gün Batımı | Tema (`theme`) | 29 |
| `nano_timer_1` | Süreyi gizle | Zamanlayıcı (`timer`) | 19 |

## 2. Ücretsiz deneme

GitHub profil APK’sında bir ürüne dokunup **Test alımı** seçin. Para çekilmez. Test hakları sadece o oyuncuya verilir. Mağaza altındaki geliştirici bölümünde 123456 koduyla tüm koleksiyonu açabilir veya test alımlarını temizleyebilirsiniz. Release sürümünde bu seçenekler yoktur.

## 3. Google Play kurulumu

1. Play Console’da uygulama lisansının Base64 açık anahtarını alın. GitHub Actions deposuna NANODOKU_PLAY_PUBLIC_KEY değişkeni olarak ekleyin. Aynı ortam değişkenini imzalı sürüm derlerken de sağlayın. Özel anahtar gerekmez.
2. com.nanodoku.app için imzalı AAB’yi dahili teste yükleyin. Tablodaki ürünleri tek satın alma seçeneğiyle etkinleştirin. Play fiyatları yerel test fiyatlarının yerini alır.
3. Lisans test hesabı ekleyin. Play’den yükleyerek onay, ret, bekleyen kart, iptal, iade ve yeniden yükleme sonrası geri yüklemeyi sınayın. Bekleyen işlem hak vermemelidir.
4. Play hakları cihazdaki oyuncular arasında ortaktır. Bu sürümde imza cihazda doğrulanır. Üretim öncesi satın alma belirtecini güvenli sunucuda doğrulayın ve iadeleri takip edin.

## 4. Resmi Dokümantasyon

- [Google Play Billing Test Rehberi](https://developer.android.com/google/play/billing/test)
- [Google Play Billing Güvenlik ve İmza Doğrulama](https://developer.android.com/google/play/billing/security)
