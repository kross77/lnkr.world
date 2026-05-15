# DigitCard

Expo-приложение для работы с **визитками / карточками**: универсальный клиент (iOS, Android, веб) на **Expo Router** с **development build** (`expo-dev-client`), чтобы подключать нативные модули вне ограничений Expo Go.

## Стек

| Область | Технологии |
|--------|------------|
| Фреймворк | Expo ~53, React 19, React Native 0.79 |
| Навигация | Expo Router, нижние табы (`@react-navigation/bottom-tabs`) |
| Медиа / UX | `expo-image`, `expo-blur`, `expo-haptics`, `expo-symbols` |
| Нативные возможности | `expo-dev-client`, `react-native-ml-kit`, `react-native-webview` |
| Качество кода | ESLint (`eslint-config-expo`), TypeScript ~5.8 |

## Структура

```
DigitCard/
├── app/
│   ├── (tabs)/          # Вкладки: главный экран, explore
│   ├── _layout.tsx
│   └── +not-found.tsx
├── components/          # ThemedText, Collapsible, UI-иконки
├── hooks/               # useColorScheme и варианты под web
├── constants/
├── scripts/reset-project.js
└── package.json
```

## Запуск

```bash
cd DigitCard
npm install
npx expo start
```

- **Веб:** `npm run web` или `w` в терминале Expo.
- **Нативные сборки с dev client:** `npm run ios` / `npm run android` (требуются Xcode / Android SDK и настроенный dev client).

Подробнее про варианты запуска: [документация Expo](https://docs.expo.dev/).

## Сброс к шаблону

Чтобы вернуть «чистый» `app/` и перенести текущий код в `app-example`:

```bash
npm run reset-project
```

## Связь с репозиторием

Рядом лежат нативный клиент **DCards** (React Native + Firebase), датасет **DigitCards** и приложение **lnkr** — см. [../README.md](../README.md).
