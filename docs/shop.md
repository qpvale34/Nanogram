# Google Play Mağaza (In-App Billing) Kurulumu

Bu belge, `com.nanogram3d.app/shop` MethodChannel üzerinden çalışan Google Play Billing 8.3.0 entegrasyonunun kurulumunu, ürün kimliklerini, test adımlarını ve güvenlik sınırlarını açıklar.

## 1. Ürün Kimlikleri (Non-Consumable)

Mağaza yalnızca aşağıdaki tek seferlik (non-consumable) ürün kimliklerini kabul eder; bunların dışındaki tüm kimlikler reddedilir (`unavailable`):

- `studio_aurora`
- `studio_sunset`
- `studio_cosmos`

> **Not:** Bu ürünler Premium üyelik/özellik akışından tamamen bağımsızdır ve Premium durumunu etkilemez.

## 2. Lisans Anahtarı Yapılandırması

`PlayShop.kt`, satın alma imzalarını doğrulamak için `android/app/src/main/res/values/strings.xml` içindeki `play_license_key` değerini kullanır:

```xml
<resources>
    <string name="play_license_key" translatable="false">BURAYA_BASE64_RSA_PUBLIC_KEY</string>
</resources>
```

1. Google Play Console > Uygulamanız > **Monetize** (Para Kazanma) > **Monetization setup** (Para kazanma kurulumu) bölümüne gidin.
2. **Licensing** başlığı altındaki Base64 kodlu RSA açık anahtarını kopyalayın.
3. `play_license_key` değerine yapıştırın.

> **Güvenli Varsayılan:** `play_license_key` boş bırakıldığında uygulama çökmez; tüm mağaza çağrıları güvenli bir şekilde `not_configured` hatası döndürür.

## 3. Gerçek Cihazda Test Talimatları

Google Play Billing gerçek Play Store servisi ve imzalı derleme gerektirir:

1. **Ürünleri Oluşturun:** Play Console > **Products** > **In-app products** altında `studio_aurora`, `studio_sunset` ve `studio_cosmos` kimlikleriyle tek seferlik ürünleri oluşturup **Active** durumuna getirin.
2. **Test Kanalına Yükleyin:** Release anahtarıyla imzalanmış `.aab` dosyasını **Internal testing** (Dahili test) veya **Closed testing** kanalına yükleyin.
3. **Lisans Test Kullanıcıları Ekleyin:** Play Console > **Setup** > **License testing** bölümüne test cihazındaki Google hesabını ekleyin (bu sayede gerçek ücret kesilmeden test kartlarıyla satın alma yapılabilir).
4. **Cihazda Doğrulayın:** Test bağlantısından uygulamayı Play Store üzerinden indirip `prices`, `buy`, `restore` ve `updated` akışlarını doğrulayın.

## 4. Güvenlik Sınırlamaları

- `PlayShop.kt`, satın alma yanıtlarındaki `packageName`, `purchaseToken` ve `SHA1withRSA` imzasını cihaz üzerinde doğrular.
- Satın alma akışı başlatılmadan önce ürün fiyatı yeniden sorgulanır (`expectedPrice` eşleşmesi).
- İstemci tarafı imza doğrulaması temel kurcalamalara karşı koruma sağlar; ancak rootlu cihazlarda veya APK müdahalelerinde tam sunucu doğrulamasının yerini tutmaz. Yüksek güvenlik gereksinimi için Google Play Developer API üzerinden sunucu tarafı doğrulama kullanılmalıdır.
