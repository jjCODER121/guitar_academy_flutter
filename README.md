# Смета-мастер 2.0

Офлайн-приложение на Flutter для сантехников: смета на объекте, просмотр документа
с логотипом, скачивание и отправка заказчику. Android 8+, русский и таджикский.

## Сборка

Сборка идёт на GitHub Actions (`.github/workflows/build-apk.yml`) при каждом push
в ветку `smeta-master`: анализ кода → тесты → APK → релиз `smeta-master-latest`.

Локально:
```bash
flutter create --no-pub . --org tj.smeta --project-name smeta_master --platforms=android
sed -i 's/minSdk = flutter.minSdkVersion/minSdk = 26/' android/app/build.gradle.kts
flutter pub get
dart run build_runner build --delete-conflicting-outputs
flutter test
flutter build apk --release
```
`flutter create` не трогает `MainActivity.kt` (сохранение в «Загрузки»).

## Архитектура

```
lib/
  domain/calc.dart          — ЕДИНСТВЕННОЕ место расчёта денег (экран, PDF, Excel)
  core/utils/money.dart     — дирамы (int), количество в тысячных, округление как ROUND в Excel
  core/search/              — поиск по части слова, опечатки, неверная раскладка
  core/l10n/strings.dart    — русский и таджикский
  core/theme/app_theme.dart — цвета из ТЗ, светлая/тёмная тема, контраст ≥ 4,5:1
  core/utils/autosave.dart  — автосохранение + сброс при звонке/сворачивании
  data/db/                  — Drift: Profile, Category, CatalogItem, Client, Estimate, Room, EstimateLine
  data/seed/                — стартовый каталог (≈70 позиций сантехники, отопления, работ и расходов)
  services/pdf_builder.dart — PDF A4 по образцу, шрифт Inter (ҳ ҷ қ ӣ ӯ ғ)
  services/xlsx_writer.dart — свой генератор .xlsx (формулы + логотип)
  services/excel_export.dart, catalog_excel.dart, backup_service.dart, file_services.dart
  state/                    — Riverpod; documents.dart — PDF и страницы для просмотра
  ui/screens/               — Мои сметы, Смета, Добавить позицию, Итоги, Просмотр,
                              Профиль, Каталог, Клиенты
```

## Правила расчёта

* Сумма строки = кол-во × (цена детали + цена услуги); части округляются отдельно.
* Материалы = Σ деталей, Работа = Σ услуг, Доп. расходы — строки типа «доп. расход».
* «Детали + услуги»: Итого = М + Р + Д − Скидка; Аванс = Итого × %; Остаток = Итого − Аванс.
* «Только детали»: цена услуги = 0, строки-работы скрыты, Итого = М + Д, без скидки и аванса.
* «Такси отдельной строкой» выключено — строки такси не входят в документ и итоги.
* В строку сметы копируются название, описание и цены — правка каталога не меняет старые сметы.

Тесты: `test/calc_test.dart` (оба вида документа, образец № 24 = 5 190 сом.),
`test/document_sample_test.dart` (собирает PDF и Excel образца в `build/samples`).
