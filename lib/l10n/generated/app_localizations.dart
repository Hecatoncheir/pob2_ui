// Flutter 3.50 генерирует список делегатов со старыми API Material и Cupertino.
// ignore_for_file: deprecated_member_use

import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';
import 'package:material_ui/material_ui.dart' show GlobalMaterialLocalizations;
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
  /// GlobalMaterialLocalizations.delegates.
  ///
  /// Additional delegates can be added by appending to this list in
  /// MaterialApp. This list does not have to be used at all if a custom list
  /// of delegates is preferred or required.
  static const List<LocalizationsDelegate<dynamic>> localizationsDelegates =
      <LocalizationsDelegate<dynamic>>[
        delegate,
        ...GlobalMaterialLocalizations.delegates,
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

  ///  · вручную
  ///
  /// In en, this message translates to:
  /// **' · вручную'**
  String get m3e3021cc1b;

  ///  · итог задан вручную
  ///
  /// In en, this message translates to:
  /// **' · итог задан вручную'**
  String get m153e5501c4;

  ///  · по умолчанию
  ///
  /// In en, this message translates to:
  /// **' · по умолчанию'**
  String get mf806c3dc73;

  ///  · с поправками карты
  ///
  /// In en, this message translates to:
  /// **' · с поправками карты'**
  String get mcf26eb8617;

  ///  · шаблон GGG
  ///
  /// In en, this message translates to:
  /// **' · шаблон GGG'**
  String get med561ecfbc;

  ///  м
  ///
  /// In en, this message translates to:
  /// **' м'**
  String get mbf2cef53b5;

  ///  на всех этапах
  ///
  /// In en, this message translates to:
  /// **' на всех этапах'**
  String get md947b52fed;

  ///  с
  ///
  /// In en, this message translates to:
  /// **' с'**
  String get mddae8eb8bf;

  /// + Дух
  ///
  /// In en, this message translates to:
  /// **'+ Дух'**
  String get m49de42d331;

  /// + Здоровье
  ///
  /// In en, this message translates to:
  /// **'+ Здоровье'**
  String get ma747ca0a9e;

  /// + Интеллект
  ///
  /// In en, this message translates to:
  /// **'+ Интеллект'**
  String get m4dac97c3b3;

  /// + Ловкость
  ///
  /// In en, this message translates to:
  /// **'+ Ловкость'**
  String get m98c9cf4e85;

  /// + Мана
  ///
  /// In en, this message translates to:
  /// **'+ Мана'**
  String get m6c144bed38;

  /// + Сила
  ///
  /// In en, this message translates to:
  /// **'+ Сила'**
  String get m4372086014;

  /// +{p0} очк.
  ///
  /// In en, this message translates to:
  /// **'+{p0} очк.'**
  String m7a414a4787(String p0);

  /// CLI, MCP и приложение видят одну сессию. После подключения можно открыть общий XML и изменить уровень персонажа.
  ///
  /// In en, this message translates to:
  /// **'CLI, MCP and the app share a session. Connect to open the shared XML and change the character level.'**
  String get mf070207e99;

  /// DPS выбранной части
  ///
  /// In en, this message translates to:
  /// **'Selected part DPS'**
  String get md2a401604c;

  /// DPS выбранной части показывает урон при длительном применении без пауз из-за нехватки ресурсов. DPS ротации учитывает все включённые группы, задержки и расход ресурсов за выбранное время.
  ///
  /// In en, this message translates to:
  /// **'Selected part DPS assumes sustained use with sufficient resources. Rotation DPS accounts for all included groups, delays and resource costs over the selected time.'**
  String get mafc2188f33;

  /// DPS до
  ///
  /// In en, this message translates to:
  /// **'DPS before'**
  String get m8c9a654b8c;

  /// DPS до защиты цели, одно попадание
  ///
  /// In en, this message translates to:
  /// **'DPS до защиты цели, одно попадание'**
  String get m70825cd403;

  /// DPS дополнительного взрыва
  ///
  /// In en, this message translates to:
  /// **'Secondary explosion DPS'**
  String get mf38399a957;

  /// DPS кровотечения
  ///
  /// In en, this message translates to:
  /// **'Bleed DPS'**
  String get m4577961ef0;

  /// DPS на очко
  ///
  /// In en, this message translates to:
  /// **'DPS на очко'**
  String get m19e0251128;

  /// DPS одного попадания ·
  ///
  /// In en, this message translates to:
  /// **'DPS одного попадания · '**
  String get m1c0d43548c;

  /// DPS одного снаряда при контакте
  ///
  /// In en, this message translates to:
  /// **'Single projectile contact DPS'**
  String get m7f3cdc2f4c;

  /// DPS основного умения
  ///
  /// In en, this message translates to:
  /// **'DPS основного умения'**
  String get md6b99443d2;

  /// DPS от Нечестивой мощи
  ///
  /// In en, this message translates to:
  /// **'DPS from Unholy Might'**
  String get me51a2e36d9;

  /// DPS отравления
  ///
  /// In en, this message translates to:
  /// **'Poison DPS'**
  String get m702f584eba;

  /// DPS по лог. шкале
  ///
  /// In en, this message translates to:
  /// **'DPS по лог. шкале'**
  String get m4c2c148bf2;

  /// DPS поджога
  ///
  /// In en, this message translates to:
  /// **'Ignite DPS'**
  String get m1f133cb415;

  /// DPS попаданий по цели
  ///
  /// In en, this message translates to:
  /// **'DPS попаданий по цели'**
  String get m13cd1fe98b;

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

  /// DPS прямых попаданий
  ///
  /// In en, this message translates to:
  /// **'Direct hit DPS'**
  String get m9a01241b71;

  /// DPS ротации
  ///
  /// In en, this message translates to:
  /// **'DPS ротации'**
  String get m99dc44d33c;

  /// DPS ротации · {p0}
  ///
  /// In en, this message translates to:
  /// **'DPS ротации · {p0}'**
  String ma59791ad09(String p0);

  /// DPS ротации не рассчитан
  ///
  /// In en, this message translates to:
  /// **'DPS ротации не рассчитан'**
  String get mc537452b1e;

  /// DPS состояний умения
  ///
  /// In en, this message translates to:
  /// **'DPS состояний умения'**
  String get mb9a289c3e2;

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

  /// EHP на очко
  ///
  /// In en, this message translates to:
  /// **'EHP на очко'**
  String get mafdfa0e3dd;

  /// EHP учитывает блок, уклонение и отклонение в серии одинаковых ударов без восстановления. В таблице показан прошедший удар.
  ///
  /// In en, this message translates to:
  /// **'EHP учитывает блок, уклонение и отклонение в серии одинаковых ударов без восстановления. В таблице показан прошедший удар.'**
  String get mb2cb4230f0;

  /// GGG ещё не опубликовала почасовую сводку
  ///
  /// In en, this message translates to:
  /// **'GGG ещё не опубликовала почасовую сводку'**
  String get m59f39e7649;

  /// GGG не выдал разрешение на чтение персонажа.
  ///
  /// In en, this message translates to:
  /// **'GGG не выдал разрешение на чтение персонажа.'**
  String get m9b526d7fec;

  /// GGG не подтвердил доступ к персонажам.
  ///
  /// In en, this message translates to:
  /// **'GGG не подтвердил доступ к персонажам.'**
  String get mdc9e672ce1;

  /// GGG отклонил запрос. Проверьте client_id, адрес возврата и разрешение account:characters.
  ///
  /// In en, this message translates to:
  /// **'GGG отклонил запрос. Проверьте client_id, адрес возврата и разрешение account:characters.'**
  String get ma9546e6538;

  /// HTTP-прокси
  ///
  /// In en, this message translates to:
  /// **'HTTP proxy'**
  String get m90c737452b;

  /// JSON без сети
  ///
  /// In en, this message translates to:
  /// **'JSON без сети'**
  String get mf39a2c2eff;

  /// PoB II · Автономный расчёт
  ///
  /// In en, this message translates to:
  /// **'PoB II · Автономный расчёт'**
  String get mfb44154ecc;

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

  /// PoB не найден. Выберите папку с приложением.
  ///
  /// In en, this message translates to:
  /// **'PoB was not found. Choose its application folder.'**
  String get m62db50eb37;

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

  /// ^(?:Rarity:\s*Unique|Редкость:\s*Уникальн)[^\r\n]*\r?\n([^\r\n]+)
  ///
  /// In en, this message translates to:
  /// **'^(?:Rarity:\\s*Unique|Редкость:\\s*Уникальн)[^\\r\\n]*\\r?\\n([^\\r\\n]+)'**
  String get mc70a632d99;

  /// ^\s*(rune sockets|гнёзда рун|руна|rune)\s*:
  ///
  /// In en, this message translates to:
  /// **'^\\s*(rune sockets|гнёзда рун|руна|rune)\\s*:'**
  String get m81c7bcfbf3;

  /// pob2mcp может править сборки, управлять библиотекой, файлами, компонентами и приложением. Если вы смените сборку вручную, доступ отключится.
  ///
  /// In en, this message translates to:
  /// **'pob2mcp can edit builds and manage the library, files, components and application. Switching builds manually disables access.'**
  String get m48b85b75c4;

  /// {p0} UTC · {p1} ex за 1 div
  ///
  /// In en, this message translates to:
  /// **'{p0} UTC · {p1} ex за 1 div'**
  String m9866dd8f7c(String p0, String p1);

  /// {p0} · {p1}
  /// Броня {p2} · Уклонение {p3} · Щит {p4}
  ///
  /// In en, this message translates to:
  /// **'{p0} · {p1}\nБроня {p2} · Уклонение {p3} · Щит {p4}'**
  String m8f4f2b8df1(String p0, String p1, String p2, String p3, String p4);

  /// {p0} · {p1} / {p2} · не хватает {p3}
  ///
  /// In en, this message translates to:
  /// **'{p0} · {p1} / {p2} · не хватает {p3}'**
  String m0f9f791b0d(String p0, String p1, String p2, String p3);

  /// {p0} · {p1}–{p2} с · {p3} %
  ///
  /// In en, this message translates to:
  /// **'{p0} · {p1}–{p2} с · {p3} %'**
  String m1277be312b(String p0, String p1, String p2, String p3);

  /// {p0} · авто
  ///
  /// In en, this message translates to:
  /// **'{p0} · авто'**
  String m448a70a596(String p0);

  /// {p0} · вклад в DPS
  ///
  /// In en, this message translates to:
  /// **'{p0} · вклад в DPS'**
  String m3118d82991(String p0);

  /// {p0} · до ограничения
  ///
  /// In en, this message translates to:
  /// **'{p0} · uncapped'**
  String md9039dfbeb(String p0);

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

  /// {p0} · суммарно и на одно очко
  ///
  /// In en, this message translates to:
  /// **'{p0} · суммарно и на одно очко'**
  String m05c230fd38(String p0);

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

  /// {p0} из 50 · Вставляйте выбранные предметы и цены вручную. Наличие и цены на сайте могут измениться.
  ///
  /// In en, this message translates to:
  /// **'{p0} из 50 · Вставляйте выбранные предметы и цены вручную. Наличие и цены на сайте могут измениться.'**
  String md509ae06cf(String p0);

  /// {p0} п. п.
  ///
  /// In en, this message translates to:
  /// **'{p0} п. п.'**
  String m5cda1b8ea0(String p0);

  /// {p0} с
  ///
  /// In en, this message translates to:
  /// **'{p0} с'**
  String mbaf1ec7874(String p0);

  /// {p0} с · {p1} · {p2}
  ///
  /// In en, this message translates to:
  /// **'{p0} с · {p1} · {p2}'**
  String m801c64f111(String p0, String p1, String p2);

  /// {p0} №{p1} · +{p2} за {p3} очк. · {p4}
  ///
  /// In en, this message translates to:
  /// **'{p0} №{p1} · +{p2} за {p3} очк. · {p4}'**
  String mc9ae3d8882(String p0, String p1, String p2, String p3, String p4);

  /// {p0}. Переподключение…
  ///
  /// In en, this message translates to:
  /// **'{p0}. Reconnecting...'**
  String m6bfd5c5a8f(String p0);

  /// {p0}. Ур. {p1} · {p2}
  ///
  /// In en, this message translates to:
  /// **'{p0}. Ур. {p1} · {p2}'**
  String med82d2005e(String p0, String p1, String p2);

  /// {p0}: потрачено {p1} из {p2} очков
  ///
  /// In en, this message translates to:
  /// **'{p0}: {p1} of {p2} points spent'**
  String mb7b217c429(String p0, String p1, String p2);

  /// {p0}к
  ///
  /// In en, this message translates to:
  /// **'{p0}к'**
  String m7365da03e0(String p0);

  /// {p0}м
  ///
  /// In en, this message translates to:
  /// **'{p0}м'**
  String m553e807ca3(String p0);

  /// {p0}–{p1} с · {p2}
  ///
  /// In en, this message translates to:
  /// **'{p0}–{p1} с · {p2}'**
  String mba4527230d(String p0, String p1, String p2);

  /// Авто · {p0}
  ///
  /// In en, this message translates to:
  /// **'Авто · {p0}'**
  String m1e2d243fd8(String p0);

  /// Авто · {p0}{p1}
  ///
  /// In en, this message translates to:
  /// **'Авто · {p0}{p1}'**
  String m29e6193888(String p0, String p1);

  /// Авто по уровню цели
  ///
  /// In en, this message translates to:
  /// **'Auto by target level'**
  String get m65606b8f10;

  /// Автоматически
  ///
  /// In en, this message translates to:
  /// **'Automatic'**
  String get m353cf589e9;

  /// Автоматически сотворено чар
  ///
  /// In en, this message translates to:
  /// **'Автоматически сотворено чар'**
  String get mdcef9f7398;

  /// Автономный план
  ///
  /// In en, this message translates to:
  /// **'Автономный план'**
  String get mef957ddae7;

  /// Автономный расчёт
  ///
  /// In en, this message translates to:
  /// **'Автономный расчёт'**
  String get m1760ab0cac;

  /// Адрес возврата
  ///
  /// In en, this message translates to:
  /// **'Адрес возврата'**
  String get m87c6eb8ae7;

  /// Адрес и порт
  ///
  /// In en, this message translates to:
  /// **'Address and port'**
  String get mfdee5c1897;

  /// Аккаунт GGG
  ///
  /// In en, this message translates to:
  /// **'Аккаунт GGG'**
  String get m26b8689f23;

  /// Активаций огненным умением
  ///
  /// In en, this message translates to:
  /// **'Активаций огненным умением'**
  String get md82f3ee405;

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

  /// Архив GGG {p0} · только дерево
  ///
  /// In en, this message translates to:
  /// **'Архив GGG {p0} · только дерево'**
  String mf240550099(String p0);

  /// Атак в секунду {p0} · Крит. шанс {p1}%
  ///
  /// In en, this message translates to:
  /// **'Атак в секунду {p0} · Крит. шанс {p1}%'**
  String md9fd104769(String p0, String p1);

  /// Атак оружием в секунду
  ///
  /// In en, this message translates to:
  /// **'Атак оружием в секунду'**
  String get mb5ba685b67;

  /// Атак приспешника в секунду
  ///
  /// In en, this message translates to:
  /// **'Атак приспешника в секунду'**
  String get m94f85adc75;

  /// Атака снарядом
  ///
  /// In en, this message translates to:
  /// **'Атака снарядом'**
  String get m8d9b384518;

  /// Атаки призванных существ
  ///
  /// In en, this message translates to:
  /// **'Summoned attacks'**
  String get m2fc29e2bb7;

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

  /// База
  ///
  /// In en, this message translates to:
  /// **'База'**
  String get m5f1da9518f;

  /// База не найдена. Выберите замену для этого слота.
  ///
  /// In en, this message translates to:
  /// **'Base type not found. Choose a replacement for this slot.'**
  String get mae5443e35f;

  /// База предмета
  ///
  /// In en, this message translates to:
  /// **'Item base'**
  String get mc11be494c0;

  /// Базовая броня
  ///
  /// In en, this message translates to:
  /// **'Базовая броня'**
  String get m0ec805f186;

  /// Базовая броня показана для справки. Для её учёта выберите противника или включите расчёт брони в условиях.
  ///
  /// In en, this message translates to:
  /// **'Base armour is shown for reference. Select an enemy or enable armour calculation in the conditions to apply it.'**
  String get maf593c1213;

  /// Базовая длительность, с
  ///
  /// In en, this message translates to:
  /// **'Базовая длительность, с'**
  String get m7b23de0a47;

  /// Базовое время атаки, с
  ///
  /// In en, this message translates to:
  /// **'Базовое время атаки, с'**
  String get m7d0691fa13;

  /// Базовое разрушение за удар
  ///
  /// In en, this message translates to:
  /// **'Base armour break per hit'**
  String get m0893c33d3d;

  /// Базовые атаки всей группы, урон/с
  ///
  /// In en, this message translates to:
  /// **'Базовые атаки всей группы, урон/с'**
  String get mcb101f0514;

  /// Базовые правила
  ///
  /// In en, this message translates to:
  /// **'Базовые правила'**
  String get m25de3a728f;

  /// Базовые условия задают дистанцию 2 м и кувырок 0,75 с. В начале боя ярость, ожидание критического удара и время поддержания равны нулю. Введённые значения имеют приоритет. Чтобы отключить подстановку, выберите «Пользовательский». Пороги цели настраиваются отдельно.
  ///
  /// In en, this message translates to:
  /// **'Базовые условия задают дистанцию 2 м и кувырок 0,75 с. В начале боя ярость, ожидание критического удара и время поддержания равны нулю. Введённые значения имеют приоритет. Чтобы отключить подстановку, выберите «Пользовательский». Пороги цели настраиваются отдельно.'**
  String get mabf691ad2a;

  /// Базовый постепенный урон в секунду
  ///
  /// In en, this message translates to:
  /// **'Базовый постепенный урон в секунду'**
  String get m28b5b10002;

  /// Базовый предел зомби
  ///
  /// In en, this message translates to:
  /// **'Базовый предел зомби'**
  String get m3d7a80a820;

  /// Базовый расход маны
  ///
  /// In en, this message translates to:
  /// **'Базовый расход маны'**
  String get m48dc5db3d7;

  /// Базовый урон камня
  ///
  /// In en, this message translates to:
  /// **'Базовый урон камня'**
  String get m8faf1aa157;

  /// Базовый урон приспешника за удар
  ///
  /// In en, this message translates to:
  /// **'Базовый урон приспешника за удар'**
  String get mbe3072ca2b;

  /// Базовый физический урон {p0}–{p1}
  ///
  /// In en, this message translates to:
  /// **'Базовый физический урон {p0}–{p1}'**
  String m889819e5dc(String p0, String p1);

  /// Базовый шок на вас, %
  ///
  /// In en, this message translates to:
  /// **'Базовый шок на вас, %'**
  String get mafce6bce86;

  /// Базы предметов
  ///
  /// In en, this message translates to:
  /// **'Базы предметов'**
  String get md923fcaf66;

  /// Баланс
  ///
  /// In en, this message translates to:
  /// **'Баланс'**
  String get mbf66030005;

  /// Без восхождения
  ///
  /// In en, this message translates to:
  /// **'No ascendancy'**
  String get m7d4b534b8d;

  /// Без дополнительных фильтров
  ///
  /// In en, this message translates to:
  /// **'Без дополнительных фильтров'**
  String get m137e126cdd;

  /// Без лиги
  ///
  /// In en, this message translates to:
  /// **'No league'**
  String get me0f73d7e67;

  /// Без лимита
  ///
  /// In en, this message translates to:
  /// **'Без лимита'**
  String get m6f92d366bc;

  /// Без ограничения
  ///
  /// In en, this message translates to:
  /// **'No limit'**
  String get m0792a052a1;

  /// Без осквернения
  ///
  /// In en, this message translates to:
  /// **'Без осквернения'**
  String get me45a15c861;

  /// Без подсветки
  ///
  /// In en, this message translates to:
  /// **'No accent'**
  String get m312fc0deca;

  /// Без предела
  ///
  /// In en, this message translates to:
  /// **'Без предела'**
  String get m603cdecf0a;

  /// Без прокси
  ///
  /// In en, this message translates to:
  /// **'No proxy'**
  String get m2f8bfdf88b;

  /// Без разбивки
  ///
  /// In en, this message translates to:
  /// **'Без разбивки'**
  String get ma76e02068c;

  /// Без точного совпадения. При необходимости добавьте вручную.
  ///
  /// In en, this message translates to:
  /// **'No exact match. Add these properties manually if needed.'**
  String get mb2f2c114de;

  /// Биржа GGG · Средний курс по объёму сделок за полный час.
  ///
  /// In en, this message translates to:
  /// **'Биржа GGG · Средний курс по объёму сделок за полный час. '**
  String get m4bb79fd799;

  /// Бирюзовый
  ///
  /// In en, this message translates to:
  /// **'Teal'**
  String get m1174a37a5a;

  /// Ближний бой
  ///
  /// In en, this message translates to:
  /// **'Ближний бой'**
  String get me3c88d1357;

  /// Блок
  ///
  /// In en, this message translates to:
  /// **'Block'**
  String get mfc52cf98ef;

  /// Блок этого удара
  ///
  /// In en, this message translates to:
  /// **'Блок этого удара'**
  String get mbcb6766789;

  /// Боевые кличи
  ///
  /// In en, this message translates to:
  /// **'Warcries'**
  String get mcfc5b8cfb6;

  /// Болтов за зарядку
  ///
  /// In en, this message translates to:
  /// **'Bolts per reload'**
  String get mf359f105b1;

  /// Больше урона от близости цели, %
  ///
  /// In en, this message translates to:
  /// **'Больше урона от близости цели, %'**
  String get m74e4c7eb29;

  /// Бонус духа
  ///
  /// In en, this message translates to:
  /// **'Бонус духа'**
  String get m1a94c8cbf9;

  /// Бонус здоровья
  ///
  /// In en, this message translates to:
  /// **'Бонус здоровья'**
  String get mef7f429215;

  /// Бонус к урону крита приспешника, %
  ///
  /// In en, this message translates to:
  /// **'Бонус к урону крита приспешника, %'**
  String get mecd7c8d8ac;

  /// Бонус к урону усиленного зомби, %
  ///
  /// In en, this message translates to:
  /// **'Бонус к урону усиленного зомби, %'**
  String get mf72e3f5c2c;

  /// Бонус качества умений, %
  ///
  /// In en, this message translates to:
  /// **'Skill quality bonus, %'**
  String get mb7cc9111e0;

  /// Бонус крита, %
  ///
  /// In en, this message translates to:
  /// **'Бонус крита, %'**
  String get m18f5fc9c93;

  /// Бонус маны
  ///
  /// In en, this message translates to:
  /// **'Бонус маны'**
  String get mda6cc2dfde;

  /// Бонус после пронзания от качества, %
  ///
  /// In en, this message translates to:
  /// **'Бонус после пронзания от качества, %'**
  String get m7ff297c1d1;

  /// Бонус скорости, %
  ///
  /// In en, this message translates to:
  /// **'Бонус скорости, %'**
  String get mcf6725caba;

  /// Боссы карт
  ///
  /// In en, this message translates to:
  /// **'Боссы карт'**
  String get m22e7e59592;

  /// Броня
  ///
  /// In en, this message translates to:
  /// **'Armour'**
  String get mb1ff29da2c;

  /// Броня в конце боя
  ///
  /// In en, this message translates to:
  /// **'Armour at the end of combat'**
  String get m8f9ee46af1;

  /// Броня в начале боя
  ///
  /// In en, this message translates to:
  /// **'Armour at the start of combat'**
  String get m4fc34d21b4;

  /// Броня в ротации
  ///
  /// In en, this message translates to:
  /// **'Armour during rotation'**
  String get mf6d42b8ef5;

  /// Броня и щиты
  ///
  /// In en, this message translates to:
  /// **'Броня и щиты'**
  String get m602db7eaff;

  /// Броня полностью разрушена
  ///
  /// In en, this message translates to:
  /// **'Fully broken armour'**
  String get mecc50ddd01;

  /// Броня полностью разрушена, % времени
  ///
  /// In en, this message translates to:
  /// **'Fully broken armour uptime, %'**
  String get m3a83b0d233;

  /// Броня полностью разрушена. Бонус действует на попадания и не усиливает постепенный урон.
  ///
  /// In en, this message translates to:
  /// **'Armour is fully broken. The bonus applies to hits and has no effect on damage over time.'**
  String get m5980f8e1b3;

  /// Броня расколота
  ///
  /// In en, this message translates to:
  /// **'Sundered armour'**
  String get mecda543085;

  /// Броня расколота, % времени
  ///
  /// In en, this message translates to:
  /// **'Sundered armour uptime, %'**
  String get m80da647281;

  /// Броня щита
  ///
  /// In en, this message translates to:
  /// **'Броня щита'**
  String get mc5e24db5ab;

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

  /// Было · {p0}
  ///
  /// In en, this message translates to:
  /// **'Было · {p0}'**
  String m663186215b(String p0);

  /// Бюджет
  ///
  /// In en, this message translates to:
  /// **'Budget'**
  String get m84e960d40a;

  /// Бюджет 0 снимает ограничение. Для разных валют задайте курс или примените его на вкладке «Валюты». При смене валюты введите новый бюджет.
  ///
  /// In en, this message translates to:
  /// **'Бюджет 0 снимает ограничение. Для разных валют задайте курс или примените его на вкладке «Валюты». При смене валюты введите новый бюджет.'**
  String get mefc7001e54;

  /// Бюджет и цели
  ///
  /// In en, this message translates to:
  /// **'Бюджет и цели'**
  String get m4c21beafb4;

  /// В аккаунте нет доступных персонажей.
  ///
  /// In en, this message translates to:
  /// **'There are no characters available on the account.'**
  String get m2b96f1cb20;

  /// В бою
  ///
  /// In en, this message translates to:
  /// **'В бою'**
  String get m64b6cdf3e1;

  /// В буфере обмена нет кода сборки.
  ///
  /// In en, this message translates to:
  /// **'There is no PoB II code on the clipboard.'**
  String get m40926e0bf9;

  /// В группе нет активных умений
  ///
  /// In en, this message translates to:
  /// **'The group has no active skills'**
  String get mfd96d5c7e6;

  /// В группе уже есть поддержка этого семейства
  ///
  /// In en, this message translates to:
  /// **'A support from this family is already in the group'**
  String get m7380859f31;

  /// В данных умения нет числа открытых ячеек поддержки
  ///
  /// In en, this message translates to:
  /// **'В данных умения нет числа открытых ячеек поддержки'**
  String get ma2cc77b91d;

  /// В записи отсутствует ревизия сборки. Формат библиотеки не поддерживается.
  ///
  /// In en, this message translates to:
  /// **'В записи отсутствует ревизия сборки. Формат библиотеки не поддерживается.'**
  String get mbc22b96e50;

  /// В каталоге несколько баз с этим названием. Выберите подходящую.
  ///
  /// In en, this message translates to:
  /// **'В каталоге несколько баз с этим названием. Выберите подходящую.'**
  String get m60bfbe2440;

  /// В коде нет свойств ауры союзника.
  ///
  /// In en, this message translates to:
  /// **'В коде нет свойств ауры союзника.'**
  String get m79bed6f8ad;

  /// В начале
  ///
  /// In en, this message translates to:
  /// **'В начале'**
  String get m9e6e0fbc1a;

  /// В начале боя имеющийся щит полон, недавних ударов нет. В процессе боя укажите начальный щит, интервал и урон входящих попаданий. Динамика щита доступна для ротации чар молнии. В ручном режиме состояние задаётся отдельно. Смена режима сохраняет введённые значения.
  ///
  /// In en, this message translates to:
  /// **'В начале боя имеющийся щит полон, недавних ударов нет. В процессе боя укажите начальный щит, интервал и урон входящих попаданий. Динамика щита доступна для ротации чар молнии. В ручном режиме состояние задаётся отдельно. Смена режима сохраняет введённые значения.'**
  String get mcf035ed75d;

  /// В начале боя недавних попаданий нет
  ///
  /// In en, this message translates to:
  /// **'В начале боя недавних попаданий нет'**
  String get m6d81933b8f;

  /// В начале боя щит полон, если он есть
  ///
  /// In en, this message translates to:
  /// **'В начале боя щит полон, если он есть'**
  String get mbfa2f12b46;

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

  /// В план
  ///
  /// In en, this message translates to:
  /// **'В план'**
  String get mdd5b9324bb;

  /// В плане
  ///
  /// In en, this message translates to:
  /// **'В плане'**
  String get m1230280a97;

  /// В порядке выбора камней
  ///
  /// In en, this message translates to:
  /// **'In gem selection order'**
  String get m5e7ae30512;

  /// В процессе боя
  ///
  /// In en, this message translates to:
  /// **'В процессе боя'**
  String get mdd6be0d609;

  /// В ротации броня меняется после попаданий. Отдельное умение показано для начала боя.
  ///
  /// In en, this message translates to:
  /// **'In the rotation, armour changes after hits. Individual skill damage is shown for the start of combat.'**
  String get mf9e7ac9701;

  /// В среднем выстрелов за зарядку
  ///
  /// In en, this message translates to:
  /// **'В среднем выстрелов за зарядку'**
  String get m19c78e42e9;

  /// В среднем применений флакона жизни
  ///
  /// In en, this message translates to:
  /// **'В среднем применений флакона жизни'**
  String get m7b0e697bf5;

  /// В среднем применений флакона маны
  ///
  /// In en, this message translates to:
  /// **'В среднем применений флакона маны'**
  String get m6e5f8a941a;

  /// В этой лиге нет обменов за загруженные часы.
  ///
  /// In en, this message translates to:
  /// **'В этой лиге нет обменов за загруженные часы.'**
  String get m881ffaba31;

  /// В этой лиге нет сохранённых курсов.
  ///
  /// In en, this message translates to:
  /// **'В этой лиге нет сохранённых курсов.'**
  String get mf076cb13d0;

  /// В этом интервале действий нет
  ///
  /// In en, this message translates to:
  /// **'В этом интервале действий нет'**
  String get m2b0e915880;

  /// В этом сценарии средний урон равен нулю. EHP не определено.
  ///
  /// In en, this message translates to:
  /// **'В этом сценарии средний урон равен нулю. EHP не определено.'**
  String get mf3194a3cde;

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

  /// Валюты
  ///
  /// In en, this message translates to:
  /// **'Валюты'**
  String get me3337a6063;

  /// Вариант
  ///
  /// In en, this message translates to:
  /// **'Option'**
  String get m84bb1ae656;

  /// Вариант 1
  ///
  /// In en, this message translates to:
  /// **'Вариант 1'**
  String get mf7a82cd6e1;

  /// Вариант умения
  ///
  /// In en, this message translates to:
  /// **'Skill variant'**
  String get m7547833b7f;

  /// Варианты узлов
  ///
  /// In en, this message translates to:
  /// **'Варианты узлов'**
  String get m4d77a61bad;

  /// Ваша следующая сборка
  ///
  /// In en, this message translates to:
  /// **'Your next build'**
  String get m65d05ab17f;

  /// Ваше предложение · {p0} · {p1}
  ///
  /// In en, this message translates to:
  /// **'Ваше предложение · {p0} · {p1}'**
  String m9a2e70505b(String p0, String p1);

  /// Введите адрес HTTP-прокси в формате хост:порт.
  ///
  /// In en, this message translates to:
  /// **'Enter the HTTP proxy address in host:port format.'**
  String get mda2dced409;

  /// Введите итоговые свойства ауры по одному на строку, например «+40 to maximum Life». Неучтённые строки появятся в отчёте.
  ///
  /// In en, this message translates to:
  /// **'Введите итоговые свойства ауры по одному на строку, например «+40 to maximum Life». Неучтённые строки появятся в отчёте.'**
  String get md6a9dfdd4f;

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

  /// Вернитесь в PoB II. Эту вкладку можно закрыть.
  ///
  /// In en, this message translates to:
  /// **'Вернитесь в PoB II. Эту вкладку можно закрыть.'**
  String get m1130566cf4;

  /// Вернуть архив GGG
  ///
  /// In en, this message translates to:
  /// **'Вернуть архив GGG'**
  String get m7361a59bc3;

  /// Вернуть в предложения
  ///
  /// In en, this message translates to:
  /// **'Вернуть в предложения'**
  String get m7091ec5370;

  /// Вернуть очко
  ///
  /// In en, this message translates to:
  /// **'Return point'**
  String get m73cac6c239;

  /// Вернуть узел
  ///
  /// In en, this message translates to:
  /// **'Return node'**
  String get m495763fa3e;

  /// Версия 2 использует официальное дерево GGG. Перенесите из клиента исходные значения до прибавок дерева. Расчёт учитывает одно попадание за применение без защиты цели, перезарядки и периодического урона.
  ///
  /// In en, this message translates to:
  /// **'Версия 2 использует официальное дерево GGG. Перенесите из клиента исходные значения до прибавок дерева. Расчёт учитывает одно попадание за применение без защиты цели, перезарядки и периодического урона.'**
  String get m8f0fa83dee;

  /// Версия актуальна
  ///
  /// In en, this message translates to:
  /// **'Up to date'**
  String get m07200fa94e;

  /// Вершинные
  ///
  /// In en, this message translates to:
  /// **'Вершинные'**
  String get m7e585ce1af;

  /// Взрывов гранат
  ///
  /// In en, this message translates to:
  /// **'Grenade explosions'**
  String get m5ab14f6032;

  /// Взрывов за время боя нет. Проверьте задержку разрушения кристаллов в разделе «Условия».
  ///
  /// In en, this message translates to:
  /// **'No explosions during combat. Check the crystal destruction delay in Configuration.'**
  String get mcd4371f959;

  /// Взрывов по замороженной цели
  ///
  /// In en, this message translates to:
  /// **'Explosions on frozen target'**
  String get m164e867781;

  /// Взрывов по подожжённой цели
  ///
  /// In en, this message translates to:
  /// **'Explosions on ignited target'**
  String get m1cdcae4e2a;

  /// Взрывы кристаллов
  ///
  /// In en, this message translates to:
  /// **'Crystal explosions'**
  String get m5d21722ef5;

  /// Взрывы по замороженной цели
  ///
  /// In en, this message translates to:
  /// **'Взрывы по замороженной цели'**
  String get m4f22bef65a;

  /// Взрывы по подожжённой цели
  ///
  /// In en, this message translates to:
  /// **'Взрывы по подожжённой цели'**
  String get m93e4c50b9f;

  /// Взято
  ///
  /// In en, this message translates to:
  /// **'Взято'**
  String get md3ea4d0b95;

  /// Взять надетый предмет
  ///
  /// In en, this message translates to:
  /// **'Взять надетый предмет'**
  String get m2a6860940d;

  /// Вклад
  ///
  /// In en, this message translates to:
  /// **'Вклад'**
  String get m72030d3611;

  /// Вклад в DPS
  ///
  /// In en, this message translates to:
  /// **'Вклад в DPS'**
  String get m003b736b96;

  /// Вклад в DPS ротации
  ///
  /// In en, this message translates to:
  /// **'Rotation DPS contribution'**
  String get m9836599dcd;

  /// Вклад дерева
  ///
  /// In en, this message translates to:
  /// **'Вклад дерева'**
  String get mde6f5a82b5;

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

  /// Вместимость шкал энергии
  ///
  /// In en, this message translates to:
  /// **'Вместимость шкал энергии'**
  String get m0579fd03fa;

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

  /// Внешнее окно не используется в версии 2
  ///
  /// In en, this message translates to:
  /// **'Внешнее окно не используется в версии 2'**
  String get m34e87d8f01;

  /// Внешний движок не требуется
  ///
  /// In en, this message translates to:
  /// **'Внешний движок не требуется'**
  String get m124a642051;

  /// Возврат стихийного урона в виде здоровья, %
  ///
  /// In en, this message translates to:
  /// **'Возврат стихийного урона в виде здоровья, %'**
  String get m45579c6fb5;

  /// Возврат стихийного урона в виде энергощита, %
  ///
  /// In en, this message translates to:
  /// **'Возврат стихийного урона в виде энергощита, %'**
  String get ma565d1904d;

  /// Возврат узла изменит показатели:
  ///
  /// In en, this message translates to:
  /// **'Unallocating this node will give you:'**
  String get mb087f895b2;

  /// Возврат урона в виде здоровья, %
  ///
  /// In en, this message translates to:
  /// **'Возврат урона в виде здоровья, %'**
  String get me189f1a15f;

  /// Возврат урона в виде маны, %
  ///
  /// In en, this message translates to:
  /// **'Возврат урона в виде маны, %'**
  String get m4b8c1dd367;

  /// Возврат урона в виде энергощита, %
  ///
  /// In en, this message translates to:
  /// **'Возврат урона в виде энергощита, %'**
  String get mddc45f9738;

  /// Возврат физического урона в виде здоровья, %
  ///
  /// In en, this message translates to:
  /// **'Возврат физического урона в виде здоровья, %'**
  String get mdcb72382e9;

  /// Возвращено здоровья за бой
  ///
  /// In en, this message translates to:
  /// **'Возвращено здоровья за бой'**
  String get m5b2aecaba5;

  /// Возвращено маны за бой
  ///
  /// In en, this message translates to:
  /// **'Возвращено маны за бой'**
  String get mb2d1bf1b37;

  /// Возвращено применений ловушек за убийства
  ///
  /// In en, this message translates to:
  /// **'Trap uses recovered on kill'**
  String get m4f0ae053a2;

  /// Возвращено энергощита за бой
  ///
  /// In en, this message translates to:
  /// **'Возвращено энергощита за бой'**
  String get m799fd24f68;

  /// Возможных запусков дротиков вне итогового DPS
  ///
  /// In en, this message translates to:
  /// **'Available dart triggers excluded from total DPS'**
  String get m896de3903a;

  /// Войти и проверить
  ///
  /// In en, this message translates to:
  /// **'Войти и проверить'**
  String get m52bdbd4d74;

  /// Восприимчивость от бомбы, %
  ///
  /// In en, this message translates to:
  /// **'Bomb exposure, %'**
  String get md54c26d160;

  /// Восприимчивость, % времени
  ///
  /// In en, this message translates to:
  /// **'Восприимчивость, % времени'**
  String get m7dd401b691;

  /// Восстанавливаем пакет…
  ///
  /// In en, this message translates to:
  /// **'Восстанавливаем пакет…'**
  String get maffa0dfae8;

  /// Восстанавливаемый энергощит
  ///
  /// In en, this message translates to:
  /// **'Recoverable ES'**
  String get m25d9d4dc90;

  /// Восстановить копию
  ///
  /// In en, this message translates to:
  /// **'Восстановить копию'**
  String get m67d96c277a;

  /// Восстановление барьера в секунду
  ///
  /// In en, this message translates to:
  /// **'Восстановление барьера в секунду'**
  String get m01a3d741c8;

  /// Восстановление здоровья
  ///
  /// In en, this message translates to:
  /// **'Life regen'**
  String get m0265d6c32b;

  /// Восстановление здоровья за убийство
  ///
  /// In en, this message translates to:
  /// **'Life recovered per kill'**
  String get m3533f57aba;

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

  /// Восстановлено здоровья
  ///
  /// In en, this message translates to:
  /// **'Восстановлено здоровья'**
  String get m064c355563;

  /// Восстановлено здоровья за убийства
  ///
  /// In en, this message translates to:
  /// **'Life recovered on kill'**
  String get mb09784af50;

  /// Восстановлено маны
  ///
  /// In en, this message translates to:
  /// **'Восстановлено маны'**
  String get mbd6f3e0183;

  /// Восхождение
  ///
  /// In en, this message translates to:
  /// **'Ascendancy'**
  String get m5e4d796025;

  /// Восхождения
  ///
  /// In en, this message translates to:
  /// **'Восхождения'**
  String get m37aa9f6d36;

  /// Время восприимчивости, %
  ///
  /// In en, this message translates to:
  /// **'Время восприимчивости, %'**
  String get m57eaf0eb03;

  /// Время действия увечья, %
  ///
  /// In en, this message translates to:
  /// **'Maim uptime, %'**
  String get m7051ce25dc;

  /// Время до взрыва, с
  ///
  /// In en, this message translates to:
  /// **'Fuse time, s'**
  String get mc87cab8a9c;

  /// Время до гибели в серии, с
  ///
  /// In en, this message translates to:
  /// **'Время до гибели в серии, с'**
  String get mb7dd65d933;

  /// Время жизни после призыва, с
  ///
  /// In en, this message translates to:
  /// **'Lifetime after summoning, s'**
  String get m573bbcebdf;

  /// Время жизни приспешников в бою, с
  ///
  /// In en, this message translates to:
  /// **'Время жизни приспешников в бою, с'**
  String get ma74b084ce4;

  /// Время жизни тени, с
  ///
  /// In en, this message translates to:
  /// **'Время жизни тени, с'**
  String get md737214434;

  /// Время накопления стадии, с
  ///
  /// In en, this message translates to:
  /// **'Time per stage, s'**
  String get m5ce0fb2eb5;

  /// Время ожидания GGG истекло. Повторите вход.
  ///
  /// In en, this message translates to:
  /// **'Время ожидания GGG истекло. Повторите вход.'**
  String get m3c1b40b30a;

  /// Время перезарядки, с
  ///
  /// In en, this message translates to:
  /// **'Reload time, s'**
  String get m8c44601f58;

  /// Время под шоком в ротации, %
  ///
  /// In en, this message translates to:
  /// **'Время под шоком в ротации, %'**
  String get m83053a4c26;

  /// Время подхода после призыва, с
  ///
  /// In en, this message translates to:
  /// **'Travel time after summoning, s'**
  String get m39f6ce8f6a;

  /// Время постепенного урона, с
  ///
  /// In en, this message translates to:
  /// **'Damage over time duration, s'**
  String get m04a11f4e96;

  /// Время призыва, с
  ///
  /// In en, this message translates to:
  /// **'Время призыва, с'**
  String get m1920b8b544;

  /// Время сотворения, с
  ///
  /// In en, this message translates to:
  /// **'Время сотворения, с'**
  String get m66ddf9992e;

  /// Время, с
  ///
  /// In en, this message translates to:
  /// **'Время, с'**
  String get m7be98d4145;

  /// Вручную · {p0}
  ///
  /// In en, this message translates to:
  /// **'Вручную · {p0}'**
  String m5164b17018(String p0);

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

  /// Все показатели Go
  ///
  /// In en, this message translates to:
  /// **'Все показатели Go'**
  String get m800707688e;

  /// Все события
  ///
  /// In en, this message translates to:
  /// **'Все события'**
  String get m47240ccb3d;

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

  /// Всего
  ///
  /// In en, this message translates to:
  /// **'Всего'**
  String get m6913fa6758;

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

  /// Вставить код сборки
  ///
  /// In en, this message translates to:
  /// **'Вставить код сборки'**
  String get mb438f258fe;

  /// Вставить найденный предмет
  ///
  /// In en, this message translates to:
  /// **'Insert found item'**
  String get md6ad11ba2b;

  /// Вставьте JSON персонажа или ответ API GGG. Проверка выполняется на этом компьютере.
  ///
  /// In en, this message translates to:
  /// **'Вставьте JSON персонажа или ответ API GGG. Проверка выполняется на этом компьютере.'**
  String get m262324eb5f;

  /// Вставьте XML сборки. Она будет проверена и рассчитана на Go.
  ///
  /// In en, this message translates to:
  /// **'Вставьте XML сборки. Она будет проверена и рассчитана на Go.'**
  String get m2092d1d01f;

  /// Вставьте предмет.
  ///
  /// In en, this message translates to:
  /// **'Вставьте предмет.'**
  String get m786481bad2;

  /// Вставьте текст предмета из игры или Trade2. Для нескольких предложений разделите их строкой ===. Можно вставить массив JSON с полями slot, raw, price и currency.
  ///
  /// In en, this message translates to:
  /// **'Вставьте текст предмета из игры или Trade2. Для нескольких предложений разделите их строкой ===. Можно вставить массив JSON с полями slot, raw, price и currency.'**
  String get m98fef6b735;

  /// Встроенное дерево GGG {p0} - {p1} классов
  ///
  /// In en, this message translates to:
  /// **'Встроенное дерево GGG {p0} - {p1} классов'**
  String m03c714d64c(String p0, String p1);

  /// Встроенный пакет
  ///
  /// In en, this message translates to:
  /// **'Built-in package'**
  String get mb714a97850;

  /// Вторая сборка
  ///
  /// In en, this message translates to:
  /// **'Second build'**
  String get m99068c6fe4;

  /// Вход отменён.
  ///
  /// In en, this message translates to:
  /// **'Вход отменён.'**
  String get m86ca99d178;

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

  /// Выберите основное умение
  ///
  /// In en, this message translates to:
  /// **'Выберите основное умение'**
  String get m5d03f82bbc;

  /// Выберите папку для хранения сборок.
  ///
  /// In en, this message translates to:
  /// **'Выберите папку для хранения сборок.'**
  String get m20819f68c2;

  /// Выберите папку сборок.
  ///
  /// In en, this message translates to:
  /// **'Выберите папку сборок.'**
  String get mf0435f31b5;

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

  /// Выберите характеристику и нажмите «Найти».
  ///
  /// In en, this message translates to:
  /// **'Select a characteristic and click Find.'**
  String get m2749913680;

  /// Выберите цель в списке дерева.
  ///
  /// In en, this message translates to:
  /// **'Выберите цель в списке дерева.'**
  String get ma34ed23a74;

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

  /// Выбранная папка сборок недоступна.
  ///
  /// In en, this message translates to:
  /// **'The builds folder set in PoB II is unavailable.'**
  String get mc984784caa;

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

  /// Выбрать XML
  ///
  /// In en, this message translates to:
  /// **'Выбрать XML'**
  String get m5456c94b45;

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

  /// Выбрать снимок
  ///
  /// In en, this message translates to:
  /// **'Выбрать снимок'**
  String get m7879b76546;

  /// Выбрать этап
  ///
  /// In en, this message translates to:
  /// **'Выбрать этап'**
  String get mf64332d532;

  /// Выключено
  ///
  /// In en, this message translates to:
  /// **'Off'**
  String get m20494f41ab;

  /// Выносл.
  ///
  /// In en, this message translates to:
  /// **'Выносл.'**
  String get ma665d03040;

  /// Выносливость
  ///
  /// In en, this message translates to:
  /// **'Выносливость'**
  String get mae6095289e;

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

  /// Выстрелов в секунду без перезарядки
  ///
  /// In en, this message translates to:
  /// **'Shots per second before reloads'**
  String get mbfd6cc258b;

  /// Выше
  ///
  /// In en, this message translates to:
  /// **'Move up'**
  String get m357ccc3e75;

  /// Гибель персонажа, %
  ///
  /// In en, this message translates to:
  /// **'Гибель персонажа, %'**
  String get mbf2efaa1d8;

  /// Гнёзда для рун
  ///
  /// In en, this message translates to:
  /// **'Гнёзда для рун'**
  String get m4165603851;

  /// Горючесть за попытку попадания, п. п.
  ///
  /// In en, this message translates to:
  /// **'Горючесть за попытку попадания, п. п.'**
  String get m5d9138c53f;

  /// Горючесть при непрерывных ударах, %
  ///
  /// In en, this message translates to:
  /// **'Горючесть при непрерывных ударах, %'**
  String get m79762db1f3;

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

  /// Графики
  ///
  /// In en, this message translates to:
  /// **'Графики'**
  String get m4dc51f549f;

  /// Графики урона и сопротивлений
  ///
  /// In en, this message translates to:
  /// **'Графики урона и сопротивлений'**
  String get m5d97497896;

  /// Гроза → сферы → прямые чары
  ///
  /// In en, this message translates to:
  /// **'Гроза → сферы → прямые чары'**
  String get me3b6d6f3e6;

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

  /// ДАННЫЕ GGG · РАСЧЁТ GO
  ///
  /// In en, this message translates to:
  /// **'ДАННЫЕ GGG · РАСЧЁТ GO'**
  String get m5afe77af7f;

  /// Да
  ///
  /// In en, this message translates to:
  /// **'Да'**
  String get m93e6073f90;

  /// Дальность ближнего боя сверх базовой
  ///
  /// In en, this message translates to:
  /// **'Дальность ближнего боя сверх базовой'**
  String get m78d2a14b24;

  /// Данные дерева © Grinding Gear Games. GGG не связана с приложением и не выступает в его поддержку.
  ///
  /// In en, this message translates to:
  /// **'Данные дерева © Grinding Gear Games. GGG не связана с приложением и не выступает в его поддержку.'**
  String get m101ae77ad5;

  /// Данные игры
  ///
  /// In en, this message translates to:
  /// **'Данные игры'**
  String get m0419a50285;

  /// Данные игры обновлены
  ///
  /// In en, this message translates to:
  /// **'Game data updated'**
  String get m6175ca6553;

  /// Данные расчёта · {p0} · Steam {p1}
  ///
  /// In en, this message translates to:
  /// **'Данные расчёта · {p0} · Steam {p1}'**
  String m753a422b91(String p0, String p1);

  /// Движок
  ///
  /// In en, this message translates to:
  /// **'Engine'**
  String get m30423a9ce2;

  /// Движок вернул не все иконки
  ///
  /// In en, this message translates to:
  /// **'Движок вернул не все иконки'**
  String get mbadf591c93;

  /// Движок вернул не все слои атласа
  ///
  /// In en, this message translates to:
  /// **'The engine did not return all atlas layers'**
  String get m03be18c368;

  /// Движок вернул неизвестный формат результата.
  ///
  /// In en, this message translates to:
  /// **'Движок вернул неизвестный формат результата.'**
  String get m19a25570c1;

  /// Движок вернул некорректные параметры подключения
  ///
  /// In en, this message translates to:
  /// **'The engine returned incorrect connection parameters'**
  String get m2206bb2615;

  /// Движок вернул неполный каталог
  ///
  /// In en, this message translates to:
  /// **'Движок вернул неполный каталог'**
  String get mbdf6962bc9;

  /// Движок вернул неполный отчёт.
  ///
  /// In en, this message translates to:
  /// **'Движок вернул неполный отчёт.'**
  String get mc2af36b6cb;

  /// Движок вернул несовместимые параметры подключения
  ///
  /// In en, this message translates to:
  /// **'The engine returned incompatible connection parameters'**
  String get mf68d71e67c;

  /// Движок вернул пустое дерево
  ///
  /// In en, this message translates to:
  /// **'Движок вернул пустое дерево'**
  String get m2cef70eb63;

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

  /// Движок завершился
  ///
  /// In en, this message translates to:
  /// **'Движок завершился'**
  String get mdb80c49514;

  /// Движок завершился. {p0}
  ///
  /// In en, this message translates to:
  /// **'The engine has stopped. {p0}'**
  String m1e48341f0d(String p0);

  /// Движок назначил другой путь.
  ///
  /// In en, this message translates to:
  /// **'Движок назначил другой путь.'**
  String get ma5e7ab1f96;

  /// Движок не вернул XML сборки
  ///
  /// In en, this message translates to:
  /// **'Движок не вернул XML сборки'**
  String get m12e6a5b257;

  /// Движок не вернул изменённые узлы
  ///
  /// In en, this message translates to:
  /// **'The engine did not return the changed nodes'**
  String get mb6dc5488ee;

  /// Движок не вернул каталог классов
  ///
  /// In en, this message translates to:
  /// **'Движок не вернул каталог классов'**
  String get m8645a26380;

  /// Движок не вернул корректную ссылку поиска
  ///
  /// In en, this message translates to:
  /// **'PoB2Engine did not return the correct search link'**
  String get m2a06ec36e7;

  /// Движок не вернул метаданные библиотеки
  ///
  /// In en, this message translates to:
  /// **'The engine did not return the library metadata'**
  String get m1923e7c23c;

  /// Движок не вернул описание камня
  ///
  /// In en, this message translates to:
  /// **'Движок не вернул описание камня'**
  String get m802ab8ce9c;

  /// Движок не вернул описание условия
  ///
  /// In en, this message translates to:
  /// **'Движок не вернул описание условия'**
  String get m0dea111278;

  /// Движок не вернул отчёт сборки
  ///
  /// In en, this message translates to:
  /// **'Движок не вернул отчёт сборки'**
  String get ma15788362f;

  /// Движок не вернул оценку поддержки
  ///
  /// In en, this message translates to:
  /// **'Движок не вернул оценку поддержки'**
  String get m50102e9f05;

  /// Движок не вернул сведения об узле
  ///
  /// In en, this message translates to:
  /// **'Движок не вернул сведения об узле'**
  String get m5207f33e73;

  /// Движок не вернул совместимость камней
  ///
  /// In en, this message translates to:
  /// **'Движок не вернул совместимость камней'**
  String get m1728fa97cd;

  /// Движок не вернул счётчики очков дерева.
  ///
  /// In en, this message translates to:
  /// **'Движок не вернул счётчики очков дерева.'**
  String get m7cacaa6ea5;

  /// Движок не вернул характеристики
  ///
  /// In en, this message translates to:
  /// **'Движок не вернул характеристики'**
  String get m84f3cc575c;

  /// Движок не ответил за 10 секунд.
  ///
  /// In en, this message translates to:
  /// **'Движок не ответил за 10 секунд.'**
  String get m5d4bfb22e3;

  /// Движок не подтвердил совместимость поддержки
  ///
  /// In en, this message translates to:
  /// **'PoB2Engine did not confirm support compatibility'**
  String get m94be8af44b;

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

  /// Движок не применил выбранный уровень противника
  ///
  /// In en, this message translates to:
  /// **'Движок не применил выбранный уровень противника'**
  String get m087f330fc4;

  /// Движок не смог применить этот этап
  ///
  /// In en, this message translates to:
  /// **'Движок не смог применить этот этап'**
  String get mffdb911366;

  /// Движок не сообщил параметры подключения. После обновления закройте остальные окна PoB II и повторите запуск.
  ///
  /// In en, this message translates to:
  /// **'Движок не сообщил параметры подключения. После обновления закройте остальные окна PoB II и повторите запуск.'**
  String get m8da5af5ca8;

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

  /// Движок отвечает · {p0}
  ///
  /// In en, this message translates to:
  /// **'Движок отвечает · {p0}'**
  String m7e5fe3f30c(String p0);

  /// Движок отвечает · {p0} классов · совместимость проверена
  ///
  /// In en, this message translates to:
  /// **'Движок отвечает · {p0} классов · совместимость проверена'**
  String m160e54c615(String p0);

  /// Движок отключён
  ///
  /// In en, this message translates to:
  /// **'Движок отключён'**
  String get m770dbc530f;

  /// Движок оценивает только незаданные пороги. Каждый порог можно задать вручную. Сброс значения возвращает оценку, а режим «Только ручные значения» отключает её.
  ///
  /// In en, this message translates to:
  /// **'Движок оценивает только незаданные пороги. Каждый порог можно задать вручную. Сброс значения возвращает оценку, а режим «Только ручные значения» отключает её.'**
  String get m7a13207e09;

  /// Движок подтвердил совместимость
  ///
  /// In en, this message translates to:
  /// **'PoB2Engine confirmed compatibility'**
  String get mc68953a833;

  /// Движок применил разные условия расчёта
  ///
  /// In en, this message translates to:
  /// **'Движок применил разные условия расчёта'**
  String get mc02cd2c6df;

  /// Действие
  ///
  /// In en, this message translates to:
  /// **'Действие'**
  String get m6b53aafe28;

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

  /// Действия
  ///
  /// In en, this message translates to:
  /// **'Действия'**
  String get mcad123465b;

  /// Действия со сборкой
  ///
  /// In en, this message translates to:
  /// **'Build actions'**
  String get m95e46c4a3b;

  /// Действует
  ///
  /// In en, this message translates to:
  /// **'Действует'**
  String get m527028c7a1;

  /// Действует «Ледяное сердце»
  ///
  /// In en, this message translates to:
  /// **'Heart of Ice active'**
  String get m073f7d7bb2;

  /// Действует «Похищенное зрение»
  ///
  /// In en, this message translates to:
  /// **'Stolen Sight active'**
  String get m2c98119eef;

  /// Дерево
  ///
  /// In en, this message translates to:
  /// **'Tree'**
  String get me1daa9e250;

  /// Дерево GGG и локальные таблицы клиента
  ///
  /// In en, this message translates to:
  /// **'Дерево GGG и локальные таблицы клиента'**
  String get mc6981e4cc7;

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

  /// Дерево пассивных умений
  ///
  /// In en, this message translates to:
  /// **'Дерево пассивных умений'**
  String get md78c58cfb3;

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

  /// Длительность боя, с
  ///
  /// In en, this message translates to:
  /// **'Длительность боя, с'**
  String get mc5ab49e318;

  /// Длительность возврата, с
  ///
  /// In en, this message translates to:
  /// **'Длительность возврата, с'**
  String get m5a4c2017c5;

  /// Длительность разрушения, с
  ///
  /// In en, this message translates to:
  /// **'Break duration, s'**
  String get m70235b684d;

  /// Длительность флакона жизни, с
  ///
  /// In en, this message translates to:
  /// **'Длительность флакона жизни, с'**
  String get m59ca2c6fde;

  /// Длительность флакона маны, с
  ///
  /// In en, this message translates to:
  /// **'Длительность флакона маны, с'**
  String get m6813700e03;

  /// Длительность цикла, с
  ///
  /// In en, this message translates to:
  /// **'Длительность цикла, с'**
  String get m64ecf082bb;

  /// Длительные эффекты за цикл, урон/с
  ///
  /// In en, this message translates to:
  /// **'Длительные эффекты за цикл, урон/с'**
  String get m6dfaa66223;

  /// Для «Статического шока» задайте во вкладке «Условия» порог состояний, шанс шока или порог электризации. Шок от сферы не запускает поддержку другого умения.
  ///
  /// In en, this message translates to:
  /// **'Для «Статического шока» задайте во вкладке «Условия» порог состояний, шанс шока или порог электризации. Шок от сферы не запускает поддержку другого умения.'**
  String get m0d81133a54;

  /// Для автономного расчёта нужен движок с командой native.
  ///
  /// In en, this message translates to:
  /// **'Для автономного расчёта нужен движок с командой native.'**
  String get m7465c5391c;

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

  /// Для импорта используйте локальный файл сборки.
  ///
  /// In en, this message translates to:
  /// **'Для импорта используйте локальный файл сборки.'**
  String get m8d2d17074a;

  /// Для локальных файлов проверяется контрольная сумма.
  ///
  /// In en, this message translates to:
  /// **'Для локальных файлов проверяется контрольная сумма.'**
  String get mbc02d1b826;

  /// Для минимальной цены укажите хотя бы одну цель.
  ///
  /// In en, this message translates to:
  /// **'Для минимальной цены укажите хотя бы одну цель.'**
  String get ma7cba32265;

  /// Для наборов
  ///
  /// In en, this message translates to:
  /// **'Для наборов'**
  String get m2de39a6caa;

  /// Для оригинальных иконок обновите MCP до 0.6.0.
  ///
  /// In en, this message translates to:
  /// **'For original icons, update MCP to 0.6.0.'**
  String get m130a0abbfa;

  /// Для поиска обязательны только отмеченные свойства.
  ///
  /// In en, this message translates to:
  /// **'Only checked properties are required for the search.'**
  String get mca53d9b35f;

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

  /// Для разных валют укажите курс в бюджете.
  ///
  /// In en, this message translates to:
  /// **'Для разных валют укажите курс в бюджете.'**
  String get m0d262636cc;

  /// Для расчёта времени убийства укажите здоровье цели в условиях.
  ///
  /// In en, this message translates to:
  /// **'Для расчёта времени убийства укажите здоровье цели в условиях.'**
  String get me54176ebba;

  /// Для резервирования не хватает {p0} · {p1}
  ///
  /// In en, this message translates to:
  /// **'Для резервирования не хватает {p0} · {p1}'**
  String m0e981215ad(String p0, String p1);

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

  /// Для частей, которых нет в этапе, используются данные текущей сборки.
  ///
  /// In en, this message translates to:
  /// **'Missing milestone parts use data from the current build.'**
  String get m34279a696f;

  /// Для этого умения нельзя добавить поддержки
  ///
  /// In en, this message translates to:
  /// **'This skill cannot use support gems'**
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

  /// До
  ///
  /// In en, this message translates to:
  /// **'До'**
  String get m4a38273155;

  /// До добавления
  ///
  /// In en, this message translates to:
  /// **'Before adding'**
  String get mcd80d82ab1;

  /// До и после переноса
  ///
  /// In en, this message translates to:
  /// **'До и после переноса'**
  String get m5b8f2173c0;

  /// До ограничений запаса
  ///
  /// In en, this message translates to:
  /// **'До ограничений запаса'**
  String get mcf1802a3e3;

  /// До ограничения · {p0}
  ///
  /// In en, this message translates to:
  /// **'До ограничения · {p0}'**
  String md515448625(String p0);

  /// До полного разрушения, с
  ///
  /// In en, this message translates to:
  /// **'Time to fully break armour, s'**
  String get mf3d310dfb9;

  /// До предела сопротивления. При замене учтите потерю свойств старого предмета.
  ///
  /// In en, this message translates to:
  /// **'До предела сопротивления. При замене учтите потерю свойств старого предмета.'**
  String get mdc5ea4fc0c;

  /// До убийства при победе, с
  ///
  /// In en, this message translates to:
  /// **'До убийства при победе, с'**
  String get m2f36f5f0a5;

  /// До убийства, с
  ///
  /// In en, this message translates to:
  /// **'До убийства, с'**
  String get md867f674ea;

  /// До узла
  ///
  /// In en, this message translates to:
  /// **'To node'**
  String get m08afe540b9;

  /// До узла — {p0} очк.
  ///
  /// In en, this message translates to:
  /// **'До узла — {p0} очк.'**
  String m1fb12b5aab(String p0);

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

  /// Добавить комплект в план
  ///
  /// In en, this message translates to:
  /// **'Добавить комплект в план'**
  String get mb83c31f67a;

  /// Добавить пакет
  ///
  /// In en, this message translates to:
  /// **'Добавить пакет'**
  String get mb66810e408;

  /// Добавить поддержку
  ///
  /// In en, this message translates to:
  /// **'Add support'**
  String get maf42afbd5f;

  /// Добавить предложение
  ///
  /// In en, this message translates to:
  /// **'Добавить предложение'**
  String get m9280339528;

  /// Добавить предложения · {p0}
  ///
  /// In en, this message translates to:
  /// **'Добавить предложения · {p0}'**
  String m8723271d28(String p0);

  /// Добавить предмет
  ///
  /// In en, this message translates to:
  /// **'Add item'**
  String get m9cef26392f;

  /// Добавлено  /  удалено  /  изменено
  ///
  /// In en, this message translates to:
  /// **'Добавлено  /  удалено  /  изменено'**
  String get ma7d00cbb70;

  /// Добавьте группу камней, чтобы получить расчёт умения.
  ///
  /// In en, this message translates to:
  /// **'Add a gem group to calculate a skill.'**
  String get mbc10505bdf;

  /// Добавьте предложения в план вручную или подберите комплект.
  ///
  /// In en, this message translates to:
  /// **'Добавьте предложения в план вручную или подберите комплект.'**
  String get m26ac601ef8;

  /// Добавьте предложения для сравнения.
  ///
  /// In en, this message translates to:
  /// **'Добавьте предложения для сравнения.'**
  String get m2ac0aca7d2;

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

  /// Доля времени в заморозке, %
  ///
  /// In en, this message translates to:
  /// **'Доля времени в заморозке, %'**
  String get mfb0aad2e4d;

  /// Доля времени под действием яда, %
  ///
  /// In en, this message translates to:
  /// **'Доля времени под действием яда, %'**
  String get mf189d45c5e;

  /// Доля времени под поджогом, %
  ///
  /// In en, this message translates to:
  /// **'Доля времени под поджогом, %'**
  String get m207a469cbc;

  /// Доля времени под шоком умения, %
  ///
  /// In en, this message translates to:
  /// **'Доля времени под шоком умения, %'**
  String get med7b28444b;

  /// Доля времени с кровотечением, %
  ///
  /// In en, this message translates to:
  /// **'Доля времени с кровотечением, %'**
  String get mbb560372d1;

  /// Доля урона · метка — {p0}
  ///
  /// In en, this message translates to:
  /// **'Доля урона · метка — {p0}'**
  String m80481b3e8a(String p0);

  /// Доп. постепенный урон от истощения, %
  ///
  /// In en, this message translates to:
  /// **'Доп. постепенный урон от истощения, %'**
  String get m565bf545d9;

  /// Доп. урон молнией, %
  ///
  /// In en, this message translates to:
  /// **'Доп. урон молнией, %'**
  String get m3767867b0c;

  /// Доп. урон от шока, %
  ///
  /// In en, this message translates to:
  /// **'Доп. урон от шока, %'**
  String get mfb36d9dd85;

  /// Дополнительные ловушки на поле
  ///
  /// In en, this message translates to:
  /// **'Additional traps on the ground'**
  String get m081f630849;

  /// Дополнительные снаряды
  ///
  /// In en, this message translates to:
  /// **'Дополнительные снаряды'**
  String get m34a0f9b865;

  /// Дополнительные цели, урон/с
  ///
  /// In en, this message translates to:
  /// **'Secondary targets, damage/s'**
  String get m551ffac312;

  /// Дополнительные цепи от качества
  ///
  /// In en, this message translates to:
  /// **'Дополнительные цепи от качества'**
  String get m5707657096;

  /// Дополнительные ячейки
  ///
  /// In en, this message translates to:
  /// **'Additional slots'**
  String get mf0216281b8;

  /// Дополнительный DPS от разрушения брони
  ///
  /// In en, this message translates to:
  /// **'Extra DPS from broken armour'**
  String get m0824280f46;

  /// Дополнительный периодический урон по герою от Истощения, %
  ///
  /// In en, this message translates to:
  /// **'Increased damage over time taken from Withered, %'**
  String get m39aae66532;

  /// Дополнительный урон от разбитой стойки до защиты
  ///
  /// In en, this message translates to:
  /// **'Broken Stance damage before mitigation'**
  String get mb086acee47;

  /// Дополнительный урон хаосом от Нечестивой мощи, %
  ///
  /// In en, this message translates to:
  /// **'Дополнительный урон хаосом от Нечестивой мощи, %'**
  String get mfe66cf170f;

  /// Дополнительный физический урон от попаданий, %
  ///
  /// In en, this message translates to:
  /// **'Increased physical damage taken from hits, %'**
  String get md2f08a24ab;

  /// Дополнительных ударов
  ///
  /// In en, this message translates to:
  /// **'Дополнительных ударов'**
  String get m18becb1cb2;

  /// Досрочных подрывов
  ///
  /// In en, this message translates to:
  /// **'Early detonations'**
  String get mc592702a28;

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

  /// Доступно
  ///
  /// In en, this message translates to:
  /// **'Доступно'**
  String get m460806a5f3;

  /// Доступно в режиме «В процессе боя»
  ///
  /// In en, this message translates to:
  /// **'Доступно в режиме «В процессе боя»'**
  String get m07e07e70f9;

  /// Доступно для очистки: {p0} байт
  ///
  /// In en, this message translates to:
  /// **'Available for cleaning: {p0} bytes'**
  String m5477f7cae5(String p0);

  /// Доступно духа
  ///
  /// In en, this message translates to:
  /// **'Доступно духа'**
  String get m4c3725ac2f;

  /// Доступно здоровья
  ///
  /// In en, this message translates to:
  /// **'Доступно здоровья'**
  String get m22c3f08831;

  /// Доступно маны
  ///
  /// In en, this message translates to:
  /// **'Доступно маны'**
  String get m3771b4bdbf;

  /// Доступно обновление
  ///
  /// In en, this message translates to:
  /// **'Update available'**
  String get m0983ea89cf;

  /// Доступно поглощений одной заморозки
  ///
  /// In en, this message translates to:
  /// **'Uses per Freeze'**
  String get m7728e52ad6;

  /// Доступно поглощений одной электризации
  ///
  /// In en, this message translates to:
  /// **'Uses per Electrocute'**
  String get m005c6b8a8d;

  /// Доступных совпадений нет
  ///
  /// In en, this message translates to:
  /// **'Доступных совпадений нет'**
  String get me7ee3529d4;

  /// Древо пассивных умений
  ///
  /// In en, this message translates to:
  /// **'Passive tree'**
  String get m04c320c05d;

  /// Другие источники
  ///
  /// In en, this message translates to:
  /// **'Другие источники'**
  String get m81a7fa9152;

  /// Другие предупреждения
  ///
  /// In en, this message translates to:
  /// **'Другие предупреждения'**
  String get mdee602327f;

  /// Дух
  ///
  /// In en, this message translates to:
  /// **'Spirit'**
  String get m41a4fa8b6a;

  /// Единиц здоровья за 1 дух
  ///
  /// In en, this message translates to:
  /// **'Единиц здоровья за 1 дух'**
  String get m1d998ba338;

  /// Единиц здоровья за 1 маны
  ///
  /// In en, this message translates to:
  /// **'Единиц здоровья за 1 маны'**
  String get mb5a08afb5e;

  /// Если PoB попросит сохранить сборку, ответьте в его окне.
  ///
  /// In en, this message translates to:
  /// **'If PoB asks you to save the build, respond in its window.'**
  String get m974eae850c;

  /// Если в тексте есть ~price или ~b/o с ценой в div или ex, будет использована эта цена.
  ///
  /// In en, this message translates to:
  /// **'Если в тексте есть ~price или ~b/o с ценой в div или ex, будет использована эта цена.'**
  String get m896273d572;

  /// Есть
  ///
  /// In en, this message translates to:
  /// **'Есть'**
  String get mbea96ae776;

  /// Есть обновление
  ///
  /// In en, this message translates to:
  /// **'There is an update'**
  String get mcefa1c56a5;

  /// Есть ограничения расчёта
  ///
  /// In en, this message translates to:
  /// **'Есть ограничения расчёта'**
  String get mbe248e7645;

  /// Есть предупреждения
  ///
  /// In en, this message translates to:
  /// **'Есть предупреждения'**
  String get mb3f70c0954;

  /// Есть щит, % времени
  ///
  /// In en, this message translates to:
  /// **'Есть щит, % времени'**
  String get me4875671b7;

  /// Ещё
  ///
  /// In en, this message translates to:
  /// **'More'**
  String get m2071fb9905;

  /// Живая молния, DPS
  ///
  /// In en, this message translates to:
  /// **'Живая молния, DPS'**
  String get m70fdfede8c;

  /// Жизнь
  ///
  /// In en, this message translates to:
  /// **'Life'**
  String get m399abce26a;

  /// Жизнь за применение
  ///
  /// In en, this message translates to:
  /// **'Жизнь за применение'**
  String get mf1babb649e;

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

  /// За 1 div · от {p0} до {p1} ex
  ///
  /// In en, this message translates to:
  /// **'За 1 div · от {p0} до {p1} ex'**
  String m4573ae8430(String p0, String p1);

  /// За 1 {p0}
  ///
  /// In en, this message translates to:
  /// **'За 1 {p0}'**
  String m097e60b3aa(String p0);

  /// За последний завершённый час курса нет. Показаны более ранние сделки.
  ///
  /// In en, this message translates to:
  /// **'За последний завершённый час курса нет. Показаны более ранние сделки.'**
  String get ma11da6f851;

  /// За путь
  ///
  /// In en, this message translates to:
  /// **'За путь'**
  String get m60accf745a;

  /// За путь: {p0}
  ///
  /// In en, this message translates to:
  /// **'За путь: {p0}'**
  String m91f83f4bd7(String p0);

  /// Завершающих ударов с повторами
  ///
  /// In en, this message translates to:
  /// **'Завершающих ударов с повторами'**
  String get m87fb20ac44;

  /// Завершение приложения недоступно.
  ///
  /// In en, this message translates to:
  /// **'Application termination is not available.'**
  String get mf1cb1d0eae;

  /// Завершено перезарядок
  ///
  /// In en, this message translates to:
  /// **'Completed reloads'**
  String get md533174a04;

  /// Завершено применений
  ///
  /// In en, this message translates to:
  /// **'Completed uses'**
  String get mbcfebdd706;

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

  /// Завершённых атак призванных зомби
  ///
  /// In en, this message translates to:
  /// **'Completed zombie attacks'**
  String get m96f3c4c40d;

  /// Загружаем изображения дерева с GitHub GGG…
  ///
  /// In en, this message translates to:
  /// **'Загружаем изображения дерева с GitHub GGG…'**
  String get m1cccf3f458;

  /// Загружать обновления автоматически
  ///
  /// In en, this message translates to:
  /// **'Download updates automatically'**
  String get m230ebdecca;

  /// Загрузка MCP
  ///
  /// In en, this message translates to:
  /// **'Downloading MCP'**
  String get m158309f7bf;

  /// Загрузка каталога игры
  ///
  /// In en, this message translates to:
  /// **'Загрузка каталога игры'**
  String get m674e4371ca;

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

  /// Задайте хотя бы один минимум для поиска по цене.
  ///
  /// In en, this message translates to:
  /// **'Задайте хотя бы один минимум для поиска по цене.'**
  String get m32b796c42c;

  /// Заданная броня цели
  ///
  /// In en, this message translates to:
  /// **'Specified enemy armour'**
  String get m480449acdf;

  /// Заданные
  ///
  /// In en, this message translates to:
  /// **'Configured'**
  String get m09fef6d0df;

  /// Заданный процент, включая ноль, заменяет оценку снижения урона по броне. Бонус за полное разрушение учитывается отдельно.
  ///
  /// In en, this message translates to:
  /// **'A manual percentage, including zero, overrides estimated armour mitigation. The Fully Broken Armour bonus applies separately.'**
  String get m83502aa616;

  /// Заданный удар
  ///
  /// In en, this message translates to:
  /// **'Заданный удар'**
  String get m051fff3e5a;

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

  /// Замедление от увечья, %
  ///
  /// In en, this message translates to:
  /// **'Maim slow, %'**
  String get m9932b73358;

  /// Замена последней поддержки. Прирост от группы без неё.
  ///
  /// In en, this message translates to:
  /// **'Замена последней поддержки. Прирост от группы без неё.'**
  String get m8a5c48900a;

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

  /// Заморозка
  ///
  /// In en, this message translates to:
  /// **'Заморозка'**
  String get m6c6cf8f217;

  /// Заморозок за бой
  ///
  /// In en, this message translates to:
  /// **'Заморозок за бой'**
  String get m71c256e2c9;

  /// Запас применений
  ///
  /// In en, this message translates to:
  /// **'Stored uses'**
  String get m6766620610;

  /// Запрос не принят.
  ///
  /// In en, this message translates to:
  /// **'Запрос не принят.'**
  String get m1c96d8920d;

  /// Запускаем диагностику…
  ///
  /// In en, this message translates to:
  /// **'Running diagnostics…'**
  String get m5f5979b1b0;

  /// Запусков дротиков
  ///
  /// In en, this message translates to:
  /// **'Dart triggers'**
  String get m79ee7667bc;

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

  /// Зар. · {p0}
  ///
  /// In en, this message translates to:
  /// **'Зар. · {p0}'**
  String mbe5ab82f5b(String p0);

  /// Зарезервировано
  ///
  /// In en, this message translates to:
  /// **'Зарезервировано'**
  String get me492fac0db;

  /// Заряды флакона жизни в секунду
  ///
  /// In en, this message translates to:
  /// **'Заряды флакона жизни в секунду'**
  String get m9c313b8101;

  /// Заряды флакона маны в секунду
  ///
  /// In en, this message translates to:
  /// **'Заряды флакона маны в секунду'**
  String get m9aa78230c7;

  /// Заряды энергии, ярости и выносливости · {p0}
  ///
  /// In en, this message translates to:
  /// **'Заряды энергии, ярости и выносливости · {p0}'**
  String m6174b9d7e8(String p0);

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

  /// Защита с учётом локальных свойств
  ///
  /// In en, this message translates to:
  /// **'Защита с учётом локальных свойств'**
  String get mfe65f31cbf;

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

  /// Здоровье {p0} · Мана {p1}
  ///
  /// In en, this message translates to:
  /// **'Здоровье {p0} · Мана {p1}'**
  String m511d3e4c50(String p0, String p1);

  /// Здоровье в конце боя
  ///
  /// In en, this message translates to:
  /// **'Здоровье в конце боя'**
  String get m49bdbde392;

  /// Здоровье в секунду от флакона
  ///
  /// In en, this message translates to:
  /// **'Здоровье в секунду от флакона'**
  String get m6076a8c0b8;

  /// Здоровье за применение
  ///
  /// In en, this message translates to:
  /// **'Здоровье за применение'**
  String get m194b0e923a;

  /// Здоровье за убийство
  ///
  /// In en, this message translates to:
  /// **'Здоровье за убийство'**
  String get maaa6ef1e53;

  /// Здоровье от возмещения урона теней
  ///
  /// In en, this message translates to:
  /// **'Здоровье от возмещения урона теней'**
  String get md651e77c5b;

  /// Здоровье тени
  ///
  /// In en, this message translates to:
  /// **'Здоровье тени'**
  String get m9b9e759653;

  /// Здоровье{p0}
  ///
  /// In en, this message translates to:
  /// **'Здоровье{p0}'**
  String m68b9a33c81(String p0);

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

  /// Значение из текущего отчёта движка Go.
  ///
  /// In en, this message translates to:
  /// **'Значение из текущего отчёта движка Go.'**
  String get m9ba996bd43;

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

  /// Идентификатор сессии
  ///
  /// In en, this message translates to:
  /// **'Session ID'**
  String get mc88f7b9ebc;

  /// Из них Живая молния, урон/с
  ///
  /// In en, this message translates to:
  /// **'Из них Живая молния, урон/с'**
  String get ma8b0b910cf;

  /// Из них Статический шок, урон/с
  ///
  /// In en, this message translates to:
  /// **'Из них Статический шок, урон/с'**
  String get me131682f0b;

  /// Из них особые атаки приспешников, урон/с
  ///
  /// In en, this message translates to:
  /// **'Из них особые атаки приспешников, урон/с'**
  String get m9f785cfd29;

  /// Из них повторов
  ///
  /// In en, this message translates to:
  /// **'Из них повторов'**
  String get m052b25f5e4;

  /// Из них приспешники, урон/с
  ///
  /// In en, this message translates to:
  /// **'Из них приспешники, урон/с'**
  String get m87c0a76311;

  /// Из них срабатывания, урон/с
  ///
  /// In en, this message translates to:
  /// **'Из них срабатывания, урон/с'**
  String get m22f10115a5;

  /// Из них усиленных зомби
  ///
  /// In en, this message translates to:
  /// **'Из них усиленных зомби'**
  String get mb2cf7c5078;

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

  /// Известны цены {p0} из {p1} предметов. Учитывается последняя цена при точном совпадении текста и слота.
  ///
  /// In en, this message translates to:
  /// **'Известны цены {p0} из {p1} предметов. Учитывается последняя цена при точном совпадении текста и слота.'**
  String m035a3f3c51(String p0, String p1);

  /// Извлечено проколов
  ///
  /// In en, this message translates to:
  /// **'Impales extracted'**
  String get me7cf0fa38c;

  /// Изменение бонуса вражеского критического удара, %
  ///
  /// In en, this message translates to:
  /// **'Изменение бонуса вражеского критического удара, %'**
  String get mad242ad928;

  /// Изменение накопления обездвиживания, %
  ///
  /// In en, this message translates to:
  /// **'Изменение накопления обездвиживания, %'**
  String get mda9648ce4d;

  /// Изменение площади действия ловушки, %
  ///
  /// In en, this message translates to:
  /// **'Trap area of effect change, %'**
  String get m15354f0ea7;

  /// Изменение порога заморозки в присутствии, %
  ///
  /// In en, this message translates to:
  /// **'Freeze threshold change in Presence, %'**
  String get m79728eef7d;

  /// Изменение с {p0}
  ///
  /// In en, this message translates to:
  /// **'Изменение с {p0}'**
  String mc95a89648f(String p0);

  /// Изменение шанса критического удара ослеплённой цели, %
  ///
  /// In en, this message translates to:
  /// **'Blinded enemy critical hit chance change, %'**
  String get m83b2de1045;

  /// Изменение шанса отскока стрел, %
  ///
  /// In en, this message translates to:
  /// **'Изменение шанса отскока стрел, %'**
  String get m70104c5a08;

  /// Изменение штрафа при движении, %
  ///
  /// In en, this message translates to:
  /// **'Изменение штрафа при движении, %'**
  String get m43e6cb6377;

  /// Изменения в сборке
  ///
  /// In en, this message translates to:
  /// **'Изменения в сборке'**
  String get m2d715cf8ba;

  /// Изменения максимумов, %
  ///
  /// In en, this message translates to:
  /// **'Изменения максимумов, %'**
  String get m4685743ef9;

  /// Изменения относительно текущей сборки. Нажмите строку для подробностей.
  ///
  /// In en, this message translates to:
  /// **'Изменения относительно текущей сборки. Нажмите строку для подробностей.'**
  String get mdc2b215d96;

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

  /// Изменено
  ///
  /// In en, this message translates to:
  /// **'Modified'**
  String get mabc81fb82f;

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

  /// Изображения дерева GGG
  ///
  /// In en, this message translates to:
  /// **'Изображения дерева GGG'**
  String get md5326628b5;

  /// Изображения дерева сохранены. Перезапустите приложение.
  ///
  /// In en, this message translates to:
  /// **'Изображения дерева сохранены. Перезапустите приложение.'**
  String get mfbfcc8341c;

  /// Изображения камней и вещей
  ///
  /// In en, this message translates to:
  /// **'Изображения камней и вещей'**
  String get m204becab8d;

  /// Иконка
  ///
  /// In en, this message translates to:
  /// **'Icon'**
  String get ma3bb99f458;

  /// Импорт персонажа GGG
  ///
  /// In en, this message translates to:
  /// **'Импорт персонажа GGG'**
  String get m28682d11cc;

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

  /// Имя персонажа
  ///
  /// In en, this message translates to:
  /// **'Имя персонажа'**
  String get m71e6a7282a;

  /// Имя противника или ID GGG
  ///
  /// In en, this message translates to:
  /// **'Имя противника или ID GGG'**
  String get mb5244a442a;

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

  /// Используется локальная копия данных игры
  ///
  /// In en, this message translates to:
  /// **'Using a local copy of the game data'**
  String get m06363d4c8f;

  /// Испытания
  ///
  /// In en, this message translates to:
  /// **'Испытания'**
  String get m7077043062;

  /// Истекло
  ///
  /// In en, this message translates to:
  /// **'Истекло'**
  String get md5cd524fe2;

  /// Истечений эффекта разрушения
  ///
  /// In en, this message translates to:
  /// **'Armour breaks expired'**
  String get mbb13a53474;

  /// История покупок
  ///
  /// In en, this message translates to:
  /// **'История покупок'**
  String get mceb2a32200;

  /// Источники показателей
  ///
  /// In en, this message translates to:
  /// **'Источники показателей'**
  String get mf166866e49;

  /// Исходные значения
  ///
  /// In en, this message translates to:
  /// **'Исходные значения'**
  String get mf30b48507d;

  /// Исходный DPS: {p0}
  ///
  /// In en, this message translates to:
  /// **'Baseline DPS: {p0}'**
  String md979a7de14(String p0);

  /// Исходный отчёт
  ///
  /// In en, this message translates to:
  /// **'Original report'**
  String get m95cbeda583;

  /// Итог
  ///
  /// In en, this message translates to:
  /// **'Итог'**
  String get m4706e4a4a3;

  /// Итоги
  ///
  /// In en, this message translates to:
  /// **'Итоги'**
  String get mafadc00084;

  /// Итоговый множитель
  ///
  /// In en, this message translates to:
  /// **'Итоговый множитель'**
  String get m713073ed86;

  /// К выбранному узлу нет пути.
  ///
  /// In en, this message translates to:
  /// **'There is no path to the selected node.'**
  String get mc99eefdd60;

  /// К старту класса
  ///
  /// In en, this message translates to:
  /// **'К старту класса'**
  String get mb14a29a5d7;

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

  /// Камни
  ///
  /// In en, this message translates to:
  /// **'Камни'**
  String get m658eb87b53;

  /// Камни и базы предметов
  ///
  /// In en, this message translates to:
  /// **'Камни и базы предметов'**
  String get m8b34bf650c;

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

  /// Карточки
  ///
  /// In en, this message translates to:
  /// **'Cards'**
  String get mc8174286cc;

  /// Карты
  ///
  /// In en, this message translates to:
  /// **'Карты'**
  String get mee7e9d92da;

  /// Каталог
  ///
  /// In en, this message translates to:
  /// **'Catalog'**
  String get md0ef3540b0;

  /// Каталог игры относится к другой версии дерева
  ///
  /// In en, this message translates to:
  /// **'The PoB2Engine catalog uses a different tree version'**
  String get m4b859d0601;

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

  /// Класс и восхождение
  ///
  /// In en, this message translates to:
  /// **'Class and ascendancy'**
  String get m7da216b3b1;

  /// Классы
  ///
  /// In en, this message translates to:
  /// **'Классы'**
  String get ma860280b00;

  /// Код сборки
  ///
  /// In en, this message translates to:
  /// **'Build code'**
  String get m82235c20b4;

  /// Код сборки скопирован
  ///
  /// In en, this message translates to:
  /// **'Код сборки скопирован'**
  String get m0537605357;

  /// Код сборки слишком велик.
  ///
  /// In en, this message translates to:
  /// **'Код сборки слишком велик.'**
  String get m0146c57af8;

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

  /// Комплект несовместим с этой версией движка.
  ///
  /// In en, this message translates to:
  /// **'Комплект несовместим с этой версией движка.'**
  String get me2e88479ec;

  /// Комплектный движок обновляется вместе с PoB II
  ///
  /// In en, this message translates to:
  /// **'The bundled engine updates with PoB II'**
  String get m0e73d7c8d1;

  /// Контрольный удар
  ///
  /// In en, this message translates to:
  /// **'Контрольный удар'**
  String get m45f8788740;

  /// Копия восстановлена. Перезапустите приложение.
  ///
  /// In en, this message translates to:
  /// **'Копия восстановлена. Перезапустите приложение.'**
  String get m1983e166c6;

  /// Копия отключена. Перезапустите приложение.
  ///
  /// In en, this message translates to:
  /// **'Копия отключена. Перезапустите приложение.'**
  String get mc46c837545;

  /// Копия пакета сохранена в профиле. Перезапустите приложение.
  ///
  /// In en, this message translates to:
  /// **'Копия пакета сохранена в профиле. Перезапустите приложение.'**
  String get m256a2c4da3;

  /// Коричневый
  ///
  /// In en, this message translates to:
  /// **'Brown'**
  String get mf79c25159d;

  /// Красный
  ///
  /// In en, this message translates to:
  /// **'Red'**
  String get m21b4d916f3;

  /// Критический урон сверх обычного, %
  ///
  /// In en, this message translates to:
  /// **'Критический урон сверх обычного, %'**
  String get m3dc7c4367a;

  /// Кровотечение, урон/с
  ///
  /// In en, this message translates to:
  /// **'Кровотечение, урон/с'**
  String get m3425918c48;

  /// Курс
  ///
  /// In en, this message translates to:
  /// **'Курс'**
  String get m423cefab57;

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

  /// Левая рука III
  ///
  /// In en, this message translates to:
  /// **'Off hand III'**
  String get m4564893507;

  /// Лига
  ///
  /// In en, this message translates to:
  /// **'League'**
  String get m1190db95a3;

  /// Лига предложений не совпадает с текущей.
  ///
  /// In en, this message translates to:
  /// **'Лига предложений не совпадает с текущей.'**
  String get m4a36567999;

  /// Лимит
  ///
  /// In en, this message translates to:
  /// **'Лимит'**
  String get ma84a137cff;

  /// Лимит запросов GGG. Повторите позже.
  ///
  /// In en, this message translates to:
  /// **'Лимит запросов GGG. Повторите позже.'**
  String get m066ed596d6;

  /// Ловкость
  ///
  /// In en, this message translates to:
  /// **'Dexterity'**
  String get m609fc60c74;

  /// Ловушек активировано огненным умением
  ///
  /// In en, this message translates to:
  /// **'Traps detonated by Fire skills'**
  String get m8f73b6459c;

  /// Ловушек в ожидании
  ///
  /// In en, this message translates to:
  /// **'Ловушек в ожидании'**
  String get mf3c4f541ca;

  /// Ловушек с истёкшим сроком
  ///
  /// In en, this message translates to:
  /// **'Ловушек с истёкшим сроком'**
  String get mf96b033f6b;

  /// Ловушка
  ///
  /// In en, this message translates to:
  /// **'Ловушка'**
  String get m2686aae233;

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

  /// Локальный движок готов.
  ///
  /// In en, this message translates to:
  /// **'Локальный движок готов.'**
  String get m5d13454cce;

  /// Локальный мост PoB
  ///
  /// In en, this message translates to:
  /// **'Local PoB bridge'**
  String get mba18ba5922;

  /// Лучшие пути в пределах трёх очков
  ///
  /// In en, this message translates to:
  /// **'Лучшие пути в пределах трёх очков'**
  String get m84ecb3029d;

  /// Лучший вариант среди проверенных — сохранить текущие предметы.
  ///
  /// In en, this message translates to:
  /// **'Лучший вариант среди проверенных — сохранить текущие предметы.'**
  String get m8436c30368;

  /// Любая база
  ///
  /// In en, this message translates to:
  /// **'Any base'**
  String get mab7d96eb1a;

  /// Макс.
  ///
  /// In en, this message translates to:
  /// **'Макс.'**
  String get m5f546a78ff;

  /// Макс. урон
  ///
  /// In en, this message translates to:
  /// **'Макс. урон'**
  String get md13d5773cc;

  /// Макс. физ. урон оружия
  ///
  /// In en, this message translates to:
  /// **'Макс. физ. урон оружия'**
  String get m2e5087a37f;

  /// Максимальный выдерживаемый удар
  ///
  /// In en, this message translates to:
  /// **'Eff. Maximum Hit Taken'**
  String get m187dafbec4;

  /// Максимальный эффект шока, %
  ///
  /// In en, this message translates to:
  /// **'Максимальный эффект шока, %'**
  String get m6d1803a20c;

  /// Максимум
  ///
  /// In en, this message translates to:
  /// **'Maximum'**
  String get mf33c9a814c;

  /// Максимум духа
  ///
  /// In en, this message translates to:
  /// **'Максимум духа'**
  String get m176002ff6d;

  /// Максимум живых теней
  ///
  /// In en, this message translates to:
  /// **'Максимум живых теней'**
  String get m659404ec63;

  /// Максимум здоровья
  ///
  /// In en, this message translates to:
  /// **'Максимум здоровья'**
  String get mfab8a8a01c;

  /// Максимум маны
  ///
  /// In en, this message translates to:
  /// **'Максимум маны'**
  String get m7d7ded5543;

  /// Максимум поддержек:
  ///
  /// In en, this message translates to:
  /// **'Support gem limit:'**
  String get m0a4d6986a6;

  /// Максимум сопротивления молнии
  ///
  /// In en, this message translates to:
  /// **'Максимум сопротивления молнии'**
  String get mccaecdd1bc;

  /// Максимум сопротивления хаосу
  ///
  /// In en, this message translates to:
  /// **'Максимум сопротивления хаосу'**
  String get m4da0b53cdf;

  /// Максимум сопротивления холоду
  ///
  /// In en, this message translates to:
  /// **'Максимум сопротивления холоду'**
  String get mce50e69121;

  /// Максимум теней за бой
  ///
  /// In en, this message translates to:
  /// **'Максимум теней за бой'**
  String get md1069dc957;

  /// Малых взрывов за срабатывание
  ///
  /// In en, this message translates to:
  /// **'Secondary explosions per trigger'**
  String get mc4b4122dbd;

  /// Мана
  ///
  /// In en, this message translates to:
  /// **'Mana'**
  String get mc73618fdf4;

  /// Мана в конце боя
  ///
  /// In en, this message translates to:
  /// **'Мана в конце боя'**
  String get m25a9838e0a;

  /// Мана в секунду от флакона
  ///
  /// In en, this message translates to:
  /// **'Мана в секунду от флакона'**
  String get m9cf0992b68;

  /// Мана за применение
  ///
  /// In en, this message translates to:
  /// **'Мана за применение'**
  String get m20925ad98d;

  /// Мана за сгусток
  ///
  /// In en, this message translates to:
  /// **'Мана за сгусток'**
  String get m07dce059e1;

  /// Мана за убийство
  ///
  /// In en, this message translates to:
  /// **'Мана за убийство'**
  String get m632e38b82d;

  /// Мана на команды
  ///
  /// In en, this message translates to:
  /// **'Мана на команды'**
  String get mdd03abb306;

  /// Мана от сгустков
  ///
  /// In en, this message translates to:
  /// **'Мана от сгустков'**
  String get m9f46fca4a3;

  /// Мастерская
  ///
  /// In en, this message translates to:
  /// **'Workshop'**
  String get m6c50317db8;

  /// Мастерская сохраняет данные каждого выпуска автоматически. Чтобы сохранить ещё и сборку, заметки и показатели до обновления, выберите XML и нажмите «Сохранить снимок».
  ///
  /// In en, this message translates to:
  /// **'Мастерская сохраняет данные каждого выпуска автоматически. Чтобы сохранить ещё и сборку, заметки и показатели до обновления, выберите XML и нажмите «Сохранить снимок».'**
  String get m1a9f705e4c;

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

  /// Меньше предупреждений
  ///
  /// In en, this message translates to:
  /// **'Меньше предупреждений'**
  String get m9ef96e427a;

  /// Меткость
  ///
  /// In en, this message translates to:
  /// **'Меткость'**
  String get mb298c567dc;

  /// Меткость на дистанции
  ///
  /// In en, this message translates to:
  /// **'Меткость на дистанции'**
  String get m85eea5189e;

  /// Меткость противника
  ///
  /// In en, this message translates to:
  /// **'Меткость противника'**
  String get m2790009a58;

  /// Меч
  ///
  /// In en, this message translates to:
  /// **'Sword'**
  String get mbf2ab0ec3e;

  /// Мин. урон
  ///
  /// In en, this message translates to:
  /// **'Мин. урон'**
  String get m3d77230fb2;

  /// Мин. физ. урон оружия
  ///
  /// In en, this message translates to:
  /// **'Мин. физ. урон оружия'**
  String get m3e9c638e83;

  /// Мини-карта дерева пассивных умений
  ///
  /// In en, this message translates to:
  /// **'Passive skill tree minimap'**
  String get m5248490c63;

  /// Минимальная цена
  ///
  /// In en, this message translates to:
  /// **'Минимальная цена'**
  String get medfe775391;

  /// Минимальные значения после замены. Оставьте ненужные поля пустыми.
  ///
  /// In en, this message translates to:
  /// **'Минимальные значения после замены. Оставьте ненужные поля пустыми.'**
  String get m7ad8f8505a;

  /// Минимум
  ///
  /// In en, this message translates to:
  /// **'Minimum'**
  String get m10808f1297;

  /// Множители указывайте через пробел. Например, 20 и −10 применяются как ×1,2 и ×0,9.
  ///
  /// In en, this message translates to:
  /// **'Множители указывайте через пробел. Например, 20 и −10 применяются как ×1,2 и ×0,9.'**
  String get mef85692c56;

  /// Множители, %
  ///
  /// In en, this message translates to:
  /// **'Множители, %'**
  String get m8ca061407f;

  /// Множитель брони
  ///
  /// In en, this message translates to:
  /// **'Множитель брони'**
  String get m509ff9c9ee;

  /// Множитель здоровья
  ///
  /// In en, this message translates to:
  /// **'Множитель здоровья'**
  String get m77896e45fb;

  /// Множитель критического удара
  ///
  /// In en, this message translates to:
  /// **'Critical hit multiplier'**
  String get m22e1e2c7ad;

  /// Множитель маны
  ///
  /// In en, this message translates to:
  /// **'Множитель маны'**
  String get ma13790a7fd;

  /// Множитель накопления заморозки
  ///
  /// In en, this message translates to:
  /// **'Freeze buildup multiplier'**
  String get m479e14061d;

  /// Множитель сопротивления хаосу
  ///
  /// In en, this message translates to:
  /// **'Множитель сопротивления хаосу'**
  String get mce92b5845a;

  /// Множитель уклонения
  ///
  /// In en, this message translates to:
  /// **'Множитель уклонения'**
  String get mb64c5548a1;

  /// Множитель урона атаки, %
  ///
  /// In en, this message translates to:
  /// **'Множитель урона атаки, %'**
  String get m54ef79a26d;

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

  /// Молния, %
  ///
  /// In en, this message translates to:
  /// **'Молния, %'**
  String get m3211878163;

  /// Морозный шар
  ///
  /// In en, this message translates to:
  /// **'Морозный шар'**
  String get mbc871ac79a;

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

  /// Набор I
  ///
  /// In en, this message translates to:
  /// **'Set I'**
  String get mf3cf3d3874;

  /// Набор II
  ///
  /// In en, this message translates to:
  /// **'Set II'**
  String get md539512023;

  /// Набор III
  ///
  /// In en, this message translates to:
  /// **'Set III'**
  String get mb592e496de;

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

  /// Награды за задания и испытания
  ///
  /// In en, this message translates to:
  /// **'Награды за задания и испытания'**
  String get m950493f49c;

  /// Нагрудник
  ///
  /// In en, this message translates to:
  /// **'Body Armour'**
  String get mff86959fa1;

  /// Нажмите на сопротивление, чтобы подготовить фильтр торговли.
  ///
  /// In en, this message translates to:
  /// **'Нажмите на сопротивление, чтобы подготовить фильтр торговли.'**
  String get m161a781f1a;

  /// Нажмите сочетание с Ctrl, Alt или Cmd. Esc — отмена.
  ///
  /// In en, this message translates to:
  /// **'Press the combination with Ctrl, Alt or Cmd. Esc - cancel.'**
  String get m38509ab991;

  /// Назад
  ///
  /// In en, this message translates to:
  /// **'Назад'**
  String get m1a9fb1f3cf;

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

  /// Название или база на английском
  ///
  /// In en, this message translates to:
  /// **'Название или база на английском'**
  String get m4b3ba556a6;

  /// Название на английском или номер
  ///
  /// In en, this message translates to:
  /// **'Название на английском или номер'**
  String get m02fba11678;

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

  /// Название, ID или свойство
  ///
  /// In en, this message translates to:
  /// **'Название, ID или свойство'**
  String get md9ca8919b5;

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

  /// Найти базу предмета
  ///
  /// In en, this message translates to:
  /// **'Find an item base'**
  String get ma58fb1178a;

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

  /// Накопление оглушения
  ///
  /// In en, this message translates to:
  /// **'Накопление оглушения'**
  String get mfedfbb713e;

  /// Накоплено заморозки к концу боя, %
  ///
  /// In en, this message translates to:
  /// **'Накоплено заморозки к концу боя, %'**
  String get m6dc5b85c45;

  /// Накоплено разложения
  ///
  /// In en, this message translates to:
  /// **'Decay applied'**
  String get ma315d214c5;

  /// Наложений расколотой брони
  ///
  /// In en, this message translates to:
  /// **'Sundered armour applications'**
  String get m3997f5142f;

  /// Наложено проколов
  ///
  /// In en, this message translates to:
  /// **'Impales inflicted'**
  String get m4e96976606;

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

  /// Начало боя
  ///
  /// In en, this message translates to:
  /// **'Начало боя'**
  String get m376e3f05ea;

  /// Начато без завершения
  ///
  /// In en, this message translates to:
  /// **'Unfinished uses'**
  String get macedf05fcf;

  /// Не выбраны
  ///
  /// In en, this message translates to:
  /// **'Not selected'**
  String get m28997f7565;

  /// Не задано
  ///
  /// In en, this message translates to:
  /// **'Не задано'**
  String get m011e1ca548;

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

  /// Не найден портрет Вестника войны. {p0}
  ///
  /// In en, this message translates to:
  /// **'Не найден портрет Вестника войны. {p0}'**
  String mbde416befc(String p0);

  /// Не поддерживается
  ///
  /// In en, this message translates to:
  /// **'Не поддерживается'**
  String get m19bfca4752;

  /// Не показано интервалов состояний · {p0}
  ///
  /// In en, this message translates to:
  /// **'Не показано интервалов состояний · {p0}'**
  String m3e1f931224(String p0);

  /// Не показано событий · {p0}
  ///
  /// In en, this message translates to:
  /// **'Не показано событий · {p0}'**
  String mabf7adc882(String p0);

  /// Не совпала контрольная сумма {p0}.
  ///
  /// In en, this message translates to:
  /// **'Не совпала контрольная сумма {p0}.'**
  String mcfae681438(String p0);

  /// Не удалось включить правки через pob2mcp. Проверьте установку PoB2Engine.
  ///
  /// In en, this message translates to:
  /// **'Could not enable editing via pob2mcp. Check the PoB2Engine installation.'**
  String get ma4994eb416;

  /// Не удалось войти. Проверьте браузер, свободный порт и соединение с GGG.
  ///
  /// In en, this message translates to:
  /// **'Не удалось войти. Проверьте браузер, свободный порт и соединение с GGG.'**
  String get m0e8c0051dc;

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

  /// Не удалось закрыть сессию Go: {p0}
  ///
  /// In en, this message translates to:
  /// **'Не удалось закрыть сессию Go: {p0}'**
  String m4afd1756f6(String p0);

  /// Не удалось записать показатели в буфер обмена
  ///
  /// In en, this message translates to:
  /// **'Не удалось записать показатели в буфер обмена'**
  String get mc68b51c12e;

  /// Не удалось запустить pob2-engine. Проверьте путь к движку.
  ///
  /// In en, this message translates to:
  /// **'Не удалось запустить pob2-engine. Проверьте путь к движку.'**
  String get m813d48ab5d;

  /// Не удалось защитить каталог подключения MCP
  ///
  /// In en, this message translates to:
  /// **'Failed to protect connection directory MCP'**
  String get m6dc7d664a3;

  /// Не удалось изменить оформление окна. {p0}
  ///
  /// In en, this message translates to:
  /// **'Не удалось изменить оформление окна. {p0}'**
  String mbfdc487b77(String p0);

  /// Не удалось обновить курсы. Проверьте подключение и повторите позже.
  ///
  /// In en, this message translates to:
  /// **'Не удалось обновить курсы. Проверьте подключение и повторите позже.'**
  String get m01d31722d2;

  /// Не удалось отключить прежний редактор MCP: {p0}
  ///
  /// In en, this message translates to:
  /// **'Could not disable the previous MCP editor: {p0}'**
  String m8644bfa547(String p0);

  /// Не удалось открыть атлас GGG. {p0}
  ///
  /// In en, this message translates to:
  /// **'Не удалось открыть атлас GGG. {p0}'**
  String m75d0686d49(String p0);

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

  /// Не удалось получить доступ к файлам установки. Проверьте права на запись или установите PoB II в доступную папку.
  ///
  /// In en, this message translates to:
  /// **'Не удалось получить доступ к файлам установки. Проверьте права на запись или установите PoB II в доступную папку.'**
  String get mf8d23dfa17;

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

  /// Не удалось получить цены. {p0}
  ///
  /// In en, this message translates to:
  /// **'Не удалось получить цены. {p0}'**
  String m470f47038a(String p0);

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

  /// Не удалось прочитать ответ движка. Проверьте комплект приложения.
  ///
  /// In en, this message translates to:
  /// **'Не удалось прочитать ответ движка. Проверьте комплект приложения.'**
  String get mcb9734b242;

  /// Не удалось прочитать план. {p0}
  ///
  /// In en, this message translates to:
  /// **'Не удалось прочитать план. {p0}'**
  String m79d4d68207(String p0);

  /// Не удалось прочитать портрет Вестника войны. {p0}
  ///
  /// In en, this message translates to:
  /// **'Не удалось прочитать портрет Вестника войны. {p0}'**
  String mb0f98afc26(String p0);

  /// Не удалось прочитать сохранённые курсы.
  ///
  /// In en, this message translates to:
  /// **'Не удалось прочитать сохранённые курсы.'**
  String get m375ca63fb0;

  /// Не удалось прочитать текущую сборку.
  ///
  /// In en, this message translates to:
  /// **'Не удалось прочитать текущую сборку.'**
  String get mcc677f5e61;

  /// Не удалось прочитать узел: {p0}
  ///
  /// In en, this message translates to:
  /// **'Failed to read node: {p0}'**
  String mbefc941808(String p0);

  /// Не удалось распознать сводку GGG
  ///
  /// In en, this message translates to:
  /// **'Не удалось распознать сводку GGG'**
  String get mea280c9137;

  /// Не удалось скопировать диагностику
  ///
  /// In en, this message translates to:
  /// **'Could not copy diagnostics'**
  String get m5b0627d21c;

  /// Не удалось сохранить автоматический снимок. {p0}
  ///
  /// In en, this message translates to:
  /// **'Не удалось сохранить автоматический снимок. {p0}'**
  String me5bea2ed6b(String p0);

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

  /// Не удалось сохранить план. {p0}
  ///
  /// In en, this message translates to:
  /// **'Не удалось сохранить план. {p0}'**
  String mbb518872f7(String p0);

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

  /// Не успели взорваться
  ///
  /// In en, this message translates to:
  /// **'Unexploded at combat end'**
  String get m135b214e4f;

  /// Не хватает для резерва
  ///
  /// In en, this message translates to:
  /// **'Не хватает для резерва'**
  String get m3f10b35ebc;

  /// Не хватило
  ///
  /// In en, this message translates to:
  /// **'Не хватило'**
  String get m0a4db61777;

  /// Небезопасный адрес обновления
  ///
  /// In en, this message translates to:
  /// **'Insecure update address'**
  String get m45c78389e9;

  /// Неверная запись каталога Go
  ///
  /// In en, this message translates to:
  /// **'Неверная запись каталога Go'**
  String get m27e4053b76;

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

  /// Неверный формат истории обмена
  ///
  /// In en, this message translates to:
  /// **'Неверный формат истории обмена'**
  String get m7ae6e70c1a;

  /// Недавний удар, % времени
  ///
  /// In en, this message translates to:
  /// **'Недавний удар, % времени'**
  String get me36cd394ac;

  /// Недостаточно ресурсов
  ///
  /// In en, this message translates to:
  /// **'Недостаточно ресурсов'**
  String get m3f25e452f0;

  /// Неизвестная валюта
  ///
  /// In en, this message translates to:
  /// **'Неизвестная валюта'**
  String get mf94208209f;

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

  /// Неизвестная редакция данных или правил.
  ///
  /// In en, this message translates to:
  /// **'Неизвестная редакция данных или правил.'**
  String get mae06f9eac9;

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

  /// Неизвестный вариант.
  ///
  /// In en, this message translates to:
  /// **'Неизвестный вариант.'**
  String get m8ed7bd74f6;

  /// Неизвестный режим отрисовки дерева: {p0}
  ///
  /// In en, this message translates to:
  /// **'Unknown PoB II scene mode: {p0}'**
  String mfa6babce61(String p0);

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

  /// Неизвестный формат файла {p0}.
  ///
  /// In en, this message translates to:
  /// **'Неизвестный формат файла {p0}.'**
  String mf061fd0daa(String p0);

  /// Неизвестный язык.
  ///
  /// In en, this message translates to:
  /// **'Unknown language.'**
  String get m5f6fa3296b;

  /// Некорректная иконка Go
  ///
  /// In en, this message translates to:
  /// **'Некорректная иконка Go'**
  String get m95ae3f077b;

  /// Некорректная команда редактора PoB II.
  ///
  /// In en, this message translates to:
  /// **'Incorrect editor command PoB II.'**
  String get me967307c68;

  /// Некорректная связь дерева Go
  ///
  /// In en, this message translates to:
  /// **'Некорректная связь дерева Go'**
  String get m343fb8051e;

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

  /// Некорректные координаты дерева
  ///
  /// In en, this message translates to:
  /// **'Incorrect PoB II coordinates'**
  String get m6d8d1f4a7f;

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

  /// Некорректный или обрезанный код сборки.
  ///
  /// In en, this message translates to:
  /// **'The PoB II code is invalid or incomplete.'**
  String get mcdeeec496d;

  /// Некорректный ключ кеша дерева
  ///
  /// In en, this message translates to:
  /// **'Incorrect tree cache key'**
  String get m7021e46018;

  /// Некорректный ответ GGG.
  ///
  /// In en, this message translates to:
  /// **'Некорректный ответ GGG.'**
  String get m2e1511ba4d;

  /// Некорректный план прокачки
  ///
  /// In en, this message translates to:
  /// **'Invalid leveling plan'**
  String get mac487ef90b;

  /// Некорректный путь к сборке.
  ///
  /// In en, this message translates to:
  /// **'Invalid PoB II build path.'**
  String get mfb5e435b0f;

  /// Некорректный размер файла
  ///
  /// In en, this message translates to:
  /// **'Incorrect file size'**
  String get m6ddcbfade2;

  /// Некорректный узел дерева Go
  ///
  /// In en, this message translates to:
  /// **'Некорректный узел дерева Go'**
  String get m98f98e8366;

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

  /// Неполная команда отрисовки дерева
  ///
  /// In en, this message translates to:
  /// **'Incomplete PoB II render command'**
  String get me8eccaffc5;

  /// Неполный расчёт
  ///
  /// In en, this message translates to:
  /// **'Неполный расчёт'**
  String get m60f12b1919;

  /// Нет
  ///
  /// In en, this message translates to:
  /// **'Нет'**
  String get m43e5ab70f6;

  /// Нет активного камня
  ///
  /// In en, this message translates to:
  /// **'Нет активного камня'**
  String get ma1c753f47c;

  /// Нет данных для очистки.
  ///
  /// In en, this message translates to:
  /// **'No data to clear.'**
  String get m41d413ec96;

  /// Нет данных для проверки совместимости
  ///
  /// In en, this message translates to:
  /// **'Compatibility data unavailable'**
  String get m4b16b9eaa9;

  /// Нет данных для сравнения
  ///
  /// In en, this message translates to:
  /// **'Нет данных для сравнения'**
  String get ma23cb3d23b;

  /// Нет данных по этому показателю
  ///
  /// In en, this message translates to:
  /// **'Нет данных по этому показателю'**
  String get m52122a1b7f;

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

  /// Нет каталога изображений
  ///
  /// In en, this message translates to:
  /// **'Нет каталога изображений'**
  String get mc0328f50fc;

  /// Нет ответа Go
  ///
  /// In en, this message translates to:
  /// **'Нет ответа Go'**
  String get m940fa15677;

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

  /// Нет предыдущей версии локального каталога
  ///
  /// In en, this message translates to:
  /// **'Нет предыдущей версии локального каталога'**
  String get m9b752c09e1;

  /// Нет пропущенных условий или свойств, известных движку. Сверка с игрой пока не выполнена.
  ///
  /// In en, this message translates to:
  /// **'Нет пропущенных условий или свойств, известных движку. Сверка с игрой пока не выполнена.'**
  String get mfafb594eec;

  /// Нет путей с положительным приростом
  ///
  /// In en, this message translates to:
  /// **'Нет путей с положительным приростом'**
  String get ma5e57bb201;

  /// Нет разбивки DPS по умениям
  ///
  /// In en, this message translates to:
  /// **'Нет разбивки DPS по умениям'**
  String get m613ce1db3c;

  /// Нет рассчитанных улучшений
  ///
  /// In en, this message translates to:
  /// **'Нет рассчитанных улучшений'**
  String get mf3f180780f;

  /// Нет ресурсов
  ///
  /// In en, this message translates to:
  /// **'Нет ресурсов'**
  String get mf71bf096f3;

  /// Нет свободных ячеек поддержки
  ///
  /// In en, this message translates to:
  /// **'No free support sockets'**
  String get mf6aad715a9;

  /// Нет соединения с общей сессией
  ///
  /// In en, this message translates to:
  /// **'No connection to shared session'**
  String get m8a210e3e2e;

  /// Нет цен для этой категории. Нажмите «Обновить цены» или выберите другую категорию.
  ///
  /// In en, this message translates to:
  /// **'Нет цен для этой категории. Нажмите «Обновить цены» или выберите другую категорию.'**
  String get m0d95c415de;

  /// Нет цены или курса · {p0}
  ///
  /// In en, this message translates to:
  /// **'Нет цены или курса · {p0}'**
  String m0dcfef836e(String p0);

  /// Неучтённые свойства
  ///
  /// In en, this message translates to:
  /// **'Неучтённые свойства'**
  String get m543e0d02c3;

  /// Нечестивая мощь у союзников, с
  ///
  /// In en, this message translates to:
  /// **'Unholy Might on allies, s'**
  String get m04b00ca0da;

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

  /// Новый план
  ///
  /// In en, this message translates to:
  /// **'Новый план'**
  String get me9d5fc6e8d;

  /// Нужен JSON персонажа GGG размером до 1 МиБ.
  ///
  /// In en, this message translates to:
  /// **'Нужен JSON персонажа GGG размером до 1 МиБ.'**
  String get mbf313e7f37;

  /// Нужен абсолютный путь.
  ///
  /// In en, this message translates to:
  /// **'An absolute path is needed.'**
  String get md90f3b7ecd;

  /// Нужен зарегистрированный адрес вида http://127.0.0.1:8080/callback.
  ///
  /// In en, this message translates to:
  /// **'Нужен зарегистрированный адрес вида http://127.0.0.1:8080/callback.'**
  String get ma6c07614e8;

  /// Нужен полный текст предмета.
  ///
  /// In en, this message translates to:
  /// **'Нужен полный текст предмета.'**
  String get m4ad3262dcb;

  /// Нужен публичный клиент GGG с правом account:characters. Вход откроется в браузере. Токен используется один раз и не сохраняется.
  ///
  /// In en, this message translates to:
  /// **'Нужен публичный клиент GGG с правом account:characters. Вход откроется в браузере. Токен используется один раз и не сохраняется.'**
  String get m0c3dd103cf;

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

  /// Нужно от 1 до 50 активных предложений с учётом уже добавленных.
  ///
  /// In en, this message translates to:
  /// **'Нужно от 1 до 50 активных предложений с учётом уже добавленных.'**
  String get mb1b739e84c;

  /// Нужны минимумы характеристик.
  ///
  /// In en, this message translates to:
  /// **'Нужны минимумы характеристик.'**
  String get m18bfdaf4a8;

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

  /// Оберег от заморозки
  ///
  /// In en, this message translates to:
  /// **'Оберег от заморозки'**
  String get m79c2d2ca0c;

  /// Оберег от кровотечения
  ///
  /// In en, this message translates to:
  /// **'Оберег от кровотечения'**
  String get mf82ef05cb0;

  /// Оберег от оглушения
  ///
  /// In en, this message translates to:
  /// **'Оберег от оглушения'**
  String get m21f93b49b3;

  /// Обереги
  ///
  /// In en, this message translates to:
  /// **'Обереги'**
  String get m072b1c9504;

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

  /// Обновите движок для загрузки дерева.
  ///
  /// In en, this message translates to:
  /// **'For a finished PoB II tree, update MCP to 0.7.0.'**
  String get md25773fded;

  /// Обновите комплект движка для смены лиги.
  ///
  /// In en, this message translates to:
  /// **'Обновите комплект движка для смены лиги.'**
  String get mc3fa44f455;

  /// Обновите мастерскую и движок до одного выпуска.
  ///
  /// In en, this message translates to:
  /// **'Обновите мастерскую и движок до одного выпуска.'**
  String get m7eb5a0ccef;

  /// Обновите список предложений.
  ///
  /// In en, this message translates to:
  /// **'Обновите список предложений.'**
  String get mbaf5ecbc49;

  /// Обновить PoB2Engine
  ///
  /// In en, this message translates to:
  /// **'Update PoB2Engine'**
  String get m3ec99cd760;

  /// Обновить курсы
  ///
  /// In en, this message translates to:
  /// **'Обновить курсы'**
  String get m2876bf9b90;

  /// Обновить пакет
  ///
  /// In en, this message translates to:
  /// **'Обновить пакет'**
  String get m84868a6960;

  /// Обновить список
  ///
  /// In en, this message translates to:
  /// **'Обновить список'**
  String get m163a016f3d;

  /// Обновить список сборок
  ///
  /// In en, this message translates to:
  /// **'Update build list'**
  String get m3d7df93803;

  /// Обновить цены
  ///
  /// In en, this message translates to:
  /// **'Обновить цены'**
  String get ma230fa3184;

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

  /// Обновления отключены параметром --offline. Для проверки запустите приложение без этого параметра.
  ///
  /// In en, this message translates to:
  /// **'Обновления отключены параметром --offline. Для проверки запустите приложение без этого параметра.'**
  String get mdf90069586;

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

  /// Общие
  ///
  /// In en, this message translates to:
  /// **'Общие'**
  String get m72e67fb326;

  /// Общие пассивы
  ///
  /// In en, this message translates to:
  /// **'Shared passives'**
  String get m484c9330fa;

  /// Общий бюджет
  ///
  /// In en, this message translates to:
  /// **'Общий бюджет'**
  String get me86d61909d;

  /// Объявлений · {p0}
  ///
  /// In en, this message translates to:
  /// **'Объявлений · {p0}'**
  String m2c09a297b9(String p0);

  /// Обычное попадание
  ///
  /// In en, this message translates to:
  /// **'Обычное попадание'**
  String get ma16dd8ce77;

  /// Обычные
  ///
  /// In en, this message translates to:
  /// **'Обычные'**
  String get m80596acdee;

  /// Огонь
  ///
  /// In en, this message translates to:
  /// **'Fire'**
  String get m8cb7d50be2;

  /// Огонь, %
  ///
  /// In en, this message translates to:
  /// **'Огонь, %'**
  String get mc16ae4641a;

  /// Ограничений · {p0}
  ///
  /// In en, this message translates to:
  /// **'Ограничений · {p0}'**
  String mb044a9551c(String p0);

  /// Ограничения
  ///
  /// In en, this message translates to:
  /// **'Ограничения'**
  String get m02b7a03ed5;

  /// Ограничения · появилось {p0}, исчезло {p1}
  ///
  /// In en, this message translates to:
  /// **'Ограничения · появилось {p0}, исчезло {p1}'**
  String m974c74a483(String p0, String p1);

  /// Ограничения расчёта
  ///
  /// In en, this message translates to:
  /// **'Ограничения расчёта'**
  String get maec9734bfa;

  /// Один бой из серии. Итоговый DPS усреднён.
  ///
  /// In en, this message translates to:
  /// **'Один бой из серии. Итоговый DPS усреднён.'**
  String get m2b91dcb8bd;

  /// Одна задача на строку
  ///
  /// In en, this message translates to:
  /// **'One task per line'**
  String get m5791044c7e;

  /// Одна цель · среднее за {p0} боёв
  ///
  /// In en, this message translates to:
  /// **'Одна цель · среднее за {p0} боёв'**
  String m5238d5dfff(String p0);

  /// Одно попадание до защиты цели. План сохраняется вручную в JSON.
  ///
  /// In en, this message translates to:
  /// **'Одно попадание до защиты цели. План сохраняется вручную в JSON.'**
  String get m62dc7fdcb5;

  /// Ожидаем подтверждение в браузере и ответ GGG…
  ///
  /// In en, this message translates to:
  /// **'Ожидаем подтверждение в браузере и ответ GGG…'**
  String get m1db28b3797;

  /// Ожидаемое время боя, с
  ///
  /// In en, this message translates to:
  /// **'Estimated time to kill, s'**
  String get mb5d6941b26;

  /// Ожидаемое время поджога, с
  ///
  /// In en, this message translates to:
  /// **'Expected ignite uptime, s'**
  String get mdb4d480f14;

  /// Ожидаемое число попаданий за бой
  ///
  /// In en, this message translates to:
  /// **'Expected hits per encounter'**
  String get m83ab6bea4f;

  /// Ожидает расчёта
  ///
  /// In en, this message translates to:
  /// **'Awaiting calculation'**
  String get m480c4531b2;

  /// Ожидалась ссылка HTTPS
  ///
  /// In en, this message translates to:
  /// **'Ожидалась ссылка HTTPS'**
  String get mb8103f6e4d;

  /// Ожидалось описание предмета от движка
  ///
  /// In en, this message translates to:
  /// **'Ожидалось описание предмета от движка'**
  String get ma5eb9e2309;

  /// Ожидался XML сборки PoE 2.
  ///
  /// In en, this message translates to:
  /// **'Ожидался XML сборки PoE 2.'**
  String get m9b7662cbd3;

  /// Ожидался один файл {p0}.
  ///
  /// In en, this message translates to:
  /// **'Ожидался один файл {p0}.'**
  String ma39e392cb4(String p0);

  /// Ожидался отчёт движка Go
  ///
  /// In en, this message translates to:
  /// **'Ожидался отчёт движка Go'**
  String get mc28d012be5;

  /// Ожидался план в формате JSON
  ///
  /// In en, this message translates to:
  /// **'Ожидался план в формате JSON'**
  String get m85d261d66b;

  /// Ожидался торговый каталог
  ///
  /// In en, this message translates to:
  /// **'PoB II trade catalog was expected'**
  String get mf587f90387;

  /// Ожидание актуальной ревизии сборки
  ///
  /// In en, this message translates to:
  /// **'Waiting for the latest build revision'**
  String get m57fd4800f7;

  /// Ожидание восстановления маны, с
  ///
  /// In en, this message translates to:
  /// **'Waiting for mana, s'**
  String get m10c6c60cda;

  /// Ожидание расчёта
  ///
  /// In en, this message translates to:
  /// **'Ожидание расчёта'**
  String get ma118a91f4f;

  /// Оливковый
  ///
  /// In en, this message translates to:
  /// **'Olive'**
  String get m36cd623ea4;

  /// Описание выпуска отсутствует
  ///
  /// In en, this message translates to:
  /// **'No release description'**
  String get m47cd7c0de1;

  /// Определяется по ходу боя
  ///
  /// In en, this message translates to:
  /// **'Определяется по ходу боя'**
  String get mbf4ef735fa;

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

  /// Оружие III
  ///
  /// In en, this message translates to:
  /// **'Weapon III'**
  String get m568e0f7caa;

  /// Оружие {p0}
  ///
  /// In en, this message translates to:
  /// **'Weapon {p0}'**
  String m22f52ea429(String p0);

  /// Оружие с учётом локальных свойств
  ///
  /// In en, this message translates to:
  /// **'Weapon with local modifiers'**
  String get m031758f4a1;

  /// Осквернение неизвестно
  ///
  /// In en, this message translates to:
  /// **'Осквернение неизвестно'**
  String get md8de28caa2;

  /// Осквернено
  ///
  /// In en, this message translates to:
  /// **'Осквернено'**
  String get m83eb26db9a;

  /// Основное умение
  ///
  /// In en, this message translates to:
  /// **'Main skill'**
  String get md579b36c2e;

  /// Основные показатели без изменений
  ///
  /// In en, this message translates to:
  /// **'Основные показатели без изменений'**
  String get macb9c7eb17;

  /// Особых атак и команд
  ///
  /// In en, this message translates to:
  /// **'Особых атак и команд'**
  String get me4ba7f3da5;

  /// Оставшаяся броня цели
  ///
  /// In en, this message translates to:
  /// **'Remaining enemy armour'**
  String get m533ec261c4;

  /// Оставшееся время уже наложенного эффекта. Без этого значения начальное разрушение сохраняется весь бой, а при наличии умений разрушения действует их обычный срок.
  ///
  /// In en, this message translates to:
  /// **'Time left on an existing effect. If omitted, the initial break lasts throughout combat or for its regular duration when using armour break skills.'**
  String get meec915e117;

  /// Осталось
  ///
  /// In en, this message translates to:
  /// **'Осталось'**
  String get m0246a2516c;

  /// Осталось применений
  ///
  /// In en, this message translates to:
  /// **'Uses remaining'**
  String get me2a958abd6;

  /// Остальной урон
  ///
  /// In en, this message translates to:
  /// **'Остальной урон'**
  String get mdf4d8648ea;

  /// Остаток
  ///
  /// In en, this message translates to:
  /// **'Остаток'**
  String get m93c53d4855;

  /// Остаток здоровья после серии
  ///
  /// In en, this message translates to:
  /// **'Остаток здоровья после серии'**
  String get m62e9bbab8f;

  /// Остаток маны после серии
  ///
  /// In en, this message translates to:
  /// **'Остаток маны после серии'**
  String get mf5091916bc;

  /// Остаток щита после серии
  ///
  /// In en, this message translates to:
  /// **'Остаток щита после серии'**
  String get m792cf07d7c;

  /// Остаток энергии
  ///
  /// In en, this message translates to:
  /// **'Остаток энергии'**
  String get m8647bb509c;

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

  /// Ответ GGG превышает 1 МиБ.
  ///
  /// In en, this message translates to:
  /// **'Ответ GGG превышает 1 МиБ.'**
  String get m3ee891b2ab;

  /// Ответ превышает допустимый размер
  ///
  /// In en, this message translates to:
  /// **'Response exceeds allowed size'**
  String get mcdc8c3d8af;

  /// Ответных взрывов ледяной брони
  ///
  /// In en, this message translates to:
  /// **'Arctic Armour retaliations'**
  String get m9b949ca284;

  /// Отдалить
  ///
  /// In en, this message translates to:
  /// **'Zoom out'**
  String get m8e6a41ecd0;

  /// Отдельный множитель, %
  ///
  /// In en, this message translates to:
  /// **'Отдельный множитель, %'**
  String get m09df038e8b;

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

  /// Отключить копию
  ///
  /// In en, this message translates to:
  /// **'Отключить копию'**
  String get m6f3214043c;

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

  /// Откройте сборку, чтобы выбрать её лигу, сравнить экипировку и вести список покупок.
  ///
  /// In en, this message translates to:
  /// **'Откройте сборку, чтобы выбрать её лигу, сравнить экипировку и вести список покупок.'**
  String get m1a4327b9b0;

  /// Откройте сборку.
  ///
  /// In en, this message translates to:
  /// **'Откройте сборку.'**
  String get m165ea0c513;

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

  /// Открыть PoB2Engine
  ///
  /// In en, this message translates to:
  /// **'Открыть PoB2Engine'**
  String get mbf55dee95e;

  /// Открыть XML
  ///
  /// In en, this message translates to:
  /// **'Open XML'**
  String get mdccda63f51;

  /// Открыть XML сборки
  ///
  /// In en, this message translates to:
  /// **'Открыть XML сборки'**
  String get m8b5471d1b7;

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

  /// Открыть копию
  ///
  /// In en, this message translates to:
  /// **'Открыть копию'**
  String get m94e1857ff5;

  /// Открыть общую сборку
  ///
  /// In en, this message translates to:
  /// **'Open shared build'**
  String get me005edfdd2;

  /// Открыть план JSON
  ///
  /// In en, this message translates to:
  /// **'Открыть план JSON'**
  String get m6c4f8db746;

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

  /// Отменить цель
  ///
  /// In en, this message translates to:
  /// **'Отменить цель'**
  String get md920190e50;

  /// Отметить покупку
  ///
  /// In en, this message translates to:
  /// **'Отметить покупку'**
  String get mc1c1b0098a;

  /// Относительно предела · было ({p0}) и стало, п. п.
  ///
  /// In en, this message translates to:
  /// **'Относительно предела · было ({p0}) и стало, п. п.'**
  String m909c7519da(String p0);

  /// Относительно предела, п. п.
  ///
  /// In en, this message translates to:
  /// **'Относительно предела, п. п.'**
  String get m12d5962434;

  /// Относительное изменение · {p0} % · шкала до 100 %
  ///
  /// In en, this message translates to:
  /// **'Относительное изменение · {p0} % · шкала до 100 %'**
  String m79aceda6f8(String p0);

  /// Отсчёт начинается после сотворения Стены льда. Пустое поле исключает взрывы. Ноль означает мгновенное разрушение. В первые 0,5 с действует штраф 80%, если кристаллы разрушил противник.
  ///
  /// In en, this message translates to:
  /// **'The delay starts after casting Frost Wall. Leave blank for no explosions. Zero means immediate destruction. Crystals destroyed by enemies within the first 0.5 s deal 80% less damage.'**
  String get m21247046cf;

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

  /// Охристый
  ///
  /// In en, this message translates to:
  /// **'Ochre'**
  String get m3ea81205c1;

  /// Оценивать незаданные пороги
  ///
  /// In en, this message translates to:
  /// **'Оценивать незаданные пороги'**
  String get m0b43ab9d09;

  /// Оценить поддержку
  ///
  /// In en, this message translates to:
  /// **'Preview support'**
  String get m28af538cbc;

  /// Оценка
  ///
  /// In en, this message translates to:
  /// **'Оценка'**
  String get mfec2ceaccc;

  /// Оценка за {p0} с
  ///
  /// In en, this message translates to:
  /// **'Оценка за {p0} с'**
  String m57597b2154(String p0);

  /// Оценка по базовой броне для уровня противника
  ///
  /// In en, this message translates to:
  /// **'Estimated from base armour at the target’s level'**
  String get m91b0d4f1ab;

  /// Оценка по заданной броне противника
  ///
  /// In en, this message translates to:
  /// **'Estimated from the specified enemy armour'**
  String get m8e8a1f5556;

  /// Оценка равна цене со знаком минус. Сначала идут дешёвые подходящие варианты.
  ///
  /// In en, this message translates to:
  /// **'Оценка равна цене со знаком минус. Сначала идут дешёвые подходящие варианты.'**
  String get mf5fcd9b622;

  /// Оценка урона по секундам. Выберите столбец для просмотра событий.
  ///
  /// In en, this message translates to:
  /// **'Оценка урона по секундам. Выберите столбец для просмотра событий.'**
  String get ma3fa33d916;

  /// Оценка — на сколько стало меньше предупреждений.
  ///
  /// In en, this message translates to:
  /// **'Оценка — на сколько стало меньше предупреждений.'**
  String get m5d05a67de8;

  /// Оценка — прирост DPS в процентах.
  ///
  /// In en, this message translates to:
  /// **'Оценка — прирост DPS в процентах.'**
  String get mecfcd95779;

  /// Оценка — прирост EHP в процентах.
  ///
  /// In en, this message translates to:
  /// **'Оценка — прирост EHP в процентах.'**
  String get md57b680296;

  /// Оценка — средний прирост доступных DPS и EHP в процентах.
  ///
  /// In en, this message translates to:
  /// **'Оценка — средний прирост доступных DPS и EHP в процентах.'**
  String get mbc45999f56;

  /// Оценка ≈ {p0}
  ///
  /// In en, this message translates to:
  /// **'Оценка ≈ {p0}'**
  String m1f7a191cf3(String p0);

  /// Оценки по лиге. Проверяйте базу, вариант и осквернение. Цена конкретного объявления может отличаться.
  ///
  /// In en, this message translates to:
  /// **'Оценки по лиге. Проверяйте базу, вариант и осквернение. Цена конкретного объявления может отличаться.'**
  String get ma8caacc965;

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

  /// Очки дерева
  ///
  /// In en, this message translates to:
  /// **'Очки дерева'**
  String get mddedc66982;

  /// Очки пассивов
  ///
  /// In en, this message translates to:
  /// **'Очки пассивов'**
  String get m77649d7732;

  /// Очки пути · {p0}
  ///
  /// In en, this message translates to:
  /// **'Path points · {p0}'**
  String mbe045b91a6(String p0);

  /// Очки, доступные наборам
  ///
  /// In en, this message translates to:
  /// **'Очки, доступные наборам'**
  String get m8e4cbf4329;

  /// Очки: {p0}
  ///
  /// In en, this message translates to:
  /// **'Points: {p0}'**
  String m07817efe16(String p0);

  /// Очков дерева
  ///
  /// In en, this message translates to:
  /// **'Очков дерева'**
  String get m9e0c80a069;

  /// Ошибка
  ///
  /// In en, this message translates to:
  /// **'Ошибка'**
  String get mbf22dfeeba;

  /// Ошибка GGG (HTTP {p0}).
  ///
  /// In en, this message translates to:
  /// **'Ошибка GGG (HTTP {p0}).'**
  String m2c59f0769d(String p0);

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

  /// Папка сборок изменилась.
  ///
  /// In en, this message translates to:
  /// **'The PoB II build folder has changed.'**
  String get mb898735b7f;

  /// Папка сборок недоступна: {p0}
  ///
  /// In en, this message translates to:
  /// **'PoB II build folder unavailable: {p0}'**
  String m610db38c9b(String p0);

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

  /// Пассивы для всех наборов оружия
  ///
  /// In en, this message translates to:
  /// **'Passives for all weapon sets'**
  String get ma84f418dc9;

  /// Пассивы для обоих наборов оружия
  ///
  /// In en, this message translates to:
  /// **'Пассивы для обоих наборов оружия'**
  String get m176ae98da8;

  /// Пассивы только для набора оружия {p0}. Сейчас для расчёта выбран набор {p1}.
  ///
  /// In en, this message translates to:
  /// **'Пассивы только для набора оружия {p0}. Сейчас для расчёта выбран набор {p1}.'**
  String ma7c37b0314(String p0, String p1);

  /// Пассивы — {p0}   ·   Предметы — {p1}   ·   Группы умений — {p2}
  ///
  /// In en, this message translates to:
  /// **'Пассивы — {p0}   ·   Предметы — {p1}   ·   Группы умений — {p2}'**
  String m1c84caef92(String p0, String p1, String p2);

  /// Первая сборка
  ///
  /// In en, this message translates to:
  /// **'First build'**
  String get m3e11e6ffe0;

  /// Первое возможное добивание, с
  ///
  /// In en, this message translates to:
  /// **'First possible culling strike, s'**
  String get me879d18ef0;

  /// Первый удар, с
  ///
  /// In en, this message translates to:
  /// **'First hit, s'**
  String get mbb3d3a97ce;

  /// Перебор ограничен. Возможно, есть более выгодный комплект.
  ///
  /// In en, this message translates to:
  /// **'Перебор ограничен. Возможно, есть более выгодный комплект.'**
  String get ma1b4327dfe;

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

  /// Перезарядка Скачка, с
  ///
  /// In en, this message translates to:
  /// **'Перезарядка Скачка, с'**
  String get m447eecfe80;

  /// Перезарядка, с
  ///
  /// In en, this message translates to:
  /// **'Перезарядка, с'**
  String get m8ac138d14c;

  /// Перенести план и заметки текущей сборки в копию
  ///
  /// In en, this message translates to:
  /// **'Перенести план и заметки текущей сборки в копию'**
  String get m54b95b4560;

  /// Перенос в список добавляет поддержку, обратно — убирает
  ///
  /// In en, this message translates to:
  /// **'Drag support gems into the list to add them or out to remove them'**
  String get m9af13a3399;

  /// Перенос остановлен
  ///
  /// In en, this message translates to:
  /// **'Перенос остановлен'**
  String get m9efda5c150;

  /// Пересчитать на Go
  ///
  /// In en, this message translates to:
  /// **'Пересчитать на Go'**
  String get m09d52780aa;

  /// Пересчёт…
  ///
  /// In en, this message translates to:
  /// **'Пересчёт…'**
  String get md5d2cebb0d;

  /// Перетащите камень сюда или нажмите на иконку для настройки
  ///
  /// In en, this message translates to:
  /// **'Drag a gem here or select its icon to configure it'**
  String get m24ad4cc4a3;

  /// Периодический урон по герою с Истощением в секунду
  ///
  /// In en, this message translates to:
  /// **'Damage taken per second after Withered'**
  String get ma2284a035e;

  /// Персонаж не найден.
  ///
  /// In en, this message translates to:
  /// **'Персонаж не найден.'**
  String get m3f19ca30f5;

  /// Персонаж не найден. Проверьте имя и аккаунт.
  ///
  /// In en, this message translates to:
  /// **'Персонаж не найден. Проверьте имя и аккаунт.'**
  String get m88b0a4b3d2;

  /// Перчатки
  ///
  /// In en, this message translates to:
  /// **'Gloves'**
  String get m98aa5e2776;

  /// Пик горючести за бой, %
  ///
  /// In en, this message translates to:
  /// **'Пик горючести за бой, %'**
  String get m93e543decc;

  /// Пик за интервал · {p0}
  ///
  /// In en, this message translates to:
  /// **'Пик за интервал · {p0}'**
  String m590feba8e2(String p0);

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

  /// План и заметки перенесены в предварительную копию.
  ///
  /// In en, this message translates to:
  /// **'План и заметки перенесены в предварительную копию.'**
  String get m4287fd6737;

  /// План покупок
  ///
  /// In en, this message translates to:
  /// **'План покупок'**
  String get mf023b0f720;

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

  /// План сохранён в {p0}
  ///
  /// In en, this message translates to:
  /// **'План сохранён в {p0}'**
  String mb76e6ea103(String p0);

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

  /// По умолчанию · {p0}%
  ///
  /// In en, this message translates to:
  /// **'По умолчанию · {p0}%'**
  String m2ea7e62902(String p0);

  /// По умолчанию броня зависит от уровня цели. Автоматический уровень ограничен 85-м. Введённое количество брони имеет приоритет, в том числе ноль. Броня снижает физический урон каждого попадания максимум на 75%.
  ///
  /// In en, this message translates to:
  /// **'Default armour depends on target level. Automatic level is capped at 85. Manual armour takes precedence, including zero. Armour reduces physical damage by up to 75% per hit.'**
  String get m5e51984a88;

  /// По условиям сборки
  ///
  /// In en, this message translates to:
  /// **'По условиям сборки'**
  String get m7e9e86c61f;

  /// Победы, %
  ///
  /// In en, this message translates to:
  /// **'Победы, %'**
  String get m9b4c9ae587;

  /// Повреждена запись курса обмена
  ///
  /// In en, this message translates to:
  /// **'Повреждена запись курса обмена'**
  String get ma4b5ca0670;

  /// Повреждена привязка сборки к движку
  ///
  /// In en, this message translates to:
  /// **'The build\'\'s engine binding is corrupted'**
  String get m9fd15a00ec;

  /// Повреждён комплект данных GGG.
  ///
  /// In en, this message translates to:
  /// **'Повреждён комплект данных GGG.'**
  String get m053c28b410;

  /// Повреждён список покупок.
  ///
  /// In en, this message translates to:
  /// **'Повреждён список покупок.'**
  String get m58e1cde78a;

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

  /// Повторно собрано сгустков
  ///
  /// In en, this message translates to:
  /// **'Повторно собрано сгустков'**
  String get mc573adc864;

  /// Повторов
  ///
  /// In en, this message translates to:
  /// **'Повторов'**
  String get m6604dde334;

  /// Повторы Высвобождения
  ///
  /// In en, this message translates to:
  /// **'Повторы Высвобождения'**
  String get mc62ebe1747;

  /// Поглощений разрушения
  ///
  /// In en, this message translates to:
  /// **'Full armour breaks consumed'**
  String get m9f1b0d3e90;

  /// Поглощений электризации
  ///
  /// In en, this message translates to:
  /// **'Electrocutes consumed'**
  String get md76d0ef44c;

  /// Поглощено руническим барьером
  ///
  /// In en, this message translates to:
  /// **'Поглощено руническим барьером'**
  String get m70e44d2e5e;

  /// Подавление урона чар
  ///
  /// In en, this message translates to:
  /// **'Spell Suppression Chance'**
  String get mbcc0fdbe14;

  /// Подбор
  ///
  /// In en, this message translates to:
  /// **'Подбор'**
  String get m80e15a56d9;

  /// Подбор учитывает остаток бюджета и все предложения до отметки о покупке. Оценки зависят от поддержки свойств движком.
  ///
  /// In en, this message translates to:
  /// **'Подбор учитывает остаток бюджета и все предложения до отметки о покупке. Оценки зависят от поддержки свойств движком.'**
  String get m79a1667668;

  /// Подбор учитывает типы умения. Взаимодействия поддержек и условия боя проверены частично.
  ///
  /// In en, this message translates to:
  /// **'Подбор учитывает типы умения. Взаимодействия поддержек и условия боя проверены частично.'**
  String get m518089ffac;

  /// Подготовить PoB II
  ///
  /// In en, this message translates to:
  /// **'Set up PoB II'**
  String get mb66419affe;

  /// Подготовить поиск
  ///
  /// In en, this message translates to:
  /// **'Подготовить поиск'**
  String get m51a19694a1;

  /// Подготовка PoB II
  ///
  /// In en, this message translates to:
  /// **'Set up PoB II'**
  String get mc1b2f9e3a6;

  /// Поддерживаются только свойства ауры союзника.
  ///
  /// In en, this message translates to:
  /// **'Поддерживаются только свойства ауры союзника.'**
  String get m826651aea2;

  /// Поддержка уже установлена
  ///
  /// In en, this message translates to:
  /// **'Support already socketed'**
  String get m44f5e9aa43;

  /// Поддержки не найдены
  ///
  /// In en, this message translates to:
  /// **'No support gems found'**
  String get m8ba2618d75;

  /// Поддержки общие для умений этого слота
  ///
  /// In en, this message translates to:
  /// **'Skills in this equipment slot share support gems'**
  String get mc2fd54cfce;

  /// Поддержки по типу умения
  ///
  /// In en, this message translates to:
  /// **'Поддержки по типу умения'**
  String get mdf2b7d0a51;

  /// Поджог
  ///
  /// In en, this message translates to:
  /// **'Поджог'**
  String get m4463c19746;

  /// Поджог, урон/с
  ///
  /// In en, this message translates to:
  /// **'Поджог, урон/с'**
  String get mf3e61320b6;

  /// Подключена стандартная папка сборок
  ///
  /// In en, this message translates to:
  /// **'Default PoB II folder connected'**
  String get macb6e985d8;

  /// Подключение Go
  ///
  /// In en, this message translates to:
  /// **'Подключение Go'**
  String get mfb6a56985c;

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

  /// Подключите Go
  ///
  /// In en, this message translates to:
  /// **'Подключите Go'**
  String get m767c5bcd22;

  /// Подключите PoB2Engine, чтобы загружать цены и сравнивать предметы.
  ///
  /// In en, this message translates to:
  /// **'Подключите PoB2Engine, чтобы загружать цены и сравнивать предметы.'**
  String get m929103aba7;

  /// Подключите движок через pob_editor_app.
  ///
  /// In en, this message translates to:
  /// **'Подключите движок через pob_editor_app.'**
  String get m5006f87a8a;

  /// Подключите локальный движок для сравнения
  ///
  /// In en, this message translates to:
  /// **'Подключите локальный движок для сравнения'**
  String get m703f582b30;

  /// Подключить
  ///
  /// In en, this message translates to:
  /// **'Connect'**
  String get m3af435b32e;

  /// Подключить Go
  ///
  /// In en, this message translates to:
  /// **'Подключить Go'**
  String get mf90483b6e9;

  /// Подключить данные игры
  ///
  /// In en, this message translates to:
  /// **'Подключить данные игры'**
  String get mc9b8617b7c;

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

  /// Подключить пакет
  ///
  /// In en, this message translates to:
  /// **'Подключить пакет'**
  String get mba749556b8;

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

  /// Подобрать комплект
  ///
  /// In en, this message translates to:
  /// **'Подобрать комплект'**
  String get m060508e78d;

  /// Подобрать поддержки основного умения
  ///
  /// In en, this message translates to:
  /// **'Подобрать поддержки основного умения'**
  String get m013851cece;

  /// Подождите до следующей сводки GGG.
  ///
  /// In en, this message translates to:
  /// **'Подождите до следующей сводки GGG.'**
  String get m1d36c943cd;

  /// Подтвердить очистку
  ///
  /// In en, this message translates to:
  /// **'Confirm cleaning'**
  String get m6287090984;

  /// Подтверждённый шанс крита, %
  ///
  /// In en, this message translates to:
  /// **'Confirmed critical hit chance, %'**
  String get m037bc9bf2f;

  /// Подходит
  ///
  /// In en, this message translates to:
  /// **'Подходит'**
  String get m5a3adaee3e;

  /// Подходящего комплекта среди проверенных вариантов нет.
  ///
  /// In en, this message translates to:
  /// **'Подходящего комплекта среди проверенных вариантов нет.'**
  String get m1d4f837e38;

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

  /// Поиск на Trade2
  ///
  /// In en, this message translates to:
  /// **'Поиск на Trade2'**
  String get m25bf461521;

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

  /// Показатели скопированы в формате JSON
  ///
  /// In en, this message translates to:
  /// **'Показатели скопированы в формате JSON'**
  String get m58a787d977;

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

  /// Показатели этапов
  ///
  /// In en, this message translates to:
  /// **'Показатели этапов'**
  String get m12c8c56e55;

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

  /// Показать ещё · осталось {p0}
  ///
  /// In en, this message translates to:
  /// **'Показать ещё · осталось {p0}'**
  String m95f0333ffd(String p0);

  /// Покупки
  ///
  /// In en, this message translates to:
  /// **'Покупки'**
  String get m5dfb415e92;

  /// Покупки отмечаются вручную. Итоги пересчитываются по выбранному курсу. Действия в игре не выполняются.
  ///
  /// In en, this message translates to:
  /// **'Покупки отмечаются вручную. Итоги пересчитываются по выбранному курсу. Действия в игре не выполняются.'**
  String get m5e9008f47b;

  /// Полное разрушение брони увеличивает физический урон от попаданий на 25%. Расколотая броня добавляет ещё 25% и требует полного разрушения.
  ///
  /// In en, this message translates to:
  /// **'Fully Broken Armour increases physical damage taken from hits by 25%. Sundered Armour adds another 25% and requires Fully Broken Armour.'**
  String get md10a18c40f;

  /// Полнота расчёта
  ///
  /// In en, this message translates to:
  /// **'Полнота расчёта'**
  String get m8776693037;

  /// Полнота расчёта · оценка
  ///
  /// In en, this message translates to:
  /// **'Полнота расчёта · оценка'**
  String get m074f0794a4;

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

  /// Полный щит, % времени
  ///
  /// In en, this message translates to:
  /// **'Полный щит, % времени'**
  String get m9de8552cfb;

  /// Полных разрушений
  ///
  /// In en, this message translates to:
  /// **'Full armour breaks'**
  String get mcab93f4308;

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

  /// Получено
  ///
  /// In en, this message translates to:
  /// **'Получено'**
  String get m06124cee5f;

  /// Получено ударов
  ///
  /// In en, this message translates to:
  /// **'Получено ударов'**
  String get me4b145949a;

  /// Получено энергии до ограничения
  ///
  /// In en, this message translates to:
  /// **'Получено энергии до ограничения'**
  String get m71af38fa9f;

  /// Получены отчёты не для всех этапов
  ///
  /// In en, this message translates to:
  /// **'Получены отчёты не для всех этапов'**
  String get m839a54519b;

  /// Пользовательские модификаторы
  ///
  /// In en, this message translates to:
  /// **'Custom modifiers'**
  String get m8c0ef0f511;

  /// Пользовательский пакет
  ///
  /// In en, this message translates to:
  /// **'Custom package'**
  String get m49a45a3d99;

  /// Поменять валюты
  ///
  /// In en, this message translates to:
  /// **'Поменять валюты'**
  String get m12c016e1a4;

  /// Попадание
  ///
  /// In en, this message translates to:
  /// **'Попадание'**
  String get mcf8919fed8;

  /// Попаданий в секунду
  ///
  /// In en, this message translates to:
  /// **'Попаданий в секунду'**
  String get m9765179977;

  /// Попаданий малых взрывов за бой
  ///
  /// In en, this message translates to:
  /// **'Secondary explosion hits during combat'**
  String get mbd5e4d6ffd;

  /// Попадания
  ///
  /// In en, this message translates to:
  /// **'Попадания'**
  String get mc256143f5c;

  /// Попадания за цикл, урон/с
  ///
  /// In en, this message translates to:
  /// **'Попадания за цикл, урон/с'**
  String get m95ad7878b6;

  /// Порог готовности к заморозке, %
  ///
  /// In en, this message translates to:
  /// **'Primed for Freeze threshold, %'**
  String get md3847a4a31;

  /// Порог добивания, % здоровья
  ///
  /// In en, this message translates to:
  /// **'Culling threshold, % life'**
  String get mf4c20de7c4;

  /// Порог заморозки с учётом эффектов
  ///
  /// In en, this message translates to:
  /// **'Effective freeze threshold'**
  String get mfbeffbcdb1;

  /// Порог оглушения
  ///
  /// In en, this message translates to:
  /// **'Порог оглушения'**
  String get m49d958d282;

  /// Порог состояний
  ///
  /// In en, this message translates to:
  /// **'Порог состояний'**
  String get mc5a6c17d22;

  /// Порог стихийных состояний
  ///
  /// In en, this message translates to:
  /// **'Порог стихийных состояний'**
  String get m8b11132546;

  /// Порядок в ротации
  ///
  /// In en, this message translates to:
  /// **'Rotation order'**
  String get m15ead8703a;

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

  /// После обновления выберите прежний снимок. Если он уже содержит сборку, оставьте выбор XML пустым.
  ///
  /// In en, this message translates to:
  /// **'После обновления выберите прежний снимок. Если он уже содержит сборку, оставьте выбор XML пустым.'**
  String get md930d41be6;

  /// После переноса
  ///
  /// In en, this message translates to:
  /// **'После переноса'**
  String get mdfe8247f2a;

  /// После смены пакета перезапустите приложение и движок.
  ///
  /// In en, this message translates to:
  /// **'После смены пакета перезапустите приложение и движок.'**
  String get m424908b8b1;

  /// После ≈
  ///
  /// In en, this message translates to:
  /// **'После ≈'**
  String get m8441196b72;

  /// Последний удар, с
  ///
  /// In en, this message translates to:
  /// **'Last hit, s'**
  String get mfbf50c0b53;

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

  /// Постепенный DPS до защиты цели
  ///
  /// In en, this message translates to:
  /// **'Постепенный DPS до защиты цели'**
  String get m6b9194b9c1;

  /// Постепенный DPS умения по цели
  ///
  /// In en, this message translates to:
  /// **'Постепенный DPS умения по цели'**
  String get m25c1c2b8e1;

  /// Постепенный урон в секунду
  ///
  /// In en, this message translates to:
  /// **'Постепенный урон в секунду'**
  String get mad7bbf5279;

  /// Постепенный урон в секунду · {p0}
  ///
  /// In en, this message translates to:
  /// **'Постепенный урон в секунду · {p0}'**
  String m424d846e22(String p0);

  /// Потеряно маны
  ///
  /// In en, this message translates to:
  /// **'Mana lost'**
  String get mc1a0f16a22;

  /// Поток изменений закрыт
  ///
  /// In en, this message translates to:
  /// **'Change thread closed'**
  String get me5e5204ccf;

  /// Потрачено
  ///
  /// In en, this message translates to:
  /// **'Потрачено'**
  String get m1a6df4a743;

  /// Потрачено здоровья
  ///
  /// In en, this message translates to:
  /// **'Потрачено здоровья'**
  String get mcbc3082579;

  /// Потрачено маны
  ///
  /// In en, this message translates to:
  /// **'Потрачено маны'**
  String get m7b0cd82a6d;

  /// Потрачено очков восхождения
  ///
  /// In en, this message translates to:
  /// **'Потрачено очков восхождения'**
  String get mbadd92f164;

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

  /// Похищено в секунду
  ///
  /// In en, this message translates to:
  /// **'Похищено в секунду'**
  String get m15d0b80ec3;

  /// Похищено за бой
  ///
  /// In en, this message translates to:
  /// **'Похищено за бой'**
  String get mf2298fe255;

  /// Пояс
  ///
  /// In en, this message translates to:
  /// **'Belt'**
  String get m51d2753a44;

  /// Пояснения
  ///
  /// In en, this message translates to:
  /// **'Пояснения'**
  String get m1b845a1c64;

  /// Правила расчёта
  ///
  /// In en, this message translates to:
  /// **'Правила расчёта'**
  String get maf0775da51;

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

  /// Превышен размер комплекта GGG.
  ///
  /// In en, this message translates to:
  /// **'Превышен размер комплекта GGG.'**
  String get mda0bdfdf56;

  /// Превышение
  ///
  /// In en, this message translates to:
  /// **'Превышение'**
  String get mc97cc330c3;

  /// Превышено время выполнения {p0}
  ///
  /// In en, this message translates to:
  /// **'Runtime exceeded {p0}'**
  String m1a132e5834(String p0);

  /// Предел
  ///
  /// In en, this message translates to:
  /// **'Предел'**
  String get ma1af764818;

  /// Предел · {p0}
  ///
  /// In en, this message translates to:
  /// **'Предел · {p0}'**
  String m01e929f558(String p0);

  /// Предел блока
  ///
  /// In en, this message translates to:
  /// **'Предел блока'**
  String get m25e5b2df3e;

  /// Предел зарядов
  ///
  /// In en, this message translates to:
  /// **'Предел зарядов'**
  String get mba74719779;

  /// Предел стадий ледяной брони
  ///
  /// In en, this message translates to:
  /// **'Arctic Armour stage limit'**
  String get ma7ba6bee58;

  /// Предел сфер
  ///
  /// In en, this message translates to:
  /// **'Предел сфер'**
  String get mf5085acd52;

  /// Предел теней
  ///
  /// In en, this message translates to:
  /// **'Предел теней'**
  String get mc5a37d5ddb;

  /// Предел тьмы
  ///
  /// In en, this message translates to:
  /// **'Предел тьмы'**
  String get mbea827ca32;

  /// Предложение не найдено.
  ///
  /// In en, this message translates to:
  /// **'Предложение не найдено.'**
  String get m9b6dd67f78;

  /// Предложения
  ///
  /// In en, this message translates to:
  /// **'Предложения'**
  String get m0d635ea815;

  /// Предмет
  ///
  /// In en, this message translates to:
  /// **'Предмет'**
  String get m47703f98d3;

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

  /// Предмет не подходит для этой ячейки
  ///
  /// In en, this message translates to:
  /// **'Предмет не подходит для этой ячейки'**
  String get m36efcb0015;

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

  /// Предупреждения · {p0}
  ///
  /// In en, this message translates to:
  /// **'Warnings · {p0}'**
  String m39215290bb(String p0);

  /// Предупреждения и пропуски
  ///
  /// In en, this message translates to:
  /// **'Предупреждения и пропуски'**
  String get m79a731672e;

  /// Предупреждения: {p0}
  ///
  /// In en, this message translates to:
  /// **'Warnings: {p0}'**
  String m28ba7365b1(String p0);

  /// Предыдущая копия повреждена или предназначена для другой версии.
  ///
  /// In en, this message translates to:
  /// **'Предыдущая копия повреждена или предназначена для другой версии.'**
  String get m9bc1ba22cd;

  /// Предыдущая пара восстановлена и проверена через Go
  ///
  /// In en, this message translates to:
  /// **'Предыдущая пара восстановлена и проверена через Go'**
  String get mbbaae352e6;

  /// Предыдущие результаты · пересчёт Go
  ///
  /// In en, this message translates to:
  /// **'Предыдущие результаты · пересчёт Go'**
  String get me37c244ad7;

  /// Предыдущий расчёт
  ///
  /// In en, this message translates to:
  /// **'Previous calculation'**
  String get mc0aa51ea34;

  /// Предыдущий этап
  ///
  /// In en, this message translates to:
  /// **'Предыдущий этап'**
  String get m1d6991db15;

  /// Преобразование физического урона, %
  ///
  /// In en, this message translates to:
  /// **'Преобразование физического урона, %'**
  String get mf28e8ebf5d;

  /// При обновлении загружаются три последних завершённых часа. PoB II — независимое приложение без официальной поддержки Grinding Gear Games.
  ///
  /// In en, this message translates to:
  /// **'При обновлении загружаются три последних завершённых часа. PoB II — независимое приложение без официальной поддержки Grinding Gear Games.'**
  String get m637a3343f2;

  /// При смене восхождения очки прежней ветви будут сняты. Основное дерево сохранится.
  ///
  /// In en, this message translates to:
  /// **'При смене восхождения очки прежней ветви будут сняты. Основное дерево сохранится.'**
  String get m77fca974cc;

  /// Прибавка
  ///
  /// In en, this message translates to:
  /// **'Прибавка'**
  String get m94b4ee45e9;

  /// Прибавки к сопротивлениям, %
  ///
  /// In en, this message translates to:
  /// **'Прибавки к сопротивлениям, %'**
  String get m139cdd4376;

  /// Приблизительно
  ///
  /// In en, this message translates to:
  /// **'Приблизительно'**
  String get m7e941c6ee2;

  /// Приблизить
  ///
  /// In en, this message translates to:
  /// **'Zoom in'**
  String get mbfb85a0178;

  /// Призыв
  ///
  /// In en, this message translates to:
  /// **'Призыв'**
  String get m4af72c47e7;

  /// Приложение остаётся открытым, чтобы сохранить данные: {p0}
  ///
  /// In en, this message translates to:
  /// **'The application remains open to save data: {p0}'**
  String md25ca8974f(String p0);

  /// Применение
  ///
  /// In en, this message translates to:
  /// **'Применение'**
  String get m94c9a70a78;

  /// Применений в секунду
  ///
  /// In en, this message translates to:
  /// **'Применений в секунду'**
  String get md2a38dace8;

  /// Применений полного флакона жизни
  ///
  /// In en, this message translates to:
  /// **'Применений полного флакона жизни'**
  String get ma055ee8e9d;

  /// Применений полного флакона маны
  ///
  /// In en, this message translates to:
  /// **'Применений полного флакона маны'**
  String get m4e363e08f3;

  /// Применений с зарядами
  ///
  /// In en, this message translates to:
  /// **'Применений с зарядами'**
  String get m40153a32f1;

  /// Применения
  ///
  /// In en, this message translates to:
  /// **'Применения'**
  String get m0709f75ea4;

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

  /// Применить курс
  ///
  /// In en, this message translates to:
  /// **'Применить курс'**
  String get mc6c97dcc9a;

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

  /// Пример Воина
  ///
  /// In en, this message translates to:
  /// **'Пример Воина'**
  String get m4f5bd0ab8a;

  /// Пример Воина · без сети
  ///
  /// In en, this message translates to:
  /// **'Пример Воина · без сети'**
  String get m5b1620f8ca;

  /// Примерить
  ///
  /// In en, this message translates to:
  /// **'Примерить'**
  String get m719db023ec;

  /// Примерка
  ///
  /// In en, this message translates to:
  /// **'Item preview'**
  String get mae2ea1c701;

  /// Примерка недоступна
  ///
  /// In en, this message translates to:
  /// **'Примерка недоступна'**
  String get m2602becbf3;

  /// Приоритет в ротации (1 — первый)
  ///
  /// In en, this message translates to:
  /// **'Rotation priority (1 goes first)'**
  String get m729ae1b0de;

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

  /// Прирост DPS одного умения. Проверьте стоимость и вместимость.
  ///
  /// In en, this message translates to:
  /// **'Прирост DPS одного умения. Проверьте стоимость и вместимость.'**
  String get m4a763c8cde;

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

  /// Приспешников в группе
  ///
  /// In en, this message translates to:
  /// **'Minions in group'**
  String get m80fc22e2a6;

  /// Проверено вариантов · {p0}
  ///
  /// In en, this message translates to:
  /// **'Проверено вариантов · {p0}'**
  String md689f2605d(String p0);

  /// Проверено поддержек · {p0} / {p1}
  ///
  /// In en, this message translates to:
  /// **'Проверено поддержек · {p0} / {p1}'**
  String m60785a9b22(String p0, String p1);

  /// Проверено этапов прокачки · {p0}
  ///
  /// In en, this message translates to:
  /// **'Проверено этапов прокачки · {p0}'**
  String ma20b920db8(String p0);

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

  /// Проверить сборку
  ///
  /// In en, this message translates to:
  /// **'Проверить сборку'**
  String get m50e8514ee9;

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

  /// Проверка защиты · попадания
  ///
  /// In en, this message translates to:
  /// **'Проверка защиты · попадания'**
  String get m143d3f1a03;

  /// Проверка пакета перед установкой не пройдена
  ///
  /// In en, this message translates to:
  /// **'Package check before installation failed'**
  String get m6f4c708fbf;

  /// Проверка по очереди снимает предметы в копии сборки. Доля бюджета зависит от числа требований. Проверьте базу и фильтры перед открытием Trade2.
  ///
  /// In en, this message translates to:
  /// **'Проверка по очереди снимает предметы в копии сборки. Доля бюджета зависит от числа требований. Проверьте базу и фильтры перед открытием Trade2.'**
  String get ma2e850bc34;

  /// Проверка совместимости Go
  ///
  /// In en, this message translates to:
  /// **'Проверка совместимости Go'**
  String get m730f344c3c;

  /// Проверка сохранения заметок
  ///
  /// In en, this message translates to:
  /// **'Проверка сохранения заметок'**
  String get mfe59fdf1e0;

  /// Проверка установки
  ///
  /// In en, this message translates to:
  /// **'Проверка установки'**
  String get m22c722aa28;

  /// Проверьте данные
  ///
  /// In en, this message translates to:
  /// **'Проверьте данные'**
  String get mc3b35f43be;

  /// Проверьте длину текста предмета или название слота.
  ///
  /// In en, this message translates to:
  /// **'Проверьте длину текста предмета или название слота.'**
  String get m44377618be;

  /// Проверьте имя персонажа.
  ///
  /// In en, this message translates to:
  /// **'Проверьте имя персонажа.'**
  String get ma5297601bd;

  /// Проверьте пакет данных
  ///
  /// In en, this message translates to:
  /// **'Проверьте пакет данных'**
  String get md0f5f4d4e7;

  /// Проверьте синтаксис JSON персонажа.
  ///
  /// In en, this message translates to:
  /// **'Проверьте синтаксис JSON персонажа.'**
  String get me616d45039;

  /// Проверьте сумму
  ///
  /// In en, this message translates to:
  /// **'Проверьте сумму'**
  String get ma0427be659;

  /// Проверьте текст, чтобы увидеть описание и совместимость
  ///
  /// In en, this message translates to:
  /// **'Check text to see description and compatibility'**
  String get m21d9ad659d;

  /// Проверьте формат предложений.
  ///
  /// In en, this message translates to:
  /// **'Проверьте формат предложений.'**
  String get md1d8c535dc;

  /// Проверьте числовые значения.
  ///
  /// In en, this message translates to:
  /// **'Проверьте числовые значения.'**
  String get mae3df7910a;

  /// Проверяем выпуски…
  ///
  /// In en, this message translates to:
  /// **'Checking the releases...'**
  String get m1ea3791d9d;

  /// Проверяем комплект GGG…
  ///
  /// In en, this message translates to:
  /// **'Проверяем комплект GGG…'**
  String get maea8261067;

  /// Проверяем пакет…
  ///
  /// In en, this message translates to:
  /// **'Проверяем пакет…'**
  String get m44fb23157e;

  /// Проверяем профиль…
  ///
  /// In en, this message translates to:
  /// **'Checking the profile...'**
  String get m1d1347fc69;

  /// Проверяем установку…
  ///
  /// In en, this message translates to:
  /// **'Проверяем установку…'**
  String get m76c043f9bb;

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

  /// Пропущено применений из-за нехватки ресурсов
  ///
  /// In en, this message translates to:
  /// **'Пропущено применений из-за нехватки ресурсов'**
  String get mef3acdf7d5;

  /// Противник
  ///
  /// In en, this message translates to:
  /// **'Противник'**
  String get m2eb25bc6ba;

  /// Противники не найдены
  ///
  /// In en, this message translates to:
  /// **'Противники не найдены'**
  String get m838df0f66a;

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

  /// Профиль определяет тип цели. Индивидуальные свойства босса и фазы боя могут отличаться.
  ///
  /// In en, this message translates to:
  /// **'Профиль определяет тип цели. Индивидуальные свойства босса и фазы боя могут отличаться.'**
  String get mb87e41d1b3;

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

  /// Публичный client_id
  ///
  /// In en, this message translates to:
  /// **'Публичный client_id'**
  String get mc04a15498a;

  /// Пустое гнездо
  ///
  /// In en, this message translates to:
  /// **'Пустое гнездо'**
  String get m6edf8859dc;

  /// Пустой список.
  ///
  /// In en, this message translates to:
  /// **'Пустой список.'**
  String get m200ba2a43f;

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

  /// Путь к следующему узлу
  ///
  /// In en, this message translates to:
  /// **'Path to the next node'**
  String get m886e1844ee;

  /// Путь к узлу не найден
  ///
  /// In en, this message translates to:
  /// **'PoB2Engine found no path to this node'**
  String get m18e30b5bde;

  /// Путь от старта {p0}
  ///
  /// In en, this message translates to:
  /// **'Путь от старта {p0}'**
  String m9d50152b55(String p0);

  /// Путь профиля изменился.
  ///
  /// In en, this message translates to:
  /// **'The profile path has changed.'**
  String get m9dba617454;

  /// Путь проходит через узлы вне этапа
  ///
  /// In en, this message translates to:
  /// **'The PoB2Engine path includes nodes outside this stage'**
  String get m93aeac1941;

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

  /// Рабочая сборка сохранена; не удалось восстановить Go: {p0}
  ///
  /// In en, this message translates to:
  /// **'Рабочая сборка сохранена; не удалось восстановить Go: {p0}'**
  String maf26971c17(String p0);

  /// Радиус освещения
  ///
  /// In en, this message translates to:
  /// **'Light Radius'**
  String get m9aaa2d503d;

  /// Радиус присутствия, м
  ///
  /// In en, this message translates to:
  /// **'Presence radius, m'**
  String get m644930bde1;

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

  /// Размер XML превышает 1 МиБ.
  ///
  /// In en, this message translates to:
  /// **'Размер XML превышает 1 МиБ.'**
  String get m4082be0602;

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

  /// Разрушение брони за попадание
  ///
  /// In en, this message translates to:
  /// **'Armour break per hit'**
  String get m0f99fa71d3;

  /// Разрушено брони цели
  ///
  /// In en, this message translates to:
  /// **'Armour broken on target'**
  String get m0cfec391ad;

  /// Разрядов сфер
  ///
  /// In en, this message translates to:
  /// **'Разрядов сфер'**
  String get m1f41c24875;

  /// Разряды всех сфер
  ///
  /// In en, this message translates to:
  /// **'Разряды всех сфер'**
  String get m3fc051ad26;

  /// Расстояние до узла
  ///
  /// In en, this message translates to:
  /// **'Distance to node'**
  String get mde6527a5fe;

  /// Расстояние, м
  ///
  /// In en, this message translates to:
  /// **'Расстояние, м'**
  String get m9552a4e243;

  /// Рассчитано {p0} из {p1}
  ///
  /// In en, this message translates to:
  /// **'Рассчитано {p0} из {p1}'**
  String m17ab48bdf3(String p0, String p1);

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

  /// Рассчитать сборки · {p0}
  ///
  /// In en, this message translates to:
  /// **'Рассчитать сборки · {p0}'**
  String m01e0d3cc0e(String p0);

  /// Расход зарядов флакона жизни
  ///
  /// In en, this message translates to:
  /// **'Расход зарядов флакона жизни'**
  String get me8a9f317b6;

  /// Расход зарядов флакона маны
  ///
  /// In en, this message translates to:
  /// **'Расход зарядов флакона маны'**
  String get mecc52485ed;

  /// Расход здоровья в секунду
  ///
  /// In en, this message translates to:
  /// **'Расход здоровья в секунду'**
  String get m66bb5973e4;

  /// Расход маны
  ///
  /// In en, this message translates to:
  /// **'Mana cost'**
  String get m3307cc53d4;

  /// Расход маны · {p0}
  ///
  /// In en, this message translates to:
  /// **'Расход маны · {p0}'**
  String me69b18a454(String p0);

  /// Расход маны в секунду
  ///
  /// In en, this message translates to:
  /// **'Расход маны в секунду'**
  String get md274fedd68;

  /// Расход маны с поддержками
  ///
  /// In en, this message translates to:
  /// **'Расход маны с поддержками'**
  String get m149ef3fbb3;

  /// Расходы уже превысили бюджет.
  ///
  /// In en, this message translates to:
  /// **'Расходы уже превысили бюджет.'**
  String get m442ee9fada;

  /// Расчёт Go · {p0}%
  ///
  /// In en, this message translates to:
  /// **'Расчёт Go · {p0}%'**
  String m56622892c6(String p0);

  /// Расчёт выполнен частично.
  ///
  /// In en, this message translates to:
  /// **'Calculation completed partially.'**
  String get mad1ee5e218;

  /// Расчёт на Go · данные GGG
  ///
  /// In en, this message translates to:
  /// **'Расчёт на Go · данные GGG'**
  String get m341740a8ba;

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

  /// Расчёт одного попадания
  ///
  /// In en, this message translates to:
  /// **'Расчёт одного попадания'**
  String get m8e5a58e76f;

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

  /// Расчёт этапов…
  ///
  /// In en, this message translates to:
  /// **'Расчёт этапов…'**
  String get m908d8a64be;

  /// Расчётный шанс попадания, %
  ///
  /// In en, this message translates to:
  /// **'Estimated hit chance, %'**
  String get m94217e825e;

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

  /// Регенерация за бой
  ///
  /// In en, this message translates to:
  /// **'Регенерация за бой'**
  String get m31f960d6df;

  /// Регенерация здоровья
  ///
  /// In en, this message translates to:
  /// **'Life regeneration'**
  String get m8d7bd9deb6;

  /// Регенерация здоровья в секунду
  ///
  /// In en, this message translates to:
  /// **'Регенерация здоровья в секунду'**
  String get mcc92a84937;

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

  /// Резерв
  ///
  /// In en, this message translates to:
  /// **'Резерв'**
  String get m65afece11a;

  /// Резерв духа
  ///
  /// In en, this message translates to:
  /// **'Резерв духа'**
  String get m87b467fc74;

  /// Резерв здоровья
  ///
  /// In en, this message translates to:
  /// **'Резерв здоровья'**
  String get m83821cf3c5;

  /// Резерв маны
  ///
  /// In en, this message translates to:
  /// **'Резерв маны'**
  String get m5875fdc521;

  /// Резервная копия удалена.
  ///
  /// In en, this message translates to:
  /// **'Резервная копия удалена.'**
  String get m39e887cdf0;

  /// Рейтинг отклонения
  ///
  /// In en, this message translates to:
  /// **'Рейтинг отклонения'**
  String get m5a5fbf33f0;

  /// Реликвии
  ///
  /// In en, this message translates to:
  /// **'Реликвии'**
  String get m5d7cfdca05;

  /// Ресурсы
  ///
  /// In en, this message translates to:
  /// **'Resources'**
  String get meba267d9f8;

  /// Ресурсы показаны на момент действия. У каждой строки своя шкала.
  ///
  /// In en, this message translates to:
  /// **'Ресурсы показаны на момент действия. У каждой строки своя шкала.'**
  String get m0b234f1c24;

  /// Розовый
  ///
  /// In en, this message translates to:
  /// **'Pink'**
  String get m6b64572a4b;

  /// Ротация
  ///
  /// In en, this message translates to:
  /// **'Ротация'**
  String get mcc26f19d56;

  /// Ротация за {p0} с
  ///
  /// In en, this message translates to:
  /// **'Ротация за {p0} с'**
  String m17c3bdff78(String p0);

  /// Руническая защита
  ///
  /// In en, this message translates to:
  /// **'Runic Ward'**
  String get ma735c975e0;

  /// Рунический барьер
  ///
  /// In en, this message translates to:
  /// **'Рунический барьер'**
  String get m9c3e64d0a6;

  /// Руны
  ///
  /// In en, this message translates to:
  /// **'Runes'**
  String get m9c7a204d54;

  /// Ручная настройка
  ///
  /// In en, this message translates to:
  /// **'Ручная настройка'**
  String get mf9b6da90d6;

  /// Рывки теней, урон/с
  ///
  /// In en, this message translates to:
  /// **'Рывки теней, урон/с'**
  String get m7ba0fcde01;

  /// Рывков теней
  ///
  /// In en, this message translates to:
  /// **'Рывков теней'**
  String get m3266a3e0e7;

  /// Рывков теней за бой
  ///
  /// In en, this message translates to:
  /// **'Рывков теней за бой'**
  String get m92821efd32;

  /// Рынок
  ///
  /// In en, this message translates to:
  /// **'Рынок'**
  String get m34e74f1d06;

  /// Рынок · {p0}
  ///
  /// In en, this message translates to:
  /// **'Рынок · {p0}'**
  String m38934f7caa(String p0);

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

  /// Сам узел: {p0}
  ///
  /// In en, this message translates to:
  /// **'Сам узел: {p0}'**
  String mc4c3f838f0(String p0);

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

  /// Сборка XML
  ///
  /// In en, this message translates to:
  /// **'Сборка XML'**
  String get m65456715bc;

  /// Сборка больше недоступна. Обновите список сборок.
  ///
  /// In en, this message translates to:
  /// **'PoB II build is no longer available. Update the build list.'**
  String get m9d5856df9e;

  /// Сборка для разработки
  ///
  /// In en, this message translates to:
  /// **'Development build'**
  String get m5b78f6ab13;

  /// Сборка изменилась на диске. Дождитесь обновления библиотеки.
  ///
  /// In en, this message translates to:
  /// **'The build changed on disk. Wait for the update from PoB II.'**
  String get m3dbc3943d6;

  /// Сборка изменилась на диске. Правки PoB II сохранены отдельно: {p0}
  ///
  /// In en, this message translates to:
  /// **'The build changed in PoB II. PoB II edits saved separately: {p0}'**
  String m18ae022bd2(String p0);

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

  /// Сборка по ссылке не найдена.
  ///
  /// In en, this message translates to:
  /// **'No build was found at this link.'**
  String get md16bd478bc;

  /// Сборка рассчитана на Go · частичный результат
  ///
  /// In en, this message translates to:
  /// **'Сборка рассчитана на Go · частичный результат'**
  String get mdb6b313a25;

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

  /// Сбросить путь
  ///
  /// In en, this message translates to:
  /// **'Сбросить путь'**
  String get mf7e4e16a61;

  /// Сбросить сочетания
  ///
  /// In en, this message translates to:
  /// **'Reset combinations'**
  String get mde7b2b9b0d;

  /// Сбросить фильтры
  ///
  /// In en, this message translates to:
  /// **'Clear filters'**
  String get mcd45ec7836;

  /// Сверить цены
  ///
  /// In en, this message translates to:
  /// **'Сверить цены'**
  String get m8765e2af02;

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

  /// Сверх
  ///
  /// In en, this message translates to:
  /// **'Сверх'**
  String get ma0c6a55b27;

  /// Сверх лимита
  ///
  /// In en, this message translates to:
  /// **'Сверх лимита'**
  String get m75166a14a1;

  /// Сверх предела
  ///
  /// In en, this message translates to:
  /// **'Сверх предела'**
  String get mf6b692449c;

  /// Светлая
  ///
  /// In en, this message translates to:
  /// **'Light'**
  String get mf0cd3a6033;

  /// Светло-зелёный
  ///
  /// In en, this message translates to:
  /// **'Light green'**
  String get m657a9d8273;

  /// Светло-коричневый
  ///
  /// In en, this message translates to:
  /// **'Light brown'**
  String get m4e607d1d48;

  /// Светло-красный
  ///
  /// In en, this message translates to:
  /// **'Light red'**
  String get m6ced1d7c16;

  /// Светло-оливковый
  ///
  /// In en, this message translates to:
  /// **'Light olive'**
  String get m61b0b613d5;

  /// Светло-охристый
  ///
  /// In en, this message translates to:
  /// **'Light ochre'**
  String get m018cc58de3;

  /// Светло-розовый
  ///
  /// In en, this message translates to:
  /// **'Light pink'**
  String get m481ac515f5;

  /// Светло-серый
  ///
  /// In en, this message translates to:
  /// **'Light grey'**
  String get m5513c54880;

  /// Светло-синий
  ///
  /// In en, this message translates to:
  /// **'Light blue'**
  String get m1852ca74af;

  /// Светло-фиолетовый
  ///
  /// In en, this message translates to:
  /// **'Light purple'**
  String get m176b999246;

  /// Свирепость разорителя
  ///
  /// In en, this message translates to:
  /// **'Свирепость разорителя'**
  String get ma4a16368bb;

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

  /// Свойства ауры
  ///
  /// In en, this message translates to:
  /// **'Свойства ауры'**
  String get m5b92542288;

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

  /// Серый
  ///
  /// In en, this message translates to:
  /// **'Grey'**
  String get mea1ae91dfe;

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

  /// Скачать MCP
  ///
  /// In en, this message translates to:
  /// **'Download MCP'**
  String get m9237da6ec5;

  /// Скачать обновление
  ///
  /// In en, this message translates to:
  /// **'Download update'**
  String get m0a8113a0b9;

  /// Скачать у GGG · 8,1 МиБ
  ///
  /// In en, this message translates to:
  /// **'Скачать у GGG · 8,1 МиБ'**
  String get m626e599278;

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

  /// Скопировать код сборки
  ///
  /// In en, this message translates to:
  /// **'Скопировать код сборки'**
  String get mbc19d71edd;

  /// Скопировать параметры подключения к pob2mcp
  ///
  /// In en, this message translates to:
  /// **'Copy the connection settings for pob2mcp'**
  String get m0b087c396a;

  /// Скопировать показатели для сверки
  ///
  /// In en, this message translates to:
  /// **'Скопировать показатели для сверки'**
  String get m4ea76845f3;

  /// Скопировать ссылку
  ///
  /// In en, this message translates to:
  /// **'Copy link'**
  String get m8d81013698;

  /// Скопируйте предмет из игры
  ///
  /// In en, this message translates to:
  /// **'Copy an item from the game'**
  String get m09736af501;

  /// Скорость
  ///
  /// In en, this message translates to:
  /// **'Speed'**
  String get m70e98e3214;

  /// Скорость атак
  ///
  /// In en, this message translates to:
  /// **'Скорость атак'**
  String get m7e919e7df6;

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

  /// Скорость снарядов от качества, %
  ///
  /// In en, this message translates to:
  /// **'Скорость снарядов от качества, %'**
  String get mb637524b19;

  /// Скорость сотворения чар
  ///
  /// In en, this message translates to:
  /// **'Скорость сотворения чар'**
  String get m78778fa28c;

  /// Скорость умений
  ///
  /// In en, this message translates to:
  /// **'Скорость умений'**
  String get m66045ac8b4;

  /// Скорость, +%
  ///
  /// In en, this message translates to:
  /// **'Скорость, +%'**
  String get m4cb47f4c36;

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

  /// Слишком большой файл курсов
  ///
  /// In en, this message translates to:
  /// **'Слишком большой файл курсов'**
  String get m83617feeed;

  /// Слишком много запросов к GGG. Попробуйте позже.
  ///
  /// In en, this message translates to:
  /// **'Слишком много запросов к GGG. Попробуйте позже.'**
  String get m3dd92d1153;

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

  /// Смена лиги
  ///
  /// In en, this message translates to:
  /// **'Смена лиги'**
  String get m1d119aa172;

  /// Сменить класс или восхождение
  ///
  /// In en, this message translates to:
  /// **'Change class or ascendancy'**
  String get mba5ec4071c;

  /// Сначала добавьте предметы на вкладке «Предложения».
  ///
  /// In en, this message translates to:
  /// **'Сначала добавьте предметы на вкладке «Предложения».'**
  String get ma6f40ff13e;

  /// Сначала лучшие по отдаче за цену
  ///
  /// In en, this message translates to:
  /// **'Сначала лучшие по отдаче за цену'**
  String get ma5ad7294d0;

  /// Сначала новые
  ///
  /// In en, this message translates to:
  /// **'Newest first'**
  String get m0cd8808fe1;

  /// Сначала освободите место в списке предложений.
  ///
  /// In en, this message translates to:
  /// **'Сначала освободите место в списке предложений.'**
  String get m3c6ae89e09;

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

  /// Сначала старые
  ///
  /// In en, this message translates to:
  /// **'Oldest first'**
  String get mebcc4d844b;

  /// Сначала уберите камни поддержки
  ///
  /// In en, this message translates to:
  /// **'Remove support gems first'**
  String get m59b50cc146;

  /// Снижение бронёй
  ///
  /// In en, this message translates to:
  /// **'Снижение бронёй'**
  String get m31333ab630;

  /// Снижение сопротивления молнии, %
  ///
  /// In en, this message translates to:
  /// **'Снижение сопротивления молнии, %'**
  String get m0367053d0b;

  /// Снижение сопротивления, %
  ///
  /// In en, this message translates to:
  /// **'Снижение сопротивления, %'**
  String get m90c79fbb5d;

  /// Снижение физического урона вручную, %
  ///
  /// In en, this message translates to:
  /// **'Manual physical damage reduction, %'**
  String get m0b68b0da51;

  /// Снижение физического урона задано вручную. Броня не применяется повторно.
  ///
  /// In en, this message translates to:
  /// **'Physical damage reduction is set manually. Armour does not apply a second time.'**
  String get mc963c470bb;

  /// Снимок лиги
  ///
  /// In en, this message translates to:
  /// **'Снимок лиги'**
  String get m6674f003b5;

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

  /// События ротации
  ///
  /// In en, this message translates to:
  /// **'Rotation events'**
  String get md00362a2e4;

  /// Совпадений нет
  ///
  /// In en, this message translates to:
  /// **'Совпадений нет'**
  String get m74ebc564da;

  /// Совпадений нет. Проверьте категорию и английское название.
  ///
  /// In en, this message translates to:
  /// **'Совпадений нет. Проверьте категорию и английское название.'**
  String get m66031b0364;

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

  /// Соединение с движком прервано
  ///
  /// In en, this message translates to:
  /// **'Соединение с движком прервано'**
  String get mf9af43d127;

  /// Соединить дерево
  ///
  /// In en, this message translates to:
  /// **'Connect tree'**
  String get mfad90441a7;

  /// Создайте персонажа или откройте сохранённую сборку.
  ///
  /// In en, this message translates to:
  /// **'Create a character or open a saved build.'**
  String get m2383fab0d1;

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

  /// Сопротивление молнии
  ///
  /// In en, this message translates to:
  /// **'Сопротивление молнии'**
  String get m503c6108e7;

  /// Сопротивление молнии, %{p0}
  ///
  /// In en, this message translates to:
  /// **'Сопротивление молнии, %{p0}'**
  String m6a7bf28b87(String p0);

  /// Сопротивление огню
  ///
  /// In en, this message translates to:
  /// **'Сопротивление огню'**
  String get m506204b87d;

  /// Сопротивление огню, %{p0}
  ///
  /// In en, this message translates to:
  /// **'Сопротивление огню, %{p0}'**
  String m93b5aedcc4(String p0);

  /// Сопротивление похищению, %
  ///
  /// In en, this message translates to:
  /// **'Сопротивление похищению, %'**
  String get m3d0f76fe55;

  /// Сопротивление хаосу
  ///
  /// In en, this message translates to:
  /// **'Сопротивление хаосу'**
  String get m5dba6fefc4;

  /// Сопротивление хаосу, %{p0}
  ///
  /// In en, this message translates to:
  /// **'Сопротивление хаосу, %{p0}'**
  String m0db4bb09fe(String p0);

  /// Сопротивление холоду
  ///
  /// In en, this message translates to:
  /// **'Сопротивление холоду'**
  String get m93ec231a50;

  /// Сопротивление холоду, %{p0}
  ///
  /// In en, this message translates to:
  /// **'Сопротивление холоду, %{p0}'**
  String m195c71d118(String p0);

  /// Сопротивления
  ///
  /// In en, this message translates to:
  /// **'Resistances'**
  String get m62bb423bd3;

  /// Сортировать по эффекту всего пути
  ///
  /// In en, this message translates to:
  /// **'Сортировать по эффекту всего пути'**
  String get m5f99cc3ce6;

  /// Сортировать по эффекту на очко
  ///
  /// In en, this message translates to:
  /// **'Сортировать по эффекту на очко'**
  String get m2f2c3ec0e7;

  /// Состав группы изменился; повторите перенос
  ///
  /// In en, this message translates to:
  /// **'The composition of the group has changed; repeat the transfer'**
  String get mcd4e66880d;

  /// Состав ограничений не изменился
  ///
  /// In en, this message translates to:
  /// **'Состав ограничений не изменился'**
  String get mc6aaa27586;

  /// Состояние интерфейса устарело. Запросите snapshot заново.
  ///
  /// In en, this message translates to:
  /// **'The interface state is stale. Request a new snapshot.'**
  String get mc152c120ef;

  /// Состояние персонажа · {p0}
  ///
  /// In en, this message translates to:
  /// **'Состояние персонажа · {p0}'**
  String m8d8b263c51(String p0);

  /// Состояния за цикл, урон/с
  ///
  /// In en, this message translates to:
  /// **'Состояния за цикл, урон/с'**
  String get m3314ef3560;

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

  /// Сохранено боеприпасов
  ///
  /// In en, this message translates to:
  /// **'Сохранено боеприпасов'**
  String get m7751f21ddf;

  /// Сохранено в новом файле {p0}
  ///
  /// In en, this message translates to:
  /// **'Сохранено в новом файле {p0}'**
  String md8e9fffaa0(String p0);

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

  /// Сохранить копию XML
  ///
  /// In en, this message translates to:
  /// **'Сохранить копию XML'**
  String get mc68b1be35e;

  /// Сохранить план JSON
  ///
  /// In en, this message translates to:
  /// **'Сохранить план JSON'**
  String get m7b4e3e5f42;

  /// Сохранить снимок
  ///
  /// In en, this message translates to:
  /// **'Сохранить снимок'**
  String get m538155baf1;

  /// Сохранить этап
  ///
  /// In en, this message translates to:
  /// **'Save milestone'**
  String get mfca5aabf85;

  /// Сохранённые сборки из результатов поиска. Условия боя берутся из выбранной сборки.
  ///
  /// In en, this message translates to:
  /// **'Сохранённые сборки из результатов поиска. Условия боя берутся из выбранной сборки.'**
  String get mcc2fc700d7;

  /// Сочетание уже используется: {p0}
  ///
  /// In en, this message translates to:
  /// **'Combination already in use: {p0}'**
  String md7dfb40adb(String p0);

  /// Союзники
  ///
  /// In en, this message translates to:
  /// **'Союзники'**
  String get m4dbd78f6b5;

  /// Спецификация дерева {p0}
  ///
  /// In en, this message translates to:
  /// **'Tree setup {p0}'**
  String mf534a9d6b4(String p0);

  /// Список изменился. Откройте свежие данные рынка.
  ///
  /// In en, this message translates to:
  /// **'Список изменился. Откройте свежие данные рынка.'**
  String get mb7ce124529;

  /// Список покупок
  ///
  /// In en, this message translates to:
  /// **'Shopping list'**
  String get m651f75da98;

  /// Список покупок уже обновляется.
  ///
  /// In en, this message translates to:
  /// **'Список покупок уже обновляется.'**
  String get me4080094b9;

  /// Способ расчёта порогов
  ///
  /// In en, this message translates to:
  /// **'Способ расчёта порогов'**
  String get m2c0acb668e;

  /// Справочник недоступен
  ///
  /// In en, this message translates to:
  /// **'Catalog unavailable'**
  String get md17bf107c9;

  /// Справочники и изображения проверены. Перезапустите приложение и движок.
  ///
  /// In en, this message translates to:
  /// **'Справочники и изображения проверены. Перезапустите приложение и движок.'**
  String get m6081d81014;

  /// Срабатывание
  ///
  /// In en, this message translates to:
  /// **'Срабатывание'**
  String get m0414845c81;

  /// Срабатываний ловушек
  ///
  /// In en, this message translates to:
  /// **'Срабатываний ловушек'**
  String get m4ee866b04f;

  /// Срабатываний метакамней
  ///
  /// In en, this message translates to:
  /// **'Срабатываний метакамней'**
  String get mbc5f459d18;

  /// Срабатываний отдельных частей атак
  ///
  /// In en, this message translates to:
  /// **'Attack follow-ups'**
  String get mb076fb2f28;

  /// Срабатывания Хора бури
  ///
  /// In en, this message translates to:
  /// **'Срабатывания Хора бури'**
  String get m38745af50a;

  /// Сравнение
  ///
  /// In en, this message translates to:
  /// **'Сравнение'**
  String get mc2a9007bab;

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

  /// Сравнить
  ///
  /// In en, this message translates to:
  /// **'Сравнить'**
  String get m83b70468cd;

  /// Сравнить все
  ///
  /// In en, this message translates to:
  /// **'Сравнить все'**
  String get m0cfb31df03;

  /// Сравнить поддержки
  ///
  /// In en, this message translates to:
  /// **'Compare supports'**
  String get m18a29a98fa;

  /// Сравнить предмет
  ///
  /// In en, this message translates to:
  /// **'Сравнить предмет'**
  String get ma288b7646a;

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

  /// Среднее попадание
  ///
  /// In en, this message translates to:
  /// **'Среднее попадание'**
  String get m306efaa8d3;

  /// Среднее уклонение
  ///
  /// In en, this message translates to:
  /// **'Среднее уклонение'**
  String get m085e34843b;

  /// Среднее число отравлений
  ///
  /// In en, this message translates to:
  /// **'Среднее число отравлений'**
  String get md4855b761b;

  /// Средний удар
  ///
  /// In en, this message translates to:
  /// **'Average Hit'**
  String get mc4268e6843;

  /// Средний удар основного умения по типам урона
  ///
  /// In en, this message translates to:
  /// **'Средний удар основного умения по типам урона'**
  String get m16c7851031;

  /// Средний урон молнией
  ///
  /// In en, this message translates to:
  /// **'Средний урон молнией'**
  String get m5abd151f2d;

  /// Средний урон огнём
  ///
  /// In en, this message translates to:
  /// **'Средний урон огнём'**
  String get mbae15867c9;

  /// Средний урон попадания до защиты цели
  ///
  /// In en, this message translates to:
  /// **'Average hit before target defences'**
  String get m20e2387a1e;

  /// Средний урон приспешника за удар
  ///
  /// In en, this message translates to:
  /// **'Средний урон приспешника за удар'**
  String get m6104ce6b0d;

  /// Средний урон хаосом
  ///
  /// In en, this message translates to:
  /// **'Средний урон хаосом'**
  String get maf6928484f;

  /// Средний урон холодом
  ///
  /// In en, this message translates to:
  /// **'Средний урон холодом'**
  String get m13b26075ef;

  /// Средний урон щитом
  ///
  /// In en, this message translates to:
  /// **'Средний урон щитом'**
  String get mc1ac5f427b;

  /// Средний физический урон
  ///
  /// In en, this message translates to:
  /// **'Средний физический урон'**
  String get m498c7c602b;

  /// Ссылка или код сборки
  ///
  /// In en, this message translates to:
  /// **'Build link or code'**
  String get m6c0b0ebce3;

  /// Стабильных выпусков пока нет
  ///
  /// In en, this message translates to:
  /// **'No stable releases yet'**
  String get m91d6208508;

  /// Стадий ледяной брони к концу боя
  ///
  /// In en, this message translates to:
  /// **'Arctic Armour stages remaining'**
  String get me6b0203304;

  /// Стало
  ///
  /// In en, this message translates to:
  /// **'After'**
  String get md3ae3e1986;

  /// Стало · {p0}
  ///
  /// In en, this message translates to:
  /// **'Стало · {p0}'**
  String mf5b0d94011(String p0);

  /// Стандартная папка сборок не найдена. Выберите папку вручную.
  ///
  /// In en, this message translates to:
  /// **'The default PoB II folder was not found. Choose a folder manually.'**
  String get m3c4cbfb33e;

  /// Статический шок, DPS
  ///
  /// In en, this message translates to:
  /// **'Статический шок, DPS'**
  String get m189b6a5bdc;

  /// Стихийная часть урона торнадо в секунду
  ///
  /// In en, this message translates to:
  /// **'Tornado elemental damage per second'**
  String get m48f348332b;

  /// Стоимость экипировки · {p0}
  ///
  /// In en, this message translates to:
  /// **'Стоимость экипировки · {p0}'**
  String m992d881fdc(String p0);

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

  /// Сумма
  ///
  /// In en, this message translates to:
  /// **'Сумма'**
  String get m46a0edbb58;

  /// Сумма плана превышает остаток бюджета.
  ///
  /// In en, this message translates to:
  /// **'Сумма плана превышает остаток бюджета.'**
  String get mf694fc4f67;

  /// Суммарное время атак зомби, с
  ///
  /// In en, this message translates to:
  /// **'Total zombie attack time, s'**
  String get m45d7546d39;

  /// Суммарное время действия периодических эффектов, с
  ///
  /// In en, this message translates to:
  /// **'Combined active time of damage over time effects, s'**
  String get m3beddb22db;

  /// Суммарное изменение, %
  ///
  /// In en, this message translates to:
  /// **'Суммарное изменение, %'**
  String get m5e1e24beb9;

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

  /// Сфер ex за 1 div
  ///
  /// In en, this message translates to:
  /// **'Сфер ex за 1 div'**
  String get m1fe1ae05b3;

  /// Сфер одновременно
  ///
  /// In en, this message translates to:
  /// **'Сфер одновременно'**
  String get m576ba49990;

  /// Сфер создано за бой
  ///
  /// In en, this message translates to:
  /// **'Сфер создано за бой'**
  String get m68ca554f82;

  /// Таблица
  ///
  /// In en, this message translates to:
  /// **'Table'**
  String get mb7f18dd0a9;

  /// Таблички
  ///
  /// In en, this message translates to:
  /// **'Таблички'**
  String get ma1d251fee2;

  /// Такое изменение статуса недоступно.
  ///
  /// In en, this message translates to:
  /// **'Такое изменение статуса недоступно.'**
  String get m67c7382c68;

  /// Текст предмета
  ///
  /// In en, this message translates to:
  /// **'Item text'**
  String get mcda85a1ad9;

  /// Текущая лига · {p0} · дерево {p1}
  ///
  /// In en, this message translates to:
  /// **'Текущая лига · {p0} · дерево {p1}'**
  String m4c853af65e(String p0, String p1);

  /// Текущая сохранённая сборка
  ///
  /// In en, this message translates to:
  /// **'Текущая сохранённая сборка'**
  String get mf19a130a30;

  /// Тема
  ///
  /// In en, this message translates to:
  /// **'Theme'**
  String get m682f961a07;

  /// Теней в конце боя
  ///
  /// In en, this message translates to:
  /// **'Теней в конце боя'**
  String get maf54b7ab11;

  /// Теней от «Козла отпущения»
  ///
  /// In en, this message translates to:
  /// **'Теней от «Козла отпущения»'**
  String get md137294f05;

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

  /// Тонкая полоса — возможное действие состояния. Вероятность указана для отдельной попытки.
  ///
  /// In en, this message translates to:
  /// **'Тонкая полоса — возможное действие состояния. Вероятность указана для отдельной попытки.'**
  String get mecf1322634;

  /// Торговля
  ///
  /// In en, this message translates to:
  /// **'Trade'**
  String get mefaf68e3d8;

  /// Требования базы · Сила {p0} · Ловкость {p1} · Интеллект {p2}
  ///
  /// In en, this message translates to:
  /// **'Требования базы · Сила {p0} · Ловкость {p1} · Интеллект {p2}'**
  String m2a3aade0b7(String p0, String p1, String p2);

  /// Требуется пакет {p0} для {p1}
  ///
  /// In en, this message translates to:
  /// **'Требуется пакет {p0} для {p1}'**
  String m2e8bb2bd9b(String p0, String p1);

  /// Требуется тот же класс, восхождение и версия дерева. Остальные параметры берутся из импорта.
  ///
  /// In en, this message translates to:
  /// **'Требуется тот же класс, восхождение и версия дерева. Остальные параметры берутся из импорта.'**
  String get m8c882c5cf7;

  /// Требуются данные
  ///
  /// In en, this message translates to:
  /// **'Требуются данные'**
  String get m86eb2e935f;

  /// Тёмная
  ///
  /// In en, this message translates to:
  /// **'Dark'**
  String get m1eecfcaa7b;

  /// Тёмно-зелёный
  ///
  /// In en, this message translates to:
  /// **'Dark green'**
  String get md105d40b40;

  /// Тёмно-коричневый
  ///
  /// In en, this message translates to:
  /// **'Dark brown'**
  String get m9eff681e2f;

  /// Тёмно-красный
  ///
  /// In en, this message translates to:
  /// **'Dark red'**
  String get m7c2d90e75d;

  /// Тёмно-оливковый
  ///
  /// In en, this message translates to:
  /// **'Dark olive'**
  String get mbac822d128;

  /// Тёмно-розовый
  ///
  /// In en, this message translates to:
  /// **'Dark pink'**
  String get m4a614de72a;

  /// Тёмно-серый
  ///
  /// In en, this message translates to:
  /// **'Dark grey'**
  String get mad729aa138;

  /// Тёмно-синий
  ///
  /// In en, this message translates to:
  /// **'Dark blue'**
  String get me87c66d6ff;

  /// Тёмно-фиолетовый
  ///
  /// In en, this message translates to:
  /// **'Dark purple'**
  String get m2d5632bf2f;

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

  /// Убрать XML
  ///
  /// In en, this message translates to:
  /// **'Убрать XML'**
  String get m6aa0d59f8f;

  /// Убрать из плана
  ///
  /// In en, this message translates to:
  /// **'Убрать из плана'**
  String get m052323f930;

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

  /// Увеличение длительности охлаждения, %
  ///
  /// In en, this message translates to:
  /// **'Increased chill duration, %'**
  String get mf4e217fa73;

  /// Увеличение площади детонатора, %
  ///
  /// In en, this message translates to:
  /// **'Increased detonator area of effect, %'**
  String get m303b189ef9;

  /// Увеличение силы охлаждения, %
  ///
  /// In en, this message translates to:
  /// **'Increased chill magnitude, %'**
  String get ma3d54273dd;

  /// Увеличение скорости
  ///
  /// In en, this message translates to:
  /// **'Увеличение скорости'**
  String get m9ff4330fee;

  /// Увеличение скорости восстановления здоровья, %
  ///
  /// In en, this message translates to:
  /// **'Increased life recovery rate, %'**
  String get mf8a014d0a9;

  /// Увеличение урона
  ///
  /// In en, this message translates to:
  /// **'Увеличение урона'**
  String get m2991c0be51;

  /// Увеличение шанса наложить состояния, %
  ///
  /// In en, this message translates to:
  /// **'Increased chance to inflict ailments, %'**
  String get maf666c4f8a;

  /// Увеличение эффекта ослепления, %
  ///
  /// In en, this message translates to:
  /// **'Increased blind effect, %'**
  String get m0cfbf7fb17;

  /// Увеличить
  ///
  /// In en, this message translates to:
  /// **'Увеличить'**
  String get m3acc44d6a1;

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

  /// Удалить резервную копию
  ///
  /// In en, this message translates to:
  /// **'Удалить резервную копию'**
  String get m4ab4f0d187;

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

  /// Удаляем копию пакета…
  ///
  /// In en, this message translates to:
  /// **'Удаляем копию пакета…'**
  String get m10ce1700b1;

  /// Удаляем резервную копию…
  ///
  /// In en, this message translates to:
  /// **'Удаляем резервную копию…'**
  String get m978e457d4a;

  /// Ударов до проверки меткости
  ///
  /// In en, this message translates to:
  /// **'Hits before accuracy checks'**
  String get me483aaf342;

  /// Ударов за бой до проверки попадания
  ///
  /// In en, this message translates to:
  /// **'Attack attempts before accuracy'**
  String get m0f37775a71;

  /// Ударов ледяными осколками
  ///
  /// In en, this message translates to:
  /// **'Ice Fragment hits'**
  String get m538ebfe5bf;

  /// Удары героя, урон/с
  ///
  /// In en, this message translates to:
  /// **'Удары героя, урон/с'**
  String get m9f6f9e3f2d;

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

  /// Укажите вероятность от 0 до 100%
  ///
  /// In en, this message translates to:
  /// **'Укажите вероятность от 0 до 100%'**
  String get me260a51454;

  /// Укажите время применения на вкладке «Условия».
  ///
  /// In en, this message translates to:
  /// **'Укажите время применения на вкладке «Условия».'**
  String get m3b917e507d;

  /// Укажите неотрицательную сумму
  ///
  /// In en, this message translates to:
  /// **'Укажите неотрицательную сумму'**
  String get m5c78005dad;

  /// Укажите обычные очки отдельно от очков наборов. Каждое испытание даёт пару очков восхождения.
  ///
  /// In en, this message translates to:
  /// **'Укажите обычные очки отдельно от очков наборов. Каждое испытание даёт пару очков восхождения.'**
  String get mb9277e42aa;

  /// Укажите папку PoB вручную или попробуйте найти её по стандартному пути.
  ///
  /// In en, this message translates to:
  /// **'Choose the PoB folder manually or look in the default location.'**
  String get mb68ab7d79e;

  /// Укажите публичный client_id, зарегистрированный у GGG.
  ///
  /// In en, this message translates to:
  /// **'Укажите публичный client_id, зарегистрированный у GGG.'**
  String get mf9413fcc91;

  /// Укажите уровень от 1 до 100
  ///
  /// In en, this message translates to:
  /// **'Укажите уровень от 1 до 100'**
  String get m159701d103;

  /// Укажите число от 0 до миллиарда
  ///
  /// In en, this message translates to:
  /// **'Укажите число от 0 до миллиарда'**
  String get m9fbfdf8a93;

  /// Укажите число от 1 до 200
  ///
  /// In en, this message translates to:
  /// **'Specify a number from 1 to 200'**
  String get mdba310a980;

  /// Укажите число от {p0} до {p1}
  ///
  /// In en, this message translates to:
  /// **'Укажите число от {p0} до {p1}'**
  String mef689a5434(String p0, String p1);

  /// Укажите, сколько брони разрушено к началу боя. При достижении исходной брони выше нуля включается полное разрушение.
  ///
  /// In en, this message translates to:
  /// **'Enter the amount of armour already broken at the start of combat. Reaching the positive initial armour value fully breaks it.'**
  String get m870e73bc51;

  /// Уклонение
  ///
  /// In en, this message translates to:
  /// **'Evasion'**
  String get mdf00fd3d66;

  /// Уклонение после попадания по врагу
  ///
  /// In en, this message translates to:
  /// **'Evasion after hitting an enemy'**
  String get m64e115019c;

  /// Уклонение противника
  ///
  /// In en, this message translates to:
  /// **'Уклонение противника'**
  String get mc5a19e17f3;

  /// Украшения и пояса
  ///
  /// In en, this message translates to:
  /// **'Украшения и пояса'**
  String get m87aeeec742;

  /// Улучшения сборки
  ///
  /// In en, this message translates to:
  /// **'Улучшения сборки'**
  String get mfbf2b550f9;

  /// Умение
  ///
  /// In en, this message translates to:
  /// **'Умение'**
  String get meb8c5b5520;

  /// Умение {p0}
  ///
  /// In en, this message translates to:
  /// **'Умение {p0}'**
  String m9af30d1a9f(String p0);

  /// Умение для подбора поддержек
  ///
  /// In en, this message translates to:
  /// **'Skill to support'**
  String get mdca021ee93;

  /// Умение не выбрано
  ///
  /// In en, this message translates to:
  /// **'Skill not selected'**
  String get m1a92bc6899;

  /// Умений в цикле
  ///
  /// In en, this message translates to:
  /// **'Умений в цикле'**
  String get mea8f55a2f5;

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

  /// Уменьшить
  ///
  /// In en, this message translates to:
  /// **'Уменьшить'**
  String get m0b9ff60343;

  /// Уменьшить интерфейс
  ///
  /// In en, this message translates to:
  /// **'Make the interface smaller'**
  String get m7eac5d04d3;

  /// Управление пакетами
  ///
  /// In en, this message translates to:
  /// **'Управление пакетами'**
  String get m7f1b4de382;

  /// Ур.
  ///
  /// In en, this message translates to:
  /// **'Ур.'**
  String get m2489381651;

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

  /// Уровень {p0} · {p1}
  /// {p2} · {p3}
  ///
  /// In en, this message translates to:
  /// **'Уровень {p0} · {p1}\n{p2} · {p3}'**
  String m5f3066af02(String p0, String p1, String p2, String p3);

  /// Уровень {p0} · качество {p1} %
  ///
  /// In en, this message translates to:
  /// **'Level {p0} · quality {p1} %'**
  String m88f6fabbe9(String p0, String p1);

  /// Уровень «Ледяного сердца»
  ///
  /// In en, this message translates to:
  /// **'Heart of Ice level'**
  String get m46e9bf8d18;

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

  /// Уровень области
  ///
  /// In en, this message translates to:
  /// **'Уровень области'**
  String get mda88c3dae1;

  /// Уровень области · {p0}
  ///
  /// In en, this message translates to:
  /// **'Уровень области · {p0}'**
  String m16ea489704(String p0);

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

  /// Уровень приспешников
  ///
  /// In en, this message translates to:
  /// **'Minion level'**
  String get mf5f32c759b;

  /// Уровень противника
  ///
  /// In en, this message translates to:
  /// **'Enemy level'**
  String get mecb350422f;

  /// Уровень с прибавками
  ///
  /// In en, this message translates to:
  /// **'Уровень с прибавками'**
  String get m4bc63f6da6;

  /// Уровень связанного удара
  ///
  /// In en, this message translates to:
  /// **'Linked hit level'**
  String get mbda49f806f;

  /// Уровень, запас здоровья и пороги задаются отдельно. У разных форм босса могут быть разные идентификаторы.
  ///
  /// In en, this message translates to:
  /// **'Уровень, запас здоровья и пороги задаются отдельно. У разных форм босса могут быть разные идентификаторы.'**
  String get m2ddbd166ff;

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

  /// Урон · {p0}
  ///
  /// In en, this message translates to:
  /// **'Урон · {p0}'**
  String mb5f61ae27c(String p0);

  /// Урон атак
  ///
  /// In en, this message translates to:
  /// **'Урон атак'**
  String get m7f9ce466b1;

  /// Урон в ближнем бою
  ///
  /// In en, this message translates to:
  /// **'Урон в ближнем бою'**
  String get m3b23b40276;

  /// Урон в секунду
  ///
  /// In en, this message translates to:
  /// **'Урон в секунду'**
  String get m5472356cb5;

  /// Урон в секунду · одна цель · частичный расчёт
  ///
  /// In en, this message translates to:
  /// **'Урон в секунду · одна цель · частичный расчёт'**
  String get mcbc7a540c7;

  /// Урон в секунду · оценка по одной цели
  ///
  /// In en, this message translates to:
  /// **'Урон в секунду · оценка по одной цели'**
  String get m39c4b053e1;

  /// Урон в среднем
  ///
  /// In en, this message translates to:
  /// **'Урон в среднем'**
  String get mbc7df5cbc7;

  /// Урон взрыва ледяной брони до защиты
  ///
  /// In en, this message translates to:
  /// **'Arctic Armour damage before mitigation'**
  String get mafdd4a45e8;

  /// Урон для накопления электризации
  ///
  /// In en, this message translates to:
  /// **'Урон для накопления электризации'**
  String get m6b1d4ca24f;

  /// Урон до электризации
  ///
  /// In en, this message translates to:
  /// **'Урон до электризации'**
  String get m964016ce82;

  /// Урон за попытку с учётом промаха
  ///
  /// In en, this message translates to:
  /// **'Damage per attempt including misses'**
  String get ma307fcb6bd;

  /// Урон за ротацию равен нулю
  ///
  /// In en, this message translates to:
  /// **'Урон за ротацию равен нулю'**
  String get m90bb66d4fc;

  /// Урон и защита
  ///
  /// In en, this message translates to:
  /// **'Урон и защита'**
  String get m369e1a7a9e;

  /// Урон извлечённых проколов до защиты цели
  ///
  /// In en, this message translates to:
  /// **'Extracted Impale damage before mitigation'**
  String get m722f51017b;

  /// Урон молнией
  ///
  /// In en, this message translates to:
  /// **'Урон молнией'**
  String get m367d438a26;

  /// Урон молнией в виде холода, %
  ///
  /// In en, this message translates to:
  /// **'Урон молнией в виде холода, %'**
  String get m88912c1ccc;

  /// Урон огнём
  ///
  /// In en, this message translates to:
  /// **'Урон огнём'**
  String get m1298355a2c;

  /// Урон от выбросов яда до защиты цели
  ///
  /// In en, this message translates to:
  /// **'Poison eruption damage before mitigation'**
  String get m8110b2fdc8;

  /// Урон поддержек входит в DPS своей группы.
  ///
  /// In en, this message translates to:
  /// **'Урон поддержек входит в DPS своей группы.'**
  String get m7ac2b6f712;

  /// Урон снарядов
  ///
  /// In en, this message translates to:
  /// **'Урон снарядов'**
  String get m84bc1e2f35;

  /// Урон стихиями
  ///
  /// In en, this message translates to:
  /// **'Урон стихиями'**
  String get m3c5aa1b6a2;

  /// Урон хаосом
  ///
  /// In en, this message translates to:
  /// **'Урон хаосом'**
  String get mb079abab1b;

  /// Урон холодом
  ///
  /// In en, this message translates to:
  /// **'Урон холодом'**
  String get mea83e9c3f1;

  /// Урон чар
  ///
  /// In en, this message translates to:
  /// **'Урон чар'**
  String get m54f1e3367f;

  /// Урон, +%
  ///
  /// In en, this message translates to:
  /// **'Урон, +%'**
  String get mef0ddd07af;

  /// Урон, принятый тенью
  ///
  /// In en, this message translates to:
  /// **'Урон, принятый тенью'**
  String get m13ca782ceb;

  /// Усиление инфекции при переносе, %
  ///
  /// In en, this message translates to:
  /// **'Contagion spread bonus, %'**
  String get mbce9bfd11f;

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

  /// Установите компоненты и подключите Go
  ///
  /// In en, this message translates to:
  /// **'Установите компоненты и подключите Go'**
  String get ma7560dc68a;

  /// Установите компоненты, чтобы открыть сборку и получить настоящий расчёт.
  ///
  /// In en, this message translates to:
  /// **'Install the components to open a build and calculate its stats.'**
  String get m4d9acf3506;

  /// Установить комплект
  ///
  /// In en, this message translates to:
  /// **'Установить комплект'**
  String get m435de5b976;

  /// Установить комплект GGG из ZIP
  ///
  /// In en, this message translates to:
  /// **'Установить комплект GGG из ZIP'**
  String get me7f32933fd;

  /// Установить компоненты
  ///
  /// In en, this message translates to:
  /// **'Install components'**
  String get mfdeaa71380;

  /// Установка не найдена. Запустите PoB II из меню приложений или скачайте установщик со страницы выпусков. Переносные и тестовые копии обновляются вручную.
  ///
  /// In en, this message translates to:
  /// **'Установка не найдена. Запустите PoB II из меню приложений или скачайте установщик со страницы выпусков. Переносные и тестовые копии обновляются вручную.'**
  String get m2f0975e427;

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

  /// Уточните цену в div или ex и удалите исходную строку цены.
  ///
  /// In en, this message translates to:
  /// **'Уточните цену в div или ex и удалите исходную строку цены.'**
  String get m574464ea51;

  /// Уточнить · {p0}
  ///
  /// In en, this message translates to:
  /// **'Уточнить · {p0}'**
  String m4eab8a521d(String p0);

  /// Учтено
  ///
  /// In en, this message translates to:
  /// **'Учтено'**
  String get mbbc75acb96;

  /// Файл больше 1 МиБ
  ///
  /// In en, this message translates to:
  /// **'Файл больше 1 МиБ'**
  String get m0479cacba6;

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

  /// Физический
  ///
  /// In en, this message translates to:
  /// **'Физический'**
  String get m7fa62475e3;

  /// Физический урон
  ///
  /// In en, this message translates to:
  /// **'Физический урон'**
  String get m8a912a57fa;

  /// Физический урон оружия
  ///
  /// In en, this message translates to:
  /// **'Физический урон оружия'**
  String get mf9251b5de0;

  /// Фильтры
  ///
  /// In en, this message translates to:
  /// **'Filters'**
  String get ma69757b1db;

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

  /// Флаконы
  ///
  /// In en, this message translates to:
  /// **'Флаконы'**
  String get m2f75b5d2cd;

  /// Формулы расчёта
  ///
  /// In en, this message translates to:
  /// **'Calculation formulas'**
  String get md97100ffee;

  /// Хаос
  ///
  /// In en, this message translates to:
  /// **'Chaos'**
  String get m62d8c4932b;

  /// Хаос, %
  ///
  /// In en, this message translates to:
  /// **'Хаос, %'**
  String get m3f867e58c9;

  /// Характеристика
  ///
  /// In en, this message translates to:
  /// **'Attribute'**
  String get mcf8ae48616;

  /// Характеристика на выбор
  ///
  /// In en, this message translates to:
  /// **'Характеристика на выбор'**
  String get m5e2b9863fe;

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

  /// Холод, %
  ///
  /// In en, this message translates to:
  /// **'Холод, %'**
  String get md57dc4b0a6;

  /// Хор бури · Разряд
  ///
  /// In en, this message translates to:
  /// **'Хор бури · Разряд'**
  String get m2269740a54;

  /// Хор бури, урон/с
  ///
  /// In en, this message translates to:
  /// **'Хор бури, урон/с'**
  String get m03cbb08e2f;

  /// Хронология боя
  ///
  /// In en, this message translates to:
  /// **'Хронология боя'**
  String get mbb7840735f;

  /// Цвет подсветки
  ///
  /// In en, this message translates to:
  /// **'Accent color'**
  String get m06984c12fe;

  /// Цели добавляются по порядку. Для каждой выбирается ближайший путь от уже взятых узлов.
  ///
  /// In en, this message translates to:
  /// **'Цели добавляются по порядку. Для каждой выбирается ближайший путь от уже взятых узлов.'**
  String get mb446bde3b7;

  /// Цель охлаждена
  ///
  /// In en, this message translates to:
  /// **'Target chilled'**
  String get m8a578b4bc6;

  /// Цель побеждена к концу интервала · {p0} с
  ///
  /// In en, this message translates to:
  /// **'Цель побеждена к концу интервала · {p0} с'**
  String mc2671a84b2(String p0);

  /// Цена за предмет
  ///
  /// In en, this message translates to:
  /// **'Цена за предмет'**
  String get m055a3ad481;

  /// Цена, {p0}
  ///
  /// In en, this message translates to:
  /// **'Цена, {p0}'**
  String m4d7e92d20a(String p0);

  /// Цены
  ///
  /// In en, this message translates to:
  /// **'Цены'**
  String get m342dcbd35b;

  /// Цены уникальных предметов
  ///
  /// In en, this message translates to:
  /// **'Цены уникальных предметов'**
  String get m401e9c84ea;

  /// Цепей молний с насыщением
  ///
  /// In en, this message translates to:
  /// **'Цепей молний с насыщением'**
  String get m863c9850e8;

  /// Цепей с насыщением
  ///
  /// In en, this message translates to:
  /// **'Цепей с насыщением'**
  String get me907e06f3a;

  /// Чары
  ///
  /// In en, this message translates to:
  /// **'Чары'**
  String get m296f7ea8fd;

  /// Чары пропущены из-за нехватки ресурсов
  ///
  /// In en, this message translates to:
  /// **'Чары пропущены из-за нехватки ресурсов'**
  String get m65eedd12a2;

  /// Чары пропущены из-за перезарядки
  ///
  /// In en, this message translates to:
  /// **'Чары пропущены из-за перезарядки'**
  String get mf493ca2eb6;

  /// Чары со снарядом
  ///
  /// In en, this message translates to:
  /// **'Чары со снарядом'**
  String get m890dbd6956;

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

  /// Часть механик не учтена. Проверьте ограничения расчёта.
  ///
  /// In en, this message translates to:
  /// **'Часть механик не учтена. Проверьте ограничения расчёта.'**
  String get m81ae9bc215;

  /// Часть свойств пропущена
  ///
  /// In en, this message translates to:
  /// **'Часть свойств пропущена'**
  String get mc622afdc9f;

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

  /// Что ещё нужно учесть
  ///
  /// In en, this message translates to:
  /// **'Что ещё нужно учесть'**
  String get m499f48fe3a;

  /// Что не удалось перенести
  ///
  /// In en, this message translates to:
  /// **'Что не удалось перенести'**
  String get m161d6dbcb1;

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

  /// Шаблон GGG · {p0}%
  ///
  /// In en, this message translates to:
  /// **'Шаблон GGG · {p0}%'**
  String md051717784(String p0);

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

  /// Шанс вернуть применение за убийство, %
  ///
  /// In en, this message translates to:
  /// **'Chance to recover a trap use on kill, %'**
  String get mb2f11420e4;

  /// Шанс заморозки
  ///
  /// In en, this message translates to:
  /// **'Freeze Chance'**
  String get m9c10fb432b;

  /// Шанс крита второго кинжала, %
  ///
  /// In en, this message translates to:
  /// **'Шанс крита второго кинжала, %'**
  String get mdf08dacc3d;

  /// Шанс крита первого кинжала, %
  ///
  /// In en, this message translates to:
  /// **'Шанс крита первого кинжала, %'**
  String get mfb730ec509;

  /// Шанс крита приспешника, %
  ///
  /// In en, this message translates to:
  /// **'Шанс крита приспешника, %'**
  String get me46cb6c7aa;

  /// Шанс крита, %
  ///
  /// In en, this message translates to:
  /// **'Шанс крита, %'**
  String get m3ad08615e0;

  /// Шанс критического удара
  ///
  /// In en, this message translates to:
  /// **'Critical hit chance'**
  String get mdf8f3ab9d3;

  /// Шанс критического удара до ослепления, %
  ///
  /// In en, this message translates to:
  /// **'Critical hit chance before Blind, %'**
  String get mb1d600b840;

  /// Шанс критического удара противника, %
  ///
  /// In en, this message translates to:
  /// **'Enemy critical hit chance, %'**
  String get m52dca831cd;

  /// Шанс критического удара, %
  ///
  /// In en, this message translates to:
  /// **'Шанс критического удара, %'**
  String get ma4cc07bfa1;

  /// Шанс кровотечения
  ///
  /// In en, this message translates to:
  /// **'Bleed Chance'**
  String get mc82be563bc;

  /// Шанс отклонения
  ///
  /// In en, this message translates to:
  /// **'Шанс отклонения'**
  String get m17d54d5c80;

  /// Шанс отскока от окружения, %
  ///
  /// In en, this message translates to:
  /// **'Шанс отскока от окружения, %'**
  String get mc84f32c1d6;

  /// Шанс повторного взведения, %
  ///
  /// In en, this message translates to:
  /// **'Chance to rearm, %'**
  String get mf03b68608a;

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

  /// Шанс попадания до ослепления, %
  ///
  /// In en, this message translates to:
  /// **'Hit chance before Blind, %'**
  String get mc726fe1361;

  /// Шанс попадания по изувеченной цели, %
  ///
  /// In en, this message translates to:
  /// **'Hit chance against maimed target, %'**
  String get mb226c161ed;

  /// Шанс попадания, %
  ///
  /// In en, this message translates to:
  /// **'Шанс попадания, %'**
  String get m7752a03a40;

  /// Шанс пронзить противника, %
  ///
  /// In en, this message translates to:
  /// **'Шанс пронзить противника, %'**
  String get m4424686387;

  /// Шанс сохранить боеприпас, %
  ///
  /// In en, this message translates to:
  /// **'Шанс сохранить боеприпас, %'**
  String get m2813a03e72;

  /// Шанс сохранить заряды флакона, %
  ///
  /// In en, this message translates to:
  /// **'Шанс сохранить заряды флакона, %'**
  String get m07d309d955;

  /// Шанс уклонения
  ///
  /// In en, this message translates to:
  /// **'Шанс уклонения'**
  String get m766af0b70f;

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

  /// Шок
  ///
  /// In en, this message translates to:
  /// **'Шок'**
  String get m0538d7ae9c;

  /// Шок, % времени
  ///
  /// In en, this message translates to:
  /// **'Шок, % времени'**
  String get mea057f9387;

  /// Штраф
  ///
  /// In en, this message translates to:
  /// **'Штраф'**
  String get mf713b6d19e;

  /// Штраф · {p0}
  ///
  /// In en, this message translates to:
  /// **'Штраф · {p0}'**
  String m7d68432cd5(String p0);

  /// Штраф к стихиям {p0} %{p1}
  ///
  /// In en, this message translates to:
  /// **'Штраф к стихиям {p0} %{p1}'**
  String mae6adfa343(String p0, String p1);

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

  /// Щит в конце
  ///
  /// In en, this message translates to:
  /// **'Щит в конце'**
  String get m5a52c2ede4;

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

  /// Электризаций за бой
  ///
  /// In en, this message translates to:
  /// **'Электризаций за бой'**
  String get m0ba6350ec8;

  /// Электризация
  ///
  /// In en, this message translates to:
  /// **'Электризация'**
  String get m47e715c855;

  /// Элемент интерфейса больше недоступен.
  ///
  /// In en, this message translates to:
  /// **'The interface element is no longer available.'**
  String get m476baab3aa;

  /// Энерг. щит
  ///
  /// In en, this message translates to:
  /// **'Энерг. щит'**
  String get m6cfa7a3d9d;

  /// Энергетический щит
  ///
  /// In en, this message translates to:
  /// **'Энергетический щит'**
  String get m891ebb8b96;

  /// Энергия
  ///
  /// In en, this message translates to:
  /// **'Энергия'**
  String get mfd590ce3d5;

  /// Энергощит
  ///
  /// In en, this message translates to:
  /// **'Energy Shield'**
  String get mf49983ccf6;

  /// Энергощит · {p0}
  ///
  /// In en, this message translates to:
  /// **'Энергощит · {p0}'**
  String m84f8297c43(String p0);

  /// Энергощит за убийство врага под шоком
  ///
  /// In en, this message translates to:
  /// **'Энергощит за убийство врага под шоком'**
  String get mf01a70caff;

  /// Эта поддержка не подходит выбранному умению
  ///
  /// In en, this message translates to:
  /// **'This support gem is incompatible with the selected skill'**
  String get m902b19aeea;

  /// Эта сборка уже есть в библиотеке. Выберите другое имя для копии.
  ///
  /// In en, this message translates to:
  /// **'This build is already in the PoB II library. Choose another name for the copy.'**
  String get m419a8b5aaf;

  /// Этап
  ///
  /// In en, this message translates to:
  /// **'Этап'**
  String get mac4db1ad3a;

  /// Этап {p0}
  ///
  /// In en, this message translates to:
  /// **'Этап {p0}'**
  String m1c865dfe14(String p0);

  /// Этап {p0} · уровень {p1}
  ///
  /// In en, this message translates to:
  /// **'Этап {p0} · уровень {p1}'**
  String ma8201bb1c9(String p0, String p1);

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

  /// Эфф. здоровье
  ///
  /// In en, this message translates to:
  /// **'Эфф. здоровье'**
  String get m4fa6a73614;

  /// Эфф. здоровье (EHP)
  ///
  /// In en, this message translates to:
  /// **'Эфф. здоровье (EHP)'**
  String get m4d99099cc5;

  /// Эфф. здоровье {p0}
  ///
  /// In en, this message translates to:
  /// **'Эфф. здоровье {p0}'**
  String m0be0a44db7(String p0);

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

  /// Эффективное здоровье · {p0}
  ///
  /// In en, this message translates to:
  /// **'Эффективное здоровье · {p0}'**
  String mcc1300af1d(String p0);

  /// Эффективность затрат маны, %
  ///
  /// In en, this message translates to:
  /// **'Эффективность затрат маны, %'**
  String get m585dc60b19;

  /// Эффективность резерва вестников
  ///
  /// In en, this message translates to:
  /// **'Эффективность резерва вестников'**
  String get m76312b29a2;

  /// Эффективность резерва духа
  ///
  /// In en, this message translates to:
  /// **'Эффективность резерва духа'**
  String get m5698e760d3;

  /// Эффективность резерва метаумений
  ///
  /// In en, this message translates to:
  /// **'Эффективность резерва метаумений'**
  String get m7f554f7fd0;

  /// Эффективность резерва приспешников
  ///
  /// In en, this message translates to:
  /// **'Эффективность резерва приспешников'**
  String get m3e46067f58;

  /// Эффективность резерва спутников
  ///
  /// In en, this message translates to:
  /// **'Эффективность резерва спутников'**
  String get m8b3f9c3659;

  /// Эффективность резерва умений без приспешников
  ///
  /// In en, this message translates to:
  /// **'Эффективность резерва умений без приспешников'**
  String get me5cdf2fbec;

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

  /// Яд газового облака, урон/с
  ///
  /// In en, this message translates to:
  /// **'Яд газового облака, урон/с'**
  String get m77f7d702b0;

  /// Яд, урон/с
  ///
  /// In en, this message translates to:
  /// **'Яд, урон/с'**
  String get mc5c4bcf37e;

  /// Язык
  ///
  /// In en, this message translates to:
  /// **'Language'**
  String get m5bd57038db;

  /// Ярость
  ///
  /// In en, this message translates to:
  /// **'Ярость'**
  String get m0b4b334806;

  /// Ячеек оберегов
  ///
  /// In en, this message translates to:
  /// **'Ячеек оберегов'**
  String get m86b250600f;

  /// данные устарели
  ///
  /// In en, this message translates to:
  /// **'данные устарели'**
  String get m6ba81f20b8;

  /// духа
  ///
  /// In en, this message translates to:
  /// **'духа'**
  String get m550d990d35;

  /// есть предупреждения
  ///
  /// In en, this message translates to:
  /// **'есть предупреждения'**
  String get mf70701ad55;

  /// здоровья
  ///
  /// In en, this message translates to:
  /// **'здоровья'**
  String get m1365a81e5e;

  /// клиента {p0}
  ///
  /// In en, this message translates to:
  /// **'клиента {p0}'**
  String mf32e07f923(String p0);

  /// маны
  ///
  /// In en, this message translates to:
  /// **'маны'**
  String get m1b7396b1a6;

  /// неизвестная команда
  ///
  /// In en, this message translates to:
  /// **'неизвестная команда'**
  String get m8a2796de72;

  /// нет курса
  ///
  /// In en, this message translates to:
  /// **'нет курса'**
  String get mfcb586d6f7;

  /// нет сохранённых цен
  ///
  /// In en, this message translates to:
  /// **'нет сохранённых цен'**
  String get mb526348348;

  /// обновление после {p0}
  ///
  /// In en, this message translates to:
  /// **'обновление после {p0}'**
  String m2ac0b304f5(String p0);

  /// обновлено
  ///
  /// In en, this message translates to:
  /// **'обновлено'**
  String get mb82d071745;

  /// проверено {p0}
  ///
  /// In en, this message translates to:
  /// **'проверено {p0}'**
  String meb2cf44efc(String p0);

  /// сохранено
  ///
  /// In en, this message translates to:
  /// **'сохранено'**
  String get mb3edaf18f9;

  /// ур. {p0}
  ///
  /// In en, this message translates to:
  /// **'lvl. {p0}'**
  String mfc1f7cd547(String p0);

  /// этап {p0}
  ///
  /// In en, this message translates to:
  /// **'этап {p0}'**
  String m165ef96fe7(String p0);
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
