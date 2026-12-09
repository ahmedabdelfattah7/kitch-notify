import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:intl/intl.dart' as intl;

import 'app_localizations_ar.dart';
import 'app_localizations_en.dart';

// ignore_for_file: type=lint

/// Callers can lookup localized strings with an instance of AppLocalizations
/// returned by `AppLocalizations.of(context)`.
///
/// Applications need to include `AppLocalizations.delegate()` in their app's
/// `localizationDelegates` list, and the locales they support in the app's
/// `supportedLocales` list. For example:
///
/// ```dart
/// import 'l10n/app_localizations.dart';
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

  static AppLocalizations of(BuildContext context) {
    return Localizations.of<AppLocalizations>(context, AppLocalizations)!;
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
    Locale('ar'),
    Locale('en'),
  ];

  /// No description provided for @appTitle.
  ///
  /// In en, this message translates to:
  /// **'Kitch Notify'**
  String get appTitle;

  /// No description provided for @brandName.
  ///
  /// In en, this message translates to:
  /// **'Kitch'**
  String get brandName;

  /// No description provided for @brandTagline.
  ///
  /// In en, this message translates to:
  /// **'Push notification console'**
  String get brandTagline;

  /// No description provided for @panelSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Marketing'**
  String get panelSubtitle;

  /// No description provided for @navOverviewSection.
  ///
  /// In en, this message translates to:
  /// **'Overview'**
  String get navOverviewSection;

  /// No description provided for @navNotificationsSection.
  ///
  /// In en, this message translates to:
  /// **'Notifications'**
  String get navNotificationsSection;

  /// No description provided for @navSystemSection.
  ///
  /// In en, this message translates to:
  /// **'System'**
  String get navSystemSection;

  /// No description provided for @navOverview.
  ///
  /// In en, this message translates to:
  /// **'Overview'**
  String get navOverview;

  /// No description provided for @navCompose.
  ///
  /// In en, this message translates to:
  /// **'New notification'**
  String get navCompose;

  /// No description provided for @navScheduled.
  ///
  /// In en, this message translates to:
  /// **'Scheduled'**
  String get navScheduled;

  /// No description provided for @navHistory.
  ///
  /// In en, this message translates to:
  /// **'History'**
  String get navHistory;

  /// No description provided for @navTemplates.
  ///
  /// In en, this message translates to:
  /// **'Templates'**
  String get navTemplates;

  /// No description provided for @navTeam.
  ///
  /// In en, this message translates to:
  /// **'Team'**
  String get navTeam;

  /// No description provided for @menuTooltip.
  ///
  /// In en, this message translates to:
  /// **'Toggle menu'**
  String get menuTooltip;

  /// No description provided for @languageEnglish.
  ///
  /// In en, this message translates to:
  /// **'English'**
  String get languageEnglish;

  /// No description provided for @languageArabic.
  ///
  /// In en, this message translates to:
  /// **'Arabic'**
  String get languageArabic;

  /// No description provided for @logout.
  ///
  /// In en, this message translates to:
  /// **'Sign out'**
  String get logout;

  /// No description provided for @roleAdmin.
  ///
  /// In en, this message translates to:
  /// **'Admin'**
  String get roleAdmin;

  /// No description provided for @roleSender.
  ///
  /// In en, this message translates to:
  /// **'Sender'**
  String get roleSender;

  /// No description provided for @welcomeBack.
  ///
  /// In en, this message translates to:
  /// **'Welcome to Kitch Notify'**
  String get welcomeBack;

  /// No description provided for @signInSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Send push notifications to Kitch app users in a few clicks.'**
  String get signInSubtitle;

  /// No description provided for @loginTitle.
  ///
  /// In en, this message translates to:
  /// **'Sign in'**
  String get loginTitle;

  /// No description provided for @loginSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Use your work Google account. Only members of the team list can sign in.'**
  String get loginSubtitle;

  /// No description provided for @signInWithGoogle.
  ///
  /// In en, this message translates to:
  /// **'Continue with Google'**
  String get signInWithGoogle;

  /// No description provided for @checkingAccess.
  ///
  /// In en, this message translates to:
  /// **'Checking your access…'**
  String get checkingAccess;

  /// No description provided for @noAccessTitle.
  ///
  /// In en, this message translates to:
  /// **'No access yet'**
  String get noAccessTitle;

  /// No description provided for @noAccessMessage.
  ///
  /// In en, this message translates to:
  /// **'{email} isn\'t on the Kitch Notify team list. Ask an admin to add you, then try again.'**
  String noAccessMessage(String email);

  /// No description provided for @accessCheckFailedTitle.
  ///
  /// In en, this message translates to:
  /// **'Couldn\'t check your access'**
  String get accessCheckFailedTitle;

  /// No description provided for @retry.
  ///
  /// In en, this message translates to:
  /// **'Try again'**
  String get retry;

  /// No description provided for @useAnotherAccount.
  ///
  /// In en, this message translates to:
  /// **'Use another account'**
  String get useAnotherAccount;

  /// No description provided for @errorNetwork.
  ///
  /// In en, this message translates to:
  /// **'Can\'t reach the server. Check your connection and try again.'**
  String get errorNetwork;

  /// No description provided for @errorUnauthorized.
  ///
  /// In en, this message translates to:
  /// **'Your session has expired. Please sign in again.'**
  String get errorUnauthorized;

  /// No description provided for @errorForbidden.
  ///
  /// In en, this message translates to:
  /// **'You don\'t have permission to do that.'**
  String get errorForbidden;

  /// No description provided for @errorServer.
  ///
  /// In en, this message translates to:
  /// **'Something went wrong on our side. Please try again in a moment.'**
  String get errorServer;

  /// No description provided for @errorUnknown.
  ///
  /// In en, this message translates to:
  /// **'Something went wrong. Please try again.'**
  String get errorUnknown;

  /// No description provided for @errorPopupBlocked.
  ///
  /// In en, this message translates to:
  /// **'Your browser blocked the sign-in window. Allow pop-ups for this site and try again.'**
  String get errorPopupBlocked;

  /// No description provided for @overviewGreeting.
  ///
  /// In en, this message translates to:
  /// **'Hello, {name}'**
  String overviewGreeting(String name);

  /// No description provided for @overviewIntro.
  ///
  /// In en, this message translates to:
  /// **'Compose, schedule and track push notifications for the Kitch app.'**
  String get overviewIntro;

  /// No description provided for @overviewComposeTitle.
  ///
  /// In en, this message translates to:
  /// **'Send a notification'**
  String get overviewComposeTitle;

  /// No description provided for @overviewComposeBody.
  ///
  /// In en, this message translates to:
  /// **'Write the message, choose what it opens and who receives it.'**
  String get overviewComposeBody;

  /// No description provided for @overviewScheduledTitle.
  ///
  /// In en, this message translates to:
  /// **'Scheduled'**
  String get overviewScheduledTitle;

  /// No description provided for @overviewScheduledBody.
  ///
  /// In en, this message translates to:
  /// **'See notifications waiting to go out, and cancel them if plans change.'**
  String get overviewScheduledBody;

  /// No description provided for @overviewHistoryTitle.
  ///
  /// In en, this message translates to:
  /// **'History'**
  String get overviewHistoryTitle;

  /// No description provided for @overviewHistoryBody.
  ///
  /// In en, this message translates to:
  /// **'Every notification the team has sent, with who sent it and when.'**
  String get overviewHistoryBody;

  /// No description provided for @comingSoonTitle.
  ///
  /// In en, this message translates to:
  /// **'Coming soon'**
  String get comingSoonTitle;

  /// No description provided for @comingSoonMessage.
  ///
  /// In en, this message translates to:
  /// **'This screen is being built and will be available in an upcoming release.'**
  String get comingSoonMessage;

  /// No description provided for @notFoundTitle.
  ///
  /// In en, this message translates to:
  /// **'Page not found'**
  String get notFoundTitle;

  /// No description provided for @notFoundMessage.
  ///
  /// In en, this message translates to:
  /// **'The page you opened doesn\'t exist or has moved.'**
  String get notFoundMessage;

  /// No description provided for @backToOverview.
  ///
  /// In en, this message translates to:
  /// **'Back to overview'**
  String get backToOverview;

  /// No description provided for @startupFailedTitle.
  ///
  /// In en, this message translates to:
  /// **'Kitch Notify couldn\'t start'**
  String get startupFailedTitle;

  /// No description provided for @startupFailedMessage.
  ///
  /// In en, this message translates to:
  /// **'Something stopped it from loading, such as a browser extension or a network filter. Reload the page; if it keeps happening, tell the team.'**
  String get startupFailedMessage;

  /// No description provided for @setupNeededTitle.
  ///
  /// In en, this message translates to:
  /// **'Setup needed'**
  String get setupNeededTitle;

  /// No description provided for @setupNeededMessage.
  ///
  /// In en, this message translates to:
  /// **'Firebase isn\'t configured for this build. Fill in config/{env}.json and rebuild.'**
  String setupNeededMessage(String env);

  /// No description provided for @environmentBadge.
  ///
  /// In en, this message translates to:
  /// **'{env} environment'**
  String environmentBadge(String env);

  /// No description provided for @composeIntro.
  ///
  /// In en, this message translates to:
  /// **'Where it opens, what it says, who gets it and when.'**
  String get composeIntro;

  /// No description provided for @tapTargetTitle.
  ///
  /// In en, this message translates to:
  /// **'When tapped, open'**
  String get tapTargetTitle;

  /// No description provided for @tapTargetSubtitle.
  ///
  /// In en, this message translates to:
  /// **'The screen people land on when they tap the notification.'**
  String get tapTargetSubtitle;

  /// No description provided for @destinationHome.
  ///
  /// In en, this message translates to:
  /// **'Home'**
  String get destinationHome;

  /// No description provided for @destinationRecipe.
  ///
  /// In en, this message translates to:
  /// **'Recipe'**
  String get destinationRecipe;

  /// No description provided for @destinationCategory.
  ///
  /// In en, this message translates to:
  /// **'Category'**
  String get destinationCategory;

  /// No description provided for @destinationChef.
  ///
  /// In en, this message translates to:
  /// **'Chef'**
  String get destinationChef;

  /// No description provided for @destinationBrand.
  ///
  /// In en, this message translates to:
  /// **'Brand'**
  String get destinationBrand;

  /// No description provided for @destinationFavourites.
  ///
  /// In en, this message translates to:
  /// **'Favourites'**
  String get destinationFavourites;

  /// No description provided for @destinationHomeHelp.
  ///
  /// In en, this message translates to:
  /// **'Opens the app\'s home screen.'**
  String get destinationHomeHelp;

  /// No description provided for @destinationFavouritesHelp.
  ///
  /// In en, this message translates to:
  /// **'Opens the user\'s saved recipes.'**
  String get destinationFavouritesHelp;

  /// No description provided for @specificRecipe.
  ///
  /// In en, this message translates to:
  /// **'A specific recipe'**
  String get specificRecipe;

  /// No description provided for @specificCategory.
  ///
  /// In en, this message translates to:
  /// **'A specific category'**
  String get specificCategory;

  /// No description provided for @specificChef.
  ///
  /// In en, this message translates to:
  /// **'A specific chef'**
  String get specificChef;

  /// No description provided for @specificBrand.
  ///
  /// In en, this message translates to:
  /// **'A specific brand'**
  String get specificBrand;

  /// No description provided for @allRecipes.
  ///
  /// In en, this message translates to:
  /// **'All recipes'**
  String get allRecipes;

  /// No description provided for @allCategories.
  ///
  /// In en, this message translates to:
  /// **'All categories'**
  String get allCategories;

  /// No description provided for @allChefs.
  ///
  /// In en, this message translates to:
  /// **'All chefs'**
  String get allChefs;

  /// No description provided for @allBrands.
  ///
  /// In en, this message translates to:
  /// **'All brands'**
  String get allBrands;

  /// No description provided for @allRecipesHelp.
  ///
  /// In en, this message translates to:
  /// **'Opens the list of all recipes.'**
  String get allRecipesHelp;

  /// No description provided for @allCategoriesHelp.
  ///
  /// In en, this message translates to:
  /// **'Opens the list of all categories.'**
  String get allCategoriesHelp;

  /// No description provided for @allChefsHelp.
  ///
  /// In en, this message translates to:
  /// **'Opens the list of all chefs.'**
  String get allChefsHelp;

  /// No description provided for @allBrandsHelp.
  ///
  /// In en, this message translates to:
  /// **'Opens the list of all brands.'**
  String get allBrandsHelp;

  /// No description provided for @searchRecipes.
  ///
  /// In en, this message translates to:
  /// **'Search recipes'**
  String get searchRecipes;

  /// No description provided for @searchCategories.
  ///
  /// In en, this message translates to:
  /// **'Search categories'**
  String get searchCategories;

  /// No description provided for @searchChefs.
  ///
  /// In en, this message translates to:
  /// **'Search chefs'**
  String get searchChefs;

  /// No description provided for @searchBrands.
  ///
  /// In en, this message translates to:
  /// **'Search brands'**
  String get searchBrands;

  /// No description provided for @searchLanguage.
  ///
  /// In en, this message translates to:
  /// **'Search language'**
  String get searchLanguage;

  /// No description provided for @searchTypeMore.
  ///
  /// In en, this message translates to:
  /// **'Type at least 2 letters of the recipe name.'**
  String get searchTypeMore;

  /// No description provided for @searchNoResults.
  ///
  /// In en, this message translates to:
  /// **'No matches. Try another word, or search in the other language.'**
  String get searchNoResults;

  /// No description provided for @searchPopular.
  ///
  /// In en, this message translates to:
  /// **'Suggestions'**
  String get searchPopular;

  /// No description provided for @kitchLoginMissing.
  ///
  /// In en, this message translates to:
  /// **'This list comes from the Kitch app\'s API, and its login isn\'t set up yet. An admin needs to add it to the server.'**
  String get kitchLoginMissing;

  /// No description provided for @kitchLoginRejected.
  ///
  /// In en, this message translates to:
  /// **'gokitch.com refused the Kitch API login. An admin needs to check it on the server.'**
  String get kitchLoginRejected;

  /// No description provided for @contentUnavailable.
  ///
  /// In en, this message translates to:
  /// **'Couldn\'t reach gokitch.com. Try again in a moment.'**
  String get contentUnavailable;

  /// No description provided for @contentNotFound.
  ///
  /// In en, this message translates to:
  /// **'That item no longer exists on gokitch.com. Pick another one.'**
  String get contentNotFound;

  /// No description provided for @findingTranslation.
  ///
  /// In en, this message translates to:
  /// **'Finding the version in the other language…'**
  String get findingTranslation;

  /// No description provided for @translationLookupFailed.
  ///
  /// In en, this message translates to:
  /// **'Couldn\'t look up the other language automatically.'**
  String get translationLookupFailed;

  /// No description provided for @missingArabic.
  ///
  /// In en, this message translates to:
  /// **'No Arabic version found. People using the app in Arabic will get the English one.'**
  String get missingArabic;

  /// No description provided for @missingEnglish.
  ///
  /// In en, this message translates to:
  /// **'No English version found. People using the app in English will get the Arabic one.'**
  String get missingEnglish;

  /// No description provided for @findInArabic.
  ///
  /// In en, this message translates to:
  /// **'Find it in Arabic'**
  String get findInArabic;

  /// No description provided for @findInEnglish.
  ///
  /// In en, this message translates to:
  /// **'Find it in English'**
  String get findInEnglish;

  /// No description provided for @changeSelection.
  ///
  /// In en, this message translates to:
  /// **'Change'**
  String get changeSelection;

  /// No description provided for @contentId.
  ///
  /// In en, this message translates to:
  /// **'ID {id}'**
  String contentId(String id);

  /// No description provided for @taxonomyOccasion.
  ///
  /// In en, this message translates to:
  /// **'Occasion'**
  String get taxonomyOccasion;

  /// No description provided for @taxonomyCourse.
  ///
  /// In en, this message translates to:
  /// **'Course'**
  String get taxonomyCourse;

  /// No description provided for @taxonomyCuisine.
  ///
  /// In en, this message translates to:
  /// **'Cuisine'**
  String get taxonomyCuisine;

  /// No description provided for @taxonomyDietary.
  ///
  /// In en, this message translates to:
  /// **'Diet'**
  String get taxonomyDietary;

  /// No description provided for @taxonomyCookingMethod.
  ///
  /// In en, this message translates to:
  /// **'Cooking method'**
  String get taxonomyCookingMethod;

  /// No description provided for @payloadTitle.
  ///
  /// In en, this message translates to:
  /// **'What the app receives'**
  String get payloadTitle;

  /// No description provided for @payloadSubtitle.
  ///
  /// In en, this message translates to:
  /// **'The notification\'s custom data. To test it, paste these keys and values into the Firebase console.'**
  String get payloadSubtitle;

  /// No description provided for @payloadEmpty.
  ///
  /// In en, this message translates to:
  /// **'No custom data, so the app opens its home screen.'**
  String get payloadEmpty;

  /// No description provided for @payloadPickFirst.
  ///
  /// In en, this message translates to:
  /// **'Pick an item to see its data.'**
  String get payloadPickFirst;

  /// No description provided for @copyData.
  ///
  /// In en, this message translates to:
  /// **'Copy'**
  String get copyData;

  /// No description provided for @dataCopied.
  ///
  /// In en, this message translates to:
  /// **'Copied to the clipboard'**
  String get dataCopied;

  /// No description provided for @audienceAll.
  ///
  /// In en, this message translates to:
  /// **'Everyone'**
  String get audienceAll;

  /// No description provided for @audienceAndroid.
  ///
  /// In en, this message translates to:
  /// **'Android'**
  String get audienceAndroid;

  /// No description provided for @audienceIos.
  ///
  /// In en, this message translates to:
  /// **'iPhone'**
  String get audienceIos;

  /// No description provided for @audienceTitle.
  ///
  /// In en, this message translates to:
  /// **'Audience and timing'**
  String get audienceTitle;

  /// No description provided for @audienceSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Who gets it, and when.'**
  String get audienceSubtitle;

  /// No description provided for @audienceAllHelp.
  ///
  /// In en, this message translates to:
  /// **'Everyone with the Kitch app, on Android and iPhone.'**
  String get audienceAllHelp;

  /// No description provided for @audienceAndroidHelp.
  ///
  /// In en, this message translates to:
  /// **'Android phones only. The image shows here.'**
  String get audienceAndroidHelp;

  /// No description provided for @audienceIosHelp.
  ///
  /// In en, this message translates to:
  /// **'iPhones only. iPhone notifications don\'t show the image.'**
  String get audienceIosHelp;

  /// No description provided for @timingTitle.
  ///
  /// In en, this message translates to:
  /// **'When'**
  String get timingTitle;

  /// No description provided for @timingNow.
  ///
  /// In en, this message translates to:
  /// **'Now'**
  String get timingNow;

  /// No description provided for @timingSchedule.
  ///
  /// In en, this message translates to:
  /// **'Later'**
  String get timingSchedule;

  /// No description provided for @yourTimeZone.
  ///
  /// In en, this message translates to:
  /// **'Your time ({offset})'**
  String yourTimeZone(String offset);

  /// No description provided for @sendAtMissing.
  ///
  /// In en, this message translates to:
  /// **'Pick a date and time.'**
  String get sendAtMissing;

  /// No description provided for @sendAtTooSoon.
  ///
  /// In en, this message translates to:
  /// **'Pick a time at least 5 minutes from now.'**
  String get sendAtTooSoon;

  /// No description provided for @sendAtTooFar.
  ///
  /// In en, this message translates to:
  /// **'Pick a time within the next 60 days.'**
  String get sendAtTooFar;

  /// No description provided for @messageTitle.
  ///
  /// In en, this message translates to:
  /// **'Title and message'**
  String get messageTitle;

  /// No description provided for @messageSubtitle.
  ///
  /// In en, this message translates to:
  /// **'What people see on their phone.'**
  String get messageSubtitle;

  /// No description provided for @fieldTitle.
  ///
  /// In en, this message translates to:
  /// **'Title'**
  String get fieldTitle;

  /// No description provided for @fieldTitleHint.
  ///
  /// In en, this message translates to:
  /// **'e.g. New recipes this week'**
  String get fieldTitleHint;

  /// No description provided for @fieldBody.
  ///
  /// In en, this message translates to:
  /// **'Message'**
  String get fieldBody;

  /// No description provided for @fieldBodyHint.
  ///
  /// In en, this message translates to:
  /// **'What do you want to tell people?'**
  String get fieldBodyHint;

  /// No description provided for @fieldImage.
  ///
  /// In en, this message translates to:
  /// **'Image link (optional)'**
  String get fieldImage;

  /// No description provided for @fieldImageHelp.
  ///
  /// In en, this message translates to:
  /// **'An https link to a JPG or PNG. Shows on Android only.'**
  String get fieldImageHelp;

  /// No description provided for @fieldRequired.
  ///
  /// In en, this message translates to:
  /// **'Required'**
  String get fieldRequired;

  /// No description provided for @fieldTooLong.
  ///
  /// In en, this message translates to:
  /// **'Too long'**
  String get fieldTooLong;

  /// No description provided for @titleLongWarning.
  ///
  /// In en, this message translates to:
  /// **'Long titles get cut off on most phones.'**
  String get titleLongWarning;

  /// No description provided for @bodyLongWarning.
  ///
  /// In en, this message translates to:
  /// **'Long messages get cut off on the lock screen.'**
  String get bodyLongWarning;

  /// No description provided for @imageNotHttps.
  ///
  /// In en, this message translates to:
  /// **'Use a link that starts with https://'**
  String get imageNotHttps;

  /// No description provided for @imageTooLong.
  ///
  /// In en, this message translates to:
  /// **'This link is too long.'**
  String get imageTooLong;

  /// No description provided for @previewTitle.
  ///
  /// In en, this message translates to:
  /// **'Preview'**
  String get previewTitle;

  /// No description provided for @previewTitlePlaceholder.
  ///
  /// In en, this message translates to:
  /// **'Your title'**
  String get previewTitlePlaceholder;

  /// No description provided for @previewBodyPlaceholder.
  ///
  /// In en, this message translates to:
  /// **'Your message shows here.'**
  String get previewBodyPlaceholder;

  /// No description provided for @previewNow.
  ///
  /// In en, this message translates to:
  /// **'now'**
  String get previewNow;

  /// No description provided for @previewNoImageOnIos.
  ///
  /// In en, this message translates to:
  /// **'iPhones don\'t show the image.'**
  String get previewNoImageOnIos;

  /// No description provided for @previewImageFailed.
  ///
  /// In en, this message translates to:
  /// **'Couldn\'t load this image'**
  String get previewImageFailed;

  /// No description provided for @platformAndroid.
  ///
  /// In en, this message translates to:
  /// **'Android'**
  String get platformAndroid;

  /// No description provided for @platformIos.
  ///
  /// In en, this message translates to:
  /// **'iPhone'**
  String get platformIos;

  /// No description provided for @testModeBanner.
  ///
  /// In en, this message translates to:
  /// **'Test mode: Firebase checks each notification but doesn\'t deliver it, so nothing reaches phones. Real sending is switched on in the server settings.'**
  String get testModeBanner;

  /// No description provided for @pushNotReadyBanner.
  ///
  /// In en, this message translates to:
  /// **'Sending isn\'t set up on the server yet, so notifications can\'t be sent or scheduled. You can still write them and save templates.'**
  String get pushNotReadyBanner;

  /// No description provided for @composeLoadFailed.
  ///
  /// In en, this message translates to:
  /// **'Couldn\'t load that notification or template. You can start from a blank form.'**
  String get composeLoadFailed;

  /// No description provided for @problemsIntro.
  ///
  /// In en, this message translates to:
  /// **'Before sending:'**
  String get problemsIntro;

  /// No description provided for @problemTarget.
  ///
  /// In en, this message translates to:
  /// **'Choose what the notification opens.'**
  String get problemTarget;

  /// No description provided for @problemTitle.
  ///
  /// In en, this message translates to:
  /// **'Add a title.'**
  String get problemTitle;

  /// No description provided for @problemBody.
  ///
  /// In en, this message translates to:
  /// **'Write a message.'**
  String get problemBody;

  /// No description provided for @problemImage.
  ///
  /// In en, this message translates to:
  /// **'Fix the image link, or clear it.'**
  String get problemImage;

  /// No description provided for @problemSendAt.
  ///
  /// In en, this message translates to:
  /// **'Pick a send time at least 5 minutes ahead and within 60 days.'**
  String get problemSendAt;

  /// No description provided for @sendNow.
  ///
  /// In en, this message translates to:
  /// **'Send now'**
  String get sendNow;

  /// No description provided for @schedule.
  ///
  /// In en, this message translates to:
  /// **'Schedule'**
  String get schedule;

  /// No description provided for @sendTest.
  ///
  /// In en, this message translates to:
  /// **'Send test'**
  String get sendTest;

  /// No description provided for @saveAsTemplate.
  ///
  /// In en, this message translates to:
  /// **'Save as template'**
  String get saveAsTemplate;

  /// No description provided for @saveTemplate.
  ///
  /// In en, this message translates to:
  /// **'Save template'**
  String get saveTemplate;

  /// No description provided for @cancel.
  ///
  /// In en, this message translates to:
  /// **'Cancel'**
  String get cancel;

  /// No description provided for @save.
  ///
  /// In en, this message translates to:
  /// **'Save'**
  String get save;

  /// No description provided for @delete.
  ///
  /// In en, this message translates to:
  /// **'Delete'**
  String get delete;

  /// No description provided for @remove.
  ///
  /// In en, this message translates to:
  /// **'Remove'**
  String get remove;

  /// No description provided for @removeNamed.
  ///
  /// In en, this message translates to:
  /// **'Remove {name}'**
  String removeNamed(String name);

  /// No description provided for @deleteNamed.
  ///
  /// In en, this message translates to:
  /// **'Delete {name}'**
  String deleteNamed(String name);

  /// No description provided for @memberRole.
  ///
  /// In en, this message translates to:
  /// **'Role'**
  String get memberRole;

  /// No description provided for @memberRoleOf.
  ///
  /// In en, this message translates to:
  /// **'Role for {name}'**
  String memberRoleOf(String name);

  /// No description provided for @refresh.
  ///
  /// In en, this message translates to:
  /// **'Refresh'**
  String get refresh;

  /// No description provided for @loadMore.
  ///
  /// In en, this message translates to:
  /// **'Load more'**
  String get loadMore;

  /// No description provided for @seeAll.
  ///
  /// In en, this message translates to:
  /// **'See all'**
  String get seeAll;

  /// No description provided for @seeDetails.
  ///
  /// In en, this message translates to:
  /// **'See details'**
  String get seeDetails;

  /// No description provided for @confirmSendTitle.
  ///
  /// In en, this message translates to:
  /// **'Send this notification now?'**
  String get confirmSendTitle;

  /// No description provided for @confirmScheduleTitle.
  ///
  /// In en, this message translates to:
  /// **'Schedule this notification?'**
  String get confirmScheduleTitle;

  /// No description provided for @confirmLiveWarning.
  ///
  /// In en, this message translates to:
  /// **'This goes to real people\'s phones and can\'t be taken back once sent.'**
  String get confirmLiveWarning;

  /// No description provided for @confirmDryRunNote.
  ///
  /// In en, this message translates to:
  /// **'Test mode: Firebase checks this notification but doesn\'t deliver it. No phone will show it.'**
  String get confirmDryRunNote;

  /// No description provided for @summaryAudience.
  ///
  /// In en, this message translates to:
  /// **'Audience'**
  String get summaryAudience;

  /// No description provided for @summaryOpens.
  ///
  /// In en, this message translates to:
  /// **'Opens'**
  String get summaryOpens;

  /// No description provided for @summaryWhen.
  ///
  /// In en, this message translates to:
  /// **'When'**
  String get summaryWhen;

  /// No description provided for @testSendTitle.
  ///
  /// In en, this message translates to:
  /// **'Send a test'**
  String get testSendTitle;

  /// No description provided for @testToDebugBuilds.
  ///
  /// In en, this message translates to:
  /// **'Debug builds of the Kitch app'**
  String get testToDebugBuilds;

  /// No description provided for @testToDebugBuildsHelp.
  ///
  /// In en, this message translates to:
  /// **'Every phone running a debug build gets it (the kitch-testing topic).'**
  String get testToDebugBuildsHelp;

  /// No description provided for @testToDevice.
  ///
  /// In en, this message translates to:
  /// **'One device'**
  String get testToDevice;

  /// No description provided for @testToDeviceHelp.
  ///
  /// In en, this message translates to:
  /// **'Paste the phone\'s FCM token.'**
  String get testToDeviceHelp;

  /// No description provided for @deviceTokenLabel.
  ///
  /// In en, this message translates to:
  /// **'Device FCM token'**
  String get deviceTokenLabel;

  /// No description provided for @deviceTokenInvalid.
  ///
  /// In en, this message translates to:
  /// **'That doesn\'t look like an FCM token.'**
  String get deviceTokenInvalid;

  /// No description provided for @testSentTopic.
  ///
  /// In en, this message translates to:
  /// **'Test sent to debug builds.'**
  String get testSentTopic;

  /// No description provided for @testSentDevice.
  ///
  /// In en, this message translates to:
  /// **'Test sent to the device.'**
  String get testSentDevice;

  /// No description provided for @testSentDryRun.
  ///
  /// In en, this message translates to:
  /// **'Firebase accepted the test, but test mode is on, so no phone received it.'**
  String get testSentDryRun;

  /// No description provided for @saveTemplateTitle.
  ///
  /// In en, this message translates to:
  /// **'Save as template'**
  String get saveTemplateTitle;

  /// No description provided for @templateNameLabel.
  ///
  /// In en, this message translates to:
  /// **'Template name'**
  String get templateNameLabel;

  /// No description provided for @templateNameHint.
  ///
  /// In en, this message translates to:
  /// **'e.g. Weekly recipes'**
  String get templateNameHint;

  /// No description provided for @templateOverwrite.
  ///
  /// In en, this message translates to:
  /// **'Replace “{name}”'**
  String templateOverwrite(String name);

  /// No description provided for @templateSaved.
  ///
  /// In en, this message translates to:
  /// **'Saved template “{name}”.'**
  String templateSaved(String name);

  /// No description provided for @resultSentTitle.
  ///
  /// In en, this message translates to:
  /// **'Sent'**
  String get resultSentTitle;

  /// No description provided for @resultSentBody.
  ///
  /// In en, this message translates to:
  /// **'It\'s on its way to phones. Delivery can take a few minutes.'**
  String get resultSentBody;

  /// No description provided for @resultDryRunTitle.
  ///
  /// In en, this message translates to:
  /// **'Checked (test mode)'**
  String get resultDryRunTitle;

  /// No description provided for @resultDryRunBody.
  ///
  /// In en, this message translates to:
  /// **'Firebase accepted it, but test mode is on, so no phone received it. It\'s in History.'**
  String get resultDryRunBody;

  /// No description provided for @resultScheduledTitle.
  ///
  /// In en, this message translates to:
  /// **'Scheduled'**
  String get resultScheduledTitle;

  /// No description provided for @resultScheduledBody.
  ///
  /// In en, this message translates to:
  /// **'It goes out on {time}. Until then you can cancel it from Scheduled.'**
  String resultScheduledBody(String time);

  /// No description provided for @resultFailedTitle.
  ///
  /// In en, this message translates to:
  /// **'Not sent'**
  String get resultFailedTitle;

  /// No description provided for @writeAnother.
  ///
  /// In en, this message translates to:
  /// **'Write another'**
  String get writeAnother;

  /// No description provided for @backToEditing.
  ///
  /// In en, this message translates to:
  /// **'Back to editing'**
  String get backToEditing;

  /// No description provided for @statusScheduled.
  ///
  /// In en, this message translates to:
  /// **'Scheduled'**
  String get statusScheduled;

  /// No description provided for @statusSending.
  ///
  /// In en, this message translates to:
  /// **'Sending'**
  String get statusSending;

  /// No description provided for @statusSent.
  ///
  /// In en, this message translates to:
  /// **'Sent'**
  String get statusSent;

  /// No description provided for @statusFailed.
  ///
  /// In en, this message translates to:
  /// **'Failed'**
  String get statusFailed;

  /// No description provided for @statusCancelled.
  ///
  /// In en, this message translates to:
  /// **'Cancelled'**
  String get statusCancelled;

  /// No description provided for @testModeShort.
  ///
  /// In en, this message translates to:
  /// **'Test mode'**
  String get testModeShort;

  /// No description provided for @sendsAt.
  ///
  /// In en, this message translates to:
  /// **'Sends {time}'**
  String sendsAt(String time);

  /// No description provided for @byPerson.
  ///
  /// In en, this message translates to:
  /// **'by {name}'**
  String byPerson(String name);

  /// No description provided for @errorDuplicateCampaign.
  ///
  /// In en, this message translates to:
  /// **'This notification was already recorded. Check History.'**
  String get errorDuplicateCampaign;

  /// No description provided for @errorRateLimited.
  ///
  /// In en, this message translates to:
  /// **'You\'ve sent 20 notifications in the last hour. Wait a little and try again.'**
  String get errorRateLimited;

  /// No description provided for @errorPushNotConfigured.
  ///
  /// In en, this message translates to:
  /// **'Sending isn\'t set up on the server yet.'**
  String get errorPushNotConfigured;

  /// No description provided for @errorPayloadTooLarge.
  ///
  /// In en, this message translates to:
  /// **'The notification is too big. Shorten the title or message.'**
  String get errorPayloadTooLarge;

  /// No description provided for @errorTokenNotRegistered.
  ///
  /// In en, this message translates to:
  /// **'That device token isn\'t registered any more. Get a fresh one from the app.'**
  String get errorTokenNotRegistered;

  /// No description provided for @errorPushFailed.
  ///
  /// In en, this message translates to:
  /// **'Firebase didn\'t accept the notification. Try again in a minute.'**
  String get errorPushFailed;

  /// No description provided for @errorNotScheduled.
  ///
  /// In en, this message translates to:
  /// **'It\'s no longer scheduled: it was already sent or cancelled.'**
  String get errorNotScheduled;

  /// No description provided for @errorCannotRemoveSelf.
  ///
  /// In en, this message translates to:
  /// **'You can\'t remove yourself.'**
  String get errorCannotRemoveSelf;

  /// No description provided for @errorCannotChangeSelf.
  ///
  /// In en, this message translates to:
  /// **'You can\'t change your own role. Ask another admin.'**
  String get errorCannotChangeSelf;

  /// No description provided for @errorInterrupted.
  ///
  /// In en, this message translates to:
  /// **'Sending stopped before the result was saved, so it may or may not have gone out. Check Firebase\'s Messaging reports before sending it again.'**
  String get errorInterrupted;

  /// No description provided for @errorBootstrapAdmin.
  ///
  /// In en, this message translates to:
  /// **'This admin is set in the server settings and can\'t be changed here.'**
  String get errorBootstrapAdmin;

  /// No description provided for @errorNotFound.
  ///
  /// In en, this message translates to:
  /// **'It doesn\'t exist any more.'**
  String get errorNotFound;

  /// No description provided for @errorInvalidRequest.
  ///
  /// In en, this message translates to:
  /// **'Something in the form isn\'t valid. Check the fields and try again.'**
  String get errorInvalidRequest;

  /// No description provided for @historyIntro.
  ///
  /// In en, this message translates to:
  /// **'Every notification the team has sent or scheduled, newest first.'**
  String get historyIntro;

  /// No description provided for @historyEmpty.
  ///
  /// In en, this message translates to:
  /// **'No notifications yet.'**
  String get historyEmpty;

  /// No description provided for @scheduledIntro.
  ///
  /// In en, this message translates to:
  /// **'Notifications waiting to go out, soonest first.'**
  String get scheduledIntro;

  /// No description provided for @scheduledEmpty.
  ///
  /// In en, this message translates to:
  /// **'Nothing scheduled.'**
  String get scheduledEmpty;

  /// No description provided for @cancelCampaign.
  ///
  /// In en, this message translates to:
  /// **'Cancel sending'**
  String get cancelCampaign;

  /// No description provided for @cancelCampaignTitle.
  ///
  /// In en, this message translates to:
  /// **'Cancel this notification?'**
  String get cancelCampaignTitle;

  /// No description provided for @cancelCampaignBody.
  ///
  /// In en, this message translates to:
  /// **'“{title}” won\'t go out on {time}. You can\'t undo this, but you can duplicate it later.'**
  String cancelCampaignBody(String title, String time);

  /// No description provided for @keepScheduled.
  ///
  /// In en, this message translates to:
  /// **'Keep it'**
  String get keepScheduled;

  /// No description provided for @campaignCancelled.
  ///
  /// In en, this message translates to:
  /// **'Cancelled. It won\'t be sent.'**
  String get campaignCancelled;

  /// No description provided for @backToHistory.
  ///
  /// In en, this message translates to:
  /// **'History'**
  String get backToHistory;

  /// No description provided for @duplicate.
  ///
  /// In en, this message translates to:
  /// **'Duplicate'**
  String get duplicate;

  /// No description provided for @detailCreated.
  ///
  /// In en, this message translates to:
  /// **'Created'**
  String get detailCreated;

  /// No description provided for @detailCreatedBy.
  ///
  /// In en, this message translates to:
  /// **'Created by'**
  String get detailCreatedBy;

  /// No description provided for @detailScheduledFor.
  ///
  /// In en, this message translates to:
  /// **'Scheduled for'**
  String get detailScheduledFor;

  /// No description provided for @detailSentAt.
  ///
  /// In en, this message translates to:
  /// **'Sent'**
  String get detailSentAt;

  /// No description provided for @detailCancelledAt.
  ///
  /// In en, this message translates to:
  /// **'Cancelled'**
  String get detailCancelledAt;

  /// No description provided for @detailCancelledBy.
  ///
  /// In en, this message translates to:
  /// **'Cancelled by'**
  String get detailCancelledBy;

  /// No description provided for @detailMode.
  ///
  /// In en, this message translates to:
  /// **'Mode'**
  String get detailMode;

  /// No description provided for @detailMessageId.
  ///
  /// In en, this message translates to:
  /// **'Firebase message ID'**
  String get detailMessageId;

  /// Label to filter this send in Firebase console → Messaging → Reports. API sends are not listed under Campaigns there.
  ///
  /// In en, this message translates to:
  /// **'Firebase Reports label'**
  String get detailReportsLabel;

  /// No description provided for @modeLive.
  ///
  /// In en, this message translates to:
  /// **'Live: delivered to phones'**
  String get modeLive;

  /// No description provided for @modeDryRun.
  ///
  /// In en, this message translates to:
  /// **'Test mode: checked, not delivered'**
  String get modeDryRun;

  /// No description provided for @templatesIntro.
  ///
  /// In en, this message translates to:
  /// **'Saved notifications the team starts from.'**
  String get templatesIntro;

  /// No description provided for @templatesEmpty.
  ///
  /// In en, this message translates to:
  /// **'No templates yet. Save one from New notification.'**
  String get templatesEmpty;

  /// No description provided for @templateNoText.
  ///
  /// In en, this message translates to:
  /// **'No title yet'**
  String get templateNoText;

  /// No description provided for @useTemplate.
  ///
  /// In en, this message translates to:
  /// **'Use'**
  String get useTemplate;

  /// No description provided for @updatedBy.
  ///
  /// In en, this message translates to:
  /// **'{name}, {time}'**
  String updatedBy(String name, String time);

  /// No description provided for @deleteTemplateTitle.
  ///
  /// In en, this message translates to:
  /// **'Delete this template?'**
  String get deleteTemplateTitle;

  /// No description provided for @deleteTemplateBody.
  ///
  /// In en, this message translates to:
  /// **'“{name}” will be deleted for the whole team.'**
  String deleteTemplateBody(String name);

  /// No description provided for @templateDeleted.
  ///
  /// In en, this message translates to:
  /// **'Template deleted.'**
  String get templateDeleted;

  /// No description provided for @teamIntro.
  ///
  /// In en, this message translates to:
  /// **'Who can sign in to Kitch Notify. Only admins see this page.'**
  String get teamIntro;

  /// No description provided for @addMemberTitle.
  ///
  /// In en, this message translates to:
  /// **'Add someone'**
  String get addMemberTitle;

  /// No description provided for @addMemberHelp.
  ///
  /// In en, this message translates to:
  /// **'They sign in with this Google account. Senders send notifications; admins also manage this list.'**
  String get addMemberHelp;

  /// No description provided for @memberEmail.
  ///
  /// In en, this message translates to:
  /// **'Google account email'**
  String get memberEmail;

  /// No description provided for @memberEmailInvalid.
  ///
  /// In en, this message translates to:
  /// **'Enter an email address.'**
  String get memberEmailInvalid;

  /// No description provided for @memberNameOptional.
  ///
  /// In en, this message translates to:
  /// **'Name (optional)'**
  String get memberNameOptional;

  /// No description provided for @addMember.
  ///
  /// In en, this message translates to:
  /// **'Add'**
  String get addMember;

  /// No description provided for @memberSaved.
  ///
  /// In en, this message translates to:
  /// **'Saved. They can sign in now.'**
  String get memberSaved;

  /// No description provided for @memberRoleChanged.
  ///
  /// In en, this message translates to:
  /// **'Role changed.'**
  String get memberRoleChanged;

  /// No description provided for @memberRemoved.
  ///
  /// In en, this message translates to:
  /// **'Removed from the team.'**
  String get memberRemoved;

  /// No description provided for @memberYou.
  ///
  /// In en, this message translates to:
  /// **'{name} (you)'**
  String memberYou(String name);

  /// No description provided for @memberBootstrap.
  ///
  /// In en, this message translates to:
  /// **'Admin from the server settings; can\'t be changed here.'**
  String get memberBootstrap;

  /// No description provided for @removeMemberTitle.
  ///
  /// In en, this message translates to:
  /// **'Remove from the team?'**
  String get removeMemberTitle;

  /// No description provided for @removeMemberBody.
  ///
  /// In en, this message translates to:
  /// **'{email} won\'t be able to sign in any more.'**
  String removeMemberBody(String email);

  /// No description provided for @statSentThisWeek.
  ///
  /// In en, this message translates to:
  /// **'Sent in the last 7 days'**
  String get statSentThisWeek;

  /// No description provided for @statScheduled.
  ///
  /// In en, this message translates to:
  /// **'Scheduled'**
  String get statScheduled;

  /// No description provided for @statNext.
  ///
  /// In en, this message translates to:
  /// **'Next to go out'**
  String get statNext;

  /// No description provided for @statNothingScheduled.
  ///
  /// In en, this message translates to:
  /// **'Nothing scheduled'**
  String get statNothingScheduled;

  /// No description provided for @overviewRecentTitle.
  ///
  /// In en, this message translates to:
  /// **'Latest notifications'**
  String get overviewRecentTitle;

  /// No description provided for @overviewTemplatesTitle.
  ///
  /// In en, this message translates to:
  /// **'Templates'**
  String get overviewTemplatesTitle;

  /// No description provided for @overviewTemplatesBody.
  ///
  /// In en, this message translates to:
  /// **'Start from a saved notification instead of a blank one.'**
  String get overviewTemplatesBody;
}

class _AppLocalizationsDelegate
    extends LocalizationsDelegate<AppLocalizations> {
  const _AppLocalizationsDelegate();

  @override
  Future<AppLocalizations> load(Locale locale) {
    return SynchronousFuture<AppLocalizations>(lookupAppLocalizations(locale));
  }

  @override
  bool isSupported(Locale locale) =>
      <String>['ar', 'en'].contains(locale.languageCode);

  @override
  bool shouldReload(_AppLocalizationsDelegate old) => false;
}

AppLocalizations lookupAppLocalizations(Locale locale) {
  // Lookup logic when only language code is specified.
  switch (locale.languageCode) {
    case 'ar':
      return AppLocalizationsAr();
    case 'en':
      return AppLocalizationsEn();
  }

  throw FlutterError(
    'AppLocalizations.delegate failed to load unsupported locale "$locale". This is likely '
    'an issue with the localizations generation tool. Please file an issue '
    'on GitHub with a reproducible sample app and the gen-l10n configuration '
    'that was used.',
  );
}
