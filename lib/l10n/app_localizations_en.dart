// ignore: unused_import
import 'package:intl/intl.dart' as intl;

import 'app_localizations.dart';

// ignore_for_file: type=lint

/// The translations for English (`en`).
class AppLocalizationsEn extends AppLocalizations {
  AppLocalizationsEn([String locale = 'en']) : super(locale);

  @override
  String get appTitle => 'Kitch Notify';

  @override
  String get brandName => 'Kitch';

  @override
  String get brandTagline => 'Push notification console';

  @override
  String get panelSubtitle => 'Marketing';

  @override
  String get navOverviewSection => 'Overview';

  @override
  String get navNotificationsSection => 'Notifications';

  @override
  String get navSystemSection => 'System';

  @override
  String get navOverview => 'Overview';

  @override
  String get navCompose => 'New notification';

  @override
  String get navScheduled => 'Scheduled';

  @override
  String get navHistory => 'History';

  @override
  String get navTemplates => 'Templates';

  @override
  String get navTeam => 'Team';

  @override
  String get menuTooltip => 'Toggle menu';

  @override
  String get languageEnglish => 'English';

  @override
  String get languageArabic => 'Arabic';

  @override
  String get logout => 'Sign out';

  @override
  String get roleAdmin => 'Admin';

  @override
  String get roleSender => 'Sender';

  @override
  String get welcomeBack => 'Welcome to Kitch Notify';

  @override
  String get signInSubtitle =>
      'Send push notifications to Kitch app users in a few clicks.';

  @override
  String get loginTitle => 'Sign in';

  @override
  String get loginSubtitle =>
      'Use your work Google account. Only members of the team list can sign in.';

  @override
  String get signInWithGoogle => 'Continue with Google';

  @override
  String get checkingAccess => 'Checking your access…';

  @override
  String get noAccessTitle => 'No access yet';

  @override
  String noAccessMessage(String email) {
    return '$email isn\'t on the Kitch Notify team list. Ask an admin to add you, then try again.';
  }

  @override
  String get accessCheckFailedTitle => 'Couldn\'t check your access';

  @override
  String get retry => 'Try again';

  @override
  String get useAnotherAccount => 'Use another account';

  @override
  String get errorNetwork =>
      'Can\'t reach the server. Check your connection and try again.';

  @override
  String get errorUnauthorized =>
      'Your session has expired. Please sign in again.';

  @override
  String get errorForbidden => 'You don\'t have permission to do that.';

  @override
  String get errorServer =>
      'Something went wrong on our side. Please try again in a moment.';

  @override
  String get errorUnknown => 'Something went wrong. Please try again.';

  @override
  String get errorPopupBlocked =>
      'Your browser blocked the sign-in window. Allow pop-ups for this site and try again.';

  @override
  String overviewGreeting(String name) {
    return 'Hello, $name';
  }

  @override
  String get overviewIntro =>
      'Compose, schedule and track push notifications for the Kitch app.';

  @override
  String get overviewComposeTitle => 'Send a notification';

  @override
  String get overviewComposeBody =>
      'Write the message, choose what it opens and who receives it.';

  @override
  String get overviewScheduledTitle => 'Scheduled';

  @override
  String get overviewScheduledBody =>
      'See notifications waiting to go out, and cancel them if plans change.';

  @override
  String get overviewHistoryTitle => 'History';

  @override
  String get overviewHistoryBody =>
      'Every notification the team has sent, with who sent it and when.';

  @override
  String get comingSoonTitle => 'Coming soon';

  @override
  String get comingSoonMessage =>
      'This screen is being built and will be available in an upcoming release.';

  @override
  String get notFoundTitle => 'Page not found';

  @override
  String get notFoundMessage =>
      'The page you opened doesn\'t exist or has moved.';

  @override
  String get backToOverview => 'Back to overview';

  @override
  String get startupFailedTitle => 'Kitch Notify couldn\'t start';

  @override
  String get startupFailedMessage =>
      'Something stopped it from loading, such as a browser extension or a network filter. Reload the page; if it keeps happening, tell the team.';

  @override
  String get setupNeededTitle => 'Setup needed';

  @override
  String setupNeededMessage(String env) {
    return 'Firebase isn\'t configured for this build. Fill in config/$env.json and rebuild.';
  }

  @override
  String environmentBadge(String env) {
    return '$env environment';
  }

  @override
  String get composeIntro =>
      'Where it opens, what it says, who gets it and when.';

  @override
  String get tapTargetTitle => 'When tapped, open';

  @override
  String get tapTargetSubtitle =>
      'The screen people land on when they tap the notification.';

  @override
  String get destinationHome => 'Home';

  @override
  String get destinationRecipe => 'Recipe';

  @override
  String get destinationCategory => 'Category';

  @override
  String get destinationChef => 'Chef';

  @override
  String get destinationBrand => 'Brand';

  @override
  String get destinationFavourites => 'Favourites';

  @override
  String get destinationHomeHelp => 'Opens the app\'s home screen.';

  @override
  String get destinationFavouritesHelp => 'Opens the user\'s saved recipes.';

  @override
  String get specificRecipe => 'A specific recipe';

  @override
  String get specificCategory => 'A specific category';

  @override
  String get specificChef => 'A specific chef';

  @override
  String get specificBrand => 'A specific brand';

  @override
  String get allRecipes => 'All recipes';

  @override
  String get allCategories => 'All categories';

  @override
  String get allChefs => 'All chefs';

  @override
  String get allBrands => 'All brands';

  @override
  String get allRecipesHelp => 'Opens the list of all recipes.';

  @override
  String get allCategoriesHelp => 'Opens the list of all categories.';

  @override
  String get allChefsHelp => 'Opens the list of all chefs.';

  @override
  String get allBrandsHelp => 'Opens the list of all brands.';

  @override
  String get searchRecipes => 'Search recipes';

  @override
  String get searchCategories => 'Search categories';

  @override
  String get searchChefs => 'Search chefs';

  @override
  String get searchBrands => 'Search brands';

  @override
  String get searchLanguage => 'Search language';

  @override
  String get searchTypeMore => 'Type at least 2 letters of the recipe name.';

  @override
  String get searchNoResults =>
      'No matches. Try another word, or search in the other language.';

  @override
  String get searchPopular => 'Suggestions';

  @override
  String get kitchLoginMissing =>
      'This list comes from the Kitch app\'s API, and its login isn\'t set up yet. An admin needs to add it to the server.';

  @override
  String get kitchLoginRejected =>
      'gokitch.com refused the Kitch API login. An admin needs to check it on the server.';

  @override
  String get contentUnavailable =>
      'Couldn\'t reach gokitch.com. Try again in a moment.';

  @override
  String get contentNotFound =>
      'That item no longer exists on gokitch.com. Pick another one.';

  @override
  String get findingTranslation => 'Finding the version in the other language…';

  @override
  String get translationLookupFailed =>
      'Couldn\'t look up the other language automatically.';

  @override
  String get missingArabic =>
      'No Arabic version found. People using the app in Arabic will get the English one.';

  @override
  String get missingEnglish =>
      'No English version found. People using the app in English will get the Arabic one.';

  @override
  String get findInArabic => 'Find it in Arabic';

  @override
  String get findInEnglish => 'Find it in English';

  @override
  String get changeSelection => 'Change';

  @override
  String contentId(String id) {
    return 'ID $id';
  }

  @override
  String get taxonomyOccasion => 'Occasion';

  @override
  String get taxonomyCourse => 'Course';

  @override
  String get taxonomyCuisine => 'Cuisine';

  @override
  String get taxonomyDietary => 'Diet';

  @override
  String get taxonomyCookingMethod => 'Cooking method';

  @override
  String get payloadTitle => 'What the app receives';

  @override
  String get payloadSubtitle =>
      'The notification\'s custom data. To test it, paste these keys and values into the Firebase console.';

  @override
  String get payloadEmpty =>
      'No custom data, so the app opens its home screen.';

  @override
  String get payloadPickFirst => 'Pick an item to see its data.';

  @override
  String get copyData => 'Copy';

  @override
  String get dataCopied => 'Copied to the clipboard';

  @override
  String get audienceAll => 'Everyone';

  @override
  String get audienceAndroid => 'Android';

  @override
  String get audienceIos => 'iPhone';

  @override
  String get audienceTitle => 'Audience and timing';

  @override
  String get audienceSubtitle => 'Who gets it, and when.';

  @override
  String get audienceAllHelp =>
      'Everyone with the Kitch app, on Android and iPhone.';

  @override
  String get audienceAndroidHelp =>
      'Android phones only. The image shows here.';

  @override
  String get audienceIosHelp =>
      'iPhones only. iPhone notifications don\'t show the image.';

  @override
  String get timingTitle => 'When';

  @override
  String get timingNow => 'Now';

  @override
  String get timingSchedule => 'Later';

  @override
  String yourTimeZone(String offset) {
    return 'Your time ($offset)';
  }

  @override
  String get sendAtMissing => 'Pick a date and time.';

  @override
  String get sendAtTooSoon => 'Pick a time at least 5 minutes from now.';

  @override
  String get sendAtTooFar => 'Pick a time within the next 60 days.';

  @override
  String get messageTitle => 'Title and message';

  @override
  String get messageSubtitle => 'What people see on their phone.';

  @override
  String get fieldTitle => 'Title';

  @override
  String get fieldTitleHint => 'e.g. New recipes this week';

  @override
  String get fieldBody => 'Message';

  @override
  String get fieldBodyHint => 'What do you want to tell people?';

  @override
  String get fieldImage => 'Image link (optional)';

  @override
  String get fieldImageHelp =>
      'An https link to a JPG or PNG. Shows on Android only.';

  @override
  String get fieldRequired => 'Required';

  @override
  String get fieldTooLong => 'Too long';

  @override
  String get titleLongWarning => 'Long titles get cut off on most phones.';

  @override
  String get bodyLongWarning => 'Long messages get cut off on the lock screen.';

  @override
  String get imageNotHttps => 'Use a link that starts with https://';

  @override
  String get imageTooLong => 'This link is too long.';

  @override
  String get previewTitle => 'Preview';

  @override
  String get previewTitlePlaceholder => 'Your title';

  @override
  String get previewBodyPlaceholder => 'Your message shows here.';

  @override
  String get previewNow => 'now';

  @override
  String get previewNoImageOnIos => 'iPhones don\'t show the image.';

  @override
  String get previewImageFailed => 'Couldn\'t load this image';

  @override
  String get platformAndroid => 'Android';

  @override
  String get platformIos => 'iPhone';

  @override
  String get testModeBanner =>
      'Test mode: Firebase checks each notification but doesn\'t deliver it, so nothing reaches phones. Real sending is switched on in the server settings.';

  @override
  String get pushNotReadyBanner =>
      'Sending isn\'t set up on the server yet, so notifications can\'t be sent or scheduled. You can still write them and save templates.';

  @override
  String get composeLoadFailed =>
      'Couldn\'t load that notification or template. You can start from a blank form.';

  @override
  String get problemsIntro => 'Before sending:';

  @override
  String get problemTarget => 'Choose what the notification opens.';

  @override
  String get problemTitle => 'Add a title.';

  @override
  String get problemBody => 'Write a message.';

  @override
  String get problemImage => 'Fix the image link, or clear it.';

  @override
  String get problemSendAt =>
      'Pick a send time at least 5 minutes ahead and within 60 days.';

  @override
  String get sendNow => 'Send now';

  @override
  String get schedule => 'Schedule';

  @override
  String get sendTest => 'Send test';

  @override
  String get saveAsTemplate => 'Save as template';

  @override
  String get saveTemplate => 'Save template';

  @override
  String get cancel => 'Cancel';

  @override
  String get save => 'Save';

  @override
  String get delete => 'Delete';

  @override
  String get remove => 'Remove';

  @override
  String removeNamed(String name) {
    return 'Remove $name';
  }

  @override
  String deleteNamed(String name) {
    return 'Delete $name';
  }

  @override
  String get memberRole => 'Role';

  @override
  String memberRoleOf(String name) {
    return 'Role for $name';
  }

  @override
  String get refresh => 'Refresh';

  @override
  String get loadMore => 'Load more';

  @override
  String get seeAll => 'See all';

  @override
  String get seeDetails => 'See details';

  @override
  String get confirmSendTitle => 'Send this notification now?';

  @override
  String get confirmScheduleTitle => 'Schedule this notification?';

  @override
  String get confirmLiveWarning =>
      'This goes to real people\'s phones and can\'t be taken back once sent.';

  @override
  String get confirmDryRunNote =>
      'Test mode: Firebase checks this notification but doesn\'t deliver it. No phone will show it.';

  @override
  String get summaryAudience => 'Audience';

  @override
  String get summaryOpens => 'Opens';

  @override
  String get summaryWhen => 'When';

  @override
  String get testSendTitle => 'Send a test';

  @override
  String get testToDebugBuilds => 'Debug builds of the Kitch app';

  @override
  String get testToDebugBuildsHelp =>
      'Every phone running a debug build gets it (the kitch-testing topic).';

  @override
  String get testToDevice => 'One device';

  @override
  String get testToDeviceHelp => 'Paste the phone\'s FCM token.';

  @override
  String get deviceTokenLabel => 'Device FCM token';

  @override
  String get deviceTokenInvalid => 'That doesn\'t look like an FCM token.';

  @override
  String get testSentTopic => 'Test sent to debug builds.';

  @override
  String get testSentDevice => 'Test sent to the device.';

  @override
  String get testSentDryRun =>
      'Firebase accepted the test, but test mode is on, so no phone received it.';

  @override
  String get saveTemplateTitle => 'Save as template';

  @override
  String get templateNameLabel => 'Template name';

  @override
  String get templateNameHint => 'e.g. Weekly recipes';

  @override
  String templateOverwrite(String name) {
    return 'Replace “$name”';
  }

  @override
  String templateSaved(String name) {
    return 'Saved template “$name”.';
  }

  @override
  String get resultSentTitle => 'Sent';

  @override
  String get resultSentBody =>
      'It\'s on its way to phones. Delivery can take a few minutes.';

  @override
  String get resultDryRunTitle => 'Checked (test mode)';

  @override
  String get resultDryRunBody =>
      'Firebase accepted it, but test mode is on, so no phone received it. It\'s in History.';

  @override
  String get resultScheduledTitle => 'Scheduled';

  @override
  String resultScheduledBody(String time) {
    return 'It goes out on $time. Until then you can cancel it from Scheduled.';
  }

  @override
  String get resultFailedTitle => 'Not sent';

  @override
  String get writeAnother => 'Write another';

  @override
  String get backToEditing => 'Back to editing';

  @override
  String get statusScheduled => 'Scheduled';

  @override
  String get statusSending => 'Sending';

  @override
  String get statusSent => 'Sent';

  @override
  String get statusFailed => 'Failed';

  @override
  String get statusCancelled => 'Cancelled';

  @override
  String get testModeShort => 'Test mode';

  @override
  String sendsAt(String time) {
    return 'Sends $time';
  }

  @override
  String byPerson(String name) {
    return 'by $name';
  }

  @override
  String get errorDuplicateCampaign =>
      'This notification was already recorded. Check History.';

  @override
  String get errorRateLimited =>
      'You\'ve sent 20 notifications in the last hour. Wait a little and try again.';

  @override
  String get errorPushNotConfigured =>
      'Sending isn\'t set up on the server yet.';

  @override
  String get errorPayloadTooLarge =>
      'The notification is too big. Shorten the title or message.';

  @override
  String get errorTokenNotRegistered =>
      'That device token isn\'t registered any more. Get a fresh one from the app.';

  @override
  String get errorPushFailed =>
      'Firebase didn\'t accept the notification. Try again in a minute.';

  @override
  String get errorNotScheduled =>
      'It\'s no longer scheduled: it was already sent or cancelled.';

  @override
  String get errorCannotRemoveSelf => 'You can\'t remove yourself.';

  @override
  String get errorCannotChangeSelf =>
      'You can\'t change your own role. Ask another admin.';

  @override
  String get errorInterrupted =>
      'Sending stopped before the result was saved, so it may or may not have gone out. Check Firebase\'s Messaging reports before sending it again.';

  @override
  String get errorBootstrapAdmin =>
      'This admin is set in the server settings and can\'t be changed here.';

  @override
  String get errorNotFound => 'It doesn\'t exist any more.';

  @override
  String get errorInvalidRequest =>
      'Something in the form isn\'t valid. Check the fields and try again.';

  @override
  String get historyIntro =>
      'Every notification the team has sent or scheduled, newest first.';

  @override
  String get historyEmpty => 'No notifications yet.';

  @override
  String get scheduledIntro =>
      'Notifications waiting to go out, soonest first.';

  @override
  String get scheduledEmpty => 'Nothing scheduled.';

  @override
  String get cancelCampaign => 'Cancel sending';

  @override
  String get cancelCampaignTitle => 'Cancel this notification?';

  @override
  String cancelCampaignBody(String title, String time) {
    return '“$title” won\'t go out on $time. You can\'t undo this, but you can duplicate it later.';
  }

  @override
  String get keepScheduled => 'Keep it';

  @override
  String get campaignCancelled => 'Cancelled. It won\'t be sent.';

  @override
  String get backToHistory => 'History';

  @override
  String get duplicate => 'Duplicate';

  @override
  String get detailCreated => 'Created';

  @override
  String get detailCreatedBy => 'Created by';

  @override
  String get detailScheduledFor => 'Scheduled for';

  @override
  String get detailSentAt => 'Sent';

  @override
  String get detailCancelledAt => 'Cancelled';

  @override
  String get detailCancelledBy => 'Cancelled by';

  @override
  String get detailMode => 'Mode';

  @override
  String get detailMessageId => 'Firebase message ID';

  @override
  String get detailReportsLabel => 'Firebase Reports label';

  @override
  String get modeLive => 'Live: delivered to phones';

  @override
  String get modeDryRun => 'Test mode: checked, not delivered';

  @override
  String get templatesIntro => 'Saved notifications the team starts from.';

  @override
  String get templatesEmpty =>
      'No templates yet. Save one from New notification.';

  @override
  String get templateNoText => 'No title yet';

  @override
  String get useTemplate => 'Use';

  @override
  String updatedBy(String name, String time) {
    return '$name, $time';
  }

  @override
  String get deleteTemplateTitle => 'Delete this template?';

  @override
  String deleteTemplateBody(String name) {
    return '“$name” will be deleted for the whole team.';
  }

  @override
  String get templateDeleted => 'Template deleted.';

  @override
  String get teamIntro =>
      'Who can sign in to Kitch Notify. Only admins see this page.';

  @override
  String get addMemberTitle => 'Add someone';

  @override
  String get addMemberHelp =>
      'They sign in with this Google account. Senders send notifications; admins also manage this list.';

  @override
  String get memberEmail => 'Google account email';

  @override
  String get memberEmailInvalid => 'Enter an email address.';

  @override
  String get memberNameOptional => 'Name (optional)';

  @override
  String get addMember => 'Add';

  @override
  String get memberSaved => 'Saved. They can sign in now.';

  @override
  String get memberRoleChanged => 'Role changed.';

  @override
  String get memberRemoved => 'Removed from the team.';

  @override
  String memberYou(String name) {
    return '$name (you)';
  }

  @override
  String get memberBootstrap =>
      'Admin from the server settings; can\'t be changed here.';

  @override
  String get removeMemberTitle => 'Remove from the team?';

  @override
  String removeMemberBody(String email) {
    return '$email won\'t be able to sign in any more.';
  }

  @override
  String get statSentThisWeek => 'Sent in the last 7 days';

  @override
  String get statScheduled => 'Scheduled';

  @override
  String get statNext => 'Next to go out';

  @override
  String get statNothingScheduled => 'Nothing scheduled';

  @override
  String get overviewRecentTitle => 'Latest notifications';

  @override
  String get overviewTemplatesTitle => 'Templates';

  @override
  String get overviewTemplatesBody =>
      'Start from a saved notification instead of a blank one.';
}
