# Broadcast Upload Extension для iOS Screen Recorder

## Полная спецификация для создания рабочего расширения записи экрана

**Версия:** 1.1 (обновлено 2026-01-19)

---

## 1. Что такое Broadcast Upload Extension

**Broadcast Upload Extension** — это системное расширение iOS, которое позволяет записывать экран устройства, включая:
- Любые приложения (игры, браузер, мессенджеры)
- Системный интерфейс iOS
- Уведомления и Control Center

Extension работает в **отдельном процессе** от основного приложения и управляется системой iOS.

---

## 2. Создание Extension в Xcode

### 2.1. Добавление Target

1. File → New → Target
2. Выбрать **Broadcast Upload Extension**
3. Product Name: `BroadcastExtension`
4. ⚠️ **НЕ включать** UI Extension (снять галочку "Include UI Extension")
5. Activate scheme: Yes

### 2.2. Bundle ID

| Target | Bundle ID |
|--------|-----------|
| Main App | `SR1.ScreenRec1` |
| Extension | `SR1.ScreenRec1.BroadcastExtension` |

⚠️ **ВАЖНО:** Bundle ID Extension должен начинаться с Bundle ID основного приложения!

### 2.3. Deployment Target

В Build Settings для Extension:
```
IPHONEOS_DEPLOYMENT_TARGET = 15.0
```

Должен совпадать с основным приложением!

---

## 3. App Groups — обмен данными

### 3.1. Зачем нужен App Group

Extension и основное приложение — **разные процессы**. Они не могут напрямую обмениваться данными. App Group создаёт общий контейнер для:
- Файлов (записи, логи)
- UserDefaults (настройки)

### 3.2. Создание App Group

1. Apple Developer Portal → Identifiers → App Groups
2. Создать новый: `group.SR1.ScreenRec1`
3. Добавить App Group в оба App IDs (Main App и Extension)

### 3.3. Entitlements

**BroadcastExtension.entitlements:**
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

### 3.4. Включение в Xcode

1. Target → Signing & Capabilities
2. + Capability → App Groups
3. Включить `group.SR1.ScreenRec1`

Сделать для **обоих** targets!

---

## 4. Info.plist Extension

Extension требует специальные ключи в Info.plist:

```xml
<?xml version="1.0" encoding="UTF-8"?>
<!DOCTYPE plist PUBLIC "-//Apple//DTD PLIST 1.0//EN" "http://www.apple.com/DTDs/PropertyList-1.0.dtd">
<plist version="1.0">
<dict>
    <key>NSExtension</key>
    <dict>
        <key>NSExtensionPointIdentifier</key>
        <string>com.apple.broadcast-services-upload</string>
        <key>NSExtensionPrincipalClass</key>
        <string>$(PRODUCT_MODULE_NAME).SampleHandler</string>
        <key>RPBroadcastProcessMode</key>
        <string>RPBroadcastProcessModeSampleBuffer</string>
    </dict>
</dict>
</plist>
```

| Ключ | Значение | Описание |
|------|----------|----------|
| `NSExtensionPointIdentifier` | `com.apple.broadcast-services-upload` | Тип extension |
| `NSExtensionPrincipalClass` | `$(PRODUCT_MODULE_NAME).SampleHandler` | Главный класс |
| `RPBroadcastProcessMode` | `RPBroadcastProcessModeSampleBuffer` | Режим обработки |

---

## 5. Аудио: Системный звук vs Микрофон

### 5.1. Два источника аудио

| Тип | Описание | Когда приходит |
|-----|----------|----------------|
| `.audioApp` | Системный звук (музыка, видео, игры) | Когда что-то воспроизводится на устройстве |
| `.audioMic` | Звук с микрофона | **Только если** пользователь включил mic в системном диалоге iOS |

### 5.2. ⚠️ КРИТИЧНО: Микрофон в системном диалоге

Для записи с микрофона нужно включить его в **ДВУХ местах**:

1. **В приложении** — настройка `isMicrophoneEnabled`
2. **В системном диалоге iOS** — переключатель при начале записи

```
┌────────────────────────────────┐
│                                │
│  🔴 SCRFIN                     │
│                                │
│  🎤 Microphone      [  ON   ]  │  ← ПОЛЬЗОВАТЕЛЬ ДОЛЖЕН ВКЛЮЧИТЬ!
│                                │
│  ┌──────────────────────────┐  │
│  │    Start Broadcast       │  │
│  └──────────────────────────┘  │
└────────────────────────────────┘
```

**Если пользователь не включит переключатель в системном диалоге, `audioMic` samples НЕ ПРИДУТ!**

### 5.3. Логика выбора источника аудио

```
Если isMicrophoneEnabled = FALSE:
    → Используем audioApp (системный звук)
    → audioMic samples игнорируются

Если isMicrophoneEnabled = TRUE:
    Если приходят audioMic samples:
        → Используем audioMic (микрофон)
    Если НЕ приходят audioMic samples после 30 audioApp samples:
        → FALLBACK: Используем audioApp (системный звук)
```

### 5.4. Показ кнопки микрофона в системном диалоге

Чтобы переключатель микрофона **появился** в системном диалоге, нужно установить:

```swift
pickerView.showsMicrophoneButton = true
```

Если `showsMicrophoneButton = false`, переключатель будет скрыт и пользователь не сможет включить микрофон!

---

## 6. SampleHandler — ПОЛНЫЙ РАБОЧИЙ КОД

```swift
//
//  SampleHandler.swift
//  BroadcastExtension
//
//  Broadcast Upload Extension для записи экрана iOS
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
    
    // Кэш samples и format
    private var pendingVideoSamples: [CMSampleBuffer] = []
    private var pendingAudioSamples: [CMSampleBuffer] = []
    private var audioFormatDescription: CMFormatDescription?
    private var writerSetupComplete = false
    
    private let fileManager = FileManager.default
    private var outputURL: URL?
    
    // MARK: - App Group Configuration
    
    // ⚠️ ИЗМЕНИТЬ НА СВОЙ APP GROUP IDENTIFIER
    private let appGroupIdentifier = "group.SR1.ScreenRec1"
    
    private var appGroupContainerURL: URL? {
        fileManager.containerURL(forSecurityApplicationGroupIdentifier: appGroupIdentifier)
    }
    
    private var recordingsDirectoryURL: URL? {
        appGroupContainerURL?.appendingPathComponent("Recordings")
    }
    
    // MARK: - Shared Settings (UserDefaults через App Group)
    
    private var sharedDefaults: UserDefaults? {
        UserDefaults(suiteName: appGroupIdentifier)
    }
    
    // ⚠️ ВАЖНО: Читать настройки только в broadcastStarted!
    // Значения кэшируются системой, не читать их позже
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
    
    // MARK: - Audio Processing State
    
    private var audioAppSampleCount = 0
    private var audioMicSampleCount = 0
    private var audioAppFormatDescription: CMFormatDescription?
    private var audioMicFormatDescription: CMFormatDescription?
    private var usingMicrophoneAudio = false
    private var audioSamplesWritten = 0
    private var audioSamplesDropped = 0
    private var videoSampleCount = 0
    
    // Порог для fallback: если mic включён, но нет samples после N audioApp samples
    private let micFallbackThreshold = 30
    // Порог ожидания audio: после N video frames переходим в video-only режим
    private let audioWaitThreshold = 60
    
    // MARK: - Broadcast Lifecycle
    
    override func broadcastStarted(withSetupInfo setupInfo: [String: NSObject]?) {
        writeStatus("STARTED at \(Date())")
        writeStatus("Mic enabled: \(isMicrophoneEnabled), Quality: \(recordingQuality)")
        
        // ⚠️ КРИТИЧНО: Уведомить основное приложение СРАЗУ
        sendDarwinNotification("SR1.ScreenRec1.recordingStarted")
        
        // Полный сброс состояния
        resetState()
        
        // Создать папку для записей
        createRecordingsDirectoryIfNeeded()
        
        // Сгенерировать путь для файла
        let fileName = "ScreenRec_\(dateString()).mp4"
        guard let recordingsURL = recordingsDirectoryURL else {
            writeStatus("ERROR: Cannot access App Group container")
            finishBroadcastWithError(NSError(
                domain: "SampleHandler",
                code: 1,
                userInfo: [NSLocalizedDescriptionKey: "Cannot access App Group container"]
            ))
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
        
        // ⚠️ КРИТИЧНО: Отправить уведомление СРАЗУ, ДО любых async операций!
        // Extension может быть убит системой сразу после выхода из этого метода
        sendDarwinNotification("SR1.ScreenRec1.recordingStopped")
        
        guard isRecording else {
            writeStatus("No recording in progress")
            return
        }
        
        isRecording = false
        
        // Завершить запись
        videoInput?.markAsFinished()
        audioInput?.markAsFinished()
        
        assetWriter?.finishWriting { [weak self] in
            guard let self = self else { return }
            
            if let error = self.assetWriter?.error {
                self.writeStatus("ERROR finishing: \(error.localizedDescription)")
            } else if let url = self.outputURL {
                let fileSize = (try? self.fileManager.attributesOfItem(atPath: url.path)[.size] as? Int64) ?? 0
                self.writeStatus("SUCCESS: \(fileSize / 1024)KB saved at \(Date())")
                
                // Пометить для сохранения в Photos (основное приложение сделает это)
                if self.autoSaveToPhotos {
                    self.markForPhotosSave(url: url)
                }
            }
        }
    }
    
    // MARK: - Sample Buffer Processing
    
    override func processSampleBuffer(_ sampleBuffer: CMSampleBuffer, with sampleBufferType: RPSampleBufferType) {
        guard CMSampleBufferDataIsReady(sampleBuffer) else { return }
        
        switch sampleBufferType {
        case .video:
            handleVideoSample(sampleBuffer)
            
        case .audioApp:
            handleAudioAppSample(sampleBuffer)
            
        case .audioMic:
            handleAudioMicSample(sampleBuffer)
            
        @unknown default:
            break
        }
    }
    
    // MARK: - Video Sample Handling
    
    private func handleVideoSample(_ sampleBuffer: CMSampleBuffer) {
        videoSampleCount += 1
        
        // Получить размер видео из первого sample
        if videoSize == nil {
            if let formatDesc = CMSampleBufferGetFormatDescription(sampleBuffer) {
                let dimensions = CMVideoFormatDescriptionGetDimensions(formatDesc)
                videoSize = CGSize(width: CGFloat(dimensions.width), height: CGFloat(dimensions.height))
                writeStatus("Video size: \(dimensions.width)x\(dimensions.height)")
                trySetupWriter()
            }
        }
        
        // Если writer не готов — кэшируем (макс ~2 сек при 30fps)
        if !writerSetupComplete {
            if pendingVideoSamples.count < 60 {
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
    
    // MARK: - Audio App Sample Handling (System Sound)
    
    private func handleAudioAppSample(_ sampleBuffer: CMSampleBuffer) {
        audioAppSampleCount += 1
        
        // Логируем первый sample
        if audioAppSampleCount == 1 {
            if let formatDesc = CMSampleBufferGetFormatDescription(sampleBuffer),
               let asbd = CMAudioFormatDescriptionGetStreamBasicDescription(formatDesc)?.pointee {
                writeStatus("audioApp format: \(asbd.mSampleRate)Hz, \(asbd.mChannelsPerFrame)ch")
            }
            audioAppFormatDescription = CMSampleBufferGetFormatDescription(sampleBuffer)
        }
        
        // СЛУЧАЙ 1: Микрофон ВЫКЛЮЧЕН — используем системный звук
        if !isMicrophoneEnabled {
            if audioFormatDescription == nil {
                audioFormatDescription = audioAppFormatDescription
                writeStatus("Using audioApp (system sound) for recording")
                trySetupWriter()
            }
            handleAudioSample(sampleBuffer)
            return
        }
        
        // СЛУЧАЙ 2: Микрофон включён, но samples не приходят — FALLBACK
        if isMicrophoneEnabled && audioMicSampleCount == 0 && audioAppSampleCount >= micFallbackThreshold {
            if audioFormatDescription == nil {
                audioFormatDescription = audioAppFormatDescription
                writeStatus("FALLBACK: Mic enabled but no mic samples, using audioApp (system sound)")
                trySetupWriter()
            }
            handleAudioSample(sampleBuffer)
            return
        }
        
        // СЛУЧАЙ 3: Уже используем mic audio — игнорируем audioApp
        if usingMicrophoneAudio {
            // We're committed to mic audio, ignore app audio
        }
    }
    
    // MARK: - Audio Mic Sample Handling (Microphone)
    
    private func handleAudioMicSample(_ sampleBuffer: CMSampleBuffer) {
        audioMicSampleCount += 1
        
        // Логируем первый sample
        if audioMicSampleCount == 1 {
            if let formatDesc = CMSampleBufferGetFormatDescription(sampleBuffer),
               let asbd = CMAudioFormatDescriptionGetStreamBasicDescription(formatDesc)?.pointee {
                writeStatus("audioMic format: \(asbd.mSampleRate)Hz, \(asbd.mChannelsPerFrame)ch")
            }
            audioMicFormatDescription = CMSampleBufferGetFormatDescription(sampleBuffer)
        }
        
        // Если микрофон ВКЛЮЧЁН — используем его
        if isMicrophoneEnabled {
            if audioFormatDescription == nil {
                audioFormatDescription = audioMicFormatDescription
                usingMicrophoneAudio = true
                writeStatus("Using audioMic (microphone) for recording")
                trySetupWriter()
            }
            handleAudioSample(sampleBuffer)
        }
    }
    
    // MARK: - Common Audio Sample Handling
    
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
    
    private func trySetupWriter() {
        guard !writerSetupComplete else { return }
        
        guard let videoSize = videoSize else {
            writeStatus("Waiting for video...")
            return
        }
        
        // Есть audio format — создаём writer
        if let audioFormat = audioFormatDescription {
            setupAssetWriter(videoSize: videoSize, audioFormat: audioFormat)
            return
        }
        
        // Долго ждали — video-only режим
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
        
        // Удалить существующий файл
        try? fileManager.removeItem(at: outputURL)
        
        do {
            assetWriter = try AVAssetWriter(outputURL: outputURL, fileType: .mp4)
            
            // ========== VIDEO INPUT ==========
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
            
            // ========== AUDIO INPUT (если есть format) ==========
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
                
                // Для mono (микрофон) — меньший битрейт
                if channels == 1 {
                    audioSettings[AVEncoderBitRateKey] = 64000
                }
                
                // ⚠️ КРИТИЧНО: sourceFormatHint для правильной конвертации!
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
            
            // ========== START WRITING ==========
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
            
            // ⚠️ ВАЖНО: Обработать VIDEO samples ПЕРВЫМИ (для старта сессии)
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
    
    // MARK: - Helper Methods
    
    private func resetState() {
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
        isRecording = false
    }
    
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
    
    private func markForPhotosSave(url: URL) {
        // Extension не может напрямую сохранять в Photos Library
        // Создаём marker file, основное приложение проверит и сохранит
        if let containerURL = appGroupContainerURL {
            let markerURL = containerURL.appendingPathComponent("pending_photos_save.txt")
            try? url.path.write(to: markerURL, atomically: true, encoding: .utf8)
            writeStatus("Marking for Photos save: \(url.lastPathComponent)")
        }
    }
    
    private func dateString() -> String {
        let formatter = DateFormatter()
        formatter.dateFormat = "yyyy-MM-dd_HH-mm-ss"
        return formatter.string(from: Date())
    }
    
    // MARK: - Logging
    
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
    
    // MARK: - Darwin Notifications
    
    private func sendDarwinNotification(_ name: String) {
        CFNotificationCenterPostNotification(
            CFNotificationCenterGetDarwinNotifyCenter(),
            CFNotificationName(name as CFString),
            nil, nil, true
        )
    }
}
```

---

## 7. Важные особенности

### 7.1. НЕ использовать UIScreen.main

```swift
// ❌ НЕПРАВИЛЬНО — deprecated в Extensions
let size = UIScreen.main.bounds.size

// ✅ ПРАВИЛЬНО — из sample buffer
if let formatDesc = CMSampleBufferGetFormatDescription(sampleBuffer) {
    let dimensions = CMVideoFormatDescriptionGetDimensions(formatDesc)
    videoSize = CGSize(width: CGFloat(dimensions.width), height: CGFloat(dimensions.height))
}
```

### 7.2. Динамическое определение audio format

```swift
// ❌ НЕПРАВИЛЬНО — жёстко заданные настройки
let audioSettings: [String: Any] = [
    AVSampleRateKey: 44100.0,  // Может не совпадать с входящим!
    AVNumberOfChannelsKey: 2
]

// ✅ ПРАВИЛЬНО — из первого audio sample
if let asbd = CMAudioFormatDescriptionGetStreamBasicDescription(formatDesc)?.pointee {
    let sampleRate = asbd.mSampleRate  // Реальное значение
    let channels = asbd.mChannelsPerFrame
}
```

### 7.3. sourceFormatHint для конвертации

```swift
// ❌ НЕПРАВИЛЬНО — без hint
audioInput = AVAssetWriterInput(mediaType: .audio, outputSettings: audioSettings)

// ✅ ПРАВИЛЬНО — с hint
audioInput = AVAssetWriterInput(
    mediaType: .audio,
    outputSettings: audioSettings,
    sourceFormatHint: audioFormat  // Формат входящих samples
)
```

### 7.4. Старт сессии с правильным временем

```swift
// ❌ НЕПРАВИЛЬНО — нулевое время
writer.startSession(atSourceTime: .zero)

// ✅ ПРАВИЛЬНО — время первого video sample
let timestamp = CMSampleBufferGetPresentationTimeStamp(sampleBuffer)
writer.startSession(atSourceTime: timestamp)
```

---

## 8. Коммуникация с основным приложением

### 8.1. Extension → App (уведомления)

```swift
// В Extension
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

### 8.2. App → Extension (настройки)

```swift
// В основном приложении (сохранение)
let defaults = UserDefaults(suiteName: "group.SR1.ScreenRec1")
defaults?.set(true, forKey: "isMicrophoneEnabled")
defaults?.synchronize()

// В Extension (чтение)
let defaults = UserDefaults(suiteName: "group.SR1.ScreenRec1")
let micEnabled = defaults?.bool(forKey: "isMicrophoneEnabled") ?? false
```

### 8.3. Подписка на уведомления в App

```swift
// В ScreenRecorderManager
private func setupDarwinNotifications() {
    let center = CFNotificationCenterGetDarwinNotifyCenter()
    
    // Recording Started
    CFNotificationCenterAddObserver(
        center,
        Unmanaged.passUnretained(self).toOpaque(),
        { _, observer, _, _, _ in
            guard let observer = observer else { return }
            let manager = Unmanaged<ScreenRecorderManager>.fromOpaque(observer).takeUnretainedValue()
            Task { @MainActor in
                manager.handleRecordingStarted()
            }
        },
        "SR1.ScreenRec1.recordingStarted" as CFString,
        nil,
        .deliverImmediately
    )
    
    // Recording Stopped
    CFNotificationCenterAddObserver(
        center,
        Unmanaged.passUnretained(self).toOpaque(),
        { _, observer, _, _, _ in
            guard let observer = observer else { return }
            let manager = Unmanaged<ScreenRecorderManager>.fromOpaque(observer).takeUnretainedValue()
            Task { @MainActor in
                manager.handleRecordingStopped()
            }
        },
        "SR1.ScreenRec1.recordingStopped" as CFString,
        nil,
        .deliverImmediately
    )
}
```

---

## 9. Запуск записи из основного приложения

### 9.1. RPSystemBroadcastPickerView

```swift
import SwiftUI
import ReplayKit

struct BroadcastPickerView: UIViewRepresentable {
    let preferredExtension: String
    let showsMicrophoneButton: Bool  // ⚠️ КРИТИЧНО для включения микрофона!
    
    init(
        preferredExtension: String = "SR1.ScreenRec1.BroadcastExtension",
        showsMicrophoneButton: Bool = false
    ) {
        self.preferredExtension = preferredExtension
        self.showsMicrophoneButton = showsMicrophoneButton
    }
    
    func makeUIView(context: Context) -> RPSystemBroadcastPickerView {
        let picker = RPSystemBroadcastPickerView(frame: CGRect(x: 0, y: 0, width: 80, height: 80))
        picker.preferredExtension = preferredExtension
        // ⚠️ ВАЖНО: Показывать кнопку микрофона в системном диалоге!
        picker.showsMicrophoneButton = showsMicrophoneButton
        return picker
    }
    
    func updateUIView(_ uiView: RPSystemBroadcastPickerView, context: Context) {
        uiView.showsMicrophoneButton = showsMicrophoneButton
    }
}
```

### 9.2. Стилизованная кнопка с управлением микрофоном

```swift
struct StyledBroadcastButton: View {
    @ObservedObject var recorderManager: ScreenRecorderManager
    let size: CGFloat
    
    var body: some View {
        ZStack {
            // Декоративный фон
            Circle()
                .fill(Color.red)
                .frame(width: size, height: size)
                .allowsHitTesting(false)  // ⚠️ Пропускать touches к picker
            
            // ⚠️ КРИТИЧНО: Показывать кнопку mic когда она включена в приложении
            BroadcastPickerView(showsMicrophoneButton: recorderManager.isMicrophoneEnabled)
                .frame(width: size, height: size)
        }
    }
}
```

⚠️ **ВАЖНО:** 
- Если `showsMicrophoneButton = false`, переключатель микрофона будет скрыт в системном диалоге
- Пользователь не сможет включить микрофон при записи
- iOS **запоминает** последнее состояние переключателя для каждого приложения

---

## 10. Чеклист

### Перед сборкой

- [ ] Bundle ID Extension: `[MainAppBundleID].BroadcastExtension`
- [ ] Deployment Target = 15.0 (совпадает с Main App)
- [ ] App Group создан в Developer Portal
- [ ] App Group добавлен в оба targets в Xcode
- [ ] Entitlements файлы созданы для обоих targets
- [ ] Info.plist Extension содержит NSExtension ключи

### В коде SampleHandler

- [ ] App Group Identifier правильный
- [ ] Размер видео из sample buffer (не UIScreen.main)
- [ ] Audio format из первого audio sample нужного типа
- [ ] sourceFormatHint при создании audio input
- [ ] startSession с временем первого video sample
- [ ] Darwin Notification отправляется СРАЗУ в broadcastFinished()
- [ ] Полный сброс состояния в broadcastStarted()
- [ ] Разделение audioApp и audioMic
- [ ] Fallback на audioApp если audioMic не приходит

### В основном приложении

- [ ] BroadcastPickerView с `showsMicrophoneButton = recorderManager.isMicrophoneEnabled`
- [ ] Подсказка пользователю о включении микрофона в системном диалоге
- [ ] AVAudioSession настроена для воспроизведения звука

### Тестирование

- [ ] Запись работает с выключенным микрофоном (системный звук)
- [ ] Запись работает с включённым микрофоном (в ОБОИХ местах!)
- [ ] Fallback работает (mic включён в app, но не в системном диалоге)
- [ ] Файлы открываются и воспроизводятся со звуком
- [ ] UI основного приложения обновляется при start/stop

---

## 11. Примеры логов

### Успешная запись с системным звуком (mic OFF)

```
[2026-01-19_11-02-20] STARTED at 2026-01-19 08:02:20 +0000
[2026-01-19_11-02-20] Mic enabled: false, Quality: high
[2026-01-19_11-02-20] Output URL: /.../Recordings/ScreenRec_2026-01-19_11-02-20.mp4
[2026-01-19_11-02-20] audioApp format: 44100.0Hz, 2ch
[2026-01-19_11-02-20] Using audioApp (system sound) for recording
[2026-01-19_11-02-20] Video size: 886x1918
[2026-01-19_11-02-20] Video input added
[2026-01-19_11-02-20] Audio config: 44100.0Hz, 2ch
[2026-01-19_11-02-20] Audio input added
[2026-01-19_11-02-20] Writer ready - processing 0 video, 1 audio pending samples
[2026-01-19_11-02-20] Session started at: 391921.128606208
[2026-01-19_11-02-20] Audio recording started at: 391921.137214708s
[2026-01-19_11-02-34] FINISHING...
[2026-01-19_11-02-34]   audioApp samples: 603, audioMic samples: 0
[2026-01-19_11-02-34]   micEnabled: false, usingMic: false
[2026-01-19_11-02-34]   audioWritten: 602, audioDropped: 1
[2026-01-19_11-02-34] SUCCESS: 9218KB saved
```

### Запись с микрофоном (mic ON + включён в системном диалоге)

```
[2026-01-19_11-15-00] STARTED at 2026-01-19 08:15:00 +0000
[2026-01-19_11-15-00] Mic enabled: true, Quality: high
[2026-01-19_11-15-00] Output URL: /.../Recordings/ScreenRec_2026-01-19_11-15-00.mp4
[2026-01-19_11-15-00] Video size: 886x1918
[2026-01-19_11-15-00] audioMic format: 44100.0Hz, 1ch
[2026-01-19_11-15-00] Using audioMic (microphone) for recording
[2026-01-19_11-15-00] Video input added
[2026-01-19_11-15-00] Audio config: 44100.0Hz, 1ch
[2026-01-19_11-15-00] Audio input added
[2026-01-19_11-15-00] Writer ready - processing 5 video, 3 audio pending samples
[2026-01-19_11-15-00] Session started at: 392700.123456789
[2026-01-19_11-15-00] Audio recording started at: 392700.130s
[2026-01-19_11-15-15] FINISHING...
[2026-01-19_11-15-15]   audioApp samples: 650, audioMic samples: 640
[2026-01-19_11-15-15]   micEnabled: true, usingMic: true
[2026-01-19_11-15-15]   audioWritten: 638, audioDropped: 2
[2026-01-19_11-15-15] SUCCESS: 8500KB saved
```

### Fallback (mic ON в app, но OFF в системном диалоге)

```
[2026-01-19_11-08-39] STARTED at 2026-01-19 08:08:39 +0000
[2026-01-19_11-08-39] Mic enabled: true, Quality: high
[2026-01-19_11-08-39] Output URL: /.../Recordings/ScreenRec_2026-01-19_11-08-39.mp4
[2026-01-19_11-08-39] Video size: 886x1918
[2026-01-19_11-08-39] Waiting for audio... (video frames: 1)
[2026-01-19_11-08-39] audioApp format: 44100.0Hz, 2ch
[2026-01-19_11-08-40] FALLBACK: Mic enabled but no mic samples, using audioApp (system sound)
[2026-01-19_11-08-40] Video input added
[2026-01-19_11-08-40] Audio config: 44100.0Hz, 2ch
[2026-01-19_11-08-40] Audio input added
...
[2026-01-19_11-08-50]   audioApp samples: 462, audioMic samples: 0   ← audioMic = 0!
[2026-01-19_11-08-50]   micEnabled: true, usingMic: false            ← usingMic = false (fallback)
```

---

**Версия документа:** 1.1  
**Дата обновления:** 2026-01-19  
**Статус:** Проверено, работает (системный звук + микрофон)
