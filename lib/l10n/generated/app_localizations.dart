// Flutter 3.50 генерирует список делегатов со старыми API Material и Cupertino.
// ignore_for_file: deprecated_member_use

import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:intl/intl.dart' as intl;

import 'app_localizations_de.dart';
import 'app_localizations_en.dart';
import 'app_localizations_es.dart';
import 'app_localizations_fr.dart';
import 'app_localizations_ja.dart';
import 'app_localizations_ko.dart';
import 'app_localizations_pt.dart';
import 'app_localizations_ru.dart';
import 'app_localizations_th.dart';
import 'app_localizations_zh.dart';

// ignore_for_file: type=lint

/// Callers can lookup localized strings with an instance of AppLocalizations
/// returned by `AppLocalizations.of(context)`.
///
/// Applications need to include `AppLocalizations.delegate()` in their app's
/// `localizationDelegates` list, and the locales they support in the app's
/// `supportedLocales` list. For example:
///
/// ```dart
/// import 'generated/app_localizations.dart';
///
/// return MaterialApp(
///   localizationsDelegates: AppLocalizations.localizationsDelegates,
///   supportedLocales: AppLocalizations.supportedLocales,
///   home: MyApplicationHome(),
/// );
/// ```
///
/// ## Update pubspec.yaml
///
/// Please make sure to update your pubspec.yaml to include the following
/// packages:
///
/// ```yaml
/// dependencies:
///   # Internationalization support.
///   flutter_localizations:
///     sdk: flutter
///   intl: any # Use the pinned version from flutter_localizations
///
///   # Rest of dependencies
/// ```
///
/// ## iOS Applications
///
/// iOS applications define key application metadata, including supported
/// locales, in an Info.plist file that is built into the application bundle.
/// To configure the locales supported by your app, you’ll need to edit this
/// file.
///
/// First, open your project’s ios/Runner.xcworkspace Xcode workspace file.
/// Then, in the Project Navigator, open the Info.plist file under the Runner
/// project’s Runner folder.
///
/// Next, select the Information Property List item, select Add Item from the
/// Editor menu, then select Localizations from the pop-up menu.
///
/// Select and expand the newly-created Localizations item then, for each
/// locale your application supports, add a new item and select the locale
/// you wish to add from the pop-up menu in the Value field. This list should
/// be consistent with the languages listed in the AppLocalizations.supportedLocales
/// property.
abstract class AppLocalizations {
  AppLocalizations(String locale)
    : localeName = intl.Intl.canonicalizedLocale(locale.toString());

  final String localeName;

  static AppLocalizations? of(BuildContext context) {
    return Localizations.of<AppLocalizations>(context, AppLocalizations);
  }

  static const LocalizationsDelegate<AppLocalizations> delegate =
      _AppLocalizationsDelegate();

  /// A list of this localizations delegate along with the default localizations
  /// delegates.
  ///
  /// Returns a list of localizations delegates containing this delegate along with
  /// GlobalMaterialLocalizations.delegate, GlobalCupertinoLocalizations.delegate,
  /// and GlobalWidgetsLocalizations.delegate.
  ///
  /// Additional delegates can be added by appending to this list in
  /// MaterialApp. This list does not have to be used at all if a custom list
  /// of delegates is preferred or required.
  static const List<LocalizationsDelegate<dynamic>> localizationsDelegates =
      <LocalizationsDelegate<dynamic>>[
        delegate,
        GlobalMaterialLocalizations.delegate,
        GlobalCupertinoLocalizations.delegate,
        GlobalWidgetsLocalizations.delegate,
      ];

  /// A list of this localizations delegate's supported locales.
  static const List<Locale> supportedLocales = <Locale>[
    Locale('de'),
    Locale('en'),
    Locale('es'),
    Locale('fr'),
    Locale('ja'),
    Locale('ko'),
    Locale('pt'),
    Locale('pt', 'BR'),
    Locale('ru'),
    Locale('th'),
    Locale('zh'),
    Locale.fromSubtags(languageCode: 'zh', scriptCode: 'Hant'),
  ];

  /// CLI, MCP и приложение видят одну сессию. После подключения можно открыть общий XML и изменить уровень персонажа.
  ///
  /// In en, this message translates to:
  /// **'CLI, MCP and the app share a session. Connect to open the shared XML and change the character level.'**
  String get mf070207e99;

  /// DPS до
  ///
  /// In en, this message translates to:
  /// **'DPS before'**
  String get m8c9a654b8c;

  /// DPS кровотечения
  ///
  /// In en, this message translates to:
  /// **'Bleed DPS'**
  String get m4577961ef0;

  /// DPS отравления
  ///
  /// In en, this message translates to:
  /// **'Poison DPS'**
  String get m702f584eba;

  /// DPS поджога
  ///
  /// In en, this message translates to:
  /// **'Ignite DPS'**
  String get m1f133cb415;

  /// DPS после
  ///
  /// In en, this message translates to:
  /// **'DPS after'**
  String get m51830b0d65;

  /// DPS пронзания и ударов
  ///
  /// In en, this message translates to:
  /// **'Impale + Hit DPS'**
  String get m986eb99e35;

  /// DPS ударов
  ///
  /// In en, this message translates to:
  /// **'Hit DPS'**
  String get m9ec0f47b47;

  /// DPS умения
  ///
  /// In en, this message translates to:
  /// **'Skill DPS'**
  String get mf5593e021c;

  /// HTTP-прокси
  ///
  /// In en, this message translates to:
  /// **'HTTP proxy'**
  String get m90c737452b;

  /// Lua вернул не все иконки
  ///
  /// In en, this message translates to:
  /// **'Lua did not return all icons'**
  String get m0c63e733f9;

  /// Lua вернул неполный каталог
  ///
  /// In en, this message translates to:
  /// **'Lua returned an incomplete catalog'**
  String get m88beda68f0;

  /// Lua вернул пустое дерево
  ///
  /// In en, this message translates to:
  /// **'Lua returned an empty tree'**
  String get m774193669c;

  /// Lua завершился
  ///
  /// In en, this message translates to:
  /// **'Lua stopped'**
  String get m152f871d87;

  /// Lua назначил другой путь.
  ///
  /// In en, this message translates to:
  /// **'Lua assigned a different path.'**
  String get m186b7a4956;

  /// Lua не вернул XML сборки
  ///
  /// In en, this message translates to:
  /// **'Lua did not return the build XML'**
  String get mbb582808f3;

  /// Lua не вернул каталог классов
  ///
  /// In en, this message translates to:
  /// **'Lua did not return the class catalog'**
  String get ma83268a520;

  /// Lua не вернул описание камня
  ///
  /// In en, this message translates to:
  /// **'Lua did not return a gem description'**
  String get me9dd147860;

  /// Lua не вернул описание условия
  ///
  /// In en, this message translates to:
  /// **'Lua did not return condition description'**
  String get m59e00dc2d6;

  /// Lua не вернул отчёт сборки
  ///
  /// In en, this message translates to:
  /// **'Lua did not return the build report'**
  String get m198b0a77f8;

  /// Lua не вернул оценку поддержки
  ///
  /// In en, this message translates to:
  /// **'Lua returned no support preview'**
  String get me5a8731a92;

  /// Lua не вернул предупреждений для этого расчёта.
  ///
  /// In en, this message translates to:
  /// **'Lua returned no warnings for this calculation.'**
  String get m5bf96935c9;

  /// Lua не вернул сведения об узле
  ///
  /// In en, this message translates to:
  /// **'Lua did not return node information'**
  String get m1f463483a4;

  /// Lua не вернул совместимость камней
  ///
  /// In en, this message translates to:
  /// **'Lua did not return gem compatibility'**
  String get m35f86d9c5e;

  /// Lua не вернул счётчики очков дерева.
  ///
  /// In en, this message translates to:
  /// **'Lua did not return tree point counters.'**
  String get m1810485f55;

  /// Lua не вернул характеристики
  ///
  /// In en, this message translates to:
  /// **'Lua did not return stats'**
  String get mecc0fe5cd1;

  /// Lua не смог применить этот этап
  ///
  /// In en, this message translates to:
  /// **'Lua could not apply this milestone'**
  String get m4358fa9bda;

  /// Lua отвечает · {p0} классов · совместимость проверена
  ///
  /// In en, this message translates to:
  /// **'Lua responding · {p0} classes · compatibility checked'**
  String mf01de15993(String p0);

  /// Lua отключён
  ///
  /// In en, this message translates to:
  /// **'Lua disconnected'**
  String get m79df86397e;

  /// Lua применил разные условия расчёта
  ///
  /// In en, this message translates to:
  /// **'Lua applied different calculation settings'**
  String get m3717fab485;

  /// PoB II · Мастерская
  ///
  /// In en, this message translates to:
  /// **'PoB II · Workshop'**
  String get mcdf95e40cd;

  /// PoB II при необходимости запустит PoB свёрнутым и запросит путь к сборкам.
  ///
  /// In en, this message translates to:
  /// **'PoB II will start PoB minimized if needed and ask it for the builds folder.'**
  String get m24093f50af;

  /// PoB вернул неверные данные персонажа.
  ///
  /// In en, this message translates to:
  /// **'PoB returned incorrect character data.'**
  String get mebbddaaf16;

  /// PoB вернул неверный список персонажей.
  ///
  /// In en, this message translates to:
  /// **'PoB returned incorrect character list.'**
  String get m16a6aabd6a;

  /// PoB не вернул корректную ссылку поиска
  ///
  /// In en, this message translates to:
  /// **'PoB did not return the correct search link'**
  String get mb8ddc14d08;

  /// PoB не найден. Выберите папку с приложением.
  ///
  /// In en, this message translates to:
  /// **'PoB was not found. Choose its application folder.'**
  String get m62db50eb37;

  /// PoB не нашёл путь к узлу
  ///
  /// In en, this message translates to:
  /// **'PoB found no path to this node'**
  String get m7610c788c5;

  /// PoB не подтвердил совместимость поддержки
  ///
  /// In en, this message translates to:
  /// **'PoB did not confirm support compatibility'**
  String get m35a791a827;

  /// PoB не предоставляет число доступных ячеек этого умения
  ///
  /// In en, this message translates to:
  /// **'PoB does not provide the number of available sockets for this skill'**
  String get mef355f9087;

  /// PoB не сообщил путь к папке сборок.
  ///
  /// In en, this message translates to:
  /// **'PoB did not return the builds folder path.'**
  String get m917bb579d9;

  /// PoB подтвердил совместимость
  ///
  /// In en, this message translates to:
  /// **'PoB confirmed compatibility'**
  String get m4489788af8;

  /// PoB2Engine не подключён
  ///
  /// In en, this message translates to:
  /// **'PoB2Engine disconnected'**
  String get mcc15d998ab;

  /// XML больше 16 МБ
  ///
  /// In en, this message translates to:
  /// **'XML more than 16 MB'**
  String get m3127345008;

  /// XML пуст
  ///
  /// In en, this message translates to:
  /// **'XML empty'**
  String get m8ed6f8a850;

  /// XML сборки
  ///
  /// In en, this message translates to:
  /// **'Build XML'**
  String get me72be74923;

  /// XML сборки обновлён
  ///
  /// In en, this message translates to:
  /// **'Build XML updated'**
  String get mcdc9b98a1e;

  /// XML сохранён
  ///
  /// In en, this message translates to:
  /// **'XML saved'**
  String get me097dcd9f8;

  /// pob2mcp может править сборки, управлять библиотекой, файлами, компонентами и приложением. Если вы смените сборку вручную, доступ отключится.
  ///
  /// In en, this message translates to:
  /// **'pob2mcp can edit builds and manage the library, files, components and application. Switching builds manually disables access.'**
  String get m48b85b75c4;

  /// {p0} · копия
  ///
  /// In en, this message translates to:
  /// **'{p0} · copy'**
  String m613198439d(String p0);

  /// {p0} · правки PoB II
  ///
  /// In en, this message translates to:
  /// **'{p0} · PoB II edits'**
  String m2fb8d3ac27(String p0);

  /// {p0} · ревизия {p1} · {p2}
  ///
  /// In en, this message translates to:
  /// **'{p0} · revision {p1} · {p2}'**
  String m6e6c42ad66(String p0, String p1, String p2);

  /// {p0} · уровень {p1}
  ///
  /// In en, this message translates to:
  /// **'{p0} · level {p1}'**
  String mbefa507d02(String p0, String p1);

  /// {p0} байт
  ///
  /// In en, this message translates to:
  /// **'{p0} bytes'**
  String m3f8bda535c(String p0);

  /// {p0}. Переподключение…
  ///
  /// In en, this message translates to:
  /// **'{p0}. Reconnecting...'**
  String m6bfd5c5a8f(String p0);

  /// {p0}: потрачено {p1} из {p2} очков
  ///
  /// In en, this message translates to:
  /// **'{p0}: {p1} of {p2} points spent'**
  String mb7b217c429(String p0, String p1, String p2);

  /// Автоматически
  ///
  /// In en, this message translates to:
  /// **'Automatic'**
  String get m353cf589e9;

  /// Адрес и порт
  ///
  /// In en, this message translates to:
  /// **'Address and port'**
  String get mfdee5c1897;

  /// Активное оружие · {p0}
  ///
  /// In en, this message translates to:
  /// **'Active weapon · {p0}'**
  String m607c57804e(String p0);

  /// Амулет
  ///
  /// In en, this message translates to:
  /// **'Amulet'**
  String get m63141a77bf;

  /// Атрибут пассива
  ///
  /// In en, this message translates to:
  /// **'Passive attribute'**
  String get m4b70491e0e;

  /// Ауры
  ///
  /// In en, this message translates to:
  /// **'Auras'**
  String get m645588debd;

  /// База предмета
  ///
  /// In en, this message translates to:
  /// **'Item base'**
  String get mc11be494c0;

  /// Без восхождения
  ///
  /// In en, this message translates to:
  /// **'No ascendancy'**
  String get m7d4b534b8d;

  /// Без ограничения
  ///
  /// In en, this message translates to:
  /// **'No limit'**
  String get m0792a052a1;

  /// Без подсветки
  ///
  /// In en, this message translates to:
  /// **'No accent'**
  String get m312fc0deca;

  /// Без прокси
  ///
  /// In en, this message translates to:
  /// **'No proxy'**
  String get m2f8bfdf88b;

  /// Бирюзовый
  ///
  /// In en, this message translates to:
  /// **'Teal'**
  String get m1174a37a5a;

  /// Блок
  ///
  /// In en, this message translates to:
  /// **'Block'**
  String get mfc52cf98ef;

  /// Боевые кличи
  ///
  /// In en, this message translates to:
  /// **'Warcries'**
  String get mcfc5b8cfb6;

  /// Броня
  ///
  /// In en, this message translates to:
  /// **'Armour'**
  String get mb1ff29da2c;

  /// Будут назначены
  ///
  /// In en, this message translates to:
  /// **'To be allocated'**
  String get m0b6f02a8f4;

  /// Будут сняты
  ///
  /// In en, this message translates to:
  /// **'To be refunded'**
  String get mcdb0f6d11c;

  /// Будут удалены выбранные файлы объёмом {p0} байт.
  ///
  /// In en, this message translates to:
  /// **'Selected files of {p0} bytes will be deleted.'**
  String m968f778255(String p0);

  /// Было
  ///
  /// In en, this message translates to:
  /// **'Before'**
  String get m4fae346e6c;

  /// Бюджет
  ///
  /// In en, this message translates to:
  /// **'Budget'**
  String get m84e960d40a;

  /// В аккаунте нет доступных персонажей.
  ///
  /// In en, this message translates to:
  /// **'There are no characters available on the account.'**
  String get m2b96f1cb20;

  /// В буфере обмена нет кода PoB.
  ///
  /// In en, this message translates to:
  /// **'There is no PoB code on the clipboard.'**
  String get m60bb05b2f1;

  /// В группе нет активных умений
  ///
  /// In en, this message translates to:
  /// **'The group has no active skills'**
  String get mfd96d5c7e6;

  /// В коде PoB нет экспортированных эффектов союзника.
  ///
  /// In en, this message translates to:
  /// **'The PoB code contains no exported ally effects.'**
  String get m236f24d00f;

  /// В начале — наибольший прирост DPS
  ///
  /// In en, this message translates to:
  /// **'Highest DPS gain first'**
  String get m08a1e12711;

  /// В общей сессии нет XML сборки
  ///
  /// In en, this message translates to:
  /// **'The shared session has no build XML'**
  String get meccb4de0ee;

  /// В оригинальном PoB включите Export Support и скопируйте код сборки союзника. Доступны только эффекты из этого экспорта.
  ///
  /// In en, this message translates to:
  /// **'In the original PoB, enable Export Support and copy the ally\'\'s build code. Only effects included in the export are available.'**
  String get me6c01cf43b;

  /// В порядке выбора камней
  ///
  /// In en, this message translates to:
  /// **'In gem selection order'**
  String get m5e7ae30512;

  /// Важные показатели
  ///
  /// In en, this message translates to:
  /// **'Important indicators'**
  String get m3e8bb03d9a;

  /// Валюта
  ///
  /// In en, this message translates to:
  /// **'Currency'**
  String get m6aa14ce33b;

  /// Вариант
  ///
  /// In en, this message translates to:
  /// **'Option'**
  String get m84bb1ae656;

  /// Вариант умения
  ///
  /// In en, this message translates to:
  /// **'Skill variant'**
  String get m7547833b7f;

  /// Ваша следующая сборка
  ///
  /// In en, this message translates to:
  /// **'Your next build'**
  String get m65d05ab17f;

  /// Введите адрес HTTP-прокси в формате хост:порт.
  ///
  /// In en, this message translates to:
  /// **'Enter the HTTP proxy address in host:port format.'**
  String get mda2dced409;

  /// Введите корректное число
  ///
  /// In en, this message translates to:
  /// **'Enter a valid number'**
  String get mfc903d7f16;

  /// Введите корректный бюджет
  ///
  /// In en, this message translates to:
  /// **'Enter a correct budget'**
  String get m6ac5360d13;

  /// Введите название
  ///
  /// In en, this message translates to:
  /// **'Enter a name'**
  String get mbce24a2108;

  /// Введите ссылку на сборку PoE 2 с poe.ninja.
  ///
  /// In en, this message translates to:
  /// **'Enter a PoE 2 build link from poe.ninja.'**
  String get m3904114504;

  /// Введите ссылку на сборку с pobb.in или poe.ninja.
  ///
  /// In en, this message translates to:
  /// **'Enter a build link from pobb.in or poe.ninja.'**
  String get mdb6ccff07b;

  /// Введите ссылку на сборку с pobb.in.
  ///
  /// In en, this message translates to:
  /// **'Enter a build link from pobb.in.'**
  String get ma520dea087;

  /// Введите уровень от 1 до 100
  ///
  /// In en, this message translates to:
  /// **'Enter a level from 1 to 100'**
  String get m7dbeae99bf;

  /// Введите целое число
  ///
  /// In en, this message translates to:
  /// **'Enter an integer'**
  String get mdd0a89ad92;

  /// Введите число
  ///
  /// In en, this message translates to:
  /// **'Enter number'**
  String get m005a65ad56;

  /// Вернуть очко
  ///
  /// In en, this message translates to:
  /// **'Return point'**
  String get m73cac6c239;

  /// Вернуть предыдущую версию PoB
  ///
  /// In en, this message translates to:
  /// **'Restore the previous PoB version'**
  String get m25b7d02ad2;

  /// Вернуть узел
  ///
  /// In en, this message translates to:
  /// **'Return node'**
  String get m495763fa3e;

  /// Версия актуальна
  ///
  /// In en, this message translates to:
  /// **'Up to date'**
  String get m07200fa94e;

  /// Версия данных PoB изменена. Перезапустите PoB II для обновления всех сессий.
  ///
  /// In en, this message translates to:
  /// **'The PoB data version changed. Restart PoB II to update all sessions.'**
  String get m7a228e0249;

  /// Включено
  ///
  /// In en, this message translates to:
  /// **'Enabled'**
  String get m4d1d43042e;

  /// Включено:
  ///
  /// In en, this message translates to:
  /// **'Enabled:'**
  String get mabc4967822;

  /// Включите правки через pob2mcp.
  ///
  /// In en, this message translates to:
  /// **'Enable editing via pob2mcp.'**
  String get mb1901c0b24;

  /// Вместимость ячеек неизвестна
  ///
  /// In en, this message translates to:
  /// **'Socket capacity is unknown'**
  String get m3dcf849f05;

  /// Вместо файла загрузки обнаружена ссылка
  ///
  /// In en, this message translates to:
  /// **'Link detected instead of download file'**
  String get m66b96db6c1;

  /// Возврат узла изменит показатели:
  ///
  /// In en, this message translates to:
  /// **'Unallocating this node will give you:'**
  String get mb087f895b2;

  /// Восстанавливаемый энергощит
  ///
  /// In en, this message translates to:
  /// **'Recoverable ES'**
  String get m25d9d4dc90;

  /// Восстановление здоровья
  ///
  /// In en, this message translates to:
  /// **'Life regen'**
  String get m0265d6c32b;

  /// Восстановление маны
  ///
  /// In en, this message translates to:
  /// **'Mana regen'**
  String get ma22a7367c9;

  /// Восстановление энергощита
  ///
  /// In en, this message translates to:
  /// **'Energy Shield regen'**
  String get md9b57dbdaf;

  /// Восстановленная сборка
  ///
  /// In en, this message translates to:
  /// **'Restored build'**
  String get m497b4d2901;

  /// Восхождение
  ///
  /// In en, this message translates to:
  /// **'Ascendancy'**
  String get m5e4d796025;

  /// Все
  ///
  /// In en, this message translates to:
  /// **'All'**
  String get m215816bf42;

  /// Все действия для этапа выполнены
  ///
  /// In en, this message translates to:
  /// **'All stage actions are complete'**
  String get mf532889a61;

  /// Все показатели Lua
  ///
  /// In en, this message translates to:
  /// **'All Lua stats'**
  String get m4cd169b3d5;

  /// Все характеристики
  ///
  /// In en, this message translates to:
  /// **'Total Attributes'**
  String get m51651958c6;

  /// Все этапы завершены
  ///
  /// In en, this message translates to:
  /// **'All milestones completed'**
  String get mcc4d85dabf;

  /// Всего здоровья
  ///
  /// In en, this message translates to:
  /// **'Total Life'**
  String get m6fd7c8e4f1;

  /// Всего маны
  ///
  /// In en, this message translates to:
  /// **'Total Mana'**
  String get m8d6001a308;

  /// Вставить
  ///
  /// In en, this message translates to:
  /// **'Paste'**
  String get mec79f4d0c8;

  /// Вставить XML
  ///
  /// In en, this message translates to:
  /// **'Insert XML'**
  String get me4c25f9a5f;

  /// Вставить код
  ///
  /// In en, this message translates to:
  /// **'Paste code'**
  String get mbaaa6e5a5f;

  /// Вставить код PoB
  ///
  /// In en, this message translates to:
  /// **'Paste PoB code'**
  String get mdc4988d0b3;

  /// Вставить найденный предмет
  ///
  /// In en, this message translates to:
  /// **'Insert found item'**
  String get md6ad11ba2b;

  /// Вставьте XML сборки. Она будет проверена и рассчитана в Lua.
  ///
  /// In en, this message translates to:
  /// **'Paste the build XML. Lua will validate and calculate it.'**
  String get m6bf3b12df4;

  /// Вторая сборка
  ///
  /// In en, this message translates to:
  /// **'Second build'**
  String get m99068c6fe4;

  /// Выберите атрибут
  ///
  /// In en, this message translates to:
  /// **'Choose an attribute'**
  String get mea642413c7;

  /// Выберите два разных узла.
  ///
  /// In en, this message translates to:
  /// **'Select two different nodes.'**
  String get m27c00630ba;

  /// Выберите два целевых узла на дереве.
  ///
  /// In en, this message translates to:
  /// **'Select two target nodes in the tree.'**
  String get mbe5d3137c5;

  /// Выберите значение
  ///
  /// In en, this message translates to:
  /// **'Select value'**
  String get m33813b1d8e;

  /// Выберите значение из каталога
  ///
  /// In en, this message translates to:
  /// **'Select a value from the catalog'**
  String get mcc8443a04f;

  /// Выберите камень умения
  ///
  /// In en, this message translates to:
  /// **'Select a skill gem'**
  String get m55a2cd1b28;

  /// Выберите камни для группы
  ///
  /// In en, this message translates to:
  /// **'Choose gems for the group'**
  String get mef96629088;

  /// Выберите класс
  ///
  /// In en, this message translates to:
  /// **'Select class'**
  String get m2ac910bfb3;

  /// Выберите неназначенный узел с доступным путём.
  ///
  /// In en, this message translates to:
  /// **'Select an unassigned node with an accessible path.'**
  String get maf17ce8a37;

  /// Выберите папку сборок Path of Building.
  ///
  /// In en, this message translates to:
  /// **'Select the Path of Building build folder.'**
  String get m4a02239801;

  /// Выберите поддержки для сравнения
  ///
  /// In en, this message translates to:
  /// **'Choose supports to compare'**
  String get m907fc4683f;

  /// Выберите сборку
  ///
  /// In en, this message translates to:
  /// **'Choose a build'**
  String get m956c346c46;

  /// Выберите ту же папку сборок, которая указана в Path of Building.
  ///
  /// In en, this message translates to:
  /// **'Select the same build folder as specified in the Path of Building.'**
  String get mb5cf5f66bc;

  /// Выберите узлы и сохраните первый этап.
  ///
  /// In en, this message translates to:
  /// **'Allocate nodes and save your first step.'**
  String get md97721c61e;

  /// Выберите умение для подбора поддержек
  ///
  /// In en, this message translates to:
  /// **'Select a skill to find support gems'**
  String get m0513479f74;

  /// Выберите установку PoB
  ///
  /// In en, this message translates to:
  /// **'Choose a PoB installation'**
  String get m5d67586b4c;

  /// Выберите установку в разделе «Настроить мост PoB».
  ///
  /// In en, this message translates to:
  /// **'Select an installation under “Configure PoB bridge”.'**
  String get m39b5ac8d00;

  /// Выберите характеристику и нажмите «Найти».
  ///
  /// In en, this message translates to:
  /// **'Select a characteristic and click Find.'**
  String get m2749913680;

  /// Выберите ячейку экипировки
  ///
  /// In en, this message translates to:
  /// **'Select an equipment slot'**
  String get mf99d75f022;

  /// Выбор этого узла не изменит показатели.
  ///
  /// In en, this message translates to:
  /// **'No changes from allocating this node.'**
  String get m8d6db8b168;

  /// Выбранное умение изменилось
  ///
  /// In en, this message translates to:
  /// **'The selected skill changed'**
  String get m8046886f10;

  /// Выбрано
  ///
  /// In en, this message translates to:
  /// **'Selected'**
  String get m9cf249e2a8;

  /// Выбраны
  ///
  /// In en, this message translates to:
  /// **'Selected'**
  String get m19a610ab93;

  /// Выбрать
  ///
  /// In en, this message translates to:
  /// **'Select'**
  String get m38aa0ac1ff;

  /// Выбрать XML-файл
  ///
  /// In en, this message translates to:
  /// **'Choose XML file'**
  String get m0b27387ff0;

  /// Выбрать движок
  ///
  /// In en, this message translates to:
  /// **'Select engine'**
  String get mf0fa40444a;

  /// Выбрать папку
  ///
  /// In en, this message translates to:
  /// **'Choose folder'**
  String get m88d4b06d56;

  /// Выбрать папку сборок PoB
  ///
  /// In en, this message translates to:
  /// **'Select PoB build folder'**
  String get md22f8aaed2;

  /// Выбрать программу
  ///
  /// In en, this message translates to:
  /// **'Select program'**
  String get m572cfed3aa;

  /// Выбрать путь
  ///
  /// In en, this message translates to:
  /// **'Choose a path'**
  String get m4cb6a01a0e;

  /// Выключено
  ///
  /// In en, this message translates to:
  /// **'Off'**
  String get m20494f41ab;

  /// Выполните предпросмотр для текущей ревизии
  ///
  /// In en, this message translates to:
  /// **'Preview the current revision'**
  String get mba092edc71;

  /// Выполняем операцию…
  ///
  /// In en, this message translates to:
  /// **'Performing the operation...'**
  String get m903bd09e68;

  /// Выполняется другая команда MCP.
  ///
  /// In en, this message translates to:
  /// **'Another MCP command is running.'**
  String get md681d62567;

  /// Выше
  ///
  /// In en, this message translates to:
  /// **'Move up'**
  String get m357ccc3e75;

  /// Горячие клавиши
  ///
  /// In en, this message translates to:
  /// **'Hotkeys'**
  String get m13b0a5cc9a;

  /// Готовая сцена загружена не полностью: {p0}
  ///
  /// In en, this message translates to:
  /// **'The finished scene is not fully loaded: {p0}'**
  String m450afec8d6(String p0);

  /// Готово
  ///
  /// In en, this message translates to:
  /// **'Done'**
  String get mef05d57959;

  /// Группа {p0}
  ///
  /// In en, this message translates to:
  /// **'Group {p0}'**
  String mbf5a9b9dee(String p0);

  /// Группа больше не существует
  ///
  /// In en, this message translates to:
  /// **'The group no longer exists'**
  String get m8eb6bbb41e;

  /// Группа изменилась. Откройте её редактор заново
  ///
  /// In en, this message translates to:
  /// **'The group changed. Reopen its editor.'**
  String get md5de6f9928;

  /// Группа недоступна для редактирования
  ///
  /// In en, this message translates to:
  /// **'Group is not editable'**
  String get m1adc0797f0;

  /// Группа умения изменилась
  ///
  /// In en, this message translates to:
  /// **'The skill group changed'**
  String get m39750d6b95;

  /// Группы
  ///
  /// In en, this message translates to:
  /// **'Groups'**
  String get mcd8c587351;

  /// Данные Path of Building
  ///
  /// In en, this message translates to:
  /// **'Path of Building data'**
  String get md05c31a479;

  /// Данные PoB обновлены
  ///
  /// In en, this message translates to:
  /// **'PoB data updated'**
  String get m5ecb894ab9;

  /// Движок
  ///
  /// In en, this message translates to:
  /// **'Engine'**
  String get m30423a9ce2;

  /// Движок вернул не все слои атласа
  ///
  /// In en, this message translates to:
  /// **'The engine did not return all atlas layers'**
  String get m03be18c368;

  /// Движок вернул некорректные параметры подключения
  ///
  /// In en, this message translates to:
  /// **'The engine returned incorrect connection parameters'**
  String get m2206bb2615;

  /// Движок вернул несовместимые параметры подключения
  ///
  /// In en, this message translates to:
  /// **'The engine returned incompatible connection parameters'**
  String get mf68d71e67c;

  /// Движок вернул совместимость другого умения
  ///
  /// In en, this message translates to:
  /// **'The engine checked compatibility for a different skill'**
  String get mb2b47556c2;

  /// Движок вернул сравнение другой ревизии
  ///
  /// In en, this message translates to:
  /// **'The engine returned a comparison for a different revision'**
  String get m0e86b10f11;

  /// Движок завершился. {p0}
  ///
  /// In en, this message translates to:
  /// **'The engine has stopped. {p0}'**
  String m1e48341f0d(String p0);

  /// Движок не вернул изменённые узлы
  ///
  /// In en, this message translates to:
  /// **'The engine did not return the changed nodes'**
  String get mb6dc5488ee;

  /// Движок не вернул метаданные библиотеки
  ///
  /// In en, this message translates to:
  /// **'The engine did not return the library metadata'**
  String get m1923e7c23c;

  /// Движок не предоставляет отчёт общей сессии
  ///
  /// In en, this message translates to:
  /// **'This engine does not provide a shared session report'**
  String get md544c22a4f;

  /// Движок не предоставляет создание сборок общей сессии
  ///
  /// In en, this message translates to:
  /// **'This engine cannot create builds in the shared session'**
  String get ma19696672d;

  /// Движок не сообщил параметры подключения
  ///
  /// In en, this message translates to:
  /// **'The engine did not report connection parameters'**
  String get m61f92fb847;

  /// Движок недоступен
  ///
  /// In en, this message translates to:
  /// **'Engine unavailable'**
  String get md3339c001c;

  /// Движок обновлён. Перезапустите PoB II.
  ///
  /// In en, this message translates to:
  /// **'Engine updated. Restart PoB II.'**
  String get ma7cb5ed831;

  /// Действие или его параметры недоступны.
  ///
  /// In en, this message translates to:
  /// **'The action or its parameters are not available.'**
  String get md27019b2d6;

  /// Действие недоступно
  ///
  /// In en, this message translates to:
  /// **'Action not available'**
  String get me3c3ea3a85;

  /// Действий в секунду
  ///
  /// In en, this message translates to:
  /// **'Actions per second'**
  String get m062c95654b;

  /// Дерево
  ///
  /// In en, this message translates to:
  /// **'Tree'**
  String get me1daa9e250;

  /// Дерево недоступно
  ///
  /// In en, this message translates to:
  /// **'Tree unavailable'**
  String get m4c84b5ae39;

  /// Дерево недоступно: {p0}
  ///
  /// In en, this message translates to:
  /// **'Tree unavailable: {p0}'**
  String m0e1306f92c(String p0);

  /// Дерево пассивов
  ///
  /// In en, this message translates to:
  /// **'Passive tree'**
  String get mb7363b6692;

  /// Дерево пока недоступно
  ///
  /// In en, this message translates to:
  /// **'Tree not yet available'**
  String get m57d9f5cb7c;

  /// Диагностика PoB2Engine
  ///
  /// In en, this message translates to:
  /// **'PoB2Engine diagnostics'**
  String get mc9da1721e6;

  /// Диагностика скопирована
  ///
  /// In en, this message translates to:
  /// **'Diagnostics copied'**
  String get m748d0b0dbd;

  /// Диалог MCP не открыт; другие диалоги требуют завершения ввода.
  ///
  /// In en, this message translates to:
  /// **'Dialogue MCP is not open; other dialogs require you to complete your input.'**
  String get mff23476c58;

  /// Для выбора атрибута обновите движок.
  ///
  /// In en, this message translates to:
  /// **'Update the engine to select an attribute.'**
  String get m7152adf5d3;

  /// Для выбора предмета из сборки обновите движок.
  ///
  /// In en, this message translates to:
  /// **'Update the engine to select an item from the build.'**
  String get m0b5173c45c;

  /// Для готового дерева PoB обновите MCP до 0.7.0.
  ///
  /// In en, this message translates to:
  /// **'For a finished PoB tree, update MCP to 0.7.0.'**
  String get m7c2e51e000;

  /// Для дерева нужен MCP 0.5.0. Обновите компонент MCP.
  ///
  /// In en, this message translates to:
  /// **'Tree needs MCP 0.5.0. Update component MCP.'**
  String get mdb491b2fb7;

  /// Для загрузки компонентов нужен интернет. После установки расчёты работают без сети.
  ///
  /// In en, this message translates to:
  /// **'Internet access is required to download components. Calculations work offline after installation.'**
  String get m75ec9f43e9;

  /// Для оригинальных иконок обновите MCP до 0.6.0.
  ///
  /// In en, this message translates to:
  /// **'For original icons, update MCP to 0.6.0.'**
  String get m130a0abbfa;

  /// Для поиска по характеристике обновите MCP до 0.9.0 в разделе «Компоненты».
  ///
  /// In en, this message translates to:
  /// **'To search by characteristic, update MCP to 0.9.0 in the Components section.'**
  String get m6f9519e788;

  /// Для правки гнёзд самоцветов обновите движок.
  ///
  /// In en, this message translates to:
  /// **'Update the engine to edit jewel sockets.'**
  String get mbeaac9e727;

  /// Для следующих этапов покупки не нужны
  ///
  /// In en, this message translates to:
  /// **'No purchases needed for upcoming stages'**
  String get m9a923fd47c;

  /// Для смены класса обновите движок.
  ///
  /// In en, this message translates to:
  /// **'Update the engine to change class.'**
  String get mf7dd91f91b;

  /// Для сравнения подготовьте PoB и MCP
  ///
  /// In en, this message translates to:
  /// **'Set up PoB and MCP to compare builds'**
  String get m10db96c5ff;

  /// Для частей, которых нет в этапе, используются данные текущей сборки.
  ///
  /// In en, this message translates to:
  /// **'Missing milestone parts use data from the current build.'**
  String get m34279a696f;

  /// Для этого умения нельзя добавить поддержки
  ///
  /// In en, this message translates to:
  /// **'This skill cannot be supported'**
  String get m659973f49f;

  /// Для этой платформы нет пакета обновления
  ///
  /// In en, this message translates to:
  /// **'No update package is available for this platform'**
  String get ma2ab6a340a;

  /// Для этой платформы пока нет установщика
  ///
  /// In en, this message translates to:
  /// **'There is no installer for this platform yet'**
  String get mc0259d55bc;

  /// Для этой ревизии расчёта ещё нет
  ///
  /// In en, this message translates to:
  /// **'No calculation for this revision yet'**
  String get m4b77800e7b;

  /// До добавления
  ///
  /// In en, this message translates to:
  /// **'Before adding'**
  String get mcd80d82ab1;

  /// До узла
  ///
  /// In en, this message translates to:
  /// **'To node'**
  String get m08afe540b9;

  /// До узла: {p0} очков
  ///
  /// In en, this message translates to:
  /// **'{p0} points to node'**
  String m8997ad5a89(String p0);

  /// Добавить
  ///
  /// In en, this message translates to:
  /// **'Add'**
  String get m71038c53bb;

  /// Добавить и рассчитать
  ///
  /// In en, this message translates to:
  /// **'Add and calculate'**
  String get ma11b26e5e9;

  /// Добавить ключевой узел
  ///
  /// In en, this message translates to:
  /// **'Add a key node'**
  String get me598ae02b1;

  /// Добавить поддержку
  ///
  /// In en, this message translates to:
  /// **'Add support'**
  String get maf42afbd5f;

  /// Добавить предмет
  ///
  /// In en, this message translates to:
  /// **'Add item'**
  String get m9cef26392f;

  /// Добавьте группу камней, чтобы получить расчёт умения.
  ///
  /// In en, this message translates to:
  /// **'Add a gem group to calculate a skill.'**
  String get mbc10505bdf;

  /// Добавятся
  ///
  /// In en, this message translates to:
  /// **'Added'**
  String get mea8da7a1c0;

  /// Дождитесь восстановления отчёта общей сессии.
  ///
  /// In en, this message translates to:
  /// **'Wait for the shared session report to be restored.'**
  String get m54458b90ef;

  /// Дождитесь завершения текущей операции
  ///
  /// In en, this message translates to:
  /// **'Wait for the current operation to complete'**
  String get mab04eae138;

  /// Дождитесь окончания жеста MCP.
  ///
  /// In en, this message translates to:
  /// **'Wait for the MCP gesture to finish.'**
  String get m84ed76be84;

  /// Дополнительные ячейки
  ///
  /// In en, this message translates to:
  /// **'Additional slots'**
  String get mf0216281b8;

  /// Достичь уровня {p0}
  ///
  /// In en, this message translates to:
  /// **'Reach level {p0}'**
  String m9719fefc91(String p0);

  /// Доступ к редактору PoB II отключён.
  ///
  /// In en, this message translates to:
  /// **'Access to the PoB II editor has been disabled.'**
  String get m549a4c810c;

  /// Доступна версия {p0}
  ///
  /// In en, this message translates to:
  /// **'Version {p0} available'**
  String m10b5bc7e91(String p0);

  /// Доступно для очистки: {p0} байт
  ///
  /// In en, this message translates to:
  /// **'Available for cleaning: {p0} bytes'**
  String m5477f7cae5(String p0);

  /// Доступно обновление
  ///
  /// In en, this message translates to:
  /// **'Update available'**
  String get m0983ea89cf;

  /// Дух
  ///
  /// In en, this message translates to:
  /// **'Spirit'**
  String get m41a4fa8b6a;

  /// Если PoB попросит сохранить сборку, ответьте в его окне.
  ///
  /// In en, this message translates to:
  /// **'If PoB asks you to save the build, respond in its window.'**
  String get m974eae850c;

  /// Есть обновление
  ///
  /// In en, this message translates to:
  /// **'There is an update'**
  String get mcefa1c56a5;

  /// Ещё
  ///
  /// In en, this message translates to:
  /// **'More'**
  String get m2071fb9905;

  /// Жизнь
  ///
  /// In en, this message translates to:
  /// **'Life'**
  String get m399abce26a;

  /// Жизнь: {p0}
  ///
  /// In en, this message translates to:
  /// **'Life: {p0}'**
  String m2e046fa26a(String p0);

  /// Журнал и подробности
  ///
  /// In en, this message translates to:
  /// **'Log and details'**
  String get mf9a38201c0;

  /// Завершение приложения недоступно.
  ///
  /// In en, this message translates to:
  /// **'Application termination is not available.'**
  String get mf1cb1d0eae;

  /// Завершите редактирование перед закрытием приложения
  ///
  /// In en, this message translates to:
  /// **'Complete editing before closing the application'**
  String get m0f98334ad1;

  /// Завершите текущую операцию или закройте диалог PoB II.
  ///
  /// In en, this message translates to:
  /// **'Complete the current operation or close the PoB II dialog.'**
  String get me1d20330c5;

  /// Загружать обновления автоматически
  ///
  /// In en, this message translates to:
  /// **'Download updates automatically'**
  String get m230ebdecca;

  /// Загрузка Path of Building
  ///
  /// In en, this message translates to:
  /// **'Downloading Path of Building'**
  String get m4f87fe4ac6;

  /// Загрузка PoB MCP
  ///
  /// In en, this message translates to:
  /// **'Downloading PoB MCP'**
  String get ma3d462aeec;

  /// Загрузка не завершена: {p0}
  ///
  /// In en, this message translates to:
  /// **'Loading incomplete: {p0}'**
  String m912da5cc75(String p0);

  /// Загрузка: HTTP {p0}
  ///
  /// In en, this message translates to:
  /// **'Loading: HTTP {p0}'**
  String m7ac5d410c5(String p0);

  /// Заданные
  ///
  /// In en, this message translates to:
  /// **'Configured'**
  String get m09fef6d0df;

  /// Задачи этапа
  ///
  /// In en, this message translates to:
  /// **'Milestone tasks'**
  String get m3ac5ed5a45;

  /// Закрепить показатели
  ///
  /// In en, this message translates to:
  /// **'Pin stats'**
  String get m540fb030a9;

  /// Закройте другие экземпляры PoB II и повторите очистку.
  ///
  /// In en, this message translates to:
  /// **'Close other PoB II instances and repeat the cleanup.'**
  String get m37326b558a;

  /// Закрыть
  ///
  /// In en, this message translates to:
  /// **'Close'**
  String get ma7a4033657;

  /// Заменить открытую сборку снимком сессии
  ///
  /// In en, this message translates to:
  /// **'Replace the open build with the session snapshot'**
  String get m6ea0e6ef03;

  /// Заменить предмет
  ///
  /// In en, this message translates to:
  /// **'Replace item'**
  String get mbfc7b67eb5;

  /// Заметка к этапу
  ///
  /// In en, this message translates to:
  /// **'Milestone note'**
  String get md4bac1da57;

  /// Заметки изменились. Откройте их заново.
  ///
  /// In en, this message translates to:
  /// **'The notes have changed. Open them again.'**
  String get me00429e1a8;

  /// Заметки к сборке
  ///
  /// In en, this message translates to:
  /// **'Build notes'**
  String get mdc4baf32ac;

  /// Заметки сохраняются автоматически
  ///
  /// In en, this message translates to:
  /// **'Notes are saved automatically'**
  String get mbdb05f34ee;

  /// Запускаем диагностику…
  ///
  /// In en, this message translates to:
  /// **'Running diagnostics…'**
  String get m5f5979b1b0;

  /// Запустить doctor
  ///
  /// In en, this message translates to:
  /// **'Run doctor'**
  String get m44d5f03bb0;

  /// Запустить подготовку
  ///
  /// In en, this message translates to:
  /// **'Start setup'**
  String get ma2d2d73bb5;

  /// Зачарования
  ///
  /// In en, this message translates to:
  /// **'Enchantments'**
  String get m1107806954;

  /// Защита
  ///
  /// In en, this message translates to:
  /// **'Protection'**
  String get m792acb40e4;

  /// Здесь будут ваши сборки
  ///
  /// In en, this message translates to:
  /// **'Your builds will go here'**
  String get mfac4030099;

  /// Здоровье
  ///
  /// In en, this message translates to:
  /// **'Life'**
  String get m0cc21de8b8;

  /// Зелёный
  ///
  /// In en, this message translates to:
  /// **'Green'**
  String get ma4bb19e143;

  /// Значение
  ///
  /// In en, this message translates to:
  /// **'Value'**
  String get mf869293c62;

  /// Значение из текущего отчёта Lua PoB.
  ///
  /// In en, this message translates to:
  /// **'Value from the current Lua PoB report.'**
  String get mf6a527732e;

  /// Золотой
  ///
  /// In en, this message translates to:
  /// **'Gold'**
  String get mb039d623c2;

  /// Игровые переводы загружаются…
  ///
  /// In en, this message translates to:
  /// **'Loading game translations…'**
  String get ma9f9d23dcb;

  /// Идеи, к которым хочется вернуться
  ///
  /// In en, this message translates to:
  /// **'Ideas that you want to return to'**
  String get m5cb66ce618;

  /// Идентификатор сессии
  ///
  /// In en, this message translates to:
  /// **'Session ID'**
  String get mc88f7b9ebc;

  /// Избежание атак вблизи
  ///
  /// In en, this message translates to:
  /// **'Melee avoid chance'**
  String get ma48353b7b1;

  /// Избежание снарядов
  ///
  /// In en, this message translates to:
  /// **'Projectile avoid chance'**
  String get m8a055d1e48;

  /// Избежание чар
  ///
  /// In en, this message translates to:
  /// **'Spell avoid chance'**
  String get mdcd4c2c384;

  /// Изменения умений
  ///
  /// In en, this message translates to:
  /// **'Skill changes'**
  String get m7b447f3126;

  /// Изменения экипировки
  ///
  /// In en, this message translates to:
  /// **'Equipment changes'**
  String get m3c043ffe87;

  /// Изменить уровень
  ///
  /// In en, this message translates to:
  /// **'Change level'**
  String get m3e6dfc9e9d;

  /// Изменить этап
  ///
  /// In en, this message translates to:
  /// **'Edit milestone'**
  String get med931b5f06;

  /// Изображение камня не найдено
  ///
  /// In en, this message translates to:
  /// **'Gem image not found'**
  String get md5a9ca934e;

  /// Изображение камня недоступно
  ///
  /// In en, this message translates to:
  /// **'Gem image unavailable'**
  String get m1ccb8777b8;

  /// Иконка
  ///
  /// In en, this message translates to:
  /// **'Icon'**
  String get ma3bb99f458;

  /// Импорт персонажа из PoB
  ///
  /// In en, this message translates to:
  /// **'Importing a character from PoB'**
  String get medafd2f9d8;

  /// Импортированная сборка
  ///
  /// In en, this message translates to:
  /// **'Imported build'**
  String get m2c72186c20;

  /// Импортировать
  ///
  /// In en, this message translates to:
  /// **'Import'**
  String get m848ed36881;

  /// Импортировать из PoB
  ///
  /// In en, this message translates to:
  /// **'Import from PoB'**
  String get mdb8bc611c3;

  /// Импортировать открытую сборку
  ///
  /// In en, this message translates to:
  /// **'Import the open build'**
  String get m71d80e4773;

  /// Импортировать персонажа
  ///
  /// In en, this message translates to:
  /// **'Import character'**
  String get mcaa43cf432;

  /// Импортировать по ссылке
  ///
  /// In en, this message translates to:
  /// **'Import via link'**
  String get m4376254217;

  /// Имя или ID пассива
  ///
  /// In en, this message translates to:
  /// **'Passive name or ID'**
  String get md9d1b9437e;

  /// Имя общей сессии будет сохранено в открытой сборке. При смене сборки привязка отключится.
  ///
  /// In en, this message translates to:
  /// **'The shared session name will be saved in the open assembly. When you change the assembly, the binding will be disabled.'**
  String get me95acf38f2;

  /// Интеллект
  ///
  /// In en, this message translates to:
  /// **'Intelligence'**
  String get ma8f8e11f0c;

  /// Интерфейс не подключён.
  ///
  /// In en, this message translates to:
  /// **'The interface is not connected.'**
  String get mc9c8c4828a;

  /// Искать на рынке
  ///
  /// In en, this message translates to:
  /// **'Search the market'**
  String get mb1f4f27181;

  /// Используется локальная копия данных PoB
  ///
  /// In en, this message translates to:
  /// **'Using a local copy of the PoB data'**
  String get m86da26d649;

  /// Источник
  ///
  /// In en, this message translates to:
  /// **'Source'**
  String get m56e46960c1;

  /// Исходный DPS: {p0}
  ///
  /// In en, this message translates to:
  /// **'Baseline DPS: {p0}'**
  String md979a7de14(String p0);

  /// Исходный Lua-движок и игровые данные
  ///
  /// In en, this message translates to:
  /// **'Source Lua engine and game data'**
  String get m26c6ade68e;

  /// Исходный отчёт
  ///
  /// In en, this message translates to:
  /// **'Original report'**
  String get m95cbeda583;

  /// К выбранному узлу нет пути.
  ///
  /// In en, this message translates to:
  /// **'There is no path to the selected node.'**
  String get mc99eefdd60;

  /// Камень включён
  ///
  /// In en, this message translates to:
  /// **'Gem enabled'**
  String get mfc105fdc07;

  /// Камень поддержки
  ///
  /// In en, this message translates to:
  /// **'Support gem'**
  String get m49bbce4771;

  /// Камни не найдены
  ///
  /// In en, this message translates to:
  /// **'No gems found'**
  String get m05b721e615;

  /// Камни поддержки
  ///
  /// In en, this message translates to:
  /// **'Support gems'**
  String get m566d4d32d7;

  /// Канал окна PoB II: {p0}
  ///
  /// In en, this message translates to:
  /// **'PoB II window connection: {p0}'**
  String m8bfc4312d8(String p0);

  /// Каталог
  ///
  /// In en, this message translates to:
  /// **'Catalog'**
  String get md0ef3540b0;

  /// Каталог PoB относится к другой версии дерева
  ///
  /// In en, this message translates to:
  /// **'The PoB catalog uses a different tree version'**
  String get mbda80aa454;

  /// Качество
  ///
  /// In en, this message translates to:
  /// **'Quality'**
  String get m43c6960012;

  /// Качество, %
  ///
  /// In en, this message translates to:
  /// **'Quality, %'**
  String get m74189f93c7;

  /// Класс
  ///
  /// In en, this message translates to:
  /// **'Class'**
  String get m1711aecef4;

  /// Код PoB
  ///
  /// In en, this message translates to:
  /// **'PoB code'**
  String get m7d2ca2f8c3;

  /// Код PoB скопирован
  ///
  /// In en, this message translates to:
  /// **'PoB code copied'**
  String get m11e0efa7e0;

  /// Код PoB слишком велик.
  ///
  /// In en, this message translates to:
  /// **'The PoB code is too large.'**
  String get m1f33608c34;

  /// Кольцо I
  ///
  /// In en, this message translates to:
  /// **'Ring I'**
  String get m209e516133;

  /// Кольцо II
  ///
  /// In en, this message translates to:
  /// **'Ring II'**
  String get m20555cd71a;

  /// Кольцо III
  ///
  /// In en, this message translates to:
  /// **'Ring III'**
  String get m9ca9ef70fe;

  /// Команда MCP завершилась ошибкой.
  ///
  /// In en, this message translates to:
  /// **'The MCP command failed.'**
  String get m2120553b29;

  /// Команда недоступна в редакторе PoB II.
  ///
  /// In en, this message translates to:
  /// **'The command is not available in the PoB II editor.'**
  String get m4d1b5babac;

  /// Комплектный движок обновляется вместе с PoB II
  ///
  /// In en, this message translates to:
  /// **'The bundled engine updates with PoB II'**
  String get m0e73d7c8d1;

  /// Компоненты установлены. Можно подключить Lua.
  ///
  /// In en, this message translates to:
  /// **'Components are installed. You can connect Lua.'**
  String get m9c01f77f07;

  /// Контрольная сумма перевода не совпала
  ///
  /// In en, this message translates to:
  /// **'Translation checksum mismatch'**
  String get mcf9fbc3f41;

  /// Красный
  ///
  /// In en, this message translates to:
  /// **'Red'**
  String get m21b4d916f3;

  /// Крит. шанс
  ///
  /// In en, this message translates to:
  /// **'Crit. chance'**
  String get m6916d088f3;

  /// Левая рука
  ///
  /// In en, this message translates to:
  /// **'Off hand'**
  String get m7bf311d808;

  /// Левая рука II
  ///
  /// In en, this message translates to:
  /// **'Off hand II'**
  String get m7825825def;

  /// Лига
  ///
  /// In en, this message translates to:
  /// **'League'**
  String get m1190db95a3;

  /// Ловкость
  ///
  /// In en, this message translates to:
  /// **'Dexterity'**
  String get m609fc60c74;

  /// Локальная проверка пройдена
  ///
  /// In en, this message translates to:
  /// **'Local diagnostics passed'**
  String get m78692a3041;

  /// Локальная связь интерфейса с расчётами
  ///
  /// In en, this message translates to:
  /// **'Local interface connection with calculations'**
  String get m5da5bd2f47;

  /// Локальный мост PoB
  ///
  /// In en, this message translates to:
  /// **'Local PoB bridge'**
  String get mba18ba5922;

  /// Локальный мост нужен для связи PoB II с окном оригинального Path of Building. Через него PoB2Engine может забрать открытую там сборку, импортировать персонажа или узнать папку сборок из настроек оригинального PoB.
  ///
  /// In en, this message translates to:
  /// **'The local bridge connects PoB II to the original Path of Building window. PoB2Engine can use it to import the build open there, import a character, or read the builds folder from the original PoB settings.'**
  String get m3a1df08aa5;

  /// Любая база
  ///
  /// In en, this message translates to:
  /// **'Any base'**
  String get mab7d96eb1a;

  /// Максимальный выдерживаемый удар
  ///
  /// In en, this message translates to:
  /// **'Eff. Maximum Hit Taken'**
  String get m187dafbec4;

  /// Максимум
  ///
  /// In en, this message translates to:
  /// **'Maximum'**
  String get mf33c9a814c;

  /// Максимум поддержек:
  ///
  /// In en, this message translates to:
  /// **'Support gem limit:'**
  String get m0a4d6986a6;

  /// Мана
  ///
  /// In en, this message translates to:
  /// **'Mana'**
  String get mc73618fdf4;

  /// Мастерская
  ///
  /// In en, this message translates to:
  /// **'Workshop'**
  String get m6c50317db8;

  /// Масштаб 100%
  ///
  /// In en, this message translates to:
  /// **'Scale 100%'**
  String get m7e5029786d;

  /// Масштаб должен быть от 0.75 до 2.
  ///
  /// In en, this message translates to:
  /// **'The scale should be from 0.75 to 2.'**
  String get m54f3e0a058;

  /// Масштаб интерфейса
  ///
  /// In en, this message translates to:
  /// **'Interface scale'**
  String get mbe517dba6c;

  /// Меч
  ///
  /// In en, this message translates to:
  /// **'Sword'**
  String get mbf2ab0ec3e;

  /// Мини-карта дерева пассивных умений
  ///
  /// In en, this message translates to:
  /// **'Passive skill tree minimap'**
  String get m5248490c63;

  /// Минимум
  ///
  /// In en, this message translates to:
  /// **'Minimum'**
  String get m10808f1297;

  /// Множитель критического удара
  ///
  /// In en, this message translates to:
  /// **'Crit Multiplier'**
  String get m22e1e2c7ad;

  /// Модификаторы противника
  ///
  /// In en, this message translates to:
  /// **'Enemy modifiers'**
  String get m508e2fb5f5;

  /// Мои сборки
  ///
  /// In en, this message translates to:
  /// **'My builds'**
  String get m13e9f80144;

  /// Молния
  ///
  /// In en, this message translates to:
  /// **'Lightning'**
  String get m16d1252699;

  /// Мост установлен. Перезапустите PoB для проверки связи.
  ///
  /// In en, this message translates to:
  /// **'Bridge installed. Restart PoB to check the connection.'**
  String get mf8c37fc77b;

  /// НЕДАВНИЕ
  ///
  /// In en, this message translates to:
  /// **'RECENT'**
  String get m204751ca09;

  /// На очко
  ///
  /// In en, this message translates to:
  /// **'Per point'**
  String get me113ee319c;

  /// На очко: {p0}
  ///
  /// In en, this message translates to:
  /// **'Per point: {p0}'**
  String m1d32e63718(String p0);

  /// На этом расстоянии подходящих узлов нет.
  ///
  /// In en, this message translates to:
  /// **'There are no suitable nodes at this distance.'**
  String get mb862bf4e42;

  /// Набор дерева
  ///
  /// In en, this message translates to:
  /// **'Passive tree set'**
  String get me55cf2491b;

  /// Набор оружия
  ///
  /// In en, this message translates to:
  /// **'Weapon set'**
  String get mf71a076c69;

  /// Нагрудник
  ///
  /// In en, this message translates to:
  /// **'Body Armour'**
  String get mff86959fa1;

  /// Нажмите сочетание с Ctrl, Alt или Cmd. Esc — отмена.
  ///
  /// In en, this message translates to:
  /// **'Press the combination with Ctrl, Alt or Cmd. Esc - cancel.'**
  String get m38509ab991;

  /// Название
  ///
  /// In en, this message translates to:
  /// **'Title'**
  String get m0918b4ba92;

  /// Название группы
  ///
  /// In en, this message translates to:
  /// **'Group name'**
  String get md45e66ab55;

  /// Название или ID
  ///
  /// In en, this message translates to:
  /// **'Name or ID'**
  String get m8edeba72b2;

  /// Название сборки
  ///
  /// In en, this message translates to:
  /// **'Build name'**
  String get m51233393a5;

  /// Название этапа
  ///
  /// In en, this message translates to:
  /// **'Milestone name'**
  String get m378e9ed8fc;

  /// Название: «{p0}» → «{p1}»
  ///
  /// In en, this message translates to:
  /// **'Title: \"{p0}\" → \"{p1}\"'**
  String mfe4c378fa6(String p0, String p1);

  /// Найдено несколько папок PoB. Выберите нужную вручную.
  ///
  /// In en, this message translates to:
  /// **'Several PoB folders were found. Choose the one you use.'**
  String get m0bf71e1c90;

  /// Найдено узлов: {p0}
  ///
  /// In en, this message translates to:
  /// **'Nodes found: {p0}'**
  String mbfd148a7e8(String p0);

  /// Найти
  ///
  /// In en, this message translates to:
  /// **'Find'**
  String get mbe6156b8e4;

  /// Найти камень
  ///
  /// In en, this message translates to:
  /// **'Search gems'**
  String get m7d4ff2d217;

  /// Найти папку PoB
  ///
  /// In en, this message translates to:
  /// **'Find PoB folder'**
  String get m85b24dddaa;

  /// Найти поддержку
  ///
  /// In en, this message translates to:
  /// **'Search supports'**
  String get m9d38ea8f9e;

  /// Найти сборку
  ///
  /// In en, this message translates to:
  /// **'Find build'**
  String get m302605cf87;

  /// Найти узел
  ///
  /// In en, this message translates to:
  /// **'Find node'**
  String get mf211301b5e;

  /// Найти узлы по характеристике
  ///
  /// In en, this message translates to:
  /// **'Find nodes by characteristic'**
  String get m60ea60b326;

  /// Найти условие
  ///
  /// In en, this message translates to:
  /// **'Find condition'**
  String get mb37bd07a8a;

  /// Настроить мост PoB
  ///
  /// In en, this message translates to:
  /// **'Set up PoB bridge'**
  String get m9a92ce1cef;

  /// Настройки
  ///
  /// In en, this message translates to:
  /// **'Settings'**
  String get m985b5e0f2c;

  /// Не выбраны
  ///
  /// In en, this message translates to:
  /// **'Not selected'**
  String get m28997f7565;

  /// Не назначено
  ///
  /// In en, this message translates to:
  /// **'Not assigned'**
  String get mf3120930ea;

  /// Не найден LOCALAPPDATA
  ///
  /// In en, this message translates to:
  /// **'LOCALAPPDATA not found'**
  String get m09823db229;

  /// Не найден домашний каталог
  ///
  /// In en, this message translates to:
  /// **'Home directory not found'**
  String get m0dbf2115c1;

  /// Не распознано Lua
  ///
  /// In en, this message translates to:
  /// **'Not recognized by Lua'**
  String get m3427d6812f;

  /// Не удалось включить правки через pob2mcp. Проверьте установку PoB2Engine.
  ///
  /// In en, this message translates to:
  /// **'Could not enable editing via pob2mcp. Check the PoB2Engine installation.'**
  String get ma4994eb416;

  /// Не удалось восстановить состояние после ошибки: {p0}
  ///
  /// In en, this message translates to:
  /// **'Failed to restore state after error: {p0}'**
  String mcf4205d2e9(String p0);

  /// Не удалось завершить приложение: {p0}
  ///
  /// In en, this message translates to:
  /// **'Failed to terminate application: {p0}'**
  String mca0792f167(String p0);

  /// Не удалось загрузить перевод: {p0}
  ///
  /// In en, this message translates to:
  /// **'Failed to load translation: {p0}'**
  String m4b1c83eb15(String p0);

  /// Не удалось загрузить сборку с {p0}.
  ///
  /// In en, this message translates to:
  /// **'Could not download the build from {p0}.'**
  String m2a6db48354(String p0);

  /// Не удалось закрыть сессию Lua: {p0}
  ///
  /// In en, this message translates to:
  /// **'Could not close the Lua session: {p0}'**
  String m8f6df28a92(String p0);

  /// Не удалось защитить каталог подключения MCP
  ///
  /// In en, this message translates to:
  /// **'Failed to protect connection directory MCP'**
  String get m6dc7d664a3;

  /// Не удалось отключить прежний редактор MCP: {p0}
  ///
  /// In en, this message translates to:
  /// **'Could not disable the previous MCP editor: {p0}'**
  String m8644bfa547(String p0);

  /// Не удалось открыть браузер. Откройте ссылку вручную.
  ///
  /// In en, this message translates to:
  /// **'Could not open the browser. Open the link manually.'**
  String get m8f403e0fea;

  /// Не удалось открыть браузер: {p0}
  ///
  /// In en, this message translates to:
  /// **'Failed to open browser: {p0}'**
  String m725605a944(String p0);

  /// Не удалось открыть или сохранить заметки.
  /// {p0}
  ///
  /// In en, this message translates to:
  /// **'Failed to open or save notes.\n{p0}'**
  String m189f5a7238(String p0);

  /// Не удалось открыть план прокачки
  ///
  /// In en, this message translates to:
  /// **'Could not open the leveling plan'**
  String get m58ddf479f1;

  /// Не удалось открыть последнюю сборку, проверяем копию восстановления: {p0}
  ///
  /// In en, this message translates to:
  /// **'Could not open the latest build, check the recovery copy: {p0}'**
  String mfc401e8783(String p0);

  /// Не удалось открыть страницу выпусков: {p0}
  ///
  /// In en, this message translates to:
  /// **'Failed to open releases page: {p0}'**
  String mce8b7ad723(String p0);

  /// Не удалось показать подсветку: {p0}
  ///
  /// In en, this message translates to:
  /// **'Failed to show highlight: {p0}'**
  String m0d58180884(String p0);

  /// Не удалось показать тепловую карту: {p0}
  ///
  /// In en, this message translates to:
  /// **'Failed to show heatmap: {p0}'**
  String ma9bd749aa5(String p0);

  /// Не удалось получить SHA256SUMS
  ///
  /// In en, this message translates to:
  /// **'Failed to get SHA256SUMS'**
  String get mcb5613d7e6;

  /// Не удалось получить ответ сервера
  ///
  /// In en, this message translates to:
  /// **'Failed to get server response'**
  String get m57c6abe340;

  /// Не удалось получить папку через мост PoB: {p0}
  ///
  /// In en, this message translates to:
  /// **'Could not get the folder through the PoB bridge: {p0}'**
  String m4a86054c42(String p0);

  /// Не удалось получить подсказку: {p0}
  ///
  /// In en, this message translates to:
  /// **'Failed to get hint: {p0}'**
  String mcd252d5275(String p0);

  /// Не удалось применить предмет
  ///
  /// In en, this message translates to:
  /// **'Failed to apply item'**
  String get m57d96c50f4;

  /// Не удалось применить снимок: {p0}
  ///
  /// In en, this message translates to:
  /// **'Could not apply snapshot: {p0}'**
  String m7a15f7eafb(String p0);

  /// Не удалось проверить версию
  ///
  /// In en, this message translates to:
  /// **'Could not check the version'**
  String get md005a7dc93;

  /// Не удалось проверить обновления: {p0}
  ///
  /// In en, this message translates to:
  /// **'Failed to check for updates: {p0}'**
  String m4d1a8400d5(String p0);

  /// Не удалось проверить папку сборок.
  ///
  /// In en, this message translates to:
  /// **'Could not check the builds folder.'**
  String get mbceeadc946;

  /// Не удалось проверить профиль.
  ///
  /// In en, this message translates to:
  /// **'Failed to verify profile.'**
  String get m33ea6a4505;

  /// Не удалось прочитать буфер обмена.
  ///
  /// In en, this message translates to:
  /// **'Could not read the clipboard.'**
  String get m7cde69fd21;

  /// Не удалось прочитать изображения: {p0}
  ///
  /// In en, this message translates to:
  /// **'Failed to read images: {p0}'**
  String mfdddf71553(String p0);

  /// Не удалось прочитать каталог: {p0}
  ///
  /// In en, this message translates to:
  /// **'Failed to read directory: {p0}'**
  String mdace2a4a3b(String p0);

  /// Не удалось прочитать узел: {p0}
  ///
  /// In en, this message translates to:
  /// **'Failed to read node: {p0}'**
  String mbefc941808(String p0);

  /// Не удалось скопировать диагностику
  ///
  /// In en, this message translates to:
  /// **'Could not copy diagnostics'**
  String get m5b0627d21c;

  /// Не удалось сохранить группу
  ///
  /// In en, this message translates to:
  /// **'Failed to save group'**
  String get m409f34eb59;

  /// Не удалось сохранить масштаб.
  ///
  /// In en, this message translates to:
  /// **'Failed to save scale.'**
  String get mef9d01550d;

  /// Не удалось сохранить настройки прокси
  ///
  /// In en, this message translates to:
  /// **'Could not save proxy settings'**
  String get m3b051f718e;

  /// Не удалось сохранить план прокачки
  ///
  /// In en, this message translates to:
  /// **'Could not save the leveling plan'**
  String get mdc2f51b827;

  /// Не удалось сохранить тему.
  ///
  /// In en, this message translates to:
  /// **'Could not save the theme.'**
  String get m92233abcc1;

  /// Не удалось сохранить черновик XML: {p0}
  ///
  /// In en, this message translates to:
  /// **'Failed to save draft XML: {p0}'**
  String m62f5b562c1(String p0);

  /// Не удалось сравнить этап
  ///
  /// In en, this message translates to:
  /// **'Could not compare the stage'**
  String get m8c3d5eab29;

  /// Не удалось удалить умение
  ///
  /// In en, this message translates to:
  /// **'Failed to remove skill'**
  String get m0dc255f974;

  /// Небезопасный адрес обновления
  ///
  /// In en, this message translates to:
  /// **'Insecure update address'**
  String get m45c78389e9;

  /// Неверная запись каталога Lua
  ///
  /// In en, this message translates to:
  /// **'Invalid directory entry Lua'**
  String get m7a4c30c971;

  /// Неверный диапазон продолжения загрузки
  ///
  /// In en, this message translates to:
  /// **'Invalid download resume range'**
  String get m4412eb3d42;

  /// Неверный источник файла выпуска
  ///
  /// In en, this message translates to:
  /// **'Invalid release file source'**
  String get m5426ce4a91;

  /// Неизвестная версия настроек
  ///
  /// In en, this message translates to:
  /// **'Unknown settings version'**
  String get m34f418bb26;

  /// Неизвестная команда.
  ///
  /// In en, this message translates to:
  /// **'Unknown command.'**
  String get m596dfa75c4;

  /// Неизвестное действие интерфейса.
  ///
  /// In en, this message translates to:
  /// **'Unknown interface action.'**
  String get md86c6427dc;

  /// Неизвестное действие приложения.
  ///
  /// In en, this message translates to:
  /// **'Unknown application action.'**
  String get m4b8f0df7bc;

  /// Неизвестный атрибут пассива: {p0}
  ///
  /// In en, this message translates to:
  /// **'Unknown passive attribute: {p0}'**
  String m51629e8867(String p0);

  /// Неизвестный режим сцены PoB: {p0}
  ///
  /// In en, this message translates to:
  /// **'Unknown PoB scene mode: {p0}'**
  String m88bb56b333(String p0);

  /// Неизвестный статус
  ///
  /// In en, this message translates to:
  /// **'Unknown status'**
  String get m520286c8d7;

  /// Неизвестный тип установки
  ///
  /// In en, this message translates to:
  /// **'Unknown installation type'**
  String get me6b70e080e;

  /// Неизвестный формат библиотеки сборок
  ///
  /// In en, this message translates to:
  /// **'Unknown build library format'**
  String get me90bfa5f82;

  /// Неизвестный язык.
  ///
  /// In en, this message translates to:
  /// **'Unknown language.'**
  String get m5f6fa3296b;

  /// Некорректная иконка Lua
  ///
  /// In en, this message translates to:
  /// **'Incorrect icon Lua'**
  String get mf3a3cbeee9;

  /// Некорректная команда редактора PoB II.
  ///
  /// In en, this message translates to:
  /// **'Incorrect editor command PoB II.'**
  String get me967307c68;

  /// Некорректная связь дерева Lua
  ///
  /// In en, this message translates to:
  /// **'Incorrect tree link Lua'**
  String get mf1703df170;

  /// Некорректная ссылка поиска
  ///
  /// In en, this message translates to:
  /// **'Incorrect search link'**
  String get m57e2535a94;

  /// Некорректная текстура готового дерева
  ///
  /// In en, this message translates to:
  /// **'Invalid passive tree texture'**
  String get m3f7db06826;

  /// Некорректное дерево сборки
  ///
  /// In en, this message translates to:
  /// **'Invalid build tree'**
  String get m81df0c01a4;

  /// Некорректные данные этапа
  ///
  /// In en, this message translates to:
  /// **'Invalid milestone data'**
  String get m07d242c77f;

  /// Некорректные координаты PoB
  ///
  /// In en, this message translates to:
  /// **'Incorrect PoB coordinates'**
  String get m571195d148;

  /// Некорректный адрес рабочей копии движка
  ///
  /// In en, this message translates to:
  /// **'Invalid engine workspace address'**
  String get md50501d05c;

  /// Некорректный идентификатор заметок
  ///
  /// In en, this message translates to:
  /// **'Incorrect note ID'**
  String get mec07f569e3;

  /// Некорректный идентификатор сборки
  ///
  /// In en, this message translates to:
  /// **'Invalid build ID'**
  String get mc652a6b3a8;

  /// Некорректный или обрезанный код PoB.
  ///
  /// In en, this message translates to:
  /// **'The PoB code is invalid or incomplete.'**
  String get me6f835a444;

  /// Некорректный ключ кеша дерева
  ///
  /// In en, this message translates to:
  /// **'Incorrect tree cache key'**
  String get m7021e46018;

  /// Некорректный план прокачки
  ///
  /// In en, this message translates to:
  /// **'Invalid leveling plan'**
  String get mac487ef90b;

  /// Некорректный путь к сборке PoB.
  ///
  /// In en, this message translates to:
  /// **'Invalid PoB build path.'**
  String get mbfa40c4fb1;

  /// Некорректный размер файла
  ///
  /// In en, this message translates to:
  /// **'Incorrect file size'**
  String get m6ddcbfade2;

  /// Некорректный узел дерева Lua
  ///
  /// In en, this message translates to:
  /// **'Invalid tree node Lua'**
  String get m2469d9f2a8;

  /// Необязательно
  ///
  /// In en, this message translates to:
  /// **'Optional'**
  String get mf6d959d4c7;

  /// Неподдерживаемый формат тега выпуска
  ///
  /// In en, this message translates to:
  /// **'Unsupported release tag format'**
  String get mab1d20e880;

  /// Неполная команда отрисовки PoB
  ///
  /// In en, this message translates to:
  /// **'Incomplete PoB render command'**
  String get m7b3c2887b7;

  /// Нет данных для очистки.
  ///
  /// In en, this message translates to:
  /// **'No data to clear.'**
  String get m41d413ec96;

  /// Нет дерева текущей сборки.
  ///
  /// In en, this message translates to:
  /// **'There is no current build tree.'**
  String get ma04e1706b3;

  /// Нет единственной контрольной суммы пакета
  ///
  /// In en, this message translates to:
  /// **'No single packet checksum'**
  String get ma76f928c09;

  /// Нет ответа Lua
  ///
  /// In en, this message translates to:
  /// **'No answer Lua'**
  String get mad247478cb;

  /// Нет перевода — показываем оригинал
  ///
  /// In en, this message translates to:
  /// **'Original text is shown when a translation is unavailable'**
  String get m323494c6da;

  /// Нет подтверждения правки от движка
  ///
  /// In en, this message translates to:
  /// **'The engine has not confirmed the change'**
  String get m039b9675a9;

  /// Нет предыдущей установки PoB
  ///
  /// In en, this message translates to:
  /// **'No previous PoB installation'**
  String get md6c5445cf8;

  /// Нет соединения с общей сессией
  ///
  /// In en, this message translates to:
  /// **'No connection to shared session'**
  String get m8a210e3e2e;

  /// Ниже
  ///
  /// In en, this message translates to:
  /// **'Move down'**
  String get m443c49da2a;

  /// Ничего не найдено
  ///
  /// In en, this message translates to:
  /// **'Nothing found'**
  String get m480fae1c4b;

  /// Новая группа
  ///
  /// In en, this message translates to:
  /// **'New group'**
  String get mc9fd9fc0e5;

  /// Новая группа умений
  ///
  /// In en, this message translates to:
  /// **'New skill group'**
  String get mbfea4c6fd4;

  /// Новая пара изменила класс открытой сборки
  ///
  /// In en, this message translates to:
  /// **'The new component pair changed the class of the open build'**
  String get maf3cd75c2f;

  /// Новая сборка
  ///
  /// In en, this message translates to:
  /// **'New build'**
  String get m282cf4ee16;

  /// Новое сочетание
  ///
  /// In en, this message translates to:
  /// **'New combination'**
  String get ma76e43569d;

  /// Нужен абсолютный путь.
  ///
  /// In en, this message translates to:
  /// **'An absolute path is needed.'**
  String get md90f3b7ecd;

  /// Нужна стабильная версия вида 0.2.0
  ///
  /// In en, this message translates to:
  /// **'We need a stable version like 0.2.0'**
  String get md72a4c2675;

  /// Нужна страница персонажа poe.ninja.
  ///
  /// In en, this message translates to:
  /// **'A poe.ninja character page is required.'**
  String get m92782507e5;

  /// Оберег I
  ///
  /// In en, this message translates to:
  /// **'Charm I'**
  String get m83e9fd7c8a;

  /// Оберег II
  ///
  /// In en, this message translates to:
  /// **'Charm II'**
  String get mbe485a0526;

  /// Оберег III
  ///
  /// In en, this message translates to:
  /// **'Charm III'**
  String get m4a1afe7893;

  /// Обнаружены проблемы
  ///
  /// In en, this message translates to:
  /// **'Issues found'**
  String get m6920e9bb20;

  /// Обновите MCP в разделе «Компоненты».
  ///
  /// In en, this message translates to:
  /// **'Update MCP in the Components section.'**
  String get md65eeeeaab;

  /// Обновите MCP для каталога камней и совместимости
  ///
  /// In en, this message translates to:
  /// **'Update MCP for the gem catalog and compatibility checks'**
  String get m616c984fe4;

  /// Обновите MCP для описаний камней
  ///
  /// In en, this message translates to:
  /// **'Update MCP for gem descriptions'**
  String get m9488a3217c;

  /// Обновите MCP для оригинальных иконок и совместимости
  ///
  /// In en, this message translates to:
  /// **'Update MCP for original icons and compatibility'**
  String get m648c9e0082;

  /// Обновите MCP для оригинальных иконок камней
  ///
  /// In en, this message translates to:
  /// **'Update MCP for original gem icons'**
  String get md423f03f4f;

  /// Обновите MCP для поиска на рынке
  ///
  /// In en, this message translates to:
  /// **'Update MCP for market search'**
  String get m48626fbe0c;

  /// Обновите MCP для редактирования группы
  ///
  /// In en, this message translates to:
  /// **'Update MCP to edit group'**
  String get m2788a17cac;

  /// Обновите MCP для редактора экипировки
  ///
  /// In en, this message translates to:
  /// **'Update MCP for the equipment editor'**
  String get mfa7a72dbc1;

  /// Обновите MCP для сравнения предметов
  ///
  /// In en, this message translates to:
  /// **'Update MCP for item comparison'**
  String get md708edb156;

  /// Обновите MCP для удаления умения
  ///
  /// In en, this message translates to:
  /// **'Update MCP to remove skill'**
  String get m124cd4a205;

  /// Обновите PoB2Engine для создания сборки в общей сессии.
  ///
  /// In en, this message translates to:
  /// **'Update PoB2Engine to create a build in the shared session.'**
  String get m35e6427435;

  /// Обновить PoB2Engine
  ///
  /// In en, this message translates to:
  /// **'Update PoB2Engine'**
  String get m3ec99cd760;

  /// Обновить данные PoB
  ///
  /// In en, this message translates to:
  /// **'Update PoB data'**
  String get maddc4848e6;

  /// Обновить список сборок
  ///
  /// In en, this message translates to:
  /// **'Update build list'**
  String get m3d7df93803;

  /// Обновить этап
  ///
  /// In en, this message translates to:
  /// **'Update milestone'**
  String get m634649d9fe;

  /// Обновить этап из сборки
  ///
  /// In en, this message translates to:
  /// **'Update milestone from build'**
  String get ma70d25bf80;

  /// Обновление PoB II
  ///
  /// In en, this message translates to:
  /// **'Update PoB II'**
  String get mb2712dc98b;

  /// Обновление загружено и проверено. Перед перезапуском сборка и XML будут сохранены.
  ///
  /// In en, this message translates to:
  /// **'The update has been downloaded and verified. The build and XML will be saved before restarting.'**
  String get m452a863748;

  /// Обновление заменит dev-версию закреплённым выпуском. Проверьте status и укажите allowReplaceDev=true.
  ///
  /// In en, this message translates to:
  /// **'The update will replace the dev version with a pinned release. Check status and specify allowReplaceDev=true.'**
  String get m35dcef33e4;

  /// Обновление не запущено: {p0}
  ///
  /// In en, this message translates to:
  /// **'Update not started: {p0}'**
  String m425b17d88a(String p0);

  /// Обновления приложения
  ///
  /// In en, this message translates to:
  /// **'Application updates'**
  String get m1eb91e3a52;

  /// Обновляем PoB2Engine…
  ///
  /// In en, this message translates to:
  /// **'Updating PoB2Engine…'**
  String get m2cabe451c6;

  /// Обувь
  ///
  /// In en, this message translates to:
  /// **'Shoes'**
  String get m9e0611bf9b;

  /// Общая карта урона и защиты. Для списка выберите отдельный показатель.
  ///
  /// In en, this message translates to:
  /// **'General damage and defense map. For the list, select an individual metric.'**
  String get mc006d459af;

  /// Общая сессия
  ///
  /// In en, this message translates to:
  /// **'General session'**
  String get m3b30fa7276;

  /// Общая сессия Go
  ///
  /// In en, this message translates to:
  /// **'General Go session'**
  String get mc1330cb96d;

  /// Общая сессия {p0}, ревизия {p1}: название «{p2}»
  ///
  /// In en, this message translates to:
  /// **'General session {p0}, revision {p1}: name \"{p2}\"'**
  String m5e16506fb5(String p0, String p1, String p2);

  /// Общая сессия восстановлена
  ///
  /// In en, this message translates to:
  /// **'Shared session restored'**
  String get m21f62c19fa;

  /// Общая сессия не подключена
  ///
  /// In en, this message translates to:
  /// **'General session not connected'**
  String get m4964128d55;

  /// Общие пассивы
  ///
  /// In en, this message translates to:
  /// **'Shared passives'**
  String get m484c9330fa;

  /// Огонь
  ///
  /// In en, this message translates to:
  /// **'Fire'**
  String get m8cb7d50be2;

  /// Одна задача на строку
  ///
  /// In en, this message translates to:
  /// **'One task per line'**
  String get m5791044c7e;

  /// Ожидает расчёта
  ///
  /// In en, this message translates to:
  /// **'Awaiting calculation'**
  String get m480c4531b2;

  /// Ожидалось описание предмета из Lua
  ///
  /// In en, this message translates to:
  /// **'Expected item description from Lua'**
  String get mdda947ef31;

  /// Ожидался XML сборки Path of Building для PoE 2.
  ///
  /// In en, this message translates to:
  /// **'Expected a Path of Building XML build for PoE 2.'**
  String get mc3bde350c7;

  /// Ожидался отчёт исходного Lua
  ///
  /// In en, this message translates to:
  /// **'Expected report from original Lua'**
  String get mbb08ba5f85;

  /// Ожидался торговый каталог PoB
  ///
  /// In en, this message translates to:
  /// **'PoB trade catalog was expected'**
  String get mab5f9b4d06;

  /// Ожидание актуальной ревизии сборки
  ///
  /// In en, this message translates to:
  /// **'Waiting for the latest build revision'**
  String get m57fd4800f7;

  /// Описание выпуска отсутствует
  ///
  /// In en, this message translates to:
  /// **'No release description'**
  String get m47cd7c0de1;

  /// Оружие
  ///
  /// In en, this message translates to:
  /// **'Weapon'**
  String get m0736fbba4d;

  /// Оружие I
  ///
  /// In en, this message translates to:
  /// **'Weapon I'**
  String get m5bf15d8d42;

  /// Оружие II
  ///
  /// In en, this message translates to:
  /// **'Weapon II'**
  String get m750b8fab71;

  /// Основное умение
  ///
  /// In en, this message translates to:
  /// **'Main skill'**
  String get md579b36c2e;

  /// От 1 до 100
  ///
  /// In en, this message translates to:
  /// **'From 1 to 100'**
  String get m7fc991d63f;

  /// От 1 до 200 очков
  ///
  /// In en, this message translates to:
  /// **'From 1 to 200 points'**
  String get m957e42d5d4;

  /// Ответ превышает допустимый размер
  ///
  /// In en, this message translates to:
  /// **'Response exceeds allowed size'**
  String get mcdc8c3d8af;

  /// Отдалить
  ///
  /// In en, this message translates to:
  /// **'Zoom out'**
  String get m8e6a41ecd0;

  /// Отключено
  ///
  /// In en, this message translates to:
  /// **'Disabled'**
  String get m3e95800065;

  /// Отключить
  ///
  /// In en, this message translates to:
  /// **'Disable'**
  String get mbb5bdd176c;

  /// Отключён
  ///
  /// In en, this message translates to:
  /// **'Disabled'**
  String get ma3fbed9442;

  /// Откройте персонажа на poe.ninja, нажмите Copy PoB code и вставьте код в PoB II.
  ///
  /// In en, this message translates to:
  /// **'Open the character on poe.ninja, select Copy PoB code, then paste the code into PoB II.'**
  String get m654046a00d;

  /// Откройте сборку в PoB II.
  ///
  /// In en, this message translates to:
  /// **'Open a build in PoB II.'**
  String get m7bfeb3b16e;

  /// Откройте сборку для импорта в общую сессию
  ///
  /// In en, this message translates to:
  /// **'Open a build to import into the shared session'**
  String get m54df7b22c7;

  /// Открыта другая сборка
  ///
  /// In en, this message translates to:
  /// **'A different build is open'**
  String get mfcbe3ccb7f;

  /// Открыто ячеек:
  ///
  /// In en, this message translates to:
  /// **'Unlocked sockets:'**
  String get m14ac9b145d;

  /// Открыть
  ///
  /// In en, this message translates to:
  /// **'Open'**
  String get mea1f408246;

  /// Открыть XML
  ///
  /// In en, this message translates to:
  /// **'Open XML'**
  String get mdccda63f51;

  /// Открыть XML из PoB
  ///
  /// In en, this message translates to:
  /// **'Open XML from PoB'**
  String get m38ec738ed2;

  /// Открыть poe.ninja
  ///
  /// In en, this message translates to:
  /// **'Open poe.ninja'**
  String get m12ae4659d0;

  /// Открыть и рассчитать
  ///
  /// In en, this message translates to:
  /// **'Open and calculate'**
  String get m589c35aaa6;

  /// Открыть или создать сборку
  ///
  /// In en, this message translates to:
  /// **'Open or create a build'**
  String get m5ba3edc059;

  /// Открыть общую сборку
  ///
  /// In en, this message translates to:
  /// **'Open shared build'**
  String get me005edfdd2;

  /// Открыть поиск
  ///
  /// In en, this message translates to:
  /// **'Open search'**
  String get mcfc22a4611;

  /// Отмена
  ///
  /// In en, this message translates to:
  /// **'Cancel'**
  String get m8fbe9b75cb;

  /// Отменить действие
  ///
  /// In en, this message translates to:
  /// **'Undo'**
  String get mb9b86803ad;

  /// Отчёт устарел
  ///
  /// In en, this message translates to:
  /// **'Report is out of date'**
  String get m8fb07b1e93;

  /// Оформление
  ///
  /// In en, this message translates to:
  /// **'Appearance'**
  String get m1731619efa;

  /// Оформление карточки
  ///
  /// In en, this message translates to:
  /// **'Card appearance'**
  String get mde891dbc66;

  /// Оценить поддержку
  ///
  /// In en, this message translates to:
  /// **'Preview support'**
  String get m28af538cbc;

  /// Очистить выбор
  ///
  /// In en, this message translates to:
  /// **'Clear selection'**
  String get m4a385547da;

  /// Очистить выбранное
  ///
  /// In en, this message translates to:
  /// **'Clear selected'**
  String get m96b101de7c;

  /// Очистить поиск
  ///
  /// In en, this message translates to:
  /// **'Clear search'**
  String get m6e1f7baa47;

  /// Очистить профиль?
  ///
  /// In en, this message translates to:
  /// **'Clear profile?'**
  String get m8262f83278;

  /// Очистка профиля сейчас недоступна.
  ///
  /// In en, this message translates to:
  /// **'Profile cleaning is currently unavailable.'**
  String get m17b8f6c23b;

  /// Очищаем профиль…
  ///
  /// In en, this message translates to:
  /// **'Clearing the profile...'**
  String get m27234756aa;

  /// Очки
  ///
  /// In en, this message translates to:
  /// **'Points'**
  String get m6cc0ad9655;

  /// Очки пути · {p0}
  ///
  /// In en, this message translates to:
  /// **'Path points · {p0}'**
  String mbe045b91a6(String p0);

  /// Очки: {p0}
  ///
  /// In en, this message translates to:
  /// **'Points: {p0}'**
  String m07817efe16(String p0);

  /// Ошибка: {p0}
  ///
  /// In en, this message translates to:
  /// **'Error: {p0}'**
  String mefe256475e(String p0);

  /// Пакет больше ожидаемого размера
  ///
  /// In en, this message translates to:
  /// **'Packet larger than expected size'**
  String get m7352f28e7e;

  /// Папка сборок
  ///
  /// In en, this message translates to:
  /// **'Builds folder'**
  String get m8ce1a3f4ee;

  /// Папка сборок PoB изменилась.
  ///
  /// In en, this message translates to:
  /// **'The PoB build folder has changed.'**
  String get mcaef3568a0;

  /// Папка сборок PoB недоступна: {p0}
  ///
  /// In en, this message translates to:
  /// **'PoB build folder unavailable: {p0}'**
  String md9960887f8(String p0);

  /// Папка сборок из настроек PoB недоступна.
  ///
  /// In en, this message translates to:
  /// **'The builds folder set in PoB is unavailable.'**
  String get med31458051;

  /// Пара компонентов обновлена
  ///
  /// In en, this message translates to:
  /// **'Component pair updated'**
  String get m83ffb870fe;

  /// Пара компонентов уже актуальна
  ///
  /// In en, this message translates to:
  /// **'The component pair is already up to date'**
  String get meed4bbd10d;

  /// Параметры
  ///
  /// In en, this message translates to:
  /// **'Parameters'**
  String get m75160b86a8;

  /// Пассивные
  ///
  /// In en, this message translates to:
  /// **'Passive'**
  String get m1971cfb84c;

  /// Первая сборка
  ///
  /// In en, this message translates to:
  /// **'First build'**
  String get m3e11e6ffe0;

  /// Перевод больше ожидаемого размера
  ///
  /// In en, this message translates to:
  /// **'Translation exceeds the expected size'**
  String get m8188a57c48;

  /// Перевод: HTTP {p0}
  ///
  /// In en, this message translates to:
  /// **'Translation: HTTP {p0}'**
  String m46c64e6832(String p0);

  /// Передвижение
  ///
  /// In en, this message translates to:
  /// **'Movement'**
  String get md3c6b76bfd;

  /// Перезапуск — только по вашей команде
  ///
  /// In en, this message translates to:
  /// **'Restart - only at your command'**
  String get mcaceac98e9;

  /// Перезапустите PoB через Wine и нажмите «Проверить связь».
  ///
  /// In en, this message translates to:
  /// **'Restart PoB via Wine and click \"Test Ping\".'**
  String get mfd5aca9906;

  /// Перезапустить PoB
  ///
  /// In en, this message translates to:
  /// **'Restart PoB'**
  String get m46fe82b8cc;

  /// Перезапустить и обновить
  ///
  /// In en, this message translates to:
  /// **'Restart and update'**
  String get m79a3312d3b;

  /// Перенос в список добавляет поддержку, обратно — убирает
  ///
  /// In en, this message translates to:
  /// **'Moving to the list adds support, moving back removes it'**
  String get m9af13a3399;

  /// Пересчитать в Lua
  ///
  /// In en, this message translates to:
  /// **'Recalculate in Lua'**
  String get m79ab5f1286;

  /// Перетащите камень сюда или нажмите на иконку для настройки
  ///
  /// In en, this message translates to:
  /// **'Drag a gem here or select its icon to configure it'**
  String get m24ad4cc4a3;

  /// Перчатки
  ///
  /// In en, this message translates to:
  /// **'Gloves'**
  String get m98aa5e2776;

  /// Плавные анимации
  ///
  /// In en, this message translates to:
  /// **'Smooth animations'**
  String get m95121a4cc0;

  /// План
  ///
  /// In en, this message translates to:
  /// **'Plan'**
  String get m610d4c2115;

  /// План прокачки
  ///
  /// In en, this message translates to:
  /// **'Leveling plan'**
  String get m48d5bea474;

  /// План прокачки изменился. Откройте его заново.
  ///
  /// In en, this message translates to:
  /// **'The leveling plan has changed. Open it again.'**
  String get m9d28683954;

  /// Планы, предметы, варианты развития…
  ///
  /// In en, this message translates to:
  /// **'Plans, items, development options...'**
  String get m1474fac529;

  /// По умолчанию
  ///
  /// In en, this message translates to:
  /// **'Default'**
  String get mfd0560ebbf;

  /// Повреждена привязка сборки к движку
  ///
  /// In en, this message translates to:
  /// **'The build\'\'s engine binding is corrupted'**
  String get m9fd15a00ec;

  /// Повторить
  ///
  /// In en, this message translates to:
  /// **'Retry'**
  String get m5189135a61;

  /// Повторить действие
  ///
  /// In en, this message translates to:
  /// **'Redo'**
  String get madb0c613d6;

  /// Повторить загрузку
  ///
  /// In en, this message translates to:
  /// **'Retry download'**
  String get m298e41327f;

  /// Повторить расчёт этапов
  ///
  /// In en, this message translates to:
  /// **'Retry stage calculations'**
  String get m6a2417f3ec;

  /// Повторить сохранение
  ///
  /// In en, this message translates to:
  /// **'Save again'**
  String get m3c320d7fe3;

  /// Подавление урона чар
  ///
  /// In en, this message translates to:
  /// **'Spell Suppression Chance'**
  String get mbcc0fdbe14;

  /// Подготовить PoB II
  ///
  /// In en, this message translates to:
  /// **'Set up PoB II'**
  String get mb66419affe;

  /// Подготовка PoB II
  ///
  /// In en, this message translates to:
  /// **'Set up PoB II'**
  String get mc1b2f9e3a6;

  /// Подготовка исходного Lua PoB через комплектный движок
  ///
  /// In en, this message translates to:
  /// **'Preparing the original PoB Lua with the bundled engine'**
  String get m413fa4fd39;

  /// Поддержки не найдены
  ///
  /// In en, this message translates to:
  /// **'No support gems found'**
  String get m8ba2618d75;

  /// Поддержки общие для умений этого слота
  ///
  /// In en, this message translates to:
  /// **'Skills in this equipment slot share supports'**
  String get mc2fd54cfce;

  /// Подключена стандартная папка PoB
  ///
  /// In en, this message translates to:
  /// **'Default PoB folder connected'**
  String get m54ab473017;

  /// Подключение Lua
  ///
  /// In en, this message translates to:
  /// **'Connecting to Lua'**
  String get mce1dabc47f;

  /// Подключение к общей сессии изменилось
  ///
  /// In en, this message translates to:
  /// **'The shared session connection changed'**
  String get m9c7a3cf223;

  /// Подключение…
  ///
  /// In en, this message translates to:
  /// **'Connecting…'**
  String get me2449ea8e4;

  /// Подключите Lua
  ///
  /// In en, this message translates to:
  /// **'Connect Lua'**
  String get m67f5d8880e;

  /// Подключите Lua через pob_editor_app.
  ///
  /// In en, this message translates to:
  /// **'Connect Lua via pob_editor_app.'**
  String get ma33d11be60;

  /// Подключить
  ///
  /// In en, this message translates to:
  /// **'Connect'**
  String get m3af435b32e;

  /// Подключить Lua
  ///
  /// In en, this message translates to:
  /// **'Connect Lua'**
  String get m538d913ee0;

  /// Подключить движок
  ///
  /// In en, this message translates to:
  /// **'Connect to the engine'**
  String get m2465d97173;

  /// Подключить мост
  ///
  /// In en, this message translates to:
  /// **'Connect bridge'**
  String get m80cc1bdb9b;

  /// Подключить папку сборок
  ///
  /// In en, this message translates to:
  /// **'Connect builds folder'**
  String get m929d292c0e;

  /// Подключён PoB2Engine
  ///
  /// In en, this message translates to:
  /// **'PoB2Engine connected'**
  String get mda6427ff8a;

  /// Подтвердить очистку
  ///
  /// In en, this message translates to:
  /// **'Confirm cleaning'**
  String get m6287090984;

  /// Подходящие поддержки
  ///
  /// In en, this message translates to:
  /// **'Matching supports'**
  String get m5f5155bb1f;

  /// Позже
  ///
  /// In en, this message translates to:
  /// **'Later'**
  String get m7996f71149;

  /// Поиск
  ///
  /// In en, this message translates to:
  /// **'Search'**
  String get m180f58ab97;

  /// Поиск на рынке
  ///
  /// In en, this message translates to:
  /// **'Market search'**
  String get m885946a42e;

  /// Поиск откроется на официальном сайте
  ///
  /// In en, this message translates to:
  /// **'The search will open on the official website'**
  String get md133559e02;

  /// Показатели
  ///
  /// In en, this message translates to:
  /// **'Stats'**
  String get mbf3c9df646;

  /// Показатели не изменятся
  ///
  /// In en, this message translates to:
  /// **'Indicators will not change'**
  String get mc7fc04e5df;

  /// Показатели союзника
  ///
  /// In en, this message translates to:
  /// **'Ally stats'**
  String get me59c8375af;

  /// Показатели текущего состояния сборки
  ///
  /// In en, this message translates to:
  /// **'Indicators of the current build state'**
  String get m53788df38a;

  /// Показатель
  ///
  /// In en, this message translates to:
  /// **'Stat'**
  String get mfdf0487fc4;

  /// Показать всё дерево
  ///
  /// In en, this message translates to:
  /// **'Show whole tree'**
  String get m21a6bb1840;

  /// Показать ещё
  ///
  /// In en, this message translates to:
  /// **'Show more'**
  String get mc6826c7837;

  /// Полный DPS
  ///
  /// In en, this message translates to:
  /// **'Full DPS'**
  String get m233d77b731;

  /// Полный отчёт
  ///
  /// In en, this message translates to:
  /// **'Full report'**
  String get mfc913f923a;

  /// Получаемый урон молнией
  ///
  /// In en, this message translates to:
  /// **'Taken Lightning dmg'**
  String get m56f7dfa459;

  /// Получаемый урон огнём
  ///
  /// In en, this message translates to:
  /// **'Taken Fire dmg'**
  String get m767efb71d3;

  /// Получаемый урон хаосом
  ///
  /// In en, this message translates to:
  /// **'Taken Chaos dmg'**
  String get mfac34bf889;

  /// Получаемый урон холодом
  ///
  /// In en, this message translates to:
  /// **'Taken Cold dmg'**
  String get m22ad5a098c;

  /// Получаемый физический урон
  ///
  /// In en, this message translates to:
  /// **'Taken Phys dmg'**
  String get m2ffaee13bd;

  /// Получен снимок сессии
  ///
  /// In en, this message translates to:
  /// **'Session snapshot received'**
  String get ma25a5c7093;

  /// Пользовательские модификаторы
  ///
  /// In en, this message translates to:
  /// **'Custom modifiers'**
  String get m8c0ef0f511;

  /// Порядок ключевых узлов
  ///
  /// In en, this message translates to:
  /// **'Key node order'**
  String get mce98e63b90;

  /// После добавления
  ///
  /// In en, this message translates to:
  /// **'After adding'**
  String get m8e807c5b72;

  /// Последняя: {p0}
  ///
  /// In en, this message translates to:
  /// **'Last: {p0}'**
  String m032a431609(String p0);

  /// Постепенный DPS
  ///
  /// In en, this message translates to:
  /// **'DoT DPS'**
  String get m0f80007ec0;

  /// Поток изменений закрыт
  ///
  /// In en, this message translates to:
  /// **'Change thread closed'**
  String get me5e5204ccf;

  /// Потяните, чтобы изменить ширину панели
  ///
  /// In en, this message translates to:
  /// **'Pull to change panel width'**
  String get mb4fd967719;

  /// Похищение здоровья
  ///
  /// In en, this message translates to:
  /// **'Life leech'**
  String get ma01259ad57;

  /// Похищение маны
  ///
  /// In en, this message translates to:
  /// **'Mana leech'**
  String get m3e7c000702;

  /// Похищение энергощита
  ///
  /// In en, this message translates to:
  /// **'Energy Shield leech'**
  String get m6ec2f2eff4;

  /// Пояс
  ///
  /// In en, this message translates to:
  /// **'Belt'**
  String get m51d2753a44;

  /// Правки PoB II сохранены отдельно: {p0}
  ///
  /// In en, this message translates to:
  /// **'PoB II edits saved separately: {p0}'**
  String mdbe17974dd(String p0);

  /// Правки через pob2mcp
  ///
  /// In en, this message translates to:
  /// **'Edit via pob2mcp'**
  String get m0e33f0c5c1;

  /// Превышено время выполнения {p0}
  ///
  /// In en, this message translates to:
  /// **'Runtime exceeded {p0}'**
  String m1a132e5834(String p0);

  /// Предмет из сборки
  ///
  /// In en, this message translates to:
  /// **'Item from build'**
  String get m7ba6aa7f66;

  /// Предмет не подходит для этого слота
  ///
  /// In en, this message translates to:
  /// **'Item is not suitable for this slot'**
  String get m9ce35b77ce;

  /// Предметы
  ///
  /// In en, this message translates to:
  /// **'Items'**
  String get m10e4fefa12;

  /// Предпросмотр
  ///
  /// In en, this message translates to:
  /// **'Preview'**
  String get m32060a34f5;

  /// Предпросмотр назначения
  ///
  /// In en, this message translates to:
  /// **'Preview allocation'**
  String get m7ece05214c;

  /// Предпросмотр очистки профиля
  ///
  /// In en, this message translates to:
  /// **'Preview of profile cleaning'**
  String get mad582b726d;

  /// Предпросмотр смены атрибута
  ///
  /// In en, this message translates to:
  /// **'Preview attribute change'**
  String get m93f8a89eb5;

  /// Предпросмотр снятия
  ///
  /// In en, this message translates to:
  /// **'Preview refund'**
  String get m665711d6eb;

  /// Предупреждения
  ///
  /// In en, this message translates to:
  /// **'Warnings'**
  String get md6155fcb9b;

  /// Предупреждения Lua
  ///
  /// In en, this message translates to:
  /// **'Warnings Lua'**
  String get m3c2b5cfe97;

  /// Предупреждения · {p0}
  ///
  /// In en, this message translates to:
  /// **'Warnings · {p0}'**
  String m39215290bb(String p0);

  /// Предупреждения: {p0}
  ///
  /// In en, this message translates to:
  /// **'Warnings: {p0}'**
  String m28ba7365b1(String p0);

  /// Предыдущая версия: {p0}
  ///
  /// In en, this message translates to:
  /// **'Previous version: {p0}'**
  String ma27300a22c(String p0);

  /// Предыдущая пара восстановлена и проверена через Lua
  ///
  /// In en, this message translates to:
  /// **'Previous pair restored and verified through Lua'**
  String get mb45f78d483;

  /// Предыдущие результаты · пересчёт Lua
  ///
  /// In en, this message translates to:
  /// **'Previous results · recalculation Lua'**
  String get mec5dbc31fc;

  /// Предыдущий расчёт
  ///
  /// In en, this message translates to:
  /// **'Previous calculation'**
  String get mc0aa51ea34;

  /// Приблизить
  ///
  /// In en, this message translates to:
  /// **'Zoom in'**
  String get mbfb85a0178;

  /// Приложение остаётся открытым, чтобы сохранить данные: {p0}
  ///
  /// In en, this message translates to:
  /// **'The application remains open to save data: {p0}'**
  String md25ca8974f(String p0);

  /// Применить
  ///
  /// In en, this message translates to:
  /// **'Apply'**
  String get me15f960d93;

  /// Применить и рассчитать
  ///
  /// In en, this message translates to:
  /// **'Apply and calculate'**
  String get m84028563e4;

  /// Применить путь A
  ///
  /// In en, this message translates to:
  /// **'Apply path A'**
  String get m1f8f9efe4d;

  /// Применить путь B
  ///
  /// In en, this message translates to:
  /// **'Apply path B'**
  String get m7e6e0a7f1b;

  /// Применить этап
  ///
  /// In en, this message translates to:
  /// **'Apply milestone'**
  String get m711164636a;

  /// Примерка
  ///
  /// In en, this message translates to:
  /// **'Item preview'**
  String get mae2ea1c701;

  /// Приостановить
  ///
  /// In en, this message translates to:
  /// **'Suspend'**
  String get m6aab9e2cb4;

  /// Прирост DPS
  ///
  /// In en, this message translates to:
  /// **'DPS change'**
  String get ma000cd3129;

  /// Приспешник
  ///
  /// In en, this message translates to:
  /// **'Minion'**
  String get m1678dcfc2b;

  /// Приспешник · {p0}
  ///
  /// In en, this message translates to:
  /// **'Minion {p0}'**
  String m0680c9d188(String p0);

  /// Проверить
  ///
  /// In en, this message translates to:
  /// **'Check'**
  String get me4424a6df6;

  /// Проверить место в профиле
  ///
  /// In en, this message translates to:
  /// **'Check profile disk usage'**
  String get mf04117e11b;

  /// Проверить обновления
  ///
  /// In en, this message translates to:
  /// **'Check for updates'**
  String get m93b08f7b14;

  /// Проверить предмет
  ///
  /// In en, this message translates to:
  /// **'Check item'**
  String get me269e51359;

  /// Проверить связь
  ///
  /// In en, this message translates to:
  /// **'Check connection'**
  String get m87cb1172f2;

  /// Проверка выпуска: HTTP {p0}
  ///
  /// In en, this message translates to:
  /// **'Release check: HTTP {p0}'**
  String mfeb5830ec9(String p0);

  /// Проверка выпусков
  ///
  /// In en, this message translates to:
  /// **'Checking releases'**
  String get mf0c425d946;

  /// Проверка выпусков завершена
  ///
  /// In en, this message translates to:
  /// **'Verification of releases completed'**
  String get m25ee4bf0ec;

  /// Проверка ещё не выполнялась
  ///
  /// In en, this message translates to:
  /// **'The check has not been performed yet'**
  String get m3e4c852ed2;

  /// Проверка пакета перед установкой не пройдена
  ///
  /// In en, this message translates to:
  /// **'Package check before installation failed'**
  String get m6f4c708fbf;

  /// Проверка совместимости Lua
  ///
  /// In en, this message translates to:
  /// **'Checking Lua compatibility'**
  String get m908d1b1e7c;

  /// Проверьте текст, чтобы увидеть описание и совместимость
  ///
  /// In en, this message translates to:
  /// **'Check text to see description and compatibility'**
  String get m21d9ad659d;

  /// Проверяем выпуски…
  ///
  /// In en, this message translates to:
  /// **'Checking the releases...'**
  String get m1ea3791d9d;

  /// Проверяем данные PoB и открытую сборку…
  ///
  /// In en, this message translates to:
  /// **'Checking PoB data and the open build…'**
  String get m0a597163f4;

  /// Проверяем профиль…
  ///
  /// In en, this message translates to:
  /// **'Checking the profile...'**
  String get m1d1347fc69;

  /// Проверяем…
  ///
  /// In en, this message translates to:
  /// **'Checking...'**
  String get m62ed32eb22;

  /// Программа pob2-engine
  ///
  /// In en, this message translates to:
  /// **'pob2-engine program'**
  String get mce86d859e2;

  /// Проклятия
  ///
  /// In en, this message translates to:
  /// **'Curses'**
  String get mc1cda26cd7;

  /// Прокси
  ///
  /// In en, this message translates to:
  /// **'Proxy'**
  String get ma567776c79;

  /// Протокол: {p0}
  ///
  /// In en, this message translates to:
  /// **'Protocol: {p0}'**
  String m748bd43447(String p0);

  /// Профиль
  ///
  /// In en, this message translates to:
  /// **'Profile'**
  String get m359497aff5;

  /// Профиль сервера
  ///
  /// In en, this message translates to:
  /// **'Server profile'**
  String get me881a16f50;

  /// Профиль уже используется.
  ///
  /// In en, this message translates to:
  /// **'The profile is already in use.'**
  String get m006f803f7b;

  /// Прочитать эффекты
  ///
  /// In en, this message translates to:
  /// **'Read effects'**
  String get md678e0479a;

  /// Путь A
  ///
  /// In en, this message translates to:
  /// **'Path A'**
  String get mee97fbe2f9;

  /// Путь B
  ///
  /// In en, this message translates to:
  /// **'Path B'**
  String get m66413f01a4;

  /// Путь PoB проходит через узлы вне этапа
  ///
  /// In en, this message translates to:
  /// **'The PoB path includes nodes outside this stage'**
  String get m1dc35191c6;

  /// Путь к следующему узлу
  ///
  /// In en, this message translates to:
  /// **'Path to the next node'**
  String get m886e1844ee;

  /// Путь профиля изменился.
  ///
  /// In en, this message translates to:
  /// **'The profile path has changed.'**
  String get m9dba617454;

  /// Работают в окне приложения. Нажмите на сочетание, чтобы изменить его.
  ///
  /// In en, this message translates to:
  /// **'Work in the application window. Click on a combination to change it.'**
  String get m913b373c85;

  /// Рабочая копия закрыта
  ///
  /// In en, this message translates to:
  /// **'The working copy is closed'**
  String get m6ce42ad925;

  /// Рабочая сборка сохранена; не удалось восстановить Lua: {p0}
  ///
  /// In en, this message translates to:
  /// **'The working build was saved; could not restore Lua: {p0}'**
  String m0964e41783(String p0);

  /// Радиус освещения
  ///
  /// In en, this message translates to:
  /// **'Light Radius'**
  String get m9aaa2d503d;

  /// Радиус, м
  ///
  /// In en, this message translates to:
  /// **'Radius, m'**
  String get mdd644df5f1;

  /// Развернуть панель
  ///
  /// In en, this message translates to:
  /// **'Expand panel'**
  String get mf66e719066;

  /// Развернуть результаты
  ///
  /// In en, this message translates to:
  /// **'Expand results'**
  String get m44faae47f6;

  /// Размер или SHA-256 обновления не совпал
  ///
  /// In en, this message translates to:
  /// **'Size or SHA-256 update did not match'**
  String get m8c8ec94283;

  /// Размер противника
  ///
  /// In en, this message translates to:
  /// **'Enemy size'**
  String get meabbc96d71;

  /// Разница
  ///
  /// In en, this message translates to:
  /// **'Change'**
  String get m93ea4e89b1;

  /// Разрешить правки через pob2mcp
  ///
  /// In en, this message translates to:
  /// **'Allow editing via pob2mcp'**
  String get mf37e6a26e7;

  /// Расстояние до узла
  ///
  /// In en, this message translates to:
  /// **'Distance to node'**
  String get mde6527a5fe;

  /// Рассчитано в Lua PoB
  ///
  /// In en, this message translates to:
  /// **'Calculated in Lua PoB'**
  String get m7846ddb858;

  /// Рассчитать
  ///
  /// In en, this message translates to:
  /// **'Calculate'**
  String get m81ad452265;

  /// Рассчитать пути
  ///
  /// In en, this message translates to:
  /// **'Calculate paths'**
  String get m6fa4aff83a;

  /// Расход маны
  ///
  /// In en, this message translates to:
  /// **'Mana cost'**
  String get m3307cc53d4;

  /// Расчёт Lua · {p0}%
  ///
  /// In en, this message translates to:
  /// **'Calculation Lua · {p0}%'**
  String m33a38de9ff(String p0);

  /// Расчёт выполнен частично.
  ///
  /// In en, this message translates to:
  /// **'Calculation completed partially.'**
  String get mad1ee5e218;

  /// Расчёт не поддерживается
  ///
  /// In en, this message translates to:
  /// **'Calculation not supported'**
  String get m113fcbe1d4;

  /// Расчёт недоступен для этой сборки.
  ///
  /// In en, this message translates to:
  /// **'Calculation is unavailable for this build.'**
  String get ma98e2db07a;

  /// Расчёт сохранён
  ///
  /// In en, this message translates to:
  /// **'Calculation saved'**
  String get mf59bc90ee5;

  /// Расчёт сравнения…
  ///
  /// In en, this message translates to:
  /// **'Calculating comparison…'**
  String get m30a07ea432;

  /// Расчёты
  ///
  /// In en, this message translates to:
  /// **'Calculations'**
  String get m9b9370223c;

  /// Расчёт…
  ///
  /// In en, this message translates to:
  /// **'Calculation…'**
  String get m1e135b51f1;

  /// Ревизия {p0}
  ///
  /// In en, this message translates to:
  /// **'Revision {p0}'**
  String md6e28957de(String p0);

  /// Регенерация здоровья
  ///
  /// In en, this message translates to:
  /// **'Life regeneration'**
  String get m8d7bd9deb6;

  /// Регенерация маны
  ///
  /// In en, this message translates to:
  /// **'Mana regeneration'**
  String get m40c71efeca;

  /// Редактировать группу
  ///
  /// In en, this message translates to:
  /// **'Edit group'**
  String get mcd085a0260;

  /// Редактор PoB II не выполнил команду.
  ///
  /// In en, this message translates to:
  /// **'Editor PoB II did not complete the command.'**
  String get mb5f6678c99;

  /// Редактор группы умений
  ///
  /// In en, this message translates to:
  /// **'Skill group editor'**
  String get m11dc0e7d04;

  /// Редактор поддерживает одно активное умение в группе
  ///
  /// In en, this message translates to:
  /// **'The editor supports one active skill per group'**
  String get mf35834d767;

  /// Редкость найденных предметов
  ///
  /// In en, this message translates to:
  /// **'Rarity of Items found'**
  String get m3826292e79;

  /// Режим назначения
  ///
  /// In en, this message translates to:
  /// **'Allocation mode'**
  String get m8abb4db975;

  /// Режим прохождения
  ///
  /// In en, this message translates to:
  /// **'Follow plan'**
  String get mcc5183e960;

  /// Ресурсы
  ///
  /// In en, this message translates to:
  /// **'Resources'**
  String get meba267d9f8;

  /// Руническая защита
  ///
  /// In en, this message translates to:
  /// **'Runic Ward'**
  String get ma735c975e0;

  /// Руны
  ///
  /// In en, this message translates to:
  /// **'Runes'**
  String get m9c7a204d54;

  /// С каким этапом сравнить?
  ///
  /// In en, this message translates to:
  /// **'Which milestone should be compared?'**
  String get maa7d8fe68c;

  /// Сайт {p0} не ответил вовремя.
  ///
  /// In en, this message translates to:
  /// **'The {p0} site did not respond on time.'**
  String m389de358a7(String p0);

  /// Самоцвет
  ///
  /// In en, this message translates to:
  /// **'Jewel'**
  String get mc3da8e80c2;

  /// Самоцветы
  ///
  /// In en, this message translates to:
  /// **'Jewels'**
  String get m49db3482db;

  /// Сборка
  ///
  /// In en, this message translates to:
  /// **'Build'**
  String get m8c39bb691b;

  /// Сборка PoB больше недоступна. Обновите список сборок.
  ///
  /// In en, this message translates to:
  /// **'PoB build is no longer available. Update the build list.'**
  String get m15d7545f05;

  /// Сборка для разработки
  ///
  /// In en, this message translates to:
  /// **'Development build'**
  String get m5b78f6ab13;

  /// Сборка изменена в PoB. Правки PoB II сохранены отдельно: {p0}
  ///
  /// In en, this message translates to:
  /// **'The build changed in PoB. PoB II edits saved separately: {p0}'**
  String mee1bd6d18c(String p0);

  /// Сборка изменилась на диске. Дождитесь обновления из PoB.
  ///
  /// In en, this message translates to:
  /// **'The build changed on disk. Wait for the update from PoB.'**
  String get m7806bb3683;

  /// Сборка изменилась. Дождитесь новой ревизии и повторите действие
  ///
  /// In en, this message translates to:
  /// **'The build changed. Wait for the new revision and try again.'**
  String get m66d08814d9;

  /// Сборка изменилась. Откройте условие заново.
  ///
  /// In en, this message translates to:
  /// **'The build has changed. Reopen the condition editor.'**
  String get m5cab61bd8f;

  /// Сборка изменилась. Откройте этап снова.
  ///
  /// In en, this message translates to:
  /// **'The build changed. Open the stage again.'**
  String get m1aee4fe817;

  /// Сборка изменилась. Пересчитайте пути.
  ///
  /// In en, this message translates to:
  /// **'The build has changed. Recalculate the paths.'**
  String get md582f99ed2;

  /// Сборка изменится после нажатия «Применить»
  ///
  /// In en, this message translates to:
  /// **'The build will change after clicking \"Apply\"'**
  String get m544bec7909;

  /// Сборка или подключение изменились. Обновите сборку, чтобы загрузить дерево.
  ///
  /// In en, this message translates to:
  /// **'The build or connection has changed. Refresh the build to load the tree.'**
  String get maec22a5cb3;

  /// Сборка не найдена
  ///
  /// In en, this message translates to:
  /// **'Build not found'**
  String get m5c8bb47697;

  /// Сборка обновлена
  ///
  /// In en, this message translates to:
  /// **'Build updated'**
  String get m460924c692;

  /// Сборка обновлена из Path of Building
  ///
  /// In en, this message translates to:
  /// **'Build updated from Path of Building'**
  String get ma8f340d211;

  /// Сборка по ссылке не найдена.
  ///
  /// In en, this message translates to:
  /// **'No build was found at this link.'**
  String get md16bd478bc;

  /// Сборка рассчитана исходным Lua
  ///
  /// In en, this message translates to:
  /// **'Build calculated by original Lua'**
  String get mc27d8aad03;

  /// Сборка с таким именем уже существует.
  ///
  /// In en, this message translates to:
  /// **'A build with this name already exists.'**
  String get med0b7c459c;

  /// Сборка сохранена в библиотеке, но копия восстановления недоступна: {p0}
  ///
  /// In en, this message translates to:
  /// **'The build is saved in the library, but the recovery copy is not available: {p0}'**
  String mae943799b7(String p0);

  /// Сборка удалена
  ///
  /// In en, this message translates to:
  /// **'Build deleted'**
  String get m187a481844;

  /// Сборки из подключённой папки уже доступны в разделе «Мои сборки».
  ///
  /// In en, this message translates to:
  /// **'Builds in the connected folder are available in My Builds.'**
  String get m9027890a7b;

  /// Сбросить
  ///
  /// In en, this message translates to:
  /// **'Reset'**
  String get m407f871778;

  /// Сбросить дерево
  ///
  /// In en, this message translates to:
  /// **'Reset tree'**
  String get mffc0a40a76;

  /// Сбросить сочетания
  ///
  /// In en, this message translates to:
  /// **'Reset combinations'**
  String get mde7b2b9b0d;

  /// Свернуть панель
  ///
  /// In en, this message translates to:
  /// **'Collapse panel'**
  String get m87b737d42c;

  /// Свернуть результаты
  ///
  /// In en, this message translates to:
  /// **'Collapse results'**
  String get mdbd753f08d;

  /// Светлая
  ///
  /// In en, this message translates to:
  /// **'Light'**
  String get mf0cd3a6033;

  /// Свободно ячеек:
  ///
  /// In en, this message translates to:
  /// **'Free sockets:'**
  String get mf873a07deb;

  /// Свои…
  ///
  /// In en, this message translates to:
  /// **'Own...'**
  String get ma50190234a;

  /// Связать с открытой сборкой
  ///
  /// In en, this message translates to:
  /// **'Link to open assembly'**
  String get m4adb0d6692;

  /// Связь с PoB подтверждена
  ///
  /// In en, this message translates to:
  /// **'PoB connection confirmed'**
  String get m02578f2b24;

  /// Связь с PoB подтверждена. Откройте сборку для импорта.
  ///
  /// In en, this message translates to:
  /// **'PoB connection verified. Open a build to import it.'**
  String get mfc68d94f44;

  /// Связь с PoB2Engine прервана. Переподключение…
  ///
  /// In en, this message translates to:
  /// **'Connection to PoB2Engine lost. Reconnecting…'**
  String get m716ee5c9a2;

  /// Связь с движком потеряна. Повторно откройте сборку.
  ///
  /// In en, this message translates to:
  /// **'Connection to the engine was lost. Reopen the build.'**
  String get ma44e570b5e;

  /// Сдвинуть влево
  ///
  /// In en, this message translates to:
  /// **'Move left'**
  String get m7434b2e81b;

  /// Сдвинуть вправо
  ///
  /// In en, this message translates to:
  /// **'Move right'**
  String get m63a2484f1c;

  /// Сервер вернул более старую сессию; подключите её заново
  ///
  /// In en, this message translates to:
  /// **'Server returned older session; reconnect it'**
  String get m57ac031b0e;

  /// Сервер не поддерживает подписки общей сессии
  ///
  /// In en, this message translates to:
  /// **'Server does not support shared session subscriptions'**
  String get mf0ca78d984;

  /// Сервер не подтвердил подключение окна PoB II.
  ///
  /// In en, this message translates to:
  /// **'The server did not confirm the PoB II window connection.'**
  String get m4bd93e3298;

  /// Сессия не найдена. Создайте её явно
  ///
  /// In en, this message translates to:
  /// **'Session not found. Create it explicitly'**
  String get mff4d880370;

  /// Сессия создана
  ///
  /// In en, this message translates to:
  /// **'Session created'**
  String get ma9e16d992f;

  /// Сессия уже существует. Подключитесь без создания
  ///
  /// In en, this message translates to:
  /// **'Session already exists. Connect without creation'**
  String get m122d76b9ee;

  /// Сила
  ///
  /// In en, this message translates to:
  /// **'Strength'**
  String get m69c1590a47;

  /// Синий
  ///
  /// In en, this message translates to:
  /// **'Blue'**
  String get m66d12fb992;

  /// Системная
  ///
  /// In en, this message translates to:
  /// **'System'**
  String get m3860f59770;

  /// Системное уменьшение движения имеет приоритет
  ///
  /// In en, this message translates to:
  /// **'System motion reduction takes priority'**
  String get m9ea191ae12;

  /// Скачать Path of Building
  ///
  /// In en, this message translates to:
  /// **'Download Path of Building'**
  String get me7d43ecc6d;

  /// Скачать PoB MCP
  ///
  /// In en, this message translates to:
  /// **'Download PoB MCP'**
  String get m0c90d97433;

  /// Скачать обновление
  ///
  /// In en, this message translates to:
  /// **'Download update'**
  String get m0a8113a0b9;

  /// Скопировать
  ///
  /// In en, this message translates to:
  /// **'Copy'**
  String get mf02956c165;

  /// Скопировать XML
  ///
  /// In en, this message translates to:
  /// **'Copy XML'**
  String get m332899f398;

  /// Скопировать диагностику
  ///
  /// In en, this message translates to:
  /// **'Copy diagnostics'**
  String get m1fbb2aeab9;

  /// Скопировать код PoB
  ///
  /// In en, this message translates to:
  /// **'Copy PoB code'**
  String get m5dc92cdf64;

  /// Скопировать параметры подключения к pob2mcp
  ///
  /// In en, this message translates to:
  /// **'Copy the connection settings for pob2mcp'**
  String get m0b087c396a;

  /// Скопировать ссылку
  ///
  /// In en, this message translates to:
  /// **'Copy link'**
  String get m8d81013698;

  /// Скопируйте предмет из игры или PoB
  ///
  /// In en, this message translates to:
  /// **'Copy an item from the game or PoB'**
  String get m052e3a8cc9;

  /// Скорость
  ///
  /// In en, this message translates to:
  /// **'Speed'**
  String get m70e98e3214;

  /// Скорость атак и чар
  ///
  /// In en, this message translates to:
  /// **'Attack/Cast Speed'**
  String get m43d758cbe5;

  /// Скорость передвижения
  ///
  /// In en, this message translates to:
  /// **'Move speed'**
  String get mf99463341e;

  /// Следующий этап
  ///
  /// In en, this message translates to:
  /// **'Next milestone'**
  String get m601663f0e2;

  /// Слишком большая иконка
  ///
  /// In en, this message translates to:
  /// **'Icon is too big'**
  String get m09b17c9d35;

  /// Слишком много перенаправлений
  ///
  /// In en, this message translates to:
  /// **'Too many redirects'**
  String get m126aa994ee;

  /// Смена класса требует соединения или сброса дерева
  ///
  /// In en, this message translates to:
  /// **'Changing class requires connecting or resetting the tree'**
  String get md3dbbaea9b;

  /// Сменить класс или восхождение
  ///
  /// In en, this message translates to:
  /// **'Change class or ascendancy'**
  String get mba5ec4071c;

  /// Сначала откройте сборку.
  ///
  /// In en, this message translates to:
  /// **'Open a build first.'**
  String get m93e0cd3908;

  /// Сначала отпустите кнопку MCP.
  ///
  /// In en, this message translates to:
  /// **'Release the MCP mouse button first.'**
  String get m805e9b0027;

  /// Сначала получите актуальный отчёт сборки через pob_check_build.
  ///
  /// In en, this message translates to:
  /// **'First get the latest build report via pob_check_build.'**
  String get m70a5cadc50;

  /// Сначала создайте или откройте сборку.
  ///
  /// In en, this message translates to:
  /// **'Create or open a build first.'**
  String get m19d9e93773;

  /// Сначала уберите камни поддержки
  ///
  /// In en, this message translates to:
  /// **'Remove support gems first'**
  String get m59b50cc146;

  /// Снимутся
  ///
  /// In en, this message translates to:
  /// **'Removed'**
  String get m5ebbc9d7a5;

  /// Снять
  ///
  /// In en, this message translates to:
  /// **'Unequip'**
  String get md4b51f7a04;

  /// Снять пассив
  ///
  /// In en, this message translates to:
  /// **'Refund passive'**
  String get mcf5e71cc14;

  /// Собственные свойства
  ///
  /// In en, this message translates to:
  /// **'Own properties'**
  String get mf3f1d96087;

  /// Соединение восстановлено
  ///
  /// In en, this message translates to:
  /// **'Connection restored'**
  String get m2cdbcd559d;

  /// Соединение может потратить пассивные очки. Сброс снимет все назначенные узлы текущего дерева.
  ///
  /// In en, this message translates to:
  /// **'Connecting may spend passive points. Resetting removes all allocated nodes in the current tree.'**
  String get m7d3f9a98b5;

  /// Соединение с Lua прервано
  ///
  /// In en, this message translates to:
  /// **'Connection to Lua lost'**
  String get m9071a1a6f4;

  /// Соединить дерево
  ///
  /// In en, this message translates to:
  /// **'Connect tree'**
  String get mfad90441a7;

  /// Создайте персонажа или откройте XML из PoB. Все показатели рассчитает Lua.
  ///
  /// In en, this message translates to:
  /// **'Create a character or open an XML build from PoB. Lua will calculate all stats.'**
  String get m7ab8e7349a;

  /// Создайте персонажа или откройте XML из PoB. Успешные расчёты сохраняются автоматически.
  ///
  /// In en, this message translates to:
  /// **'Create a character or open an XML build from PoB. Successful calculations are saved automatically.'**
  String get mb724f3e4cd;

  /// Создана копия сборки.
  ///
  /// In en, this message translates to:
  /// **'Build copy created.'**
  String get m854b38a710;

  /// Создать копию
  ///
  /// In en, this message translates to:
  /// **'Create a copy'**
  String get mc42ccf5a81;

  /// Создать новую сессию
  ///
  /// In en, this message translates to:
  /// **'Create a new session'**
  String get m9da159743e;

  /// Создать сборку
  ///
  /// In en, this message translates to:
  /// **'Create build'**
  String get md79906423b;

  /// Сопротивления
  ///
  /// In en, this message translates to:
  /// **'Resistances'**
  String get m62bb423bd3;

  /// Состав группы изменился; повторите перенос
  ///
  /// In en, this message translates to:
  /// **'The composition of the group has changed; repeat the transfer'**
  String get mcd4e66880d;

  /// Состояние интерфейса устарело. Запросите snapshot заново.
  ///
  /// In en, this message translates to:
  /// **'The interface state is stale. Request a new snapshot.'**
  String get mc152c120ef;

  /// Состояния противника
  ///
  /// In en, this message translates to:
  /// **'Enemy conditions'**
  String get m3ea1ec33fe;

  /// Сохранение…
  ///
  /// In en, this message translates to:
  /// **'Saving…'**
  String get mbd97450c85;

  /// Сохранено
  ///
  /// In en, this message translates to:
  /// **'Saved'**
  String get m2fe8f2fd72;

  /// Сохранить
  ///
  /// In en, this message translates to:
  /// **'Save'**
  String get mb4d30cae52;

  /// Сохранить XML
  ///
  /// In en, this message translates to:
  /// **'Save XML'**
  String get mf86539cea6;

  /// Сохранить и рассчитать
  ///
  /// In en, this message translates to:
  /// **'Save and calculate'**
  String get m9af7509a85;

  /// Сохранить этап
  ///
  /// In en, this message translates to:
  /// **'Save milestone'**
  String get mfca5aabf85;

  /// Сочетание уже используется: {p0}
  ///
  /// In en, this message translates to:
  /// **'Combination already in use: {p0}'**
  String md7dfb40adb(String p0);

  /// Спецификация дерева {p0}
  ///
  /// In en, this message translates to:
  /// **'Tree setup {p0}'**
  String mf534a9d6b4(String p0);

  /// Список покупок
  ///
  /// In en, this message translates to:
  /// **'Shopping list'**
  String get m651f75da98;

  /// Сравнение поддержек
  ///
  /// In en, this message translates to:
  /// **'Support comparison'**
  String get macf3060cc3;

  /// Сравнение путей
  ///
  /// In en, this message translates to:
  /// **'Path comparison'**
  String get me953a11402;

  /// Сравнение сборок
  ///
  /// In en, this message translates to:
  /// **'Build comparison'**
  String get m55e18d4647;

  /// Сравнение этапов
  ///
  /// In en, this message translates to:
  /// **'Compare milestones'**
  String get m868f6bf490;

  /// Сравнить поддержки
  ///
  /// In en, this message translates to:
  /// **'Compare supports'**
  String get m18a29a98fa;

  /// Сравнить пути
  ///
  /// In en, this message translates to:
  /// **'Compare paths'**
  String get m043dd5eab1;

  /// Сравнить с другим этапом
  ///
  /// In en, this message translates to:
  /// **'Compare with another milestone'**
  String get m42098f4d60;

  /// Сравнить сборки
  ///
  /// In en, this message translates to:
  /// **'Compare builds'**
  String get m9dba47b33c;

  /// Средний удар
  ///
  /// In en, this message translates to:
  /// **'Average Hit'**
  String get mc4268e6843;

  /// Средний урон
  ///
  /// In en, this message translates to:
  /// **'Average damage'**
  String get ma775dcaa51;

  /// Ссылка или код PoB
  ///
  /// In en, this message translates to:
  /// **'Link or PoB code'**
  String get m57f9da1c61;

  /// Стабильных выпусков пока нет
  ///
  /// In en, this message translates to:
  /// **'No stable releases yet'**
  String get m91d6208508;

  /// Стало
  ///
  /// In en, this message translates to:
  /// **'After'**
  String get md3ae3e1986;

  /// Стандартная папка PoB не найдена. Выберите папку вручную.
  ///
  /// In en, this message translates to:
  /// **'The default PoB folder was not found. Choose a folder manually.'**
  String get mabdae6b126;

  /// Страница выпусков
  ///
  /// In en, this message translates to:
  /// **'Releases page'**
  String get mf7eaffec2f;

  /// Стрельба
  ///
  /// In en, this message translates to:
  /// **'Archery'**
  String get m4a4e112cd2;

  /// Суммарные свойства
  ///
  /// In en, this message translates to:
  /// **'Summary properties'**
  String get m4ef88e033d;

  /// Суммарный DPS
  ///
  /// In en, this message translates to:
  /// **'Combined DPS'**
  String get m98b6085914;

  /// Текст предмета
  ///
  /// In en, this message translates to:
  /// **'Item text'**
  String get mcda85a1ad9;

  /// Тема
  ///
  /// In en, this message translates to:
  /// **'Theme'**
  String get m682f961a07;

  /// Тип противника
  ///
  /// In en, this message translates to:
  /// **'Enemy type'**
  String get m7242065c34;

  /// Тип условия пока не поддерживается
  ///
  /// In en, this message translates to:
  /// **'Condition type is not yet supported'**
  String get m0472e6790c;

  /// Только в сети
  ///
  /// In en, this message translates to:
  /// **'Online only'**
  String get m0ba4c8c62f;

  /// Торговля
  ///
  /// In en, this message translates to:
  /// **'Trade'**
  String get mefaf68e3d8;

  /// Тёмная
  ///
  /// In en, this message translates to:
  /// **'Dark'**
  String get m1eecfcaa7b;

  /// У перенаправления нет адреса
  ///
  /// In en, this message translates to:
  /// **'Redirect has no address'**
  String get m2ec842e2f5;

  /// У узла нет доступных эффектов мастерства.
  ///
  /// In en, this message translates to:
  /// **'This node has no available mastery effects.'**
  String get m906bf51bc3;

  /// Убрать
  ///
  /// In en, this message translates to:
  /// **'Remove'**
  String get m07cb650874;

  /// Убрать камень
  ///
  /// In en, this message translates to:
  /// **'Remove gem'**
  String get m94fde688e0;

  /// Убрать сочетание
  ///
  /// In en, this message translates to:
  /// **'Remove combination'**
  String get mcfa3d536f8;

  /// Увеличить интерфейс
  ///
  /// In en, this message translates to:
  /// **'Enlarge interface'**
  String get mcacf1f7fd0;

  /// Удалено: {p0} байт
  ///
  /// In en, this message translates to:
  /// **'Removed: {p0} bytes'**
  String mab4e553a75(String p0);

  /// Удалить
  ///
  /// In en, this message translates to:
  /// **'Delete'**
  String get mbe99b13612;

  /// Удалить сборку
  ///
  /// In en, this message translates to:
  /// **'Delete build'**
  String get m9ba95f357c;

  /// Удалить сборку?
  ///
  /// In en, this message translates to:
  /// **'Delete this build?'**
  String get mb3157cbf2b;

  /// Удалить умение
  ///
  /// In en, this message translates to:
  /// **'Remove skill'**
  String get m1c89558239;

  /// Удалить этап
  ///
  /// In en, this message translates to:
  /// **'Delete milestone'**
  String get md9dc2e9ec2;

  /// Узел
  ///
  /// In en, this message translates to:
  /// **'Node'**
  String get me77a383ee5;

  /// Узел не изменит показатели.
  ///
  /// In en, this message translates to:
  /// **'No changes.'**
  String get m8cf5c33b30;

  /// Узлы
  ///
  /// In en, this message translates to:
  /// **'Nodes'**
  String get mf3a46c2f2b;

  /// Узлы без изменений
  ///
  /// In en, this message translates to:
  /// **'No node changes'**
  String get m66e6ee7733;

  /// Укажите discard=true для отмены ввода или сохраните форму.
  ///
  /// In en, this message translates to:
  /// **'Use discard=true to discard the input, or save the form.'**
  String get mdb39b8ca05;

  /// Укажите {p0}.
  ///
  /// In en, this message translates to:
  /// **'Specify {p0}.'**
  String ma9ea6a77a9(String p0);

  /// Укажите папку PoB вручную или попробуйте найти её по стандартному пути.
  ///
  /// In en, this message translates to:
  /// **'Choose the PoB folder manually or look in the default location.'**
  String get mb68ab7d79e;

  /// Укажите число от 1 до 200
  ///
  /// In en, this message translates to:
  /// **'Specify a number from 1 to 200'**
  String get mdba310a980;

  /// Уклонение
  ///
  /// In en, this message translates to:
  /// **'Evasion'**
  String get mdf00fd3d66;

  /// Умение для подбора поддержек
  ///
  /// In en, this message translates to:
  /// **'Skill for support suggestions'**
  String get mdca021ee93;

  /// Умение не выбрано
  ///
  /// In en, this message translates to:
  /// **'Skill not selected'**
  String get m1a92bc6899;

  /// Умения
  ///
  /// In en, this message translates to:
  /// **'Skills'**
  String get ma0c169b941;

  /// Умения ещё не добавлены
  ///
  /// In en, this message translates to:
  /// **'Skills have not been added yet'**
  String get m8af375dfe7;

  /// Умения связи
  ///
  /// In en, this message translates to:
  /// **'Link skills'**
  String get m4be56d0423;

  /// Уменьшить интерфейс
  ///
  /// In en, this message translates to:
  /// **'Make the interface smaller'**
  String get m7eac5d04d3;

  /// Ур. {p0} · {p1}%
  ///
  /// In en, this message translates to:
  /// **'Lv. {p0} · {p1}%'**
  String m39a93dd212(String p0, String p1);

  /// Уровень
  ///
  /// In en, this message translates to:
  /// **'Level'**
  String get m7f67af3d6c;

  /// Уровень {p0}
  ///
  /// In en, this message translates to:
  /// **'Level {p0}'**
  String m7ae0591157(String p0);

  /// Уровень {p0} · качество {p1} %
  ///
  /// In en, this message translates to:
  /// **'Level {p0} · quality {p1} %'**
  String m88f6fabbe9(String p0, String p1);

  /// Уровень и дерево
  ///
  /// In en, this message translates to:
  /// **'Level and passive tree'**
  String get m2ef9d59a72;

  /// Уровень и качество должны быть целыми числами
  ///
  /// In en, this message translates to:
  /// **'Level and quality must be integers'**
  String get mbb0ceac2d1;

  /// Уровень персонажа
  ///
  /// In en, this message translates to:
  /// **'Character level'**
  String get m6b99447edb;

  /// Уровень персонажа: {p0}
  ///
  /// In en, this message translates to:
  /// **'Character level: {p0}'**
  String maa52e33902(String p0);

  /// Уровень противника
  ///
  /// In en, this message translates to:
  /// **'Enemy level'**
  String get mecb350422f;

  /// Урон
  ///
  /// In en, this message translates to:
  /// **'Damage'**
  String get m5883e88858;

  /// Урон / защита
  ///
  /// In en, this message translates to:
  /// **'Offence/Defence'**
  String get m9c6708a566;

  /// Условия
  ///
  /// In en, this message translates to:
  /// **'Configuration'**
  String get m908b6d3a83;

  /// Условия не найдены
  ///
  /// In en, this message translates to:
  /// **'Conditions not found'**
  String get m288545991b;

  /// Условия расчёта
  ///
  /// In en, this message translates to:
  /// **'Calculation conditions'**
  String get m7186793dd5;

  /// Условия расчёта и настройки группы берутся из первой сборки.
  ///
  /// In en, this message translates to:
  /// **'Calculation settings and skill group settings come from the first build.'**
  String get mec1443af90;

  /// Установите компоненты и подключите Lua
  ///
  /// In en, this message translates to:
  /// **'Install components and connect Lua'**
  String get m720408ab97;

  /// Установите компоненты, чтобы открыть сборку и получить настоящий расчёт.
  ///
  /// In en, this message translates to:
  /// **'Install the components to open a build and calculate it with Lua.'**
  String get m4d9acf3506;

  /// Установить данные PoB
  ///
  /// In en, this message translates to:
  /// **'Install PoB data'**
  String get m750e822c58;

  /// Установить компоненты
  ///
  /// In en, this message translates to:
  /// **'Install components'**
  String get mfdeaa71380;

  /// Установлена актуальная версия
  ///
  /// In en, this message translates to:
  /// **'Current version installed'**
  String get mfcb7c67f91;

  /// Установлена актуальная версия движка
  ///
  /// In en, this message translates to:
  /// **'The engine is up to date'**
  String get m3a77f812b1;

  /// Установлена версия {p0}
  ///
  /// In en, this message translates to:
  /// **'Version {p0} installed'**
  String m44150e69ff(String p0);

  /// Установлена: {p0}
  ///
  /// In en, this message translates to:
  /// **'Installed: {p0}'**
  String mff8616cb20(String p0);

  /// Установленная версия не найдена
  ///
  /// In en, this message translates to:
  /// **'Installed version not found'**
  String get m1bff3dd3a5;

  /// Установленная пара компонентов проверена и подключена
  ///
  /// In en, this message translates to:
  /// **'The installed pair of components is checked and connected'**
  String get m45b81fa451;

  /// Установлено поддержек:
  ///
  /// In en, this message translates to:
  /// **'Supports installed:'**
  String get m2d56da6df4;

  /// Файл или папка изменились после предпросмотра.
  ///
  /// In en, this message translates to:
  /// **'The file or folder has changed since the preview.'**
  String get mb4dd85a98a;

  /// Файл обновления не имеет проверяемой контрольной суммы
  ///
  /// In en, this message translates to:
  /// **'The update file does not have a verifiable checksum'**
  String get m64bd568b72;

  /// Файл сборки изменился. Проверьте версии перед переподключением.
  ///
  /// In en, this message translates to:
  /// **'The build file has changed. Check both versions before reconnecting.'**
  String get m0ae0be6b7f;

  /// Файл существует. Для замены укажите overwrite=true.
  ///
  /// In en, this message translates to:
  /// **'The file exists. To replace, specify overwrite=true.'**
  String get ma6b9ff9cd6;

  /// Фиолетовый
  ///
  /// In en, this message translates to:
  /// **'Purple'**
  String get m4aed2cd288;

  /// Флакон здоровья
  ///
  /// In en, this message translates to:
  /// **'Life flask'**
  String get md8a38f5bc2;

  /// Флакон маны
  ///
  /// In en, this message translates to:
  /// **'Mana flask'**
  String get m5d2173db9c;

  /// Хаос
  ///
  /// In en, this message translates to:
  /// **'Chaos'**
  String get m62d8c4932b;

  /// Характеристика
  ///
  /// In en, this message translates to:
  /// **'Attribute'**
  String get mcf8ae48616;

  /// Характеристики
  ///
  /// In en, this message translates to:
  /// **'Characteristics'**
  String get ma07ca1b396;

  /// Холод
  ///
  /// In en, this message translates to:
  /// **'Cold'**
  String get m8295a5b3a5;

  /// Цвет подсветки
  ///
  /// In en, this message translates to:
  /// **'Accent color'**
  String get m06984c12fe;

  /// ЧИСЛА И ПРАВИЛА · LUA POB
  ///
  /// In en, this message translates to:
  /// **'NUMBERS AND RULES · LUA POB'**
  String get mb88cddfeb4;

  /// Частичный расчёт
  ///
  /// In en, this message translates to:
  /// **'Partial calculation'**
  String get mf381d2d571;

  /// Часть данных занята или недоступна.
  ///
  /// In en, this message translates to:
  /// **'Some of the data is busy or unavailable.'**
  String get m9c8371b55d;

  /// Часть иконок недоступна: {p0}
  ///
  /// In en, this message translates to:
  /// **'Some icons are unavailable: {p0}'**
  String m913d7f855b(String p0);

  /// Часть умения
  ///
  /// In en, this message translates to:
  /// **'Skill part'**
  String get mdab05cc16d;

  /// Читаем версию движка…
  ///
  /// In en, this message translates to:
  /// **'Reading engine version…'**
  String get m3eaf0b57cf;

  /// Что осталось до следующего этапа?
  ///
  /// In en, this message translates to:
  /// **'What remains before the next stage?'**
  String get me24055fecd;

  /// Что применить из этапа?
  ///
  /// In en, this message translates to:
  /// **'What should this milestone apply?'**
  String get m2b7ec4a283;

  /// Шанс блока
  ///
  /// In en, this message translates to:
  /// **'Block Chance'**
  String get mbc55227299;

  /// Шанс блока чар
  ///
  /// In en, this message translates to:
  /// **'Spell Block Chance'**
  String get m7b138318fe;

  /// Шанс заморозки
  ///
  /// In en, this message translates to:
  /// **'Freeze Chance'**
  String get m9c10fb432b;

  /// Шанс критического удара
  ///
  /// In en, this message translates to:
  /// **'Crit Chance'**
  String get mdf8f3ab9d3;

  /// Шанс кровотечения
  ///
  /// In en, this message translates to:
  /// **'Bleed Chance'**
  String get mc82be563bc;

  /// Шанс поджога
  ///
  /// In en, this message translates to:
  /// **'Ignite Chance'**
  String get mdd380bd057;

  /// Шанс попадания
  ///
  /// In en, this message translates to:
  /// **'Chance to hit'**
  String get m75198457b7;

  /// Шанс шока
  ///
  /// In en, this message translates to:
  /// **'Shock Chance'**
  String get m59245fe8a4;

  /// Шлем
  ///
  /// In en, this message translates to:
  /// **'Helmet'**
  String get m53d8cdfa9d;

  /// Штраф сопротивлений
  ///
  /// In en, this message translates to:
  /// **'Resistance penalty'**
  String get me43836c564;

  /// Щит
  ///
  /// In en, this message translates to:
  /// **'Shield'**
  String get mf2518d913d;

  /// Экипировка
  ///
  /// In en, this message translates to:
  /// **'Equipment'**
  String get m0b5051e1b2;

  /// Экспорт XML
  ///
  /// In en, this message translates to:
  /// **'Export XML'**
  String get mae1df2993a;

  /// Элемент интерфейса больше недоступен.
  ///
  /// In en, this message translates to:
  /// **'The interface element is no longer available.'**
  String get m476baab3aa;

  /// Энергощит
  ///
  /// In en, this message translates to:
  /// **'Energy Shield'**
  String get mf49983ccf6;

  /// Эта копия запущена без установщика или из каталога без права записи. Установите новую версию со страницы выпусков.
  ///
  /// In en, this message translates to:
  /// **'This copy was launched without an installer or from a non-writable directory. Install the new version from the releases page.'**
  String get m2b2c6df514;

  /// Эта поддержка не подходит выбранному умению
  ///
  /// In en, this message translates to:
  /// **'This support does not match the selected skill'**
  String get m902b19aeea;

  /// Эта сборка уже есть в библиотеке PoB. Выберите другое имя для копии.
  ///
  /// In en, this message translates to:
  /// **'This build is already in the PoB library. Choose another name for the copy.'**
  String get mdfa94e9fd6;

  /// Этап завершён
  ///
  /// In en, this message translates to:
  /// **'Milestone completed'**
  String get mf6a53b4da2;

  /// Эти настройки влияют на показатели сборки
  ///
  /// In en, this message translates to:
  /// **'These settings affect build stats'**
  String get mca16b5fe71;

  /// Этот узел даст:
  ///
  /// In en, this message translates to:
  /// **'Allocating this node will give you:'**
  String get m2709d16555;

  /// Этот узел и путь к нему дадут:
  ///
  /// In en, this message translates to:
  /// **'Allocating this node and all nodes leading to it will give you:'**
  String get m428f165db1;

  /// Эффект
  ///
  /// In en, this message translates to:
  /// **'Effect'**
  String get me39133631f;

  /// Эффект мастерства {p0}
  ///
  /// In en, this message translates to:
  /// **'Mastery effect {p0}'**
  String m026f42945f(String p0);

  /// Эффект мастерства не сохранён
  ///
  /// In en, this message translates to:
  /// **'The mastery effect was not saved'**
  String get m08658b2273;

  /// Эффективное здоровье
  ///
  /// In en, this message translates to:
  /// **'Effective Hit Pool'**
  String get mf83e6d742f;

  /// Эффекты союзников
  ///
  /// In en, this message translates to:
  /// **'Ally effects'**
  String get md5f8b68df1;

  /// Явные свойства
  ///
  /// In en, this message translates to:
  /// **'Explicit properties'**
  String get m612d4e1470;

  /// Язык
  ///
  /// In en, this message translates to:
  /// **'Language'**
  String get m5bd57038db;

  /// нет
  ///
  /// In en, this message translates to:
  /// **'no'**
  String get mdc9337ff5b;

  /// ур. {p0}
  ///
  /// In en, this message translates to:
  /// **'lvl. {p0}'**
  String mfc1f7cd547(String p0);

  /// урон в секунду
  ///
  /// In en, this message translates to:
  /// **'damage per second'**
  String get m85436c1ab1;
}

class _AppLocalizationsDelegate
    extends LocalizationsDelegate<AppLocalizations> {
  const _AppLocalizationsDelegate();

  @override
  Future<AppLocalizations> load(Locale locale) {
    return SynchronousFuture<AppLocalizations>(lookupAppLocalizations(locale));
  }

  @override
  bool isSupported(Locale locale) => <String>[
    'de',
    'en',
    'es',
    'fr',
    'ja',
    'ko',
    'pt',
    'ru',
    'th',
    'zh',
  ].contains(locale.languageCode);

  @override
  bool shouldReload(_AppLocalizationsDelegate old) => false;
}

AppLocalizations lookupAppLocalizations(Locale locale) {
  // Lookup logic when language+script codes are specified.
  switch (locale.languageCode) {
    case 'zh':
      {
        switch (locale.scriptCode) {
          case 'Hant':
            return AppLocalizationsZhHant();
        }
        break;
      }
  }

  // Lookup logic when language+country codes are specified.
  switch (locale.languageCode) {
    case 'pt':
      {
        switch (locale.countryCode) {
          case 'BR':
            return AppLocalizationsPtBr();
        }
        break;
      }
  }

  // Lookup logic when only language code is specified.
  switch (locale.languageCode) {
    case 'de':
      return AppLocalizationsDe();
    case 'en':
      return AppLocalizationsEn();
    case 'es':
      return AppLocalizationsEs();
    case 'fr':
      return AppLocalizationsFr();
    case 'ja':
      return AppLocalizationsJa();
    case 'ko':
      return AppLocalizationsKo();
    case 'pt':
      return AppLocalizationsPt();
    case 'ru':
      return AppLocalizationsRu();
    case 'th':
      return AppLocalizationsTh();
    case 'zh':
      return AppLocalizationsZh();
  }

  throw FlutterError(
    'AppLocalizations.delegate failed to load unsupported locale "$locale". This is likely '
    'an issue with the localizations generation tool. Please file an issue '
    'on GitHub with a reproducible sample app and the gen-l10n configuration '
    'that was used.',
  );
}
