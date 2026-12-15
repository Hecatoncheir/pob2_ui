# PoB II · мастерская Path of Exile 2

**[Скачать для Linux, Windows и macOS](https://github.com/Hecatoncheir/pob2_ui/releases/latest)** · [Снимки экрана](https://hecatoncheir.github.io/pob2_ui/gallery.html) · [Что изменилось](CHANGELOG.md)

Планируйте прокачку персонажа, сравнивайте экипировку и подбирайте камни без подключения к сети. В комплект входят [движок расчётов](https://github.com/Hecatoncheir/pob2_engine), дерево GGG и [данные клиента](https://github.com/Hecatoncheir/pob2_data) с изображениями. Устанавливать игру не нужно.

## Первая сборка

1. Создайте сборку, выберите класс, восхождение и уровень.
2. На вкладке «Дерево» наведите курсор на узел, чтобы увидеть путь и стоимость. Для разных комплектов оружия используйте «Набор I» и «Набор II».
3. Добавьте предметы и умения. В «Условиях» задайте противника, затем откройте «Расчёты».

**Проверяйте предупреждения.** Часть свойств камней и предметов ещё не учитывается. Урон и защита зависят от условий боя и могут отличаться от показаний игры.

## Разработка

Для запуска в Linux положите `pob2_ui` и `pob2_engine` рядом. Из каталога `pob2_ui` с установленными Go и Flutter выполните

```sh
(cd ../pob2_engine && go build -o pob2-engine ./cmd/pob2-engine)
export POB2_ENGINE_EXECUTABLE="$(cd ../pob2_engine && pwd)/pob2-engine"
flutter pub get
flutter run -d linux --no-pub
```

[Установка и работа офлайн](docs/OFFLINE.md) · [Редактор через MCP](docs/MCP-EDITOR.md) · [План разработки](TODO.md)
