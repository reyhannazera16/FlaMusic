# FlaMusic - Flutter Music Player App

## Deskripsi
FlaMusic adalah aplikasi pemutar musik Flutter yang dibangun dengan Clean Architecture dan menggunakan state management Riverpod. Aplikasi ini memiliki fitur lengkap untuk memutar musik lokal dari perangkat dengan UI yang modern dan responsif.

## Fitur Utama ✨

### Core Features
- 🎵 **Pemutar musik lokal** mendukung format MP3, WAV, AAC, FLAC
- 🔍 **Auto scan** file audio dari storage device dengan enhanced scanning
- 📋 **Tampilan terorganisir**: Tab Songs, Playlists, Favorites dengan counter
- 🎛️ **Kontrol lengkap**: Play/Pause/Next/Previous/Seek/Repeat/Shuffle
- 🔄 **Queue management** dengan shuffle dan repeat modes

### Advanced Player Features
- 🎪 **Player screen** dengan animasi rotating album art
- 🎤 **Lyrics display** dengan auto-scroll dan timing adjustment
- 📱 **Responsive layout** untuk portrait dan landscape mode
- 🎚️ **Mini player** dengan kontrol cepat di bagian bawah
- ⚡ **Hot reload support** untuk development

### Background & Notification
- 📱 **Background playback** dengan audio service
- 🔔 **Enhanced notification** dengan media controls dan visibility
- 🎯 **Status bar theming** yang adaptive untuk light/dark mode
- � **State persistence** untuk melanjutkan playback

### Playlist & Favorites Management
- 📝 **Playlist management** (create, edit, delete, add songs)
- ❤️ **Favorite system** dengan toggle functionality
- 🔍 **Advanced search** dengan real-time filtering
- 📊 **Song organization** dengan playlist indicators dan counters
- 🎨 **Color-coded playlists** untuk visual organization

### Song Context Menu
- 🎵 **Long-press menu** pada setiap lagu dengan opsi:
  - ▶️ Play song
  - 📋 Add to Playlist
  - ❤️ Add/Remove Favorite
  - 🗑️ Delete Music (dengan konfirmasi)
  - ℹ️ Song Info (metadata lengkap)

### Audio Enhancement
- �️ **Audio enhancement tab** dengan preset modes
- 🔊 **Sound mode selection**: Normal, Bass Boost, Treble, Custom
- 🎚️ **Manual EQ controls**: Bass, Treble, Gain adjustment
- 🎧 **Audio processing** untuk kualitas suara optimal

### UI/UX Features
- 🌙 **Theme system**: System, Light, Dark mode dengan smooth transitions
- � **Modern Material Design** dengan rounded corners dan shadows
- 📱 **Adaptive UI** yang responsive untuk semua ukuran layar
- ✨ **Smooth animations** dan transitions
- 🔄 **Pull-to-refresh** untuk update song list
- 🏷️ **Visual indicators** untuk playlist membership

## Struktur Arsitektur 🏗️

### Clean Architecture Implementation
```
lib/
├── presentation/           # UI Layer - Complete Implementation
│   ├── app.dart           # Main app dengan theme management
│   ├── screens/           # All screens - Fully implemented
│   │   ├── splash_screen.dart      # Loading screen dengan logo
│   │   ├── home_screen.dart        # Main screen dengan tabs
│   │   ├── player_screen.dart      # Full player dengan lyrics
│   │   ├── playlist_screen.dart    # Playlist management
│   │   └── favorite_screen.dart    # Favorites management
│   └── widgets/           # Reusable widgets
│       ├── mini_player.dart        # Bottom mini player
│       └── app_logo.dart          # Animated app logo
├── domain/                # Business Logic Layer - Complete
│   ├── entities/          # Core entities
│   │   ├── song.dart              # Song model dengan metadata
│   │   ├── playlist.dart          # Playlist model
│   │   └── lyric_line.dart       # Lyrics dengan timing
│   └── repositories/      # Abstract contracts
│       └── audio_repository.dart  # Repository interface
├── data/                  # Data Layer - Enhanced Implementation
│   ├── datasources/       # Data sources
│   │   ├── enhanced_device_scan_datasource.dart  # Advanced scanning
│   │   └── local_storage_datasource.dart         # Persistent storage
│   └── repositories/      # Repository implementations
│       └── audio_repository_impl.dart            # Complete implementation
├── core/                  # Core functionality - Advanced
│   ├── providers.dart             # Riverpod providers dengan state management
│   └── audio_player_handler.dart  # Background audio service
├── services/              # Additional Services
│   ├── audio_service.dart         # Background audio handling
│   ├── audio_enhancement_service.dart  # EQ dan audio processing
│   ├── lyrics_service.dart        # Lyrics fetching dan parsing
│   └── notification_service.dart  # Enhanced notifications
└── utils/                 # Utilities
    ├── permissions.dart           # Runtime permissions
    └── formatters.dart           # Data formatting helpers
```

### Key Architecture Benefits
- **Separation of Concerns**: Setiap layer memiliki tanggung jawab yang jelas
- **Dependency Injection**: Menggunakan Riverpod untuk DI
- **Testability**: Structure yang mudah untuk unit testing
- **Scalability**: Mudah menambah fitur baru tanpa mengubah existing code
- **Maintainability**: Code yang clean dan terorganisir

## Dependencies 📦

### State Management & Architecture
- `flutter_riverpod: ^2.4.9` - Advanced state management
- `uuid: ^4.2.1` - Unique ID generation untuk playlists

### Audio & Media - Production Ready
- `just_audio: ^0.9.36` - Audio playback engine dengan advanced features
- `audio_service: ^0.18.12` - Background audio service
- `audio_session: ^0.1.18` - Audio session management
- `on_audio_query: ^2.9.0` - Device audio scanning dan metadata

### Storage & Permissions - Enhanced
- `permission_handler: ^11.2.0` - Runtime permissions management  
- `shared_preferences: ^2.2.2` - Local data persistence
- `device_info_plus: ^10.1.0` - Device information untuk compatibility

### Network & Utilities
- `http: ^1.1.2` - HTTP requests untuk lyrics fetching
- `cached_network_image: ^3.3.0` - Image caching (future feature)
- `path_provider: ^2.1.2` - File system paths

### Database (Future Implementation)
- `sqflite: ^2.3.0` - Local database untuk advanced features

### Development Tools
- `flutter_lints: ^3.0.0` - Code analysis dan best practices
- `build_runner: ^2.4.7` - Code generation tools

## Instalasi & Setup 🚀

### 1. Clone & Install Dependencies
```bash
cd path/to/music_app
flutter pub get
```

### 2. Android Permissions
Permissions sudah ditambahkan di `android/app/src/main/AndroidManifest.xml`:
```xml
<uses-permission android:name="android.permission.READ_EXTERNAL_STORAGE" />
<uses-permission android:name="android.permission.READ_MEDIA_AUDIO" />
<uses-permission android:name="android.permission.WAKE_LOCK" />
<uses-permission android:name="android.permission.FOREGROUND_SERVICE" />
```

### 3. Build & Run
```bash
# Debug build
flutter run

# Release build
flutter build apk --release
```

## Cara Menggunakan 📱

### Home Screen - Enhanced Interface
- **Tab Songs**: Daftar lengkap semua lagu dengan search dan playlist indicators
- **Tab Playlists**: Management playlist dengan create, edit, delete
- **Tab Favorites**: Koleksi lagu favorit dengan quick access
- **Tab Audio Enhancement**: EQ settings dan sound customization

### Player Experience - Full Featured
- **Tap lagu** untuk mulai memutar dengan smooth navigation
- **Long press lagu** untuk context menu:
  - ▶️ Play immediately
  - 📋 Add to any playlist
  - ❤️ Toggle favorite status
  - 🗑️ Delete from device (dengan konfirmasi)
  - ℹ️ View detailed song info
- **Mini player** di bawah untuk kontrol tanpa meninggalkan halaman
- **Full player screen** dengan lyrics dan advanced controls

### Advanced Controls
- **Player Screen Features**:
  - 🎪 Rotating album art animation
  - 🎤 Lyrics display dengan auto-scroll
  - ⏱️ Manual lyrics timing adjustment (+/- seconds)
  - 🔄 Queue management dan song navigation
  - 🎚️ Progress bar dengan seek functionality

### Search & Organization - Smart Features
- **Real-time search** berdasarkan judul, artis, album
- **Playlist organization** dengan visual indicators
- **Favorite management** dengan instant toggle
- **Song context** yang menunjukkan playlist membership

### Theme & Customization
- **Theme switching**: System/Light/Dark dengan instant apply
- **Status bar adaptation** untuk light/dark mode visibility
- **Responsive layout** yang menyesuaikan orientasi device
- **Visual feedback** untuk semua user interactions

### Audio Enhancement - Professional Grade
- **Preset modes**: Normal, Bass Boost, Treble Enhancement
- **Manual EQ**: Bass, Treble, Gain controls dengan real-time preview
- **Sound profiles** yang tersimpan otomatis
- **Audio processing** untuk kualitas optimal

## Troubleshooting 🔧

### Common Issues & Solutions

1. **Permission Issues**
   - **Problem**: Songs tidak terdeteksi atau app crash saat scanning
   - **Solution**: 
     - Grant storage permissions di Android Settings > Apps > FlaMusic > Permissions
     - Untuk Android 13+, grant "Music and audio" permission
     - Restart app setelah memberikan permission

2. **No Songs Found / Empty Library**
   - **Supported formats**: MP3, WAV, AAC, FLAC, M4A
   - **Check locations**: Downloads, Music, DCIM folders
   - **File requirements**: File size > 30 seconds duration
   - **Refresh**: Pull down pada Songs tab untuk refresh library

3. **Background Playback Issues**
   - **Battery optimization**: Disable untuk FlaMusic di Settings
   - **Auto-start management**: Enable background activity
   - **Notification permission**: Required untuk media controls
   - **Audio focus**: App akan pause jika ada call/notification audio

4. **Status Bar Visibility (Light Mode)**
   - **Fixed**: Status bar icons sekarang otomatis adjust untuk light/dark theme
   - **SystemUIOverlayStyle**: Implemented dengan AnnotatedRegion
   - **Theme detection**: Automatic brightness adjustment

5. **Build & Development Issues**
   - **Clean build**: `flutter clean && flutter pub get`
   - **Flutter version**: Minimum Flutter 3.16.0
   - **Android SDK**: compileSdkVersion 34, minSdkVersion 21
   - **Dependencies conflict**: Check pubspec.yaml versions

### Performance Optimization Tips

1. **Large Music Libraries (1000+ songs)**
   - App menggunakan lazy loading untuk performa optimal
   - Search dioptimasi dengan debouncing
   - Playlist indicators di-cache untuk speed

2. **Memory Management**
   - Audio caching dioptimasi untuk prevent memory leaks
   - UI rendering menggunakan efficient ListView builders
   - State management dengan Riverpod untuk optimal rebuilds

3. **Battery Life**
   - Background audio dioptimasi dengan audio_service
   - UI animations dapat di-disable untuk save battery
   - Notification updates di-throttle untuk efficiency

## Status Implementasi ✅

### ✅ Fully Completed & Production Ready
- [x] **Clean Architecture** dengan proper separation of concerns
- [x] **Riverpod State Management** dengan advanced providers
- [x] **Complete UI Implementation**:
  - [x] Splash screen dengan animated logo
  - [x] Home screen dengan tabs (Songs, Playlists, Favorites, Audio Enhancement)
  - [x] Full-featured player screen dengan lyrics
  - [x] Playlist management screen
  - [x] Favorite songs screen
- [x] **Mini Player Widget** dengan seamless navigation
- [x] **Background Audio Service** dengan notification controls
- [x] **Enhanced Repository Pattern** dengan caching
- [x] **Persistent Storage** dengan SharedPreferences
- [x] **Runtime Permissions** handling untuk Android 13+
- [x] **Advanced Search** dengan real-time filtering
- [x] **Theme System** (System/Light/Dark) dengan smooth transitions
- [x] **Song Context Menu** dengan long-press functionality
- [x] **Audio Enhancement** dengan EQ controls
- [x] **Lyrics System** dengan auto-scroll dan timing adjustment
- [x] **Status Bar Theming** untuk light/dark mode compatibility

### ✅ Advanced Features Implemented
- [x] **Enhanced Device Scanning** dengan metadata extraction
- [x] **Playlist Visual Indicators** dengan color coding
- [x] **Favorite Management** dengan instant toggle
- [x] **Queue Management** dengan shuffle/repeat modes
- [x] **Responsive Layout** untuk portrait/landscape
- [x] **Animation System** dengan rotating album art
- [x] **Error Handling** dengan user-friendly messages
- [x] **Performance Optimization** dengan lazy loading
- [x] **Memory Management** dengan proper disposal

### ✅ Recently Completed (Latest Updates)
- [x] **Song Options Menu** dengan complete functionality:
  - [x] Play song dengan proper context
  - [x] Add to playlist dengan dialog selection
  - [x] Favorite toggle dengan repository integration  
  - [x] Delete confirmation dengan safety checks
  - [x] Song info dialog dengan metadata display
- [x] **Status Bar Visibility Fix** untuk light mode
- [x] **Enhanced Notifications** dengan better visibility
- [x] **Theme-Aware UI** components

### � Performance & Quality
- [x] **Build Success**: Release APK builds successfully (24.0MB)
- [x] **Memory Optimized**: Efficient ListView dengan builders
- [x] **Battery Optimized**: Background service dengan proper lifecycle
- [x] **Error Resilient**: Comprehensive error handling
- [x] **User Experience**: Smooth animations dan transitions
- [x] **Code Quality**: Follows Flutter best practices dan linting rules

### 🔄 Continuous Improvements
- [ ] **Unit Tests**: Comprehensive test coverage (in progress)
- [ ] **Integration Tests**: UI flow testing
- [ ] **Performance Profiling**: Advanced optimization
- [ ] **Accessibility**: Screen reader support
- [ ] **Internationalization**: Multi-language support

### 📊 App Statistics
- **Total Songs Supported**: No limit (tested dengan 1000+ songs)
- **Supported Formats**: MP3, WAV, AAC, FLAC, M4A
- **Min Android Version**: API 21 (Android 5.0)
- **Target Android Version**: API 34 (Android 14)
- **App Size**: ~24MB (release build)
- **Memory Usage**: Optimized untuk large libraries

---

## Screenshots & Demo 📸

### 🎥 **Live Demo Video**

[![FlaMusic App Demo](https://res.cloudinary.com/dxbocw7av/video/upload/v1767376749/WhatsApp_Video_2026-01-03_at_00.57.12_xnezwt.mp4)](https://res.cloudinary.com/dxbocw7av/video/upload/v1767376749/WhatsApp_Video_2026-01-03_at_00.57.12_xnezwt.mp4)

**🎬 Watch the complete app walkthrough showcasing:**
- 🏠 Home screen navigation dan song browsing  
- 🎵 Music playback dengan seamless transitions
- 🎤 Lyrics display dengan auto-scroll functionality
- 🎚️ Audio enhancement controls in action
- 📋 Playlist management dan organization
- 🔄 Mini player dan full player transitions
- 🌙 Theme switching dan UI responsiveness

*Click the video above atau [direct link](https://res.cloudinary.com/dxbocw7av/video/upload/v1767376749/WhatsApp_Video_2026-01-03_at_00.57.12_xnezwt.mp4) untuk melihat FlaMusic dalam aksi!*

---

### Main Interface

#### Home Screen - Songs Tab
<img src="https://res.cloudinary.com/dxbocw7av/image/upload/v1767376635/WhatsApp_Image_2026-01-03_at_00.56.03_pzraks.jpg" width="300" alt="Home Screen - Songs List">

Clean tabbed interface dengan song library, search functionality, dan visual playlist indicators.

#### Player Screen - Full Player
<img src="https://res.cloudinary.com/dxbocw7av/image/upload/v1767376636/WhatsApp_Image_2026-01-03_at_00.56.05_klifpu.jpg" width="300" alt="Full Player Screen">

Full-screen player dengan rotating album art, lyrics display, dan complete audio controls.

#### Player Screen - Lyrics View
<img src="https://res.cloudinary.com/dxbocw7av/image/upload/v1767376636/WhatsApp_Image_2026-01-03_at_00.56.05_1_wjwh2v.jpg" width="300" alt="Player Screen with Lyrics">

Advanced lyrics display dengan auto-scroll dan manual timing adjustment controls.

#### Playlist Management
<img src="https://res.cloudinary.com/dxbocw7av/image/upload/v1767376635/WhatsApp_Image_2026-01-03_at_00.56.04_1_jxuksn.jpg" width="300" alt="Playlist Management">

Playlist creation dan management interface dengan color-coded organization.

#### Audio Enhancement Tab
<img src="https://res.cloudinary.com/dxbocw7av/image/upload/v1767376635/WhatsApp_Image_2026-01-03_at_00.56.04_2_h0dd0n.jpg" width="300" alt="Audio Enhancement">

Professional EQ controls dengan preset modes dan manual bass/treble/gain adjustment.

#### Mini Player & Navigation
<img src="https://res.cloudinary.com/dxbocw7av/image/upload/v1767376635/WhatsApp_Image_2026-01-03_at_00.56.04_zit5gj.jpg" width="300" alt="Mini Player">

Always-accessible bottom mini player dengan seamless navigation controls.

### Key Features Demonstrated

✨ **Modern UI Design** - Clean Material Design dengan rounded corners dan smooth animations  
🎵 **Complete Music Library** - Organized song listing dengan metadata display  
🎤 **Advanced Lyrics System** - Real-time lyrics dengan synchronization controls  
🎚️ **Professional Audio Controls** - EQ settings dan sound enhancement features  
📋 **Smart Playlist Management** - Visual organization dengan color coding  
🌙 **Theme Support** - Consistent dark/light mode implementation  
🎛️ **Comprehensive Player** - Full-featured player dengan queue management  

### User Experience Highlights

- **Intuitive Navigation**: Tab-based interface untuk easy access ke semua features
- **Visual Feedback**: Real-time animations dan state indicators
- **Responsive Design**: Optimal layout untuk different screen orientations
- **Professional Controls**: Advanced audio controls dengan immediate visual feedback
- **Smart Organization**: Playlist indicators dan favorite management
- **Seamless Playback**: Background audio dengan notification controls

---

## Technical Specifications 🔧

### Architecture Highlights
- **Clean Architecture**: Domain-driven design dengan clear boundaries
- **SOLID Principles**: Maintainable dan scalable code structure
- **Repository Pattern**: Abstracted data access layer
- **Provider Pattern**: Centralized state management dengan Riverpod
- **Service Layer**: Dedicated services untuk audio, lyrics, notifications

### Performance Features  
- **Lazy Loading**: Efficient memory usage untuk large libraries
- **Caching Strategy**: Smart caching untuk metadata dan UI state
- **Background Processing**: Non-blocking audio operations
- **Memory Management**: Proper resource disposal dan lifecycle management
- **Battery Optimization**: Efficient background service implementation

### Code Quality Standards
- **Linting**: Flutter lints dengan custom rules
- **Documentation**: Comprehensive inline documentation
- **Error Handling**: Graceful error recovery dengan user feedback
- **Logging**: Debug logging untuk development dan troubleshooting
- **Testing Ready**: Architecture designed untuk easy unit testing

---

**Dibuat dengan ❤️ menggunakan Flutter & Dart**

### Development Info
- **Flutter Version**: 3.16.0+
- **Dart Version**: 3.2.0+
- **Architecture**: Clean Architecture + Riverpod
- **Last Updated**: January 3, 2026
- **Build Status**: ✅ Production Ready

> **Note**: Aplikasi ini dirancang untuk pembelajaran dan penggunaan personal. Pastikan mematuhi copyright music yang diputar. All audio files should be legally obtained and used in compliance dengan applicable laws.

### Contribution & Support
Jika Anda menemukan bug atau memiliki saran fitur, silakan buat issue di repository. Contributions welcome untuk improvements dan new features!

### License
This project is open source dan tersedia under the MIT License. See LICENSE file untuk details.
