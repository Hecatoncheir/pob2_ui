# PoB II

Настольная мастерская сборок для Path of Exile 2. Интерфейс на Flutter открывает и редактирует сборки, а комплектный [PoB2Engine](https://github.com/Hecatoncheir/pob2_engine) рассчитывает их на оригинальном Lua. Текущая исходная версия — [Path of Building PoE2 v0.24.0](https://github.com/PathOfBuildingCommunity/PathOfBuilding-PoE2/releases/tag/v0.24.0).

[Скачать PoB II](https://github.com/Hecatoncheir/pob2_ui/releases/latest) · [Сайт](https://hecatoncheir.github.io/pob2_ui/) · [Галерея](https://hecatoncheir.github.io/pob2_ui/gallery.html) · [История изменений](CHANGELOG.md)

## Установка

| Платформа | Пакет | Как установить |
| --- | --- | --- |
| Windows x64 | `.exe` | Запустите установщик для текущего пользователя. |
| Linux x64 | `.run` | Выполните `sh pob2-ui-ВЕРСИЯ-linux-x64.run`. По умолчанию приложение установится в `~/.local/opt/pob2-ui`. |
| macOS Apple Silicon | `.dmg` | Перенесите `PoB II.app` в «Программы». |

Установщики включают движок. При первой загрузке данных PoB нужен интернет, после неё расчёты доступны офлайн. Обновления доступны по номеру версии в боковом меню. [Контрольные суммы, системные библиотеки и восстановление](installer/README.md)

## Работа со сборками

- Создавайте сборки и открывайте XML через `Ctrl+O` или `Cmd+O`. Поддерживаются коды PoB и ссылки на сборки `pobb.in` и `poe.ninja`.
- Подключите общую папку XML через «Мои сборки» → «Папка сборок». При сохранении в оригинальном PoB открытая сборка в PoB II обновляется из файла.
- Редактируйте умения, экипировку, условия и дерево с расчётом исходного Lua. Сравнивайте пути, наборы оружия I/II и этапы прокачки до применения изменений.
- Сохраняйте заметки и планы прокачки вместе со сборкой. Отдельный профиль можно задать переменной `POB2_UI_HOME`.
- Выберите язык в настройках. Интерфейс доступен на десяти языках, переводы игровых строк кешируются. [Локализация](docs/localization.md)
- Подключайте ИИ-клиент через «Правки через pob2mcp». [Настройка доступа и команд MCP](docs/MCP-EDITOR.md)

## Разработка

Установите Flutter версии из [настроек CI](.github/actions/setup-desktop/action.yml). Скачайте двоичный файл по [закреплённому тегу движка](tool/engine-release.txt) и поместите его в `PATH` как `pob2-engine` (`pob2-engine.exe` на Windows) либо задайте полный путь в `POB2_ENGINE_EXECUTABLE`.

```sh
flutter pub get
flutter run -d linux --no-pub
flutter analyze
flutter test
```

Для запуска на других платформах используйте `-d windows` или `-d macos`. Требования к инструментам сборки, сквозные проверки и порядок выпуска описаны в [руководстве по установщикам](installer/README.md).

- [Контракт PoB2Engine](docs/ENGINE-SESSION.md) · [Расчёты Lua](docs/LUA-CONTRACT.md)
- [План разработки](TODO.md) · [Оформление](docs/DESIGN.md)
