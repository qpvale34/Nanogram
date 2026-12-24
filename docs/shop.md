# Nanogram 3D mağazası

Oyuncu mağazayı Ayarlar’dan veya iki oyunun üst çubuğundaki mağaza simgesinden açabilir. Oyun süresi mağazada durur. Klasik tema ücretsizdir. Diğer temalar tek seferlik satın alınır, tüketilmez ve iki oyunda da kullanılabilir. Premium, reklamlar, skorlar ve bölüm kilitleri değişmez.

| Play ürün kimliği | Türkçe | English |
| --- | --- | --- |
| `studio_aurora` | Kuzey Işıkları | Northern Lights |
| `studio_sunset` | Gün Batımı | Sunset |
| `studio_cosmos` | Satürn | Saturn |

## Google Play kurulumu

1. Play Console’da `com.nanogram3d.app` için yukarıdaki üç kimlikle tek seferlik ürünler oluşturun. Her ürün için tek satın alma seçeneği, fiyat ve bölgeleri tanımlayıp etkinleştirin.
2. Uygulamanın Play Console para kazanma ayarlarından Base64 biçimindeki **herkese açık RSA lisans anahtarını** alın. [strings.xml](../android/app/src/main/res/values/strings.xml) içindeki `play_license_key` değerine ekleyin. Özel anahtar veya servis hesabı bilgisi girmeyin. Değer boşken önizlemeler çalışır ve ödeme kapalı kalır.
3. İmzalı AAB’yi dahili test kanalına yükleyin. Google hesabını hem kanalın test grubuna hem lisans test kullanıcılarına ekleyin. Uygulamayı bu hesapla Play Store’dan yükleyin.
4. Google Play test kartlarıyla başarılı, iptal edilen, reddedilen ve gecikmeli ödemeleri sınayın. İki moddan da mağazayı açın. İptalde kilit kalmalı, onaydan sonra teşekkür penceresi açılmalı. Uygulamayı tekrar yükleyip aynı hesapla **Satın almaları geri yükle** seçeneğini deneyin. İade sonrası başarılı sorguda erişim kalkmalı.

## Doğrulama

Android tarafı Play Billing 8.3.0 kullanır. Fiyat Play’den gelir ve ödeme ekranı açılmadan önce yeniden kontrol edilir. Uygulama başlatıldığında, ön plana geldiğinde ve mağaza açıldığında satın almalar sorgulanır. Cihazda yalnızca seçilen tema saklanır. Yeni oturumda Play erişimi doğrulanana kadar Klasik görünür.

`PlayShop.kt` ürün kimliğini, satın alma durumunu, paket adını, token’ın varlığını ve Play imzasını kontrol eder. Bekleyen ödemeler tema açmaz. İmzalı satışlar Google Play’e onaylanır. Bu kontroller cihazda çalışır. Üretimde ek güvence için satın alma token’ını güvenilir bir sunucuda Google Play Developer API ile doğrulayın.
