# DCards

Нативное приложение **React Native** (CLI-стиль, не Expo) под бренд пакета **`@kross77/lnkr`**: **iOS** через Xcode и CocoaPods, JS в каталоге `js/`. В репозитории сейчас нет каталога `android/` — сборка заточена под **iOS** (скрипт `npm run android` в `package.json` оставлен как в шаблоне RN и потребует добавления Android-проекта, если понадобится платформа).

## Стек

| Область | Технологии |
|--------|------------|
| Runtime | React 19, React Native 0.78 |
| Анимации | `react-native-reanimated` 4.x, `react-native-worklets` |
| Firebase (RN) | App, Auth, Messaging, Crashlytics, App Distribution, **AI** (`@react-native-firebase/*`) |
| Сборка | CocoaPods (`Podfile`, `Pods/`), workspace `DCards.xcworkspace` (iOS) |
| Инструменты | Metro, ESLint, Jest, TypeScript 5, Node ≥ 18 |

## Структура (важное)

```
DCards/
├── js/
│   └── App.tsx          # Корневой React-компонент (сейчас стартовый шаблон RN)
├── index.js             # AppRegistry: регистрация имени "DCards"
├── DCards/              # Нативный iOS-пакет приложения (Swift, ресурсы, RN-встраивание)
├── DCards.xcodeproj
├── DCards.xcworkspace   # Открывать в Xcode (вместе с Pods)
├── Podfile / Pods/
├── metro.config.js
├── mocks/, ui/          # Доп. нативные/общие артефакты рядом с приложением
└── package.json
```

Имя нативного модуля в `index.js`: **`DCards`** — оно должно совпадать с именем приложения в нативных проектах.

## Запуск из JS

Из каталога `DCards/`:

```bash
npm install
npm run start            # Metro
npm run ios              # Сборка и запуск в iOS-симуляторе (нужны Xcode и Pods)
npm run test
npm run lint
```

## iOS

1. Установить зависимости CocoaPods (из `DCards/`): `bundle exec pod install` или `pod install`, если окружение уже настроено.
2. Открыть **`DCards.xcworkspace`** (не `.xcodeproj`, если используются Pods).
3. Выбрать схему **DCards** и целевое устройство / симулятор.

## Firebase

В проекте подключены модули для аналитики/стабильности, пушей, дистрибуции и **Firebase AI**. Конфигурация ключей и plist/json лежит в нативных проектах — не коммитьте секреты в открытый репозиторий.

## Связь с репозиторием

Expo-варианты приложений — в **`../lnkr`** и **`../DigitCard`**. Датасет под CV — в **`../DigitCards`**. Обзор: [../README.md](../README.md).
