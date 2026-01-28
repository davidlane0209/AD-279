# Техническая спецификация: iOS приложение Screen Recorder (v4.1)

## 1. Назначение документа

Документ описывает требования, UX-потоки, архитектуру, модель данных и нефункциональные требования для iOS-приложения **Screen Recorder**, которое:

- записывает экран iOS устройства (включая другие приложения и системный интерфейс);
- записывает аудио (микрофон и/или системный звук);
- управляет качеством записи (720p/1080p);
- автоматически сохраняет записи в Фото библиотеку;
- предоставляет просмотр и управление записями;
- редактирует видео (обрезка, скорость, поворот, текстовые наложения).

**Язык интерфейса**: английский (EN).

**Дизайн**: Cyberpunk / Futuristic (Cyan, Red/Orange accents на чёрном фоне, SF Mono шрифты, Neon glow эффекты).

**Версия документа:** 4.1 (обновлено 2026-01-19 с исправлениями аудио)

---

## 2. Обзор продукта

### 2.1. Платформы и технические требования

- **iOS 15.0+** (минимальная версия)
- **Swift 5.0+**
- **SwiftUI** (без UIKit-экранов, кроме системных контроллеров)
- **Xcode 15+**
- **Реальное устройство** обязательно (симулятор не поддерживает запись экрана)

### 2.2. Настройки проекта Xcode

**Build Settings (ОБА targets - Main App и Extension):**

```
IPHONEOS_DEPLOYMENT_TARGET = 15.0
GENERATE_INFOPLIST_FILE = YES
SWIFT_VERSION = 5.0
ENABLE_USER_SCRIPT_SANDBOXING = YES
```

**⚠️ ВАЖНО: НЕ добавлять Swift 6 features:**
```
# НЕ ДОБАВЛЯТЬ ЭТИ НАСТРОЙКИ:
# SWIFT_APPROACHABLE_CONCURRENCY
# SWIFT_DEFAULT_ACTOR_ISOLATION
# SWIFT_UPCOMING_FEATURE_MEMBER_IMPORT_VISIBILITY
```

**Info.plist ключи (через Build Settings → INFOPLIST_KEY_*):**

| Ключ Build Settings | Значение (EN) |
|---------------------|---------------|
| `INFOPLIST_KEY_NSMicrophoneUsageDescription` | Screen Recorder needs access to your microphone to record audio along with your screen recording. |
| `INFOPLIST_KEY_NSPhotoLibraryUsageDescription` | Screen Recorder needs permission to access your Photo Library to display saved recordings. |
| `INFOPLIST_KEY_NSPhotoLibraryAddUsageDescription` | Screen Recorder needs permission to save your recordings to your Photo Library. |
| `INFOPLIST_KEY_UIApplicationSceneManifest_Generation` | YES |
| `INFOPLIST_KEY_UILaunchScreen_Generation` | YES |

**Background Modes:**
- `UIBackgroundModes` = audio

**⚠️ КРИТИЧЕСКИ ВАЖНО:** 
- НЕ создавать отдельный файл Info.plist в папке проекта при использовании `GENERATE_INFOPLIST_FILE = YES`

---

## 3. App Groups Configuration

### 3.1. Bundle IDs

| Target | Bundle ID |
|--------|-----------|
| Main App | `SR1.ScreenRec1` |
| Extension | `SR1.ScreenRec1.BroadcastExtension` |

### 3.2. App Group

| Параметр | Значение |
|----------|----------|
| Identifier | `group.SR1.ScreenRec1` |
| Контейнер | `/private/var/mobile/Containers/Shared/AppGroup/[UUID]/` |
| Папка записей | `Recordings/` |

### 3.3. Entitlements

**Основное приложение (SCRFIN.entitlements):**
```xml
<?xml version="1.0" encoding="UTF-8"?>
<!DOCTYPE plist PUBLIC "-//Apple//DTD PLIST 1.0//EN" "http://www.apple.com/DTDs/PropertyList-1.0.dtd">
<plist version="1.0">
<dict>
    <key>com.apple.security.application-groups</key>
    <array>
        <string>group.SR1.ScreenRec1</string>
    </array>
</dict>
</plist>
```

**Broadcast Extension (BroadcastExtension.entitlements):**
```xml
<?xml version="1.0" encoding="UTF-8"?>
<!DOCTYPE plist PUBLIC "-//Apple//DTD PLIST 1.0//EN" "http://www.apple.com/DTDs/PropertyList-1.0.dtd">
<plist version="1.0">
<dict>
    <key>com.apple.security.application-groups</key>
    <array>
        <string>group.SR1.ScreenRec1</string>
    </array>
</dict>
</plist>
```

---

## 4. Совместимость с iOS 15

### 4.1. Запрещённые API (iOS 16+)

| ❌ iOS 16+ API | ✅ iOS 15 альтернатива |
|----------------|------------------------|
| `NavigationStack` | `NavigationView` |
| `.navigationDestination()` | `NavigationLink(destination:)` |
| `.toolbarBackground(Color, for:)` | `UINavigationBarAppearance` в App init |
| `.scrollContentBackground(.hidden)` | `.background(Color).ignoresSafeArea()` |
| `.listStyle(.insetGrouped)` | `.listStyle(InsetGroupedListStyle())` |
| `onChange(of:) { newValue in }` | `onChange(of:) { _ in }` |

### 4.2. Настройка UIAppearance и AVAudioSession

В `SCRFINApp.swift` добавить:

```swift
import SwiftUI
import AVFoundation

@main
struct SCRFINApp: App {
    
    init() {
        configureAudioSession()  // ⚠️ КРИТИЧНО для воспроизведения звука!
        configureAppearance()
    }
    
    // MARK: - Audio Session Configuration
    
    private func configureAudioSession() {
        do {
            let audioSession = AVAudioSession.sharedInstance()
            // ⚠️ .playback позволяет воспроизводить звук даже в беззвучном режиме
            try audioSession.setCategory(.playback, mode: .moviePlayback, options: [.mixWithOthers])
            try audioSession.setActive(true)
        } catch {
            print("Failed to configure audio session: \(error)")
        }
    }
    
    private func configureAppearance() {
        let navBarAppearance = UINavigationBarAppearance()
        navBarAppearance.configureWithOpaqueBackground()
        navBarAppearance.backgroundColor = UIColor.black
        navBarAppearance.titleTextAttributes = [.foregroundColor: UIColor.white]
        navBarAppearance.largeTitleTextAttributes = [.foregroundColor: UIColor.white]
        
        UINavigationBar.appearance().standardAppearance = navBarAppearance
        UINavigationBar.appearance().scrollEdgeAppearance = navBarAppearance
        UINavigationBar.appearance().compactAppearance = navBarAppearance
        
        let tabBarAppearance = UITabBarAppearance()
        tabBarAppearance.configureWithOpaqueBackground()
        tabBarAppearance.backgroundColor = UIColor.black
        
        UITabBar.appearance().standardAppearance = tabBarAppearance
        if #available(iOS 15.0, *) {
            UITabBar.appearance().scrollEdgeAppearance = tabBarAppearance
        }
    }
    
    var body: some Scene {
        WindowGroup {
            ContentView()
                .preferredColorScheme(.dark)
        }
    }
}
```

---

## 5. Структура проекта

```
SCRFIN/
├── SCRFIN/
│   ├── SCRFINApp.swift              # Точка входа + UIAppearance + AVAudioSession
│   ├── ContentView.swift            # TabView навигация
│   │
│   ├── Managers/
│   │   ├── ScreenRecorderManager.swift  # Управление записью, Darwin Notifications
│   │   ├── RecordingsManager.swift      # Управление файлами
│   │   └── VideoEditorManager.swift     # Редактирование видео
│   │
│   ├── Models/
│   │   ├── Recording.swift              # Модель записи
│   │   ├── RecordingState.swift         # Состояния записи
│   │   ├── RecordingQuality.swift       # Настройки качества
│   │   └── TextOverlay.swift            # Текстовые наложения + VideoEditSettings
│   │
│   ├── Views/
│   │   ├── MainView.swift               # Главный экран записи
│   │   ├── RecordingsView.swift         # Список записей
│   │   ├── VideoPlayerView.swift        # Плеер видео (с AVAudioSession!)
│   │   ├── VideoEditorView.swift        # Расширенный редактор (с preview rotation)
│   │   ├── SettingsView.swift           # Настройки
│   │   └── DebugView.swift              # Отладка
│   │
│   ├── Components/
│   │   ├── BroadcastPickerView.swift    # Обёртка RPSystemBroadcastPickerView
│   │   ├── RecordingRowView.swift       # Ячейка списка записей
│   │   ├── ShareSheet.swift             # UIActivityViewController обёртка
│   │   └── SystemVideoEditor.swift      # UIVideoEditorController обёртка
│   │
│   ├── Utilities/
│   │   ├── Constants.swift              # Константы приложения
│   │   ├── DebugLogger.swift            # Логирование (включая логи Extension)
│   │   ├── HapticManager.swift          # Тактильная отдача
│   │   └── Extensions.swift             # SwiftUI/Foundation расширения
│   │
│   └── Assets.xcassets/
│
└── BroadcastExtension/
    ├── SampleHandler.swift              # ⚠️ КРИТИЧЕСКИЙ ФАЙЛ - обработка записи
    ├── Info.plist                       # Extension Info.plist
    └── BroadcastExtension.entitlements  # App Groups права
```

---

## 6. ⚠️ BROADCAST EXTENSION - КРИТИЧЕСКАЯ ЧАСТЬ

### 6.1. Общие принципы

Extension работает **в отдельном процессе** от основного приложения. Это означает:
- Extension может быть убит системой в любой момент
- Нет прямого доступа к состоянию основного приложения
- Коммуникация только через App Group (файлы, UserDefaults) и Darwin Notifications

### 6.2. Логика записи аудио (⚠️ КРИТИЧНО)

**Два источника аудио:**
- `audioApp` — системный звук (музыка, видео, игры). Приходит только когда что-то воспроизводится!
- `audioMic` — звук с микрофона. Приходит только если микрофон включён в СИСТЕМНОМ ДИАЛОГЕ iOS!

**Логика выбора источника:**

| Настройка микрофона | audioMic приходит? | Результат |
|---------------------|--------------------|-----------| 
| Выключен | — | Записывается audioApp (системный звук) |
| Включён | Да | Записывается audioMic (микрофон) |
| Включён | Нет (30+ samples) | FALLBACK → audioApp (системный звук) |

**⚠️ ВАЖНО:** Если микрофон включён в приложении, но пользователь НЕ включил его в системном диалоге iOS, audioMic samples НЕ ПРИДУТ, и сработает fallback на системный звук.

### 6.3. Обмен данными между App и Extension

**Настройки (App → Extension):**
```swift
// В основном приложении (ScreenRecorderManager)
private var sharedDefaults: UserDefaults? {
    UserDefaults(suiteName: "group.SR1.ScreenRec1")
}

// Сохранение настройки
sharedDefaults?.set(value, forKey: "isMicrophoneEnabled")
sharedDefaults?.synchronize() // Важно для немедленной синхронизации
```

```swift
// В Extension (SampleHandler)
private var sharedDefaults: UserDefaults? {
    UserDefaults(suiteName: "group.SR1.ScreenRec1")
}

// Чтение настройки (читать ТОЛЬКО в broadcastStarted!)
private var isMicrophoneEnabled: Bool {
    sharedDefaults?.bool(forKey: "isMicrophoneEnabled") ?? false
}
```

**Уведомления (Extension → App):**
```swift
// В Extension - отправка
private func sendDarwinNotification(_ name: String) {
    CFNotificationCenterPostNotification(
        CFNotificationCenterGetDarwinNotifyCenter(),
        CFNotificationName(name as CFString),
        nil, nil, true
    )
}

// Использование
sendDarwinNotification("SR1.ScreenRec1.recordingStarted")
sendDarwinNotification("SR1.ScreenRec1.recordingStopped")
```

### 6.4. SampleHandler - ПОЛНЫЙ РАБОЧИЙ КОД

```swift
//
//  SampleHandler.swift
//  BroadcastExtension
//

import ReplayKit
import AVFoundation

class SampleHandler: RPBroadcastSampleHandler {
    
    // MARK: - Properties
    
    private var assetWriter: AVAssetWriter?
    private var videoInput: AVAssetWriterInput?
    private var audioInput: AVAssetWriterInput?
    
    private var isRecording = false
    private var sessionStarted = false
    private var videoSize: CGSize?
    private var firstSampleTime: CMTime?
    private var hasAudioStarted = false
    
    // Cached samples and format
    private var pendingVideoSamples: [CMSampleBuffer] = []
    private var pendingAudioSamples: [CMSampleBuffer] = []
    private var audioFormatDescription: CMFormatDescription?
    private var writerSetupComplete = false
    
    private let fileManager = FileManager.default
    private var outputURL: URL?
    
    // MARK: - App Group
    
    private let appGroupIdentifier = "group.SR1.ScreenRec1"
    
    private var appGroupContainerURL: URL? {
        fileManager.containerURL(forSecurityApplicationGroupIdentifier: appGroupIdentifier)
    }
    
    private var recordingsDirectoryURL: URL? {
        appGroupContainerURL?.appendingPathComponent("Recordings")
    }
    
    // MARK: - User Defaults (App Group)
    
    private var sharedDefaults: UserDefaults? {
        UserDefaults(suiteName: appGroupIdentifier)
    }
    
    // ⚠️ ВАЖНО: Читать настройки ТОЛЬКО в broadcastStarted, не кэшировать!
    private var isMicrophoneEnabled: Bool {
        sharedDefaults?.bool(forKey: "isMicrophoneEnabled") ?? false
    }
    
    private var recordingQuality: String {
        sharedDefaults?.string(forKey: "recordingQuality") ?? "high"
    }
    
    private var autoSaveToPhotos: Bool {
        sharedDefaults?.bool(forKey: "autoSaveToPhotos") ?? true
    }
    
    private var bitrate: Int {
        recordingQuality == "standard" ? 3_000_000 : 6_000_000
    }
    
    // MARK: - Broadcast Lifecycle
    
    override func broadcastStarted(withSetupInfo setupInfo: [String: NSObject]?) {
        writeStatus("STARTED at \(Date())")
        writeStatus("Mic enabled: \(isMicrophoneEnabled), Quality: \(recordingQuality)")
        sendDarwinNotification("SR1.ScreenRec1.recordingStarted")
        
        // ⚠️ ПОЛНЫЙ СБРОС всего состояния
        sessionStarted = false
        firstSampleTime = nil
        hasAudioStarted = false
        audioAppSampleCount = 0
        audioMicSampleCount = 0
        audioAppFormatDescription = nil
        audioMicFormatDescription = nil
        usingMicrophoneAudio = false
        audioSamplesWritten = 0
        audioSamplesDropped = 0
        videoSampleCount = 0
        pendingVideoSamples = []
        pendingAudioSamples = []
        audioFormatDescription = nil
        writerSetupComplete = false
        assetWriter = nil
        videoInput = nil
        audioInput = nil
        videoSize = nil
        
        createRecordingsDirectoryIfNeeded()
        
        let fileName = "ScreenRec_\(dateString()).mp4"
        guard let recordingsURL = recordingsDirectoryURL else {
            writeStatus("ERROR: Cannot access App Group container")
            finishBroadcastWithError(NSError(domain: "SampleHandler", code: 1, userInfo: [
                NSLocalizedDescriptionKey: "Cannot access App Group container"
            ]))
            return
        }
        
        outputURL = recordingsURL.appendingPathComponent(fileName)
        writeStatus("Output URL: \(outputURL?.path ?? "nil")")
    }
    
    override func broadcastPaused() {
        writeStatus("PAUSED")
    }
    
    override func broadcastResumed() {
        writeStatus("RESUMED")
    }
    
    override func broadcastFinished() {
        writeStatus("FINISHING...")
        writeStatus("  audioApp samples: \(audioAppSampleCount), audioMic samples: \(audioMicSampleCount)")
        writeStatus("  micEnabled: \(isMicrophoneEnabled), usingMic: \(usingMicrophoneAudio)")
        writeStatus("  audioWritten: \(audioSamplesWritten), audioDropped: \(audioSamplesDropped)")
        writeStatus("  hasAudioStarted: \(hasAudioStarted), sessionStarted: \(sessionStarted)")
        
        // ⚠️ КРИТИЧНО: Отправить уведомление СРАЗУ, до любых async операций
        // Extension может быть убит системой сразу после выхода из этого метода
        sendDarwinNotification("SR1.ScreenRec1.recordingStopped")
        
        guard isRecording else {
            writeStatus("No recording in progress")
            return
        }
        
        isRecording = false
        
        videoInput?.markAsFinished()
        audioInput?.markAsFinished()
        
        assetWriter?.finishWriting { [weak self] in
            guard let self = self else { return }
            
            if let error = self.assetWriter?.error {
                self.writeStatus("ERROR finishing: \(error.localizedDescription)")
            } else if let url = self.outputURL {
                let fileSize = (try? self.fileManager.attributesOfItem(atPath: url.path)[.size] as? Int64) ?? 0
                self.writeStatus("SUCCESS: \(fileSize / 1024)KB saved at \(Date())")
                
                if self.autoSaveToPhotos {
                    self.saveToPhotosLibrary(url: url)
                }
            }
        }
    }
    
    // MARK: - Sample Buffer Processing
    
    private var audioAppSampleCount = 0
    private var audioMicSampleCount = 0
    private var audioAppFormatDescription: CMFormatDescription?
    private var audioMicFormatDescription: CMFormatDescription?
    private var usingMicrophoneAudio = false
    
    // Порог для fallback: если mic включён, но нет mic samples после N app samples
    private let micFallbackThreshold = 30
    
    override func processSampleBuffer(_ sampleBuffer: CMSampleBuffer, with sampleBufferType: RPSampleBufferType) {
        guard CMSampleBufferDataIsReady(sampleBuffer) else { return }
        
        switch sampleBufferType {
        case .video:
            handleVideoSample(sampleBuffer)
            
        case .audioApp:
            audioAppSampleCount += 1
            if audioAppSampleCount == 1 {
                if let formatDesc = CMSampleBufferGetFormatDescription(sampleBuffer),
                   let asbd = CMAudioFormatDescriptionGetStreamBasicDescription(formatDesc)?.pointee {
                    writeStatus("audioApp format: \(asbd.mSampleRate)Hz, \(asbd.mChannelsPerFrame)ch")
                }
                audioAppFormatDescription = CMSampleBufferGetFormatDescription(sampleBuffer)
            }
            
            // ⚠️ Если микрофон ВЫКЛЮЧЕН - используем системный звук (audioApp)
            if !isMicrophoneEnabled {
                if audioFormatDescription == nil {
                    audioFormatDescription = audioAppFormatDescription
                    writeStatus("Using audioApp (system sound) for recording")
                    trySetupWriter()
                }
                handleAudioSample(sampleBuffer)
            }
            // Fallback: если mic включён, но mic samples не приходят
            else if isMicrophoneEnabled && audioMicSampleCount == 0 && audioAppSampleCount >= micFallbackThreshold {
                if audioFormatDescription == nil {
                    audioFormatDescription = audioAppFormatDescription
                    writeStatus("FALLBACK: Mic enabled but no mic samples, using audioApp (system sound)")
                    trySetupWriter()
                }
                handleAudioSample(sampleBuffer)
            }
            // Если уже используем mic audio - игнорируем app audio
            else if usingMicrophoneAudio {
                // We're committed to mic audio, ignore app audio
            }
            
        case .audioMic:
            audioMicSampleCount += 1
            if audioMicSampleCount == 1 {
                if let formatDesc = CMSampleBufferGetFormatDescription(sampleBuffer),
                   let asbd = CMAudioFormatDescriptionGetStreamBasicDescription(formatDesc)?.pointee {
                    writeStatus("audioMic format: \(asbd.mSampleRate)Hz, \(asbd.mChannelsPerFrame)ch")
                }
                audioMicFormatDescription = CMSampleBufferGetFormatDescription(sampleBuffer)
            }
            
            // ⚠️ Если микрофон ВКЛЮЧЁН - используем его
            if isMicrophoneEnabled {
                if audioFormatDescription == nil {
                    audioFormatDescription = audioMicFormatDescription
                    usingMicrophoneAudio = true
                    writeStatus("Using audioMic (microphone) for recording")
                    trySetupWriter()
                }
                handleAudioSample(sampleBuffer)
            }
            
        @unknown default:
            break
        }
    }
    
    // MARK: - Video Handling
    
    private var videoSampleCount = 0
    
    private func handleVideoSample(_ sampleBuffer: CMSampleBuffer) {
        videoSampleCount += 1
        
        // Получаем размер видео из первого sample
        if videoSize == nil {
            if let formatDesc = CMSampleBufferGetFormatDescription(sampleBuffer) {
                let dimensions = CMVideoFormatDescriptionGetDimensions(formatDesc)
                videoSize = CGSize(width: CGFloat(dimensions.width), height: CGFloat(dimensions.height))
                writeStatus("Video size: \(dimensions.width)x\(dimensions.height)")
                trySetupWriter()
            }
        }
        
        // Если writer не готов - кэшируем samples
        if !writerSetupComplete {
            if pendingVideoSamples.count < 60 { // ~2 сек при 30fps
                pendingVideoSamples.append(sampleBuffer)
            }
            
            // Периодически пробуем создать writer
            if videoSampleCount % 15 == 0 {
                trySetupWriter()
            }
            return
        }
        
        processVideoSample(sampleBuffer)
    }
    
    private func handleAudioSample(_ sampleBuffer: CMSampleBuffer) {
        if !writerSetupComplete {
            if pendingAudioSamples.count < 50 {
                pendingAudioSamples.append(sampleBuffer)
            }
            return
        }
        
        processAudioSample(sampleBuffer)
    }
    
    // MARK: - Video Processing
    
    private func processVideoSample(_ sampleBuffer: CMSampleBuffer) {
        guard let writer = assetWriter,
              let input = videoInput,
              writer.status == .writing,
              input.isReadyForMoreMediaData else {
            return
        }
        
        let timestamp = CMSampleBufferGetPresentationTimeStamp(sampleBuffer)
        
        // ⚠️ КРИТИЧНО: Стартуем сессию с временем ПЕРВОГО video sample
        if !sessionStarted {
            firstSampleTime = timestamp
            writer.startSession(atSourceTime: timestamp)
            sessionStarted = true
            writeStatus("Session started at: \(timestamp.seconds)")
        }
        
        input.append(sampleBuffer)
    }
    
    // MARK: - Audio Processing
    
    private var audioSamplesWritten = 0
    private var audioSamplesDropped = 0
    
    private func processAudioSample(_ sampleBuffer: CMSampleBuffer) {
        guard let writer = assetWriter else {
            audioSamplesDropped += 1
            return
        }
        
        guard writer.status == .writing else {
            if audioSamplesDropped < 5 {
                writeStatus("Audio dropped: writer status = \(writer.status.rawValue)")
            }
            audioSamplesDropped += 1
            return
        }
        
        guard sessionStarted else {
            audioSamplesDropped += 1
            return
        }
        
        guard let input = audioInput else {
            if audioSamplesDropped < 5 {
                writeStatus("Audio dropped: no audio input")
            }
            audioSamplesDropped += 1
            return
        }
        
        guard input.isReadyForMoreMediaData else {
            audioSamplesDropped += 1
            return
        }
        
        let timestamp = CMSampleBufferGetPresentationTimeStamp(sampleBuffer)
        
        // Пропускаем samples которые СИЛЬНО раньше начала сессии (>1 сек)
        if let firstTime = firstSampleTime {
            let timeDiff = timestamp.seconds - firstTime.seconds
            if timeDiff < -1.0 {
                audioSamplesDropped += 1
                return
            }
        }
        
        if !hasAudioStarted {
            hasAudioStarted = true
            writeStatus("Audio recording started at: \(timestamp.seconds)s, firstTime: \(firstSampleTime?.seconds ?? -1)s")
        }
        
        let success = input.append(sampleBuffer)
        if success {
            audioSamplesWritten += 1
        } else {
            audioSamplesDropped += 1
            if audioSamplesDropped < 10 {
                writeStatus("Audio append FAILED at \(timestamp.seconds)s, writer status: \(writer.status.rawValue), error: \(writer.error?.localizedDescription ?? "none")")
            }
        }
    }
    
    // MARK: - Asset Writer Setup
    
    private let audioWaitThreshold = 60 // Ждём ~2 сек видео перед video-only режимом
    
    private func trySetupWriter() {
        guard !writerSetupComplete else { return }
        guard let videoSize = videoSize else {
            writeStatus("Waiting for video...")
            return
        }
        
        // Если есть audio format - используем его
        if let audioFormat = audioFormatDescription {
            setupAssetWriter(videoSize: videoSize, audioFormat: audioFormat)
            return
        }
        
        // Если долго ждали и нет audio - записываем только видео
        if videoSampleCount >= audioWaitThreshold {
            writeStatus("No audio samples received after \(videoSampleCount) video frames, recording video-only")
            setupAssetWriter(videoSize: videoSize, audioFormat: nil)
            return
        }
        
        writeStatus("Waiting for audio... (video frames: \(videoSampleCount))")
    }
    
    private func setupAssetWriter(videoSize: CGSize, audioFormat: CMFormatDescription?) {
        guard let outputURL = outputURL else {
            writeStatus("ERROR: No output URL")
            return
        }
        
        try? fileManager.removeItem(at: outputURL)
        
        do {
            assetWriter = try AVAssetWriter(outputURL: outputURL, fileType: .mp4)
            
            // Video Input
            let videoSettings: [String: Any] = [
                AVVideoCodecKey: AVVideoCodecType.h264,
                AVVideoWidthKey: videoSize.width,
                AVVideoHeightKey: videoSize.height,
                AVVideoCompressionPropertiesKey: [
                    AVVideoAverageBitRateKey: bitrate,
                    AVVideoProfileLevelKey: AVVideoProfileLevelH264HighAutoLevel,
                    AVVideoExpectedSourceFrameRateKey: 30
                ]
            ]
            
            videoInput = AVAssetWriterInput(mediaType: .video, outputSettings: videoSettings)
            videoInput?.expectsMediaDataInRealTime = true
            
            if let vi = videoInput, assetWriter?.canAdd(vi) == true {
                assetWriter?.add(vi)
                writeStatus("Video input added")
            }
            
            // Audio Input - ТОЛЬКО если есть audio format
            if let audioFormat = audioFormat {
                let asbd = CMAudioFormatDescriptionGetStreamBasicDescription(audioFormat)?.pointee
                let sampleRate = asbd?.mSampleRate ?? 44100.0
                let channels = asbd?.mChannelsPerFrame ?? 2
                
                writeStatus("Audio config: \(sampleRate)Hz, \(channels)ch")
                
                // ⚠️ ВАЖНО: Настройки должны соответствовать входящему формату
                var audioSettings: [String: Any] = [
                    AVFormatIDKey: kAudioFormatMPEG4AAC,
                    AVSampleRateKey: sampleRate,
                    AVNumberOfChannelsKey: channels,
                    AVEncoderBitRateKey: 128000
                ]
                
                // Для mono (микрофон) - меньший битрейт
                if channels == 1 {
                    audioSettings[AVEncoderBitRateKey] = 64000
                }
                
                // ⚠️ КРИТИЧНО: sourceFormatHint для правильной конвертации
                audioInput = AVAssetWriterInput(
                    mediaType: .audio,
                    outputSettings: audioSettings,
                    sourceFormatHint: audioFormat
                )
                audioInput?.expectsMediaDataInRealTime = true
                
                if let ai = audioInput, assetWriter?.canAdd(ai) == true {
                    assetWriter?.add(ai)
                    writeStatus("Audio input added")
                } else {
                    writeStatus("WARNING: Cannot add audio input")
                }
            } else {
                writeStatus("Recording VIDEO ONLY (no audio)")
            }
            
            // Start writing
            guard assetWriter?.startWriting() == true else {
                writeStatus("ERROR: Failed to start writing: \(assetWriter?.error?.localizedDescription ?? "unknown")")
                return
            }
            
            isRecording = true
            writerSetupComplete = true
            hasAudioStarted = false
            
            let pendingVideoCount = pendingVideoSamples.count
            let pendingAudioCount = pendingAudioSamples.count
            writeStatus("Writer ready - processing \(pendingVideoCount) video, \(pendingAudioCount) audio pending samples")
            
            // Обрабатываем кэшированные VIDEO samples ПЕРВЫМИ (для старта сессии)
            for sample in pendingVideoSamples {
                processVideoSample(sample)
            }
            pendingVideoSamples.removeAll()
            
            writeStatus("Video pending done, sessionStarted: \(sessionStarted), firstSampleTime: \(firstSampleTime?.seconds ?? -1)")
            
            // Затем AUDIO samples
            if audioInput != nil {
                let audioDroppedBefore = audioSamplesDropped
                let audioWrittenBefore = audioSamplesWritten
                for sample in pendingAudioSamples {
                    processAudioSample(sample)
                }
                pendingAudioSamples.removeAll()
                
                writeStatus("Audio pending done - written: \(audioSamplesWritten - audioWrittenBefore), dropped: \(audioSamplesDropped - audioDroppedBefore)")
            } else {
                pendingAudioSamples.removeAll()
            }
            
        } catch {
            writeStatus("ERROR creating writer: \(error.localizedDescription)")
        }
    }
    
    // MARK: - Save to Photos
    
    private func saveToPhotosLibrary(url: URL) {
        writeStatus("Marking for Photos save: \(url.lastPathComponent)")
        
        // Extension не может напрямую сохранять в Photos
        // Создаём marker file для основного приложения
        if let containerURL = appGroupContainerURL {
            let markerURL = containerURL.appendingPathComponent("pending_photos_save.txt")
            try? url.path.write(to: markerURL, atomically: true, encoding: .utf8)
        }
    }
    
    // MARK: - Helper Methods
    
    private func createRecordingsDirectoryIfNeeded() {
        guard let recordingsURL = recordingsDirectoryURL else { return }
        
        if !fileManager.fileExists(atPath: recordingsURL.path) {
            do {
                try fileManager.createDirectory(at: recordingsURL, withIntermediateDirectories: true)
                writeStatus("Created Recordings directory")
            } catch {
                writeStatus("ERROR creating directory: \(error.localizedDescription)")
            }
        }
    }
    
    private func dateString() -> String {
        let formatter = DateFormatter()
        formatter.dateFormat = "yyyy-MM-dd_HH-mm-ss"
        return formatter.string(from: Date())
    }
    
    private func writeStatus(_ message: String) {
        guard let containerURL = appGroupContainerURL else { return }
        
        let statusURL = containerURL.appendingPathComponent("extension_status.txt")
        let timestampedMessage = "[\(dateString())] \(message)"
        
        do {
            var existingContent = ""
            if fileManager.fileExists(atPath: statusURL.path) {
                existingContent = try String(contentsOf: statusURL, encoding: .utf8)
            }
            
            var lines = existingContent.components(separatedBy: "\n")
            if lines.count > 100 {
                lines = Array(lines.suffix(100))
            }
            lines.append(timestampedMessage)
            
            try lines.joined(separator: "\n").write(to: statusURL, atomically: true, encoding: .utf8)
        } catch {}
        
        #if DEBUG
        print("[Broadcast] \(message)")
        #endif
    }
    
    private func sendDarwinNotification(_ name: String) {
        CFNotificationCenterPostNotification(
            CFNotificationCenterGetDarwinNotifyCenter(),
            CFNotificationName(name as CFString),
            nil, nil, true
        )
    }
}
```

### 6.5. Ключевые моменты SampleHandler

1. **Разделение источников аудио:**
   - `isMicrophoneEnabled = false` → используем audioApp (системный звук)
   - `isMicrophoneEnabled = true` → используем audioMic (микрофон)
   - Fallback: если mic включён, но samples не приходят → audioApp

2. **Динамическое определение audio format:**
   - НЕ задавать фиксированный формат (44100Hz, stereo)
   - Получать format из первого audio sample выбранного типа
   - Использовать `sourceFormatHint` при создании audioInput

3. **Кэширование samples:**
   - Video и audio samples кэшируются пока writer не готов
   - Обрабатываем VIDEO samples первыми (для старта сессии)
   - Затем AUDIO samples

4. **Video-only режим:**
   - Если нет audio samples после 60 video frames → записываем только видео

5. **Darwin Notification:**
   - Отправлять СРАЗУ в начале `broadcastFinished()`
   - Extension может быть убит до завершения async операций

---

## 7. VideoPlayerView - Воспроизведение звука

### 7.1. Проблема

Записанное видео со звуком не воспроизводит аудио в плеере.

### 7.2. Решение

**Обязательно настроить AVAudioSession И установить громкость плеера:**

```swift
import SwiftUI
import AVKit
import AVFoundation

struct VideoPlayerView: View {
    // ... properties ...
    
    private func setupPlayer() {
        guard FileManager.default.fileExists(atPath: recording.url.path) else {
            errorMessage = "Video file not found"
            return
        }
        
        // ⚠️ КРИТИЧНО: Настроить audio session для воспроизведения
        configureAudioSession()
        
        let playerItem = AVPlayerItem(url: currentVideoURL)
        let newPlayer = AVPlayer(playerItem: playerItem)
        
        // ⚠️ КРИТИЧНО: Убедиться что звук не заглушен
        newPlayer.isMuted = false
        newPlayer.volume = 1.0
        
        // ... wait for ready and play ...
    }
    
    private func configureAudioSession() {
        do {
            let audioSession = AVAudioSession.sharedInstance()
            try audioSession.setCategory(.playback, mode: .moviePlayback, options: [])
            try audioSession.setActive(true)
        } catch {
            print("Failed to configure audio session: \(error)")
        }
    }
}
```

---

## 8. BroadcastPickerView - Кнопка микрофона

### 8.1. Проблема

Пользователь не может включить микрофон в системном диалоге iOS, потому что переключатель скрыт.

### 8.2. Решение

**Показывать кнопку микрофона когда mic включён в приложении:**

```swift
struct BroadcastPickerView: UIViewRepresentable {
    let preferredExtension: String
    let showsMicrophoneButton: Bool  // ⚠️ Управляет видимостью переключателя в системном диалоге
    
    func makeUIView(context: Context) -> RPSystemBroadcastPickerView {
        let pickerView = RPSystemBroadcastPickerView(frame: CGRect(x: 0, y: 0, width: 80, height: 80))
        pickerView.preferredExtension = preferredExtension
        pickerView.showsMicrophoneButton = showsMicrophoneButton  // ⚠️ КРИТИЧНО!
        return pickerView
    }
    
    func updateUIView(_ uiView: RPSystemBroadcastPickerView, context: Context) {
        uiView.showsMicrophoneButton = showsMicrophoneButton
    }
}

struct StyledBroadcastButton: View {
    @ObservedObject var recorderManager: ScreenRecorderManager
    
    var body: some View {
        ZStack {
            // ... visual elements ...
            
            // ⚠️ КРИТИЧНО: Показывать кнопку микрофона когда mic включён в приложении
            BroadcastPickerView(showsMicrophoneButton: recorderManager.isMicrophoneEnabled)
                .frame(width: size, height: size)
        }
    }
}
```

### 8.3. UX подсказка

В MainView показывать подсказку когда микрофон включён:

```swift
// Microphone hint (when enabled)
if recorderManager.isMicrophoneEnabled && recorderManager.recordingState.isIdle {
    VStack(spacing: 6) {
        HStack(spacing: 6) {
            Image(systemName: "exclamationmark.triangle.fill")
                .font(.system(size: 14))
            Text("Important!")
                .font(.sfMono(12, weight: .bold))
        }
        .foregroundColor(.cyberpunkOrange)
        
        Text("Also turn ON the microphone switch\nin the iOS system dialog")
            .font(.sfMonoCaption)
            .foregroundColor(.cyberpunkTextSecondary)
            .multilineTextAlignment(.center)
    }
    .padding(12)
    .background(Color.cyberpunkOrange.opacity(0.1))
    .cornerRadius(12)
}
```

---

## 9. VideoEditorView - Preview с Rotation

### 9.1. Проблема

Preview не показывает поворот видео при выборе rotation angle.

### 9.2. Решение

**Применять rotationEffect к VideoPlayer:**

```swift
private var videoPreviewSection: some View {
    ZStack {
        if let player = player {
            GeometryReader { geometry in
                let isRotated90or270 = settings.rotationAngle == 90 || settings.rotationAngle == 270
                let containerSize = geometry.size
                
                // Масштаб для вписывания повёрнутого видео
                let scale: CGFloat = isRotated90or270 ? 
                    min(containerSize.width / containerSize.height, 
                        containerSize.height / containerSize.width) : 1.0
                
                VideoPlayer(player: player)
                    .frame(
                        width: isRotated90or270 ? containerSize.height : containerSize.width,
                        height: isRotated90or270 ? containerSize.width : containerSize.height
                    )
                    .rotationEffect(.degrees(Double(settings.rotationAngle)))
                    .scaleEffect(scale)
                    .frame(width: containerSize.width, height: containerSize.height)
                    .clipped()
                    .animation(.easeInOut(duration: 0.3), value: settings.rotationAngle)
            }
            .frame(height: 220)
            .cornerRadius(12)
        }
    }
}
```

---

## 10. Дизайн: Подсветка текста Microphone

### 10.1. Требование

Текст "Microphone" должен подсвечиваться голубым при включении.

### 10.2. Решение

```swift
// В MainView, quickSettingsSection:
VStack(spacing: 8) {
    Button(action: {
        withAnimation(.easeInOut(duration: 0.2)) {
            recorderManager.isMicrophoneEnabled.toggle()
        }
        HapticManager.shared.toggleChanged()
    }) {
        Image(systemName: recorderManager.isMicrophoneEnabled ? "mic.fill" : "mic.slash.fill")
            .font(.system(size: 24))
            .foregroundColor(recorderManager.isMicrophoneEnabled ? .cyberpunkCyan : .cyberpunkTextSecondary)
            // ... frame, background, overlay ...
    }
    
    // ⚠️ Текст тоже меняет цвет!
    Text("Microphone")
        .font(.sfMonoCaption)
        .foregroundColor(recorderManager.isMicrophoneEnabled ? .cyberpunkCyan : .cyberpunkTextSecondary)
}
.animation(.easeInOut(duration: 0.2), value: recorderManager.isMicrophoneEnabled)
```

---

## 11. Известные проблемы и решения (обновлено)

### 11.1. Проблема: Звук не записывается

**Симптомы:** `audioWritten: 0` или аудио дорожка пустая.

**Возможные причины:**
1. Фиксированные audio settings не совпадают с форматом samples
2. audioApp/audioMic samples не приходят

**Решение:** 
- Использовать динамический audio format из samples
- Для системного звука: убедиться что что-то воспроизводится на устройстве
- Для микрофона: включить в СИСТЕМНОМ ДИАЛОГЕ iOS (не только в приложении!)

### 11.2. Проблема: Микрофон не записывается

**Симптомы:** `audioMic samples: 0`, хотя mic enabled в приложении.

**Причина:** Микрофон не включён в системном диалоге iOS при начале записи.

**Решение:**
- `showsMicrophoneButton = true` в BroadcastPickerView
- Показать подсказку пользователю
- Использовать fallback на audioApp

### 11.3. Проблема: Звук не воспроизводится в плеере

**Симптомы:** Видео воспроизводится, но без звука.

**Причина:** AVAudioSession не настроена для воспроизведения.

**Решение:**
```swift
let audioSession = AVAudioSession.sharedInstance()
try audioSession.setCategory(.playback, mode: .moviePlayback)
try audioSession.setActive(true)
player.isMuted = false
player.volume = 1.0
```

### 11.4. Проблема: Rotation не отображается в preview

**Причина:** rotationEffect не применён к VideoPlayer.

**Решение:** См. раздел 9.

---

## 12. Формат записи

| Параметр | Значение |
|----------|----------|
| Контейнер | MP4 |
| Видео кодек | H.264 |
| Профиль | AVVideoProfileLevelH264HighAutoLevel |
| Битрейт (720p) | 3 Mbps |
| Битрейт (1080p) | 6 Mbps |
| Аудио кодек | AAC |
| Аудио sample rate | **Динамический** (из входящих samples, обычно 44100-48000 Hz) |
| Аудио channels | **Динамический** (1 для mic, 2 для system) |
| Аудио битрейт | 128 kbps (stereo) / 64 kbps (mono) |

---

## 13. Чеклист перед сборкой

### Настройки проекта

- [ ] `IPHONEOS_DEPLOYMENT_TARGET` = 15.0 (оба targets!)
- [ ] `GENERATE_INFOPLIST_FILE` = YES
- [ ] `SWIFT_VERSION` = 5.0
- [ ] НЕТ Swift 6 features в Build Settings
- [ ] НЕТ отдельных Info.plist файлов в папках проекта
- [ ] `ENABLE_USER_SCRIPT_SANDBOXING` = YES

### Info.plist ключи (через Build Settings)

- [ ] `INFOPLIST_KEY_NSMicrophoneUsageDescription` добавлен
- [ ] `INFOPLIST_KEY_NSPhotoLibraryUsageDescription` добавлен
- [ ] `INFOPLIST_KEY_NSPhotoLibraryAddUsageDescription` добавлен
- [ ] `UIBackgroundModes` = audio

### App Groups

- [ ] App Group создан в Apple Developer Portal
- [ ] App Group ID: `group.SR1.ScreenRec1`
- [ ] Entitlements добавлены в Main App
- [ ] Entitlements добавлены в Extension

### Broadcast Extension

- [ ] Target создан: `BroadcastExtension`
- [ ] Bundle ID: `SR1.ScreenRec1.BroadcastExtension`
- [ ] `IPHONEOS_DEPLOYMENT_TARGET` = 15.0
- [ ] SampleHandler.swift реализован по спецификации
- [ ] App Group entitlements добавлены

### Код (iOS 15 совместимость)

- [ ] `NavigationView` (НЕ `NavigationStack`)
- [ ] `.listStyle(InsetGroupedListStyle())`
- [ ] UIAppearance настроен в App init
- [ ] **AVAudioSession настроена в App init** ⚠️
- [ ] Размер видео из sample buffer (не UIScreen.main)
- [ ] VideoPlayerView: AVAudioSession + player.isMuted = false
- [ ] VideoEditorView: проверяет videoDuration > 1 для Slider
- [ ] VideoEditorView: preview показывает rotation

### Аудио (⚠️ КРИТИЧНО)

- [ ] SampleHandler разделяет audioApp и audioMic
- [ ] SampleHandler использует динамический audio format
- [ ] SampleHandler имеет fallback для микрофона
- [ ] BroadcastPickerView: `showsMicrophoneButton = recorderManager.isMicrophoneEnabled`
- [ ] MainView: подсказка о микрофоне в системном диалоге

---

## 14. Debug логи (пример успешной записи с микрофоном)

```
[11:08:39] STARTED at 2026-01-19 08:08:39 +0000
[11:08:39] Mic enabled: true, Quality: high
[11:08:39] Output URL: /.../Recordings/ScreenRec_2026-01-19_11-08-39.mp4
[11:08:39] Video size: 886x1918
[11:08:39] Waiting for audio... (video frames: 1)
[11:08:39] audioMic format: 44100.0Hz, 1ch
[11:08:39] Using audioMic (microphone) for recording
[11:08:39] Video input added
[11:08:39] Audio config: 44100.0Hz, 1ch
[11:08:39] Audio input added
[11:08:39] Writer ready - processing 8 video, 5 audio pending samples
[11:08:39] Session started at: 392238.838573416
[11:08:39] Video pending done, sessionStarted: true
[11:08:39] Audio pending done - written: 5, dropped: 0
[11:08:39] Audio recording started at: 392238.840s
[11:08:50] FINISHING...
[11:08:50]   audioApp samples: 462, audioMic samples: 450
[11:08:50]   micEnabled: true, usingMic: true
[11:08:50]   audioWritten: 448, audioDropped: 2
[11:08:50]   hasAudioStarted: true, sessionStarted: true
[11:08:50] SUCCESS: 7655KB saved
```

---

## 15. Заключение

Данная спецификация v4.1 содержит проверенный рабочий код и решения всех известных проблем.

**Ключевые изменения от v4.0:**
- Исправлена логика выбора источника аудио (audioApp vs audioMic)
- Добавлена настройка AVAudioSession для воспроизведения звука
- Добавлено отображение кнопки микрофона в системном диалоге
- Добавлена подсказка о включении микрофона в системном диалоге
- Исправлен preview rotation в VideoEditorView
- Добавлена анимация и подсветка текста Microphone

**Версия документа:** 4.1  
**Дата обновления:** 2026-01-19  
**Статус:** Проверено, работает (системный звук + микрофон)
