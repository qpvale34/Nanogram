# AdMob Odaklı $0 Maliyetli Offline Flutter Uygulama Araştırması (2025–2026)

## 1. 2025–2026 AdMob eCPM & Gelir Matematiği

Kaynaklar: `monetizationguy.com` (2025/2026), `appadrevenue.com` (2025/2026), `adjust.com` (2025/2026), `playwire.com` (2025/2026).

| Format | Tier-1 (US/UK/CA) Android | Tier-1 iOS | Türkiye Android | Türkiye iOS |
| :--- | :--- | :--- | :--- | :--- |
| **Rewarded Video** | $15.00 – $25.00 | $18.00 – $30.00+ | $2.00 – $4.50 | $4.00 – $8.00 |
| **Interstitial** | $10.00 – $16.00 | $12.00 – $23.00 | $1.50 – $3.00 | $2.50 – $5.00 |
| **Native** | $3.00 – $7.00 | $4.00 – $9.00 | $0.60 – $1.50 | $1.00 – $2.50 |
| **App Open** | $5.00 – $10.00 | $6.00 – $12.00 | $1.00 – $2.20 | $1.50 – $3.50 |
| **Banner (320x50)** | $0.50 – $2.00 | $0.60 – $1.20 | $0.10 – $0.30 | $0.20 – $0.45 |

**1.000 DAU Aylık Gelir Hesabı (30 gün, Android ağırlıklı, ortalama gösterim varsayımı):**
*Varsayım:* Kişi başı günlük 1 Rewarded + 1.5 Interstitial + 4 Banner gösterimi (`tahmini aralık`).
- **Sadece Türkiye (1.000 DAU):**
  - Rewarded: 30k × ($3.00 / 1000) = **$90** | Interstitial: 45k × ($2.00 / 1000) = **$90** | Banner: 120k × ($0.20 / 1000) = **$24**
  - **Toplam TR:** **~$204 / ay**
- **Global / Tier-1 (EN, 1.000 DAU):**
  - Rewarded: 30k × ($18.00 / 1000) = **$540** | Interstitial: 45k × ($12.00 / 1000) = **$540** | Banner: 120k × ($1.00 / 1000) = **$120**
  - **Toplam Tier-1:** **~$1.200 / ay** (TR'nin ~6 katı; EN + Tier-1 ARB şart).

---

## 2. 8 Somut Uygulama Fikri — 100 Puanlık Skor Matrisi

Kriterler: Maliyetsizlik (20) + MVP Hızı (20) + Gelir Potansiyeli eCPM×Frekans (25) + Tutundurma/ASO (20) + Politika/Rekabet (15) = **100**.

| Fikir | Kategori | MVP (Gün) | Ana Reklam | Tier-1 Uyumu | Puan (/100) |
| :--- | :--- | :--- | :--- | :--- | :--- |
| **1. Nonogram / Picross Pro** | A: Bulmaca | 10–12 | Rewarded (İpucu/Geri Al) + Interstitial | Çok Yüksek | **91** |
| **2. Borç & Taksit Kartopu Takip** | C: Finans | 8–10 | Rewarded (PDF/CSV Rapor) + Banner | Çok Yüksek | **89** |
| **3. Odak & Ortam Sesi (Pomodoro)** | D: Alışkanlık | 6–8 | Rewarded (Ses Paketi/Tema) + App Open | Çok Yüksek | **87** |
| **4. Abonelik & Sabit Gider Radarı** | C: Finans | 7–9 | Rewarded (Yıllık Rapor/Tema) + Banner | Yüksek | **84** |
| **5. Offline Pass-and-Play Parti/Kelime** | D: Parti | 5–7 | Rewarded (Ekstra Deste) + Interstitial | Yüksek | **82** |
| **6. Binary / Takuzu Prosedürel Grid** | A: Bulmaca | 7–9 | Rewarded (İpucu) + Interstitial | Yüksek | **80** |
| **7. Offline PDF/Fatura & Makbuz Tarayıcı** | B: Mikro-Araç | 10–14 | Rewarded (Filigransız HD PDF) + Banner | Orta-Yüksek | **78** |
| **8. Offline Görsel Sıkıştırıcı & Boyutlandırıcı** | B: Mikro-Araç | 6–8 | Rewarded (Toplu İşlem/HD) + Interstitial | Orta | **75** |

---

## 3. Top 3 Kazanan Öneri (Aksiyon Planı)

### 1) Nonogram / Picross Pro (91/100)
- **Döngü & Kanca:** 5x5'ten 15x15'e prosedürel/seed tabanlı piksel bulmacalar (`revenuemap.app` 2025/2026: niş mantık bulmacaları düşük doygunluk, yüksek Rewarded dönüşümü). Günlük seri (streak) + tamamlanan piksel sanat galerisi. ASO: "Nonogram offline logic puzzle".
- **Reklam Yerleşimi:**
  - *Rewarded:* Yanlış hamle geri alma, satır/sütun ipucu, günlük ekstra bulmaca.
  - *Interstitial:* Bölüm bittikten sonra (her 2–3 bölümde 1, min 90 sn ara).
  - *Banner:* Alt kısımda sabit Adaptive Banner (oyun alanından uzak).
- **$0 Teknik Paket:** `shared_preferences` (seri/ayar), `sqflite` (bölüm ilerleme), bundled JSON/seed üreteci, `google_mobile_ads`.
  - *MVP:* G1–3 grid motoru & dokunmatik kaydırma; G4–6 100+ seed/JSON seviye; G7–9 tema + Rewarded/Interstitial + UMP; G10–12 EN/TR ARB & test.
- **Risk & Önlem:** Yanlış dokunmada reklam tuzağı riski → Butonlar oyun ızgarasından min 16dp uzakta.

### 2) Borç & Taksit Kartopu Takip (89/100)
- **Döngü & Kanca:** Banka bağlantısı istemeyen %100 gizli offline borç/taksit eritme (Snowball/Avalanche) simülatörü (`revenuemap.app` 2025/2026: gizlilik odaklı offline finans yüksek eCPM). ASO: "Debt payoff planner offline".
- **Reklam Yerleşimi:**
  - *Rewarded:* Detaylı PDF/CSV ödeme planı dışa aktarma (`medium.com` 2025/2026: PDF export yüksek değerli Rewarded takası), koyu/özel tema açma.
  - *Banner:* Ana liste altında Adaptive Banner. (Interstitial çok seyrek veya yok).
- **$0 Teknik Paket:** `sqflite` (borç/ödeme tablosu), `pdf` + `printing` (`compute()` izolatında), `fl_chart` (borç erime grafiği), `flutter_local_notifications` (taksit hatırlatıcı).
  - *MVP:* G1–3 CRUD + Snowball hesap motoru; G4–6 `fl_chart` + `pdf` export; G7–8 AdMob + UMP + EN/TR ARB; G9–10 test.
- **Risk & Önlem:** Finansal tavsiye uyarısı → "Sadece hesaplama aracıdır" ibaresi; sahte/yanıltıcı finansal vaat yok.

### 3) Odak & Ortam Sesi — Pomodoro (87/100)
- **Döngü & Kanca:** Çalışma/uyku için offline yağmur/kafe/beyaz gürültü mikseri + Pomodoro sayacı + günlük odak ağacı/istatistiği. Yüksek günlük tekrar. ASO: "Focus timer white noise offline".
- **Reklam Yerleşimi:**
  - *Rewarded:* Premium ses paketleri (şömine, orman, lo-fi döngü) ve özel arka plan temalarını 24 saat veya kalıcı açma.
  - *App Open:* Uygulamaya dönüşte (günde max 2 kez, sayaç aktifken gösterme).
- **$0 Teknik Paket:** `just_audio` (bundled `.ogg`/`.mp3` döngüler), `sqflite` (odak geçmişi), `shared_preferences`, `flutter_local_notifications`.
  - *MVP:* G1–2 sayaç + ses mikseri; G3–4 istatistik + bildirim; G5–6 Rewarded kilit açma + UMP; G7–8 EN/TR ARB & test.
- **Risk & Önlem:** APK boyutu şişmesi → Sesleri kısa, sıkıştırılmış `.ogg` (toplam <15 MB) tut.

---

## 4. Google Play & AdMob Kritik Tuzaklar (Checklist)

1. **12 Tester / 14 Gün Kuralı (`dev.to`, `testmyapps.app` 2025/2026):** Kişisel hesaplarda üretim öncesi 12 benzersiz test kullanıcısı 14 gün kesintisiz opt-in kalmalı; 15–20 kişi ile başla.
2. **Test Reklamı Zorunluluğu (`getclosedtesting.com` 2025/2026):** Kapalı testte ASLA canlı AdMob ID kullanma; 14 gün boyunca aynı cihazlardan gelen tıklama Invalid Traffic (IVT) banı getirir.
3. **UMP GDPR & ATT Onayı (`google.com`, `vitalify.asia` 2025/2026):** EEA/UK/İsviçre için Google UMP SDK (IAB TCF v2.2) zorunlu; yoksa reklamlar kesilir.
4. **Made for Ads (MFA) & Tıklama Tuzağı (`google.com` 2025/2026):** Açılışta ani Interstitial yasak. Reklamlar navigasyon/oyun butonlarından ayrı durmalı.
5. **Çoklu Dil & APK Boyutu (`revenuemap.app` 2025/2026):** İlk günden EN + TR (`.arb`) çık; APK <30 MB tut ki indirme dönüşümü düşmesin.

---

## 5. Hızlı Seçim Rehberi

- **En Hızlı Test (6–8 gün):** **Odak & Ortam Sesi (Pomodoro)** — En az kod, hızlı 12-tester testi, yüksek günlük tutundurma.
- **En Dengeli Büyüme (10–12 gün):** **Nonogram / Picross Pro** — En yüksek toplam skor (91), organik oyun araması, doğal Rewarded döngüsü.
- **En Yüksek eCPM Niş (8–10 gün):** **Borç & Taksit Kartopu Takip** — Tier-1 finans eCPM avantajı, sıfır sunucu maliyeti, PDF export ile net Rewarded takası.
