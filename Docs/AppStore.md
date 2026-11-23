# App Store Connect bilgileri

App Store Connect'te uygulamayı oluştururken bu alanları kopyala-yapıştır yapabilirsin. Karakter sınırları kontrol edildi.

## Genel

| Alan | Değer |
|---|---|
| Bundle ID | `com.batuhan.overload` |
| SKU | `overload-ios` |
| Birincil dil | Türkçe |
| Kategori | Sağlık ve Fitness (Health & Fitness) |
| İkincil kategori | Yaşam Tarzı (Lifestyle) |
| Fiyat | Ücretsiz |
| Ülkeler | 174 ülke, Çin anakarası hariç (orada güvenlik değerlendirmesi ve yapay zekâ beyanı isteniyor) |
| İçerik hakları | Üçüncü taraf içerik var, haklar mevcut (Everkinetic çizimleri, CC BY-SA 4.0) |
| Tıbbi cihaz | Hayır (App Compliance) |
| App Store Connect | Apple ID 6838478921; 1.0 (1) 24 Kasım 2026'da incelemeye gönderildi |
| Yaş sınırı | 9+ (her soru "Hayır / Yok", yalnızca "Health or Wellness Topics" Evet) |
| Telif | © 2026 Batuhan Yeşilyurt |
| Gizlilik politikası URL'si | `https://batuhanyslyrt0.github.io/overload-privacy/` |
| Destek URL'si | `https://batuhanyslyrt0.github.io/overload-privacy/` |

## Türkçe

**Ad** (en fazla 30): `Overload: Antrenman Defteri`

**Alt başlık** (en fazla 30): `Set, tekrar ve kilo takibi`

**Tanıtım metni** (en fazla 170):
> Spor salonundaki not defterinin yerine: programını kur, setlerini işaretle, ilerlemeni gör. Ücretsiz, reklamsız; kayıtların yalnızca telefonunda kalır.

**Anahtar kelimeler** (en fazla 100, virgülle):
`spor,fitness,antrenman,gym,salon,ağırlık,set,tekrar,program,vücut,tartı,kilo,kas,güç,egzersiz`

**Açıklama:**
> Overload, spor salonunda not defterine yazdıklarını telefonda tutman için yapıldı: hangi hareketi yaptın, kaç set, kaç tekrar, kaç kilo. Sade bir defter gibi görünür, gerisini kendisi hesaplar.
>
> PROGRAMINI KUR
> Hazır şablonla başla (Tam vücut ya da Push / Pull / Legs) veya kendi günlerini yaz. Yapacağın hareketleri favorilere ekle; program kurarken önce onlar çıkar, birkaçını birden seçebilirsin.
>
> ANTRENMANDA
> Kilo ve tekrarlar bir önceki antrenmandan hazır gelir. Seti bitirince işaretle, dinlenme sayacı kendiliğinden başlar. Her hareketin altında geçen seferki setlerin yazar.
>
> HAREKET KÜTÜPHANESİ
> Serbest ağırlık, makine ve kablo hareketleri: her birinin hareketi gösteren bir çizimi, nasıl yapıldığı ve dikkat etmen gerekenler kısaca yazılı. Kütüphanede olmayan bir aleti kendin ekleyip salondaki makinenin fotoğrafını çekebilirsin.
>
> İLERLEME
> Her hareket için tahmini 1RM grafiği ve en ağır setin. Haftalık özette antrenman, set ve toplam yük sayısı, geçen haftayla karşılaştırma ve yeni rekorların görünür.
>
> TARTI VE VÜCUT AĞIRLIĞI
> Xiaomi Mi Smart Scale 2 kullanıyorsan tartıya çıkman yeterli: Overload ölçümü Bluetooth üzerinden okur ve kaydeder. Kiloyu elle de girebilir, Apple Sağlık'tan alabilir ya da Sağlık'a yazabilirsin.
>
> GİZLİLİK
> Hesap yok, reklam yok, takip yok. Tüm kayıtlar yalnızca telefonunda tutulur; Overload internete veri göndermez.
>
> Tamamen ücretsizdir. Uygulama içi satın alma yoktur.
>
> Hareket çizimleri: Everkinetic, CC BY-SA 4.0.

**Bu sürümdeki yenilikler:**
> Overload'un ilk sürümü.

## Uygulama gizliliği (App Privacy)

"Veri toplanıyor mu?" sorusuna **Hayır, bu uygulamadan veri toplamıyoruz** de. Overload'un sunucusu yok, hiçbir veri telefondan çıkmıyor. Sağlık verisi yalnızca cihazda okunup yazılıyor; Apple'a göre bu "toplama" sayılmaz.

## İnceleme ekibi için not (App Review Information)

> Overload is a workout log. All data stays on the device; there is no account and no server.
> To try it: Today tab › "Önce bir program oluştur" › pick a template › "Bu şablonu ekle", then tap a day to start a workout and tick sets.
> HealthKit: the Body tab ("Vücut") can import body weight from Health ("Sağlık'tan kiloları al"), and Settings can write scale readings to Health. Health data is never shared or used for advertising.
> Bluetooth: the Body tab listens to the advertisement of a Xiaomi Mi Smart Scale 2 to read the weight; it never connects to the scale. Without the scale, weight can be added by hand with the + button.
> The camera is used only to attach a photo of a gym machine to an exercise.

Giriş bilgisi gerekmez ("Sign-in required" kapalı).

## Ekran görüntüleri

`Docs/AppStore/Screenshots/` (6,9 inç, 1320×2868) ve `Docs/AppStore/Screenshots-6.3in/` (1206×2622), Türkçe.
Yeniden almak için: `Tools/screenshots.sh` (örnek veriyle, yalnızca debug derlemesinde).

## Yükleme

```
xcodebuild -project Overload.xcodeproj -scheme Overload -configuration Release -destination 'generic/platform=iOS' -archivePath build/Overload.xcarchive -allowProvisioningUpdates archive
xcodebuild -exportArchive -archivePath build/Overload.xcarchive -exportOptionsPlist Tools/ExportOptions.plist -exportPath build/export -allowProvisioningUpdates
```
