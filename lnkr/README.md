# lnkr

Клиент **lnkr** на **Expo** с файловой маршрутизацией (**Expo Router**) и UI на **Tamagui**. Один кодбейз для iOS, Android и веба.

## Стек

| Область | Технологии |
|--------|------------|
| Фреймворк | Expo ~53, React 19, React Native 0.79 |
| Навигация | Expo Router 5 (`app/` — маршруты по папкам) |
| UI | Tamagui + `@tamagui/config` v4 |
| Иконки / шрифты | `@expo/vector-icons`, кастомный SpaceMono |

## Структура каталога

```
lnkr/
├── app/                 # Экраны и layout (Expo Router)
│   ├── (tabs)/          # Нижние табы: index, two
│   ├── _layout.tsx      # Корневой layout, TamaguiProvider, темы
│   ├── modal.tsx        # Модальный экран
│   └── +not-found.tsx
├── components/          # Переиспользуемые компоненты, хуки темы
├── constants/           # Цвета и константы
├── assets/              # Шрифты, изображения
└── package.json
```

## Запуск

Из каталога `lnkr/`:

```bash
npm install
npm run start          # Expo Dev Tools
npm run ios            # iOS-симулятор
npm run android        # Android-эмулятор
npm run web            # веб
```

## Тесты

```bash
npm test               # Jest + jest-expo (режим watch по умолчанию)
```

## Заметки

- Точка входа задаётся в `package.json`: `"main": "expo-router/entry"`.
- Тема приложения завязана на системную светлую/тёмную схему через `@react-navigation/native` и Tamagui.

Корневой обзор монорепозитория: [../README.md](../README.md).
