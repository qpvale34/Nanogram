# Hekzagram 3D mağazası

Premium Shop, Ayarlar’da ve oyunun üst çubuğundaki elmas simgesinde bulunur. Bu uygulamanın 28 tasarımı ve satın alımları kendi paketine bağlıdır.

![Özel koleksiyon](play/collection.png)

 Klasik sahne, masa ve saat ücretsizdir. Oyuncu her kategoriyi ayrı seçer.

| Ürün | Google Play ürün kimlikleri |
| --- | --- |
| Kalıcı Premium ve tüm tasarımlar | `premium_unlock` |
| Turkuaz Hisar, Pirinç Şahin, Yüzen Pagoda, Yıldız Gözlemevi | `hex_fortress`, `hex_falcon`, `hex_pagoda`, `hex_observatory` |
| Kuzey Işıkları, Gün Batımı, Satürn | `studio_aurora`, `studio_sunset`, `studio_cosmos` |
| Mercan Resifi, Ay Ormanı, Lav Vadisi | `studio_reef`, `studio_forest`, `studio_volcano` |
| Karbon, Bakır, Yeşim masalar | `bench_carbon`, `bench_copper`, `bench_jade` |
| Rozetler | `badge_crown`, `badge_phoenix`, `badge_knight`, `badge_panda` |
| Yoldaşlar | `buddy_robot`, `buddy_cat`, `buddy_owl`, `buddy_dragon` |
| Yadigârlar | `relic_lantern`, `relic_ship`, `relic_crystal`, `relic_planet` |
| Neon, Altın, Buz saatleri | `clock_neon`, `clock_gold`, `clock_ice` |

Tekli ürünler yalnızca ilgili tasarımı açar. Kalıcı Premium tüm tasarımları açar, reklamları ve destek isteklerini kapatır. Önceki alımlar fiyatı düşürmez. Bekleyen tekli ödeme varken paket, bekleyen paket varken tekli ödeme başlatılamaz.

## Google Mobile Ads denemesi

Android, Google Mobile Ads'in resmi örnek uygulama kimliğini (`ca-app-pub-3940256099942544~3347511713`) ve test birimlerini kullanır: sabit uyarlanabilir (anchored adaptive) üst banner `ca-app-pub-3940256099942544/9214589741`, ödüllü reklam `ca-app-pub-3940256099942544/5224354917`. Test gösterimleri gelir üretmez.

Yeni oyun ve kayıt açılışında destek istenmez. İkinci aşamadan itibaren model değişiminde Premium olmayan oyuncular destek penceresini görebilir. Reklam, atlama ve reklam hatası ilerlemeyi engellemez. Reklam Premium sağlamaz.

## Geliştirici testi

Debug ve profile sürümlerinde Ayarlar → Premium bölümündeki test kodu ve mağazadaki test alımları ücret çekmez. Test Premium’dan çıkmak tekli test alımlarını korur. Mağazadaki test temizliği Google Play haklarını etkilemez. Release sürümünde test alımları ve kod devre dışıdır.

Kimlik girilmezse yayın derlemesinde de örnek reklamlar çalışır. Canlı reklamlar için aynı yayıncıya ait üç parametreyi release derlemesine birlikte verin. `--dart-define=ADMOB_APP_ID=... --dart-define=ADMOB_BANNER_ID=... --dart-define=ADMOB_REWARDED_ID=...`. Debug ve profile her zaman test birimlerini kullanır. Canlı kimliklerle Google UMP izin denetimi devreye girer. Gereken bölgelerde Ayarlar → Hakkında Yasal ve Destek → Reklam gizliliği üzerinden izinler değiştirilebilir. Yayından önce Play/AdMob izin (consent), gizlilik ve yaş kontrollerini gözden geçirin.

## Google Play kurulumu

1. Play Console’da `com.nanogram3d.hex2` için yukarıdaki 29 kimlikle tek seferlik ürünler oluşturun. Her ürün için tek satın alma seçeneği, fiyat ve bölgeleri tanımlayıp etkinleştirin.
2. Uygulamanın Play Console para kazanma ayarlarından Base64 biçimindeki **herkese açık RSA lisans anahtarını** alın. [strings.xml](../android/app/src/main/res/values/strings.xml) içindeki `play_license_key` değerine ekleyin. Özel anahtar veya servis hesabı bilgisi girmeyin. Değer boşken önizlemeler çalışır ve ödeme kapalı kalır.
3. İmzalı AAB’yi dahili test kanalına yükleyin. Google hesabını hem kanalın test grubuna hem lisans test kullanıcılarına ekleyin. Uygulamayı bu hesapla Play Store’dan yükleyin.
4. Google Play test kartlarıyla başarılı, iptal edilen, reddedilen ve gecikmeli ödemeleri sınayın. İki moddan da mağazayı açın. İptalde kilit kalmalı, onaydan sonra teşekkür penceresi açılmalı. Uygulamayı tekrar yükleyip aynı hesapla **Satın almaları geri yükle** seçeneğini deneyin. İade sonrası başarılı sorguda erişim kalkmalı.

## Doğrulama

Android tarafı Play Billing 8.3.0 kullanır. Fiyat Play’den gelir ve ödeme ekranı açılmadan önce yeniden kontrol edilir. Uygulama başlatıldığında, ön plana geldiğinde ve mağaza açıldığında satın almalar sorgulanır. Cihazda yalnızca seçilen tema saklanır. Yeni oturumda Play erişimi doğrulanana kadar Klasik görünür.

`PlayShop.kt` ürün kimliğini, satın alma durumunu, paket adını, token’ın varlığını ve Play imzasını kontrol eder. Bekleyen ödemeler tema açmaz. İmzalı satışlar Google Play’e onaylanır. Bu kontroller cihazda çalışır. Üretimde ek güvence için satın alma token’ını güvenilir bir sunucuda Google Play Developer API ile doğrulayın.
