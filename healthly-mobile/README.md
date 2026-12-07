# Healthly — мобильное приложение (Flutter, Android)

Приложение для пациентов. Работает с тем же API, что и сайт: см. `MOBILE_HANDOFF.md` в репозитории Healthly.

## Что уже есть (v0.5)

- Приветственный экран по макету лендинга, EN / TR
- Вход и регистрация в два шага (все поля, которые требует API: телефон, дата рождения, пол, город, согласия)
- Сессия: JWT + refresh-токен в зашифрованном хранилище, автообновление токена, выход
- Главный экран: Healthly ID с QR-кодом, карточка «Your blood, decoded» с показателями и шкалами нормы,
  критические значения, счётчики
- **Документы:** список, загрузка фото с камеры / из галереи / PDF, просмотр оригинала, удаление
- **AI-анализ:** черновик → проверка значений (правка, удаление строк, сомнительные значения) → подтверждение;
  критические значения красным + предупреждение, резюме, рекомендации, врачи, дисклеймер
- **Врачи и лаборатории:** предложения по городу, запрос с сообщением, решение «поделиться / не сейчас», прекращение доступа, история
- **Уведомления:** колокольчик со счётчиком (опрос раз в минуту), список, «прочитать все»
- Профиль: данные пользователя, язык, выход
- **Графики:** динамика каждого показателя, полоса нормы, период, касание по точкам, список измерений
- **Healthly AI:** чат о здоровье и платформе — подсказки, «думает…», markdown-ответы, дисклеймер, очистка истории

## Обновление проекта

Распакуй новый архив **поверх** своей папки проекта с заменой файлов (папку `android/`, созданную
`flutter create`, не удаляй), затем:

```powershell
flutter pub get
flutter run --dart-define=API_URL=https://healthilyclub.com
```

## Первый запуск (Windows)

1. Установи [Flutter](https://docs.flutter.dev/get-started/install/windows/mobile) и Android Studio
   (в нём — Android SDK и эмулятор). Проверка: `flutter doctor`.
2. Распакуй проект и в его папке выполни **один раз** — Flutter досоздаст недостающие файлы Android
   (наши файлы он не перезаписывает):

   ```powershell
   flutter create . --platforms=android --org com.healthly --project-name healthly_mobile
   flutter pub get
   ```

3. Запусти бэкенд (в репозитории Healthly: `docker compose up -d --build`) и эмулятор, затем:

   ```powershell
   flutter run
   ```

   Тестовый пациент: `patient@healthly.com` / `Patient123!`

## Адрес API

По умолчанию — `http://10.0.2.2:5097` (эмулятор → бэкенд на этом же компьютере). Другие варианты:

```powershell
# телефон в той же Wi-Fi (IP компьютера из ipconfig; бэкенд с профилем lan + правило брандмауэра)
flutter run --dart-define=API_URL=http://192.168.1.152:5097

# общий демо-сервер (демо-аккаунтов там нет — регистрируйся в приложении)
flutter run --dart-define=API_URL=https://healthilyclub.com
```

APK для защиты: `flutter build apk --release --dart-define=API_URL=https://healthilyclub.com`
(файл: `build/app/outputs/flutter-apk/app-release.apk`).

## Структура

```
lib/
  main.dart              запуск, провайдеры, выбор экрана по статусу входа
  config.dart            адрес API
  theme.dart             палитра и шрифты сайта (Inter + Cormorant Garamond)
  l10n/strings.dart      тексты EN / TR
  api/                   ApiClient (dio, токены, ошибки ProblemDetails), модели, хранилище токенов
  state/                 AuthController (сессия), LocaleController (язык)
  screens/               экраны
  widgets/               кнопки, поля, логотип, шкала нормы, декор
  utils/                 форматирование и проверки форм
test/                    юнит-тесты: flutter test
```

Проверка кода: `flutter analyze` и `flutter test`.
