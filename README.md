# lnkr-world

Монорепозиторий с несколькими связанными проектами (мобильные клиенты, нативное приложение и данные для ML).

## Структура

```
lnkr-world/
├── lnkr/          # Expo (Expo Router) + Tamagui — веб/iOS/Android
├── DigitCard/     # Expo (шаблон с табами, dev client)
├── DCards/        # React Native (CLI) + Firebase — iOS/Android, пакет @kross77/lnkr
└── DigitCards/    # Xcode-проект + датасет визиток (Roboflow/YOLO: train, valid, test)
```

## Что внутри

| Папка | Назначение |
|--------|------------|
| **lnkr** | Приложение на Expo Router, UI на Tamagui. Точка входа: `npx expo start` из каталога `lnkr/`. |
| **DigitCard** | Отдельное Expo-приложение (нижние табы, Expo SDK ~53). См. `DigitCard/README.md`. |
| **DCards** | Классический React Native-проект с CocoaPods, Metro, интеграцией Firebase (auth, messaging, crashlytics и др.). JS-код в `DCards/js/`. |
| **DigitCards** | Нативный iOS-проект и артефакты датасета для детекции визиток: `README.dataset.txt`, `README.roboflow.txt`, сплиты `train/` / `valid/` / `test/`, `data.yaml`. |

Каждая папка со своим `package.json` или Xcode-проектом запускается **из своего каталога** (зависимости и скрипты не общие для всего репозитория).

Подробные README по подпроектам:

- [lnkr/README.md](lnkr/README.md)
- [DigitCard/README.md](DigitCard/README.md)
- [DCards/README.md](DCards/README.md)
- [DigitCards/README.md](DigitCards/README.md)
