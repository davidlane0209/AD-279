# SCRFIN - Screen Recorder Setup Instructions

## 🚀 Настройка проекта в Xcode

### Шаг 1: Настройка основного приложения (SCRFIN target)

1. **Откройте проект** в Xcode
2. **Выберите SCRFIN target** в Project Navigator
3. **Перейдите в Signing & Capabilities**:
   - Team: Выберите вашу команду разработчика
   - Bundle Identifier: `SR1.ScreenRec1`

4. **Добавьте App Groups capability**:
   - Нажмите `+ Capability`
   - Выберите `App Groups`
   - Добавьте группу: `group.SR1.ScreenRec1`

5. **Добавьте Background Modes capability**:
   - Нажмите `+ Capability`
   - Выберите `Background Modes`
   - Включите: `Audio, AirPlay, and Picture in Picture`

6. **Настройте Code Signing Entitlements**:
   - В Build Settings найдите `Code Signing Entitlements`
   - Укажите: `SCRFIN/SCRFIN.entitlements`

### Шаг 2: Создание Broadcast Extension target

1. **File → New → Target**
2. Выберите **Broadcast Upload Extension**
3. Название: `BroadcastExtension`
4. Bundle Identifier: `SR1.ScreenRec1.BroadcastExtension`
5. **НЕ создавайте UI Extension** (снимите галочку)
6. **Удалите автоматически созданный SampleHandler.swift** (мы уже создали свой)

### Шаг 3: Настройка Broadcast Extension target

1. **Выберите BroadcastExtension target**
2. **Signing & Capabilities**:
   - Team: Та же команда что и для основного приложения
   - Bundle Identifier: `SR1.ScreenRec1.BroadcastExtension`
   
3. **Добавьте App Groups capability**:
   - Добавьте группу: `group.SR1.ScreenRec1`

4. **Build Settings**:
   - `IPHONEOS_DEPLOYMENT_TARGET` = `15.0`
   - `INFOPLIST_FILE` = `BroadcastExtension/Info.plist`
   - `CODE_SIGN_ENTITLEMENTS` = `BroadcastExtension/BroadcastExtension.entitlements`

5. **Добавьте SampleHandler.swift в Extension target**:
   - Выберите `BroadcastExtension/SampleHandler.swift`
   - В File Inspector → Target Membership
   - Включите `BroadcastExtension`
   - **Выключите** `SCRFIN`

### Шаг 4: Настройка Build Settings основного приложения

```
IPHONEOS_DEPLOYMENT_TARGET = 15.0
GENERATE_INFOPLIST_FILE = YES
SWIFT_VERSION = 5.0

# Info.plist keys (через INFOPLIST_KEY_*)
INFOPLIST_KEY_NSMicrophoneUsageDescription = "Screen Recorder needs access to your microphone to record audio along with your screen recording."
INFOPLIST_KEY_NSPhotoLibraryUsageDescription = "Screen Recorder needs permission to access your Photo Library to display saved recordings."
INFOPLIST_KEY_NSPhotoLibraryAddUsageDescription = "Screen Recorder needs permission to save your recordings to your Photo Library."
INFOPLIST_KEY_UIApplicationSceneManifest_Generation = YES
INFOPLIST_KEY_UILaunchScreen_Generation = YES
```

### Шаг 5: Создание App Group в Apple Developer Portal

1. Зайдите в [Apple Developer Portal](https://developer.apple.com/account)
2. **Certificates, Identifiers & Profiles → Identifiers**
3. Нажмите `+` и выберите `App Groups`
4. Создайте группу: `group.SR1.ScreenRec1`

5. **Обновите App IDs**:
   - Для `SR1.ScreenRec1`:
     - Включите `App Groups`
     - Выберите `group.SR1.ScreenRec1`
   - Для `SR1.ScreenRec1.BroadcastExtension`:
     - Включите `App Groups`
     - Выберите `group.SR1.ScreenRec1`

### Шаг 6: Добавление файлов в проект

Убедитесь, что все файлы добавлены в соответствующие targets:

**SCRFIN target:**
```
SCRFIN/
├── SCRFINApp.swift
├── ContentView.swift
├── SCRFIN.entitlements
├── Models/
│   ├── Recording.swift
│   ├── RecordingState.swift
│   ├── RecordingQuality.swift
│   └── TextOverlay.swift
├── Managers/
│   ├── ScreenRecorderManager.swift
│   ├── RecordingsManager.swift
│   └── VideoEditorManager.swift
├── Views/
│   ├── MainView.swift
│   ├── RecordingsView.swift
│   ├── VideoPlayerView.swift
│   ├── VideoEditorView.swift
│   ├── SettingsView.swift
│   └── DebugView.swift
├── Components/
│   ├── BroadcastPickerView.swift
│   ├── RecordingRowView.swift
│   └── ShareSheet.swift
├── Utilities/
│   ├── Constants.swift
│   ├── Extensions.swift
│   ├── DebugLogger.swift
│   └── HapticManager.swift
└── Assets.xcassets/
```

**BroadcastExtension target:**
```
BroadcastExtension/
├── SampleHandler.swift
├── Info.plist
└── BroadcastExtension.entitlements
```

---

## ⚠️ Важные замечания

### iOS 15 совместимость
- Используйте `NavigationView` вместо `NavigationStack`
- Используйте `.listStyle(InsetGroupedListStyle())` вместо `.listStyle(.insetGrouped)`
- НЕ используйте `.toolbarBackground()` или `.scrollContentBackground()`

### Broadcast Extension
- **НЕ используйте `UIScreen.main`** в Extension (deprecated и может вызвать crash)
- Размер видео получается из первого video sample buffer
- Extension имеет ограниченную память (~50MB)

### Тестирование
- **Симулятор НЕ поддерживает запись экрана**
- Тестирование возможно только на **реальном устройстве**
- Убедитесь, что App Groups настроены в Developer Portal

---

## 🎨 Дизайн (Cyberpunk Theme)

- **Основной цвет**: Cyan (`#00FFFF`)
- **Акцент**: Red/Orange
- **Фон**: Чёрный
- **Шрифт**: SF Mono
- **Эффекты**: Neon glow

---

## 📱 Тестирование

1. Запустите приложение на реальном устройстве
2. Нажмите кнопку записи
3. Выберите "SCRFIN" из списка
4. Нажмите "Start Broadcast"
5. Для остановки используйте Control Center → красную кнопку записи
6. Запись появится в списке Recordings

---

## 🐛 Отладка

Используйте **Debug View** (иконка жука) для диагностики:
- Статус App Group
- Статус разрешений
- Список записей в контейнере
- Логи Extension

---

## 📋 Чеклист перед сборкой

- [ ] `IPHONEOS_DEPLOYMENT_TARGET` = 15.0 (оба targets)
- [ ] App Group создан в Developer Portal
- [ ] App Groups capability добавлен в оба targets
- [ ] Entitlements файлы указаны в Build Settings
- [ ] Bundle IDs корректные
- [ ] Background Modes включён для основного приложения
- [ ] SampleHandler.swift принадлежит ТОЛЬКО BroadcastExtension target

---

**Версия**: 1.0  
**Дата**: 2026-01-16
