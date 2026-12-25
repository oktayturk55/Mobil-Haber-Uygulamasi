**English** · [Türkçe](README.tr.md)

# 📰 Mobil Haber Uygulaması

A modern, multilingual iOS news application built with SwiftUI.

![Swift 5](https://img.shields.io/badge/Swift-5-F05138?logo=swift&logoColor=white)
![SwiftUI](https://img.shields.io/badge/Framework-SwiftUI-007AFF)
![iOS 18.2+](https://img.shields.io/badge/iOS-18.2%2B-181818?logo=apple)
![MVVM](https://img.shields.io/badge/Architecture-MVVM-7554C8)
![Xcode](https://img.shields.io/badge/Developer-Xcode-147EFB?logo=xcode&logoColor=white)

## 📖 About the Project

Mobil Haber Uygulaması is a native iOS news application developed with SwiftUI and MVVM architecture. Discover the latest news from Türkiye, the United States, and Germany, explore different categories, save your favorite articles, and enjoy a personalized reading experience with multilingual support and offline access.

## 📱 Screenshots

These screenshots show real articles and publisher images loaded in the iPhone simulator.

| Home | Article Details | Search |
| :---: | :---: | :---: |
| ![Home](Screenshots/home.png) | ![Article Details](Screenshots/detail.png) | ![Search](Screenshots/search.png) |

| Bookmarks | Category | Settings |
| :---: | :---: | :---: |
| ![Bookmarks](Screenshots/bookmarks.png) | ![Category](Screenshots/category.png) | ![Settings](Screenshots/settings.png) |

| Dark Mode | English | German |
| :---: | :---: | :---: |
| ![Dark Mode](Screenshots/dark-mode.png) | ![English](Screenshots/english.png) | ![German](Screenshots/german.png) |

## ✨ Features

### 📰 News Feed

- Browse headlines in a carousel that scrolls with the feed. Tap a headline or a card to open the article.
- Explore categories, pull to refresh, and scroll to load more stories.
- Read the full story on the publisher’s website in the in-app Safari viewer.

### 🌍 Multilingual Support

- Switch between Turkish, English, and German without restarting the app.
- Get a local news feed and matching interface language when you change countries.

### 🔍 Advanced Search

- Search by keyword and sort by date or relevance.
- Revisit recent searches, remove individual terms, or clear your history.
- Search cached stories offline.

### 🔖 Bookmarks

- Save and remove articles. Each country keeps its own collection across launches.
- Get a local notification when you save an article.

### 🎨 User Interface

- Switch between light and dark modes. Article cards adapt to the selected theme.
- Reusable SwiftUI components, animated transitions, and skeleton placeholders keep the feed consistent while stories load.

### ⚡ Performance & Offline Support

- Reopen cached headlines, summaries, and images offline. Full publisher pages require a connection.
- The app caches images in memory and on disk, shares pending downloads, and filters duplicate stories.
- The feed reuses recent results to limit API requests and refreshes when connectivity returns.

## 🧪 Testing

**24 tests passed · 0 failures**

| Area | What the tests check |
| --- | --- |
| News API | Error handling, article identity, and pagination retries |
| Image cache | Shared downloads, disk persistence, and invalid images |
| Offline access | Cached search, feed recovery, and refresh after reconnecting |
| Bookmarks | Separate collections for each country |
| Interface | Tab and category navigation, language switching, and dark mode |
