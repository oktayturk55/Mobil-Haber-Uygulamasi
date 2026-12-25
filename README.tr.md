[English](README.md) · **Türkçe**

# 📰 Mobil Haber Uygulaması

SwiftUI ile geliştirilen, çok dilli bir iOS haber uygulaması.

![Swift 5](https://img.shields.io/badge/Swift-5-F05138?logo=swift&logoColor=white)
![SwiftUI](https://img.shields.io/badge/Framework-SwiftUI-007AFF)
![iOS 18.2+](https://img.shields.io/badge/iOS-18.2%2B-181818?logo=apple)
![MVVM](https://img.shields.io/badge/Architecture-MVVM-7554C8)
![Xcode](https://img.shields.io/badge/Developer-Xcode-147EFB?logo=xcode&logoColor=white)

## 📖 Proje Hakkında

Mobil Haber Uygulaması, SwiftUI ve MVVM mimarisiyle iOS için geliştirildi. Türkiye, ABD ve Almanya gündemini takip edebilir, kategorilere göz atabilir ve ilginizi çeken haberleri kaydedebilirsiniz. Ülke seçiminizle birlikte uygulamanın dili de değişir. İnternet bağlantınız olmadığında daha önce yüklenen haber özetlerine erişebilirsiniz.

## 📱 Ekran Görüntüleri

Bu ekran görüntüleri iPhone simülatöründe, uygulamanın yüklediği gerçek haberler ve yayıncı görselleriyle alındı.

| Ana Sayfa | Haber Detayı | Arama |
| :---: | :---: | :---: |
| ![Ana Sayfa](Screenshots/home.png) | ![Haber Detayı](Screenshots/detail.png) | ![Arama](Screenshots/search.png) |

| Kaydedilenler | Kategori | Ayarlar |
| :---: | :---: | :---: |
| ![Kaydedilenler](Screenshots/bookmarks.png) | ![Kategori](Screenshots/category.png) | ![Ayarlar](Screenshots/settings.png) |

| Karanlık Mod | İngilizce | Almanca |
| :---: | :---: | :---: |
| ![Karanlık Mod](Screenshots/dark-mode.png) | ![İngilizce](Screenshots/english.png) | ![Almanca](Screenshots/german.png) |

## ✨ Özellikler

### 📰 Haber Akışı

- Öne çıkan haberler sayfayla birlikte kayar. Manşete veya haber kartına dokunarak ayrıntıları açabilirsiniz.
- Kategorilere göz atabilir, akışı yenilemek için aşağı çekebilir ve yeni haberler yüklemek için listeyi kaydırabilirsiniz.
- Haberin tamamını uygulama içindeki Safari penceresinde kaynağından okuyabilirsiniz.

### 🌍 Çoklu Dil Desteği

- Uygulamayı yeniden başlatmadan Türkçe, İngilizce ve Almanca arasında geçiş yapabilirsiniz.
- Ülke değiştirdiğinizde haber kaynakları ve arayüz dili birlikte güncellenir.

### 🔍 Gelişmiş Arama

- Anahtar kelimeyle arama yapabilir, sonuçları tarihe veya ilgililik düzeyine göre sıralayabilirsiniz.
- Son aramalarınızı tekrarlayabilir, tek tek silebilir veya tüm geçmişi temizleyebilirsiniz.
- Çevrimdışıyken önbellekteki haberlerde arama yapabilirsiniz.

### 🔖 Kaydedilenler

- Haberleri kaydedebilir veya listenizden çıkarabilirsiniz. Her ülkenin listesi ayrı tutulur ve uygulamayı kapattığınızda korunur.
- Haber kaydettiğinizde bildirim almayı seçebilirsiniz.

### 🎨 Kullanıcı Arayüzü

- Açık ve karanlık mod arasında geçiş yapabilirsiniz. Haber kartları seçtiğiniz temaya uyum sağlar.
- Arayüzde yeniden kullanılabilir SwiftUI bileşenleri, animasyonlu geçişler ve haberler yüklenirken içerik yer tutucuları kullanılır.

### ⚡ Performans ve Çevrimdışı Kullanım

- Önbellekteki başlıkları, özetleri ve görselleri çevrimdışıyken açabilirsiniz. Yayıncının sayfasına erişmek için internet bağlantısı gerekir.
- Uygulama görselleri bellekte ve diskte saklar, aynı görsel için indirme isteklerini birleştirir ve yinelenen haberleri eler.
- Gereksiz API isteklerini azaltmak için güncel sonuçları yeniden kullanır. Bağlantı geri geldiğinde akışı yeniler.

## 🧪 Testler

**24 test geçti · 0 hata**

| Alan | Test kapsamı |
| --- | --- |
| Haber API’si | Hata yönetimi, haber kimliği ve sayfalama hatalarında yeniden deneme |
| Görsel önbelleği | Ortak indirmeler, diskte saklama ve geçersiz görseller |
| Çevrimdışı erişim | Önbellekte arama, kayıtlı akışı açma ve bağlantı geri geldiğinde yenileme |
| Kaydedilenler | Ülkelere göre ayrı haber listeleri |
| Arayüz | Sekme ve kategori geçişleri, dil değişimi ve karanlık mod |
