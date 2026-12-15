# Nanogram 3D · Google Play hazırlığı

Android uygulama kimliği ve ad alanı `com.nanogram3d.app`. Eski paketle aynı telefonda ayrı kurulur. Android eski paketin kayıtlarını yeni uygulamaya otomatik taşımaz.

## Telefon testi

`flutter run` ile debug, `flutter build apk --profile --target-platform android-arm64` ile ARM64 deneme paketi oluşturulur. GitHub test iş akışı da profile APK üretir. İndirme betiğiyle uyum için arşiv adı `android-release-apk` olarak kalır.

Kalıcı Premium için Google Play butonu henüz pasif. Eski geliştirme kodu ve yerel test yetkisi geçersiz. Android'de yalnızca Google AdMob örnek uygulama kimliği ve test birimleri kullanılır. Test reklamları gelir sağlamaz.

İlk aşama ücretsiz. İki oyunda da her üç modelden sonra sonraki aşamaya geçerken tek ödüllü video teklifini sınayın. Ödül ilgili oyuncu ve oyunun o aşamasına kaydedilir. Üç model sırayla oynanır. Oyunu sıfırlamak o oyunun aşama ödüllerini siler.

Premium ekranından video tamamlandığında iki oyunda da reklamların 30 dakika kaybolduğunu doğrulayın. Süre bitince video ile 30 dakika daha uzatma teklifini hem oyun içinde hem uygulamaya geri dönerken sınayın. Reddedilirse kayıtlar ve kazanılmış aşamalar korunmalı, Premium ayrıcalıkları sona ermeli. Reklamı atlamak veya yükleme hatası erişim vermemeli.

Canlı reklam öncesinde kendi AdMob uygulama ve birim kimliklerinizi tanımlayın. Gerekli kullanıcı izinlerini ve bölgesel rıza akışını reklam SDK’sını başlatmadan önce uygulayın. Hedef yaş grubuna göre reklam politikalarını, gizlilik metinlerini ve Play beyanlarını güncelleyin. Oynanabilir içerik veya video seçimini ağ yapar. Yerel zaman damgası test içindir. Canlı sürümde ödülü ve süreyi sunucuda doğrulayın.

## Mağaza paketi

1. Play Console hesabını ve uygulamayı oluşturun. Paket adını ilk yüklemeden önce doğrulayın.
2. Yükleme anahtarını güvenli bir yerde saklayın. `android/key.properties.example` dosyasını `android/key.properties` olarak kopyalayıp gerçek değerleri girin. `storeFile` için tam yol veya `android/` dizinine göre yol kullanın. Windows yollarında düz eğik çizgi kullanın.
3. Alternatif olarak CI imzası için `ANDROID_KEYSTORE_PATH`, `ANDROID_KEYSTORE_PASSWORD`, `ANDROID_KEY_ALIAS`, `ANDROID_KEY_PASSWORD` değişkenlerini birlikte tanımlayın. Anahtarı ve parolaları Git'e eklemeyin.
4. Her güncellemede `pubspec.yaml` içindeki `version` alanında artı işaretinden sonraki yapı numarasını artırın. Hedef Android API seviyesini Play Console gereksinimleriyle karşılaştırın.
5. `flutter build appbundle --release` komutuyla AAB oluşturun. İmza bilgisi yoksa çıktı Play'e yüklenemez. `jarsigner -verify -verbose -certs build/app/outputs/bundle/release/app-release.aab` ile imzayı kontrol edin.
6. Önce dahili test kanalında temiz kurulum, güncelleme, çevrimdışı oyun, ses, kayıt ve Premium geri yüklemeyi sınayın.

## Yayından önce tamamlanacaklar

- Mağaza simgesi [icon.png](play/icon.png) 512 × 512 piksel. Özellik görselini ve gerçek cihaz ekran görüntülerini ekleyin. [Türkçe mağaza metnini](play/magaza-tr.md) yayın sürümüne göre kontrol edin.
- Mağaza sayfası açıldığında Ayarlar → Paylaş bağlantısını `https://play.google.com/store/apps/details?id=com.nanogram3d.app` olarak güncelleyin.
- [Gizlilik taslağını](play/gizlilik-tr.md) yayın sürümündeki SDK'lar ve ödeme akışına göre güncelleyin. Gizlilik politikası için `https://example.com/privacy-policy`, destek için `https://example.com/support` geçici adreslerini gerçek sayfalarla değiştirin. İletişim e-postasını doğrulayın.
- Tek seferlik, tüketilmeyen ürün için geçici kimlik `premium_unlock`. Gerçek satın alma henüz bağlı değil. Play Billing, satın alma doğrulaması, onaylama ve geri yükleme tamamlanmadan ücretli içerik vaat etmeyin.
- Veri güvenliği, uygulama erişimi, reklam beyanı, içerik derecelendirmesi ve hedef kitle formlarını yayımlanan sürüme göre doldurun. Denetim için Play'in uygulama erişimi bölümünde yönerge verin.
