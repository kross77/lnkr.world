# DigitCards

Два слоя в одной папке:

1. **Нативное iOS-приложение** Xcode (**DigitCards**) — соседствует с Pods, тестами и plist (в т.ч. Google Services / Generative AI при необходимости).
2. **Датасет для детекции полей визитки** в формате, совместимом с **YOLO / Roboflow** (экспорт для обучения моделей).

## Датасет (CV)

| Элемент | Описание |
|--------|----------|
| `data.yaml` | Конфиг: пути к `train` / `valid` / `test`, число классов `nc: 6`, имена классов |
| Классы | `Company name`, `Other`, `Phone number`, `email`, `name`, `website` |
| Сплиты | `train/`, `valid/`, `test/` — изображения и разметка |
| `README.roboflow.txt` | Метаданные экспорта Roboflow (дата, формат YOLOv11, лицензия) |
| `README.dataset.txt` | Короткая ссылка на проект в Roboflow Universe |

Источник на Roboflow (версия и workspace указаны в `data.yaml` под ключом `roboflow:`).

Пример фрагмента `data.yaml`:

```yaml
nc: 6
names: ['Company name', 'Other', 'Phone number', 'email', 'name', 'website']
```

## iOS-проект

```
DigitCards/
├── DigitCards/              # Исходники приложения (Swift/ObjC и ресурсы)
├── DigitCards.xcodeproj
├── DigitCards.xcworkspace
├── Podfile                  # Зависимости iOS
├── DigitCardsTests/
├── DigitCardsUITests/
├── demo-cards/              # Демо-материалы
└── train/, valid/, test/    # Данные датасета (рядом с приложением)
```

Открывать **`DigitCards.xcworkspace`**, если используются CocoaPods. После клонирования обычно нужны `pod install` и настройка signing team в Xcode.

## Связь с приложениями

Разметка и классы ориентированы на сценарии **распознавания визиток**; мобильные клиенты в монорепозитории: **DigitCard** (Expo + ML Kit), **DCards** (RN + Firebase), **lnkr** (Expo + Tamagui) — см. [../README.md](../README.md).
