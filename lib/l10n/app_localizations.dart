import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:intl/intl.dart' as intl;

import 'app_localizations_en.dart';
import 'app_localizations_ja.dart';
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
    Locale('en'),
    Locale('ja'),
    Locale('zh'),
    Locale.fromSubtags(languageCode: 'zh', scriptCode: 'Hans'),
    Locale.fromSubtags(languageCode: 'zh', scriptCode: 'Hant'),
  ];

  /// No description provided for @appTitle.
  ///
  /// In en, this message translates to:
  /// **'CamMenu'**
  String get appTitle;

  /// No description provided for @myOrders.
  ///
  /// In en, this message translates to:
  /// **'My Orders'**
  String get myOrders;

  /// No description provided for @selectedPhotos.
  ///
  /// In en, this message translates to:
  /// **'Selected Photos'**
  String get selectedPhotos;

  /// No description provided for @clearAll.
  ///
  /// In en, this message translates to:
  /// **'Clear All'**
  String get clearAll;

  /// No description provided for @processPhotos.
  ///
  /// In en, this message translates to:
  /// **'Translate {count} Photos'**
  String processPhotos(Object count);

  /// No description provided for @newOrder.
  ///
  /// In en, this message translates to:
  /// **'New Order'**
  String get newOrder;

  /// No description provided for @noOrdersYet.
  ///
  /// In en, this message translates to:
  /// **'No orders yet'**
  String get noOrdersYet;

  /// No description provided for @tapToAddPhotos.
  ///
  /// In en, this message translates to:
  /// **'Tap + to add photos'**
  String get tapToAddPhotos;

  /// No description provided for @settings.
  ///
  /// In en, this message translates to:
  /// **'Settings'**
  String get settings;

  /// No description provided for @passExpiredTitle.
  ///
  /// In en, this message translates to:
  /// **'Pass Expired'**
  String get passExpiredTitle;

  /// No description provided for @passExpiredMessage.
  ///
  /// In en, this message translates to:
  /// **'Your pass has expired. Renew now to keep using premium features.'**
  String get passExpiredMessage;

  /// No description provided for @renew.
  ///
  /// In en, this message translates to:
  /// **'Renew'**
  String get renew;

  /// No description provided for @darkMode.
  ///
  /// In en, this message translates to:
  /// **'Dark Mode'**
  String get darkMode;

  /// No description provided for @clearHistory.
  ///
  /// In en, this message translates to:
  /// **'Clear History'**
  String get clearHistory;

  /// No description provided for @clear.
  ///
  /// In en, this message translates to:
  /// **'Clear'**
  String get clear;

  /// No description provided for @camera.
  ///
  /// In en, this message translates to:
  /// **'Camera'**
  String get camera;

  /// No description provided for @gallery.
  ///
  /// In en, this message translates to:
  /// **'Gallery (Multiple)'**
  String get gallery;

  /// No description provided for @addPhotos.
  ///
  /// In en, this message translates to:
  /// **'Add Photos'**
  String get addPhotos;

  /// No description provided for @processingFailed.
  ///
  /// In en, this message translates to:
  /// **'Processing Failed: {error}'**
  String processingFailed(Object error);

  /// No description provided for @dismiss.
  ///
  /// In en, this message translates to:
  /// **'Dismiss'**
  String get dismiss;

  /// No description provided for @analyzingMenu.
  ///
  /// In en, this message translates to:
  /// **'Analyzing Menu...'**
  String get analyzingMenu;

  /// No description provided for @analyzingDescription.
  ///
  /// In en, this message translates to:
  /// **'AI is extracting text & translating to your language'**
  String get analyzingDescription;

  /// No description provided for @orderingTitle.
  ///
  /// In en, this message translates to:
  /// **'Ordering'**
  String get orderingTitle;

  /// No description provided for @reviewOrder.
  ///
  /// In en, this message translates to:
  /// **'Review Order ({count})'**
  String reviewOrder(Object count);

  /// No description provided for @total.
  ///
  /// In en, this message translates to:
  /// **'Total'**
  String get total;

  /// No description provided for @reviewTitle.
  ///
  /// In en, this message translates to:
  /// **'Review Order'**
  String get reviewTitle;

  /// No description provided for @confirmShow.
  ///
  /// In en, this message translates to:
  /// **'Confirm & Show'**
  String get confirmShow;

  /// No description provided for @waiterCount.
  ///
  /// In en, this message translates to:
  /// **'Qty'**
  String get waiterCount;

  /// No description provided for @waiterOriginal.
  ///
  /// In en, this message translates to:
  /// **'Name'**
  String get waiterOriginal;

  /// No description provided for @waiterView.
  ///
  /// In en, this message translates to:
  /// **'WAITER VIEW'**
  String get waiterView;

  /// No description provided for @showStaff.
  ///
  /// In en, this message translates to:
  /// **'Show this screen to staff'**
  String get showStaff;

  /// No description provided for @doneClose.
  ///
  /// In en, this message translates to:
  /// **'Done / Close'**
  String get doneClose;

  /// No description provided for @language.
  ///
  /// In en, this message translates to:
  /// **'Language'**
  String get language;

  /// No description provided for @followSystem.
  ///
  /// In en, this message translates to:
  /// **'Follow System'**
  String get followSystem;

  /// No description provided for @targetCurrency.
  ///
  /// In en, this message translates to:
  /// **'Convert menu currency to'**
  String get targetCurrency;

  /// No description provided for @editItem.
  ///
  /// In en, this message translates to:
  /// **'Edit Item'**
  String get editItem;

  /// No description provided for @itemName.
  ///
  /// In en, this message translates to:
  /// **'Name (Translated)'**
  String get itemName;

  /// No description provided for @originalName.
  ///
  /// In en, this message translates to:
  /// **'Name (Original)'**
  String get originalName;

  /// No description provided for @price.
  ///
  /// In en, this message translates to:
  /// **'Price'**
  String get price;

  /// No description provided for @delete.
  ///
  /// In en, this message translates to:
  /// **'Delete'**
  String get delete;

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

  /// No description provided for @lightMode.
  ///
  /// In en, this message translates to:
  /// **'Light Mode'**
  String get lightMode;

  /// No description provided for @orderDetails.
  ///
  /// In en, this message translates to:
  /// **'Order Details'**
  String get orderDetails;

  /// No description provided for @backToHome.
  ///
  /// In en, this message translates to:
  /// **'Back to Home'**
  String get backToHome;

  /// No description provided for @errorComplexMenu.
  ///
  /// In en, this message translates to:
  /// **'Menu is complex. Try splitting into multiple photos.'**
  String get errorComplexMenu;

  /// No description provided for @paywallTitle.
  ///
  /// In en, this message translates to:
  /// **'Travel Pass'**
  String get paywallTitle;

  /// No description provided for @paywallSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Walk into any restaurant. Order what you actually want.'**
  String get paywallSubtitle;

  /// No description provided for @viewPrivileges.
  ///
  /// In en, this message translates to:
  /// **'View Privileges & Features'**
  String get viewPrivileges;

  /// No description provided for @restorePurchases.
  ///
  /// In en, this message translates to:
  /// **'Restore Purchases'**
  String get restorePurchases;

  /// No description provided for @autoRenewable.
  ///
  /// In en, this message translates to:
  /// **'Auto-renewable. Cancel anytime.'**
  String get autoRenewable;

  /// No description provided for @mostPopular.
  ///
  /// In en, this message translates to:
  /// **'MOST POPULAR'**
  String get mostPopular;

  /// No description provided for @bestValue.
  ///
  /// In en, this message translates to:
  /// **'BEST VALUE'**
  String get bestValue;

  /// No description provided for @boosterPack.
  ///
  /// In en, this message translates to:
  /// **'Booster Pack'**
  String get boosterPack;

  /// No description provided for @extraScans.
  ///
  /// In en, this message translates to:
  /// **'{count} Extra Scans'**
  String extraScans(Object count);

  /// No description provided for @dailyScans.
  ///
  /// In en, this message translates to:
  /// **'Daily Scans'**
  String get dailyScans;

  /// No description provided for @unlimited.
  ///
  /// In en, this message translates to:
  /// **'Unlimited'**
  String get unlimited;

  /// No description provided for @ads.
  ///
  /// In en, this message translates to:
  /// **'Ads'**
  String get ads;

  /// No description provided for @noAds.
  ///
  /// In en, this message translates to:
  /// **'No Ads'**
  String get noAds;

  /// No description provided for @speed.
  ///
  /// In en, this message translates to:
  /// **'Speed'**
  String get speed;

  /// No description provided for @standard.
  ///
  /// In en, this message translates to:
  /// **'Standard'**
  String get standard;

  /// No description provided for @priority.
  ///
  /// In en, this message translates to:
  /// **'Priority'**
  String get priority;

  /// No description provided for @features.
  ///
  /// In en, this message translates to:
  /// **'Features'**
  String get features;

  /// No description provided for @basic.
  ///
  /// In en, this message translates to:
  /// **'Basic'**
  String get basic;

  /// No description provided for @allUnlocked.
  ///
  /// In en, this message translates to:
  /// **'All Unlocked'**
  String get allUnlocked;

  /// No description provided for @free.
  ///
  /// In en, this message translates to:
  /// **'FREE'**
  String get free;

  /// No description provided for @pass.
  ///
  /// In en, this message translates to:
  /// **'PASS'**
  String get pass;

  /// No description provided for @welcomePro.
  ///
  /// In en, this message translates to:
  /// **'Welcome to Travel Pass! ✈️'**
  String get welcomePro;

  /// No description provided for @restoreSent.
  ///
  /// In en, this message translates to:
  /// **'Restore request sent.'**
  String get restoreSent;

  /// No description provided for @pointsExhaustedTitle.
  ///
  /// In en, this message translates to:
  /// **'Daily Limit Reached'**
  String get pointsExhaustedTitle;

  /// No description provided for @pointsExhaustedMessage.
  ///
  /// In en, this message translates to:
  /// **'You\'ve used your free scan for today. Upgrade to Travel Pass for unlimited scans!'**
  String get pointsExhaustedMessage;

  /// No description provided for @getImmediately.
  ///
  /// In en, this message translates to:
  /// **'Upgrade Now'**
  String get getImmediately;

  /// No description provided for @featureLocked.
  ///
  /// In en, this message translates to:
  /// **'Feature Locked'**
  String get featureLocked;

  /// No description provided for @unlockGlobalFeatures.
  ///
  /// In en, this message translates to:
  /// **'Upgrade to Travel Pass to unlock voice & currency features!'**
  String get unlockGlobalFeatures;

  /// No description provided for @unlock.
  ///
  /// In en, this message translates to:
  /// **'Unlock'**
  String get unlock;

  /// No description provided for @whyUpgrade.
  ///
  /// In en, this message translates to:
  /// **'Why Upgrade?'**
  String get whyUpgrade;

  /// No description provided for @currencyConverter.
  ///
  /// In en, this message translates to:
  /// **'Currency Converter'**
  String get currencyConverter;

  /// No description provided for @voicePronunciation.
  ///
  /// In en, this message translates to:
  /// **'Voice Pronunciation'**
  String get voicePronunciation;

  /// No description provided for @manageSubscription.
  ///
  /// In en, this message translates to:
  /// **'Manage Subscription'**
  String get manageSubscription;

  /// No description provided for @signInGoogle.
  ///
  /// In en, this message translates to:
  /// **'Sign In with Google'**
  String get signInGoogle;

  /// No description provided for @signInApple.
  ///
  /// In en, this message translates to:
  /// **'Sign In with Apple'**
  String get signInApple;

  /// No description provided for @signOut.
  ///
  /// In en, this message translates to:
  /// **'Sign Out'**
  String get signOut;

  /// No description provided for @processingComplete.
  ///
  /// In en, this message translates to:
  /// **'Processing Complete'**
  String get processingComplete;

  /// No description provided for @profile.
  ///
  /// In en, this message translates to:
  /// **'Profile'**
  String get profile;

  /// No description provided for @yourOrder.
  ///
  /// In en, this message translates to:
  /// **'Your Order'**
  String get yourOrder;

  /// No description provided for @undo.
  ///
  /// In en, this message translates to:
  /// **'Undo'**
  String get undo;

  /// No description provided for @itemDeleted.
  ///
  /// In en, this message translates to:
  /// **'Item deleted'**
  String get itemDeleted;

  /// No description provided for @deleteConfirm.
  ///
  /// In en, this message translates to:
  /// **'Delete this record?'**
  String get deleteConfirm;

  /// No description provided for @deleteIrreversible.
  ///
  /// In en, this message translates to:
  /// **'This action cannot be undone.'**
  String get deleteIrreversible;

  /// No description provided for @deleteRecord.
  ///
  /// In en, this message translates to:
  /// **'Delete Record'**
  String get deleteRecord;

  /// No description provided for @scanLimitFree.
  ///
  /// In en, this message translates to:
  /// **'1 Scan / Day'**
  String get scanLimitFree;

  /// No description provided for @scanLimitPro.
  ///
  /// In en, this message translates to:
  /// **'Unlimited'**
  String get scanLimitPro;

  /// No description provided for @adSupported.
  ///
  /// In en, this message translates to:
  /// **'Ad Supported'**
  String get adSupported;

  /// No description provided for @noAdsDetailed.
  ///
  /// In en, this message translates to:
  /// **'No Ads'**
  String get noAdsDetailed;

  /// No description provided for @menuSaveFeature.
  ///
  /// In en, this message translates to:
  /// **'Full Menu Save'**
  String get menuSaveFeature;

  /// No description provided for @currencyFeature.
  ///
  /// In en, this message translates to:
  /// **'Currency Converter'**
  String get currencyFeature;

  /// No description provided for @voiceFeature.
  ///
  /// In en, this message translates to:
  /// **'AI Pronunciation'**
  String get voiceFeature;

  /// No description provided for @lockedStatus.
  ///
  /// In en, this message translates to:
  /// **'Locked'**
  String get lockedStatus;

  /// No description provided for @unlockedStatus.
  ///
  /// In en, this message translates to:
  /// **'Unlocked'**
  String get unlockedStatus;

  /// No description provided for @welcomeTitle.
  ///
  /// In en, this message translates to:
  /// **'Welcome to CamMenu'**
  String get welcomeTitle;

  /// No description provided for @welcomeSlogan.
  ///
  /// In en, this message translates to:
  /// **'Translate Menus Instantly with AI'**
  String get welcomeSlogan;

  /// No description provided for @termsDisclaimer.
  ///
  /// In en, this message translates to:
  /// **'By signing in, you agree to our Terms of Service & Privacy Policy.'**
  String get termsDisclaimer;

  /// No description provided for @tutorialScanTitle.
  ///
  /// In en, this message translates to:
  /// **'Snap & Translate'**
  String get tutorialScanTitle;

  /// No description provided for @tutorialScanDesc.
  ///
  /// In en, this message translates to:
  /// **'Point at any menu to identify dishes instantly.'**
  String get tutorialScanDesc;

  /// No description provided for @tutorialTranslateTitle.
  ///
  /// In en, this message translates to:
  /// **'Know What You Eat'**
  String get tutorialTranslateTitle;

  /// No description provided for @tutorialTranslateDesc.
  ///
  /// In en, this message translates to:
  /// **'Ingredients & allergens, translated for you.'**
  String get tutorialTranslateDesc;

  /// No description provided for @tutorialHistoryTitle.
  ///
  /// In en, this message translates to:
  /// **'Track & Remember'**
  String get tutorialHistoryTitle;

  /// No description provided for @tutorialHistoryDesc.
  ///
  /// In en, this message translates to:
  /// **'Auto-calculate totals & save your food journey.'**
  String get tutorialHistoryDesc;

  /// No description provided for @paywallTitleOnboarding.
  ///
  /// In en, this message translates to:
  /// **'Travel ready, before you go'**
  String get paywallTitleOnboarding;

  /// No description provided for @paywallSubtitleOnboarding.
  ///
  /// In en, this message translates to:
  /// **'7 days free · Cancel anytime'**
  String get paywallSubtitleOnboarding;

  /// No description provided for @startFreeTrial.
  ///
  /// In en, this message translates to:
  /// **'Start Free Trial'**
  String get startFreeTrial;

  /// No description provided for @freeTrialBadge.
  ///
  /// In en, this message translates to:
  /// **'7-Day Free Trial'**
  String get freeTrialBadge;

  /// No description provided for @cancelAnytime.
  ///
  /// In en, this message translates to:
  /// **'Then {price}/week. Cancel anytime.'**
  String cancelAnytime(Object price);

  /// No description provided for @skip.
  ///
  /// In en, this message translates to:
  /// **'Skip'**
  String get skip;

  /// No description provided for @getStarted.
  ///
  /// In en, this message translates to:
  /// **'Get Started'**
  String get getStarted;

  /// No description provided for @privacyPolicy.
  ///
  /// In en, this message translates to:
  /// **'Privacy Policy'**
  String get privacyPolicy;

  /// No description provided for @termsOfUse.
  ///
  /// In en, this message translates to:
  /// **'Terms of Use'**
  String get termsOfUse;

  /// No description provided for @deleteAccount.
  ///
  /// In en, this message translates to:
  /// **'Delete Account'**
  String get deleteAccount;

  /// No description provided for @deleteAccountConfirm.
  ///
  /// In en, this message translates to:
  /// **'Are you sure you want to delete your account? This action is permanent and cannot be undone.'**
  String get deleteAccountConfirm;

  /// No description provided for @deleteAccountSuccess.
  ///
  /// In en, this message translates to:
  /// **'Account deleted successfully.'**
  String get deleteAccountSuccess;

  /// No description provided for @signInPromptTitle.
  ///
  /// In en, this message translates to:
  /// **'Sign In to Sync'**
  String get signInPromptTitle;

  /// No description provided for @signInPromptDesc.
  ///
  /// In en, this message translates to:
  /// **'Save your scans and access them anywhere.'**
  String get signInPromptDesc;

  /// No description provided for @dailyPass.
  ///
  /// In en, this message translates to:
  /// **'Daily Pass'**
  String get dailyPass;

  /// No description provided for @weeklyPass.
  ///
  /// In en, this message translates to:
  /// **'Weekly Pass'**
  String get weeklyPass;

  /// No description provided for @monthlyPass.
  ///
  /// In en, this message translates to:
  /// **'Monthly Pass'**
  String get monthlyPass;

  /// No description provided for @annualPass.
  ///
  /// In en, this message translates to:
  /// **'Annual Pass'**
  String get annualPass;

  /// No description provided for @dailyPassDesc.
  ///
  /// In en, this message translates to:
  /// **'24 Hours Access'**
  String get dailyPassDesc;

  /// No description provided for @weeklyPassDesc.
  ///
  /// In en, this message translates to:
  /// **'7 Days Access'**
  String get weeklyPassDesc;

  /// No description provided for @monthlyPassDesc.
  ///
  /// In en, this message translates to:
  /// **'30 Days Access'**
  String get monthlyPassDesc;

  /// No description provided for @monthlyPassProDesc.
  ///
  /// In en, this message translates to:
  /// **'Pro access for 30 days'**
  String get monthlyPassProDesc;

  /// No description provided for @saveBig.
  ///
  /// In en, this message translates to:
  /// **'Save Big'**
  String get saveBig;

  /// No description provided for @popular.
  ///
  /// In en, this message translates to:
  /// **'Popular'**
  String get popular;

  /// No description provided for @autoRenew.
  ///
  /// In en, this message translates to:
  /// **'Auto-renew'**
  String get autoRenew;

  /// No description provided for @guestModeLabel.
  ///
  /// In en, this message translates to:
  /// **'Guest Mode (Local Data Only)'**
  String get guestModeLabel;

  /// No description provided for @guestNameDefault.
  ///
  /// In en, this message translates to:
  /// **'Visitor'**
  String get guestNameDefault;

  /// No description provided for @editGuestProfile.
  ///
  /// In en, this message translates to:
  /// **'Edit Guest Profile'**
  String get editGuestProfile;

  /// No description provided for @displayName.
  ///
  /// In en, this message translates to:
  /// **'Display Name'**
  String get displayName;

  /// No description provided for @enterNameHint.
  ///
  /// In en, this message translates to:
  /// **'Enter your name'**
  String get enterNameHint;

  /// No description provided for @avatarChangeTip.
  ///
  /// In en, this message translates to:
  /// **'Tap avatar to change'**
  String get avatarChangeTip;

  /// No description provided for @exitGuestMode.
  ///
  /// In en, this message translates to:
  /// **'Exit Guest Mode'**
  String get exitGuestMode;

  /// No description provided for @guestIdLabel.
  ///
  /// In en, this message translates to:
  /// **'ID: Guest Device'**
  String get guestIdLabel;

  /// No description provided for @confirmClearHistory.
  ///
  /// In en, this message translates to:
  /// **'Are you sure you want to clear history?'**
  String get confirmClearHistory;

  /// No description provided for @fullMenu.
  ///
  /// In en, this message translates to:
  /// **'Full Scanned Menu'**
  String get fullMenu;

  /// No description provided for @guestLoginLabel.
  ///
  /// In en, this message translates to:
  /// **'Guest Login (Visitor)'**
  String get guestLoginLabel;

  /// No description provided for @visitorModeTitle.
  ///
  /// In en, this message translates to:
  /// **'Visitor Mode Warning'**
  String get visitorModeTitle;

  /// No description provided for @visitorModeDesc.
  ///
  /// In en, this message translates to:
  /// **'Data will be stored locally on this device only.\n\n⚠️ Warning: If you delete the app, all data (favorites, history) will be lost and cannot be recovered.'**
  String get visitorModeDesc;

  /// No description provided for @continueAsGuest.
  ///
  /// In en, this message translates to:
  /// **'Continue as Guest'**
  String get continueAsGuest;

  /// No description provided for @lifetimeAccess.
  ///
  /// In en, this message translates to:
  /// **'Lifetime Access'**
  String get lifetimeAccess;

  /// No description provided for @lifetimeAccessDesc.
  ///
  /// In en, this message translates to:
  /// **'Pay once, use forever'**
  String get lifetimeAccessDesc;

  /// No description provided for @scanCredits10.
  ///
  /// In en, this message translates to:
  /// **'10 Scan Credits'**
  String get scanCredits10;

  /// No description provided for @scanCredits10Desc.
  ///
  /// In en, this message translates to:
  /// **'10 scans · Never expire'**
  String get scanCredits10Desc;

  /// No description provided for @scanCredits30.
  ///
  /// In en, this message translates to:
  /// **'30 Scan Credits'**
  String get scanCredits30;

  /// No description provided for @scanCredits30Desc.
  ///
  /// In en, this message translates to:
  /// **'30 scans · Never expire'**
  String get scanCredits30Desc;

  /// No description provided for @annualPassDesc.
  ///
  /// In en, this message translates to:
  /// **'365 days unlimited access'**
  String get annualPassDesc;

  /// No description provided for @subscriptionTab.
  ///
  /// In en, this message translates to:
  /// **'Subscription'**
  String get subscriptionTab;

  /// No description provided for @oneTimeTab.
  ///
  /// In en, this message translates to:
  /// **'One-Time'**
  String get oneTimeTab;

  /// No description provided for @weeklySubscriptionLabel.
  ///
  /// In en, this message translates to:
  /// **'Weekly · Cancel anytime'**
  String get weeklySubscriptionLabel;

  /// No description provided for @monthlySubscriptionLabel.
  ///
  /// In en, this message translates to:
  /// **'Monthly · Cancel anytime'**
  String get monthlySubscriptionLabel;

  /// No description provided for @annualSubscriptionLabel.
  ///
  /// In en, this message translates to:
  /// **'Yearly · Cancel anytime'**
  String get annualSubscriptionLabel;

  /// No description provided for @oneTimeForever.
  ///
  /// In en, this message translates to:
  /// **'One-time purchase · Never expires'**
  String get oneTimeForever;

  /// No description provided for @perWeekApprox.
  ///
  /// In en, this message translates to:
  /// **'~{price}/week'**
  String perWeekApprox(String price);

  /// No description provided for @retry.
  ///
  /// In en, this message translates to:
  /// **'Retry'**
  String get retry;

  /// No description provided for @loadFailedGeneric.
  ///
  /// In en, this message translates to:
  /// **'Couldn\'t load products'**
  String get loadFailedGeneric;

  /// No description provided for @loadFailedStoreUnavailable.
  ///
  /// In en, this message translates to:
  /// **'Can\'t connect to App Store'**
  String get loadFailedStoreUnavailable;

  /// No description provided for @loadFailedStoreUnavailableHint.
  ///
  /// In en, this message translates to:
  /// **'Make sure your device is signed in to Apple ID with internet access. Simulators need a StoreKit Configuration enabled in Xcode.'**
  String get loadFailedStoreUnavailableHint;

  /// No description provided for @loadFailedNotReady.
  ///
  /// In en, this message translates to:
  /// **'Products not yet available'**
  String get loadFailedNotReady;

  /// No description provided for @loadFailedNotReadyHint.
  ///
  /// In en, this message translates to:
  /// **'All products must be \"Ready to Submit\" in App Store Connect with the Paid Apps Agreement signed.'**
  String get loadFailedNotReadyHint;

  /// No description provided for @loadFailedPartial.
  ///
  /// In en, this message translates to:
  /// **'Some products unavailable'**
  String get loadFailedPartial;

  /// No description provided for @loadFailedPartialHint.
  ///
  /// In en, this message translates to:
  /// **'These product IDs weren\'t found in App Store Connect:'**
  String get loadFailedPartialHint;

  /// No description provided for @featureUnlimitedTitle.
  ///
  /// In en, this message translates to:
  /// **'Scan it all'**
  String get featureUnlimitedTitle;

  /// No description provided for @featureUnlimitedSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Whole menu in one go'**
  String get featureUnlimitedSubtitle;

  /// No description provided for @featureNoAdsTitle.
  ///
  /// In en, this message translates to:
  /// **'No interruptions'**
  String get featureNoAdsTitle;

  /// No description provided for @featureNoAdsSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Read in peace'**
  String get featureNoAdsSubtitle;

  /// No description provided for @featureCurrencyTitle.
  ///
  /// In en, this message translates to:
  /// **'See it in your money'**
  String get featureCurrencyTitle;

  /// No description provided for @featureCurrencySubtitle.
  ///
  /// In en, this message translates to:
  /// **'Live rates, instant'**
  String get featureCurrencySubtitle;

  /// No description provided for @featureVoiceTitle.
  ///
  /// In en, this message translates to:
  /// **'Hear it spoken'**
  String get featureVoiceTitle;

  /// No description provided for @featureVoiceSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Tap any dish name'**
  String get featureVoiceSubtitle;

  /// No description provided for @watchAdForScan.
  ///
  /// In en, this message translates to:
  /// **'Watch a video for 1 scan'**
  String get watchAdForScan;

  /// No description provided for @watchAdLoading.
  ///
  /// In en, this message translates to:
  /// **'Loading video…'**
  String get watchAdLoading;

  /// No description provided for @watchAdReward.
  ///
  /// In en, this message translates to:
  /// **'Great! 1 bonus scan added.'**
  String get watchAdReward;

  /// No description provided for @watchAdNotReady.
  ///
  /// In en, this message translates to:
  /// **'Ad not ready, try again in a moment.'**
  String get watchAdNotReady;

  /// No description provided for @trialActiveBadge.
  ///
  /// In en, this message translates to:
  /// **'Free trial · {days} days left'**
  String trialActiveBadge(int days);

  /// No description provided for @trialEndedHint.
  ///
  /// In en, this message translates to:
  /// **'Free trial ended. Upgrade for unlimited scans.'**
  String get trialEndedHint;

  /// No description provided for @guestQuotaTitle.
  ///
  /// In en, this message translates to:
  /// **'Out of scans for today'**
  String get guestQuotaTitle;

  /// No description provided for @guestQuotaMessage.
  ///
  /// In en, this message translates to:
  /// **'No sign-in required — pick a pack or sign in to unlock 7 days free.'**
  String get guestQuotaMessage;

  /// No description provided for @guestBuyNoSignIn.
  ///
  /// In en, this message translates to:
  /// **'Buy a pack (no sign-in)'**
  String get guestBuyNoSignIn;

  /// No description provided for @guestSignInForTrial.
  ///
  /// In en, this message translates to:
  /// **'Sign in for 7-day trial'**
  String get guestSignInForTrial;

  /// No description provided for @allergenHint.
  ///
  /// In en, this message translates to:
  /// **'Allergens:'**
  String get allergenHint;

  /// No description provided for @tip.
  ///
  /// In en, this message translates to:
  /// **'Tip'**
  String get tip;

  /// No description provided for @tipNone.
  ///
  /// In en, this message translates to:
  /// **'None'**
  String get tipNone;

  /// No description provided for @tipCustom.
  ///
  /// In en, this message translates to:
  /// **'Custom'**
  String get tipCustom;

  /// No description provided for @tipCustomDialogTitle.
  ///
  /// In en, this message translates to:
  /// **'Custom tip %'**
  String get tipCustomDialogTitle;

  /// No description provided for @tipAmount.
  ///
  /// In en, this message translates to:
  /// **'Tip ({percent}%)'**
  String tipAmount(int percent);

  /// No description provided for @grandTotal.
  ///
  /// In en, this message translates to:
  /// **'Grand Total'**
  String get grandTotal;

  /// No description provided for @tagVegetarian.
  ///
  /// In en, this message translates to:
  /// **'Veg'**
  String get tagVegetarian;

  /// No description provided for @tagVegan.
  ///
  /// In en, this message translates to:
  /// **'Vegan'**
  String get tagVegan;

  /// No description provided for @tagSeafood.
  ///
  /// In en, this message translates to:
  /// **'Seafood'**
  String get tagSeafood;

  /// No description provided for @tagMeat.
  ///
  /// In en, this message translates to:
  /// **'Meat'**
  String get tagMeat;

  /// No description provided for @tagSpicy.
  ///
  /// In en, this message translates to:
  /// **'Spicy'**
  String get tagSpicy;

  /// No description provided for @tagDairy.
  ///
  /// In en, this message translates to:
  /// **'Dairy'**
  String get tagDairy;

  /// No description provided for @tagGluten.
  ///
  /// In en, this message translates to:
  /// **'Gluten'**
  String get tagGluten;

  /// No description provided for @tagNuts.
  ///
  /// In en, this message translates to:
  /// **'Nuts'**
  String get tagNuts;

  /// No description provided for @tagEgg.
  ///
  /// In en, this message translates to:
  /// **'Egg'**
  String get tagEgg;

  /// No description provided for @errorNotAMenu.
  ///
  /// In en, this message translates to:
  /// **'Doesn\'t look like a menu — please retake the photo.'**
  String get errorNotAMenu;

  /// No description provided for @errorImageUnclear.
  ///
  /// In en, this message translates to:
  /// **'Image is too unclear — please retake with better lighting.'**
  String get errorImageUnclear;

  /// No description provided for @processingScanning.
  ///
  /// In en, this message translates to:
  /// **'🔍  Scanning menu…'**
  String get processingScanning;

  /// No description provided for @processingRecognizing.
  ///
  /// In en, this message translates to:
  /// **'🧠  Recognizing items…'**
  String get processingRecognizing;

  /// No description provided for @processingTranslating.
  ///
  /// In en, this message translates to:
  /// **'🌐  Translating…'**
  String get processingTranslating;

  /// No description provided for @processingAlmostDone.
  ///
  /// In en, this message translates to:
  /// **'✨  Almost done!'**
  String get processingAlmostDone;

  /// No description provided for @fewItemsDetectedHint.
  ///
  /// In en, this message translates to:
  /// **'Only a few items detected — better lighting or a closer shot may help.'**
  String get fewItemsDetectedHint;

  /// No description provided for @rescan.
  ///
  /// In en, this message translates to:
  /// **'Rescan'**
  String get rescan;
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
      <String>['en', 'ja', 'zh'].contains(locale.languageCode);

  @override
  bool shouldReload(_AppLocalizationsDelegate old) => false;
}

AppLocalizations lookupAppLocalizations(Locale locale) {
  // Lookup logic when language+script codes are specified.
  switch (locale.languageCode) {
    case 'zh':
      {
        switch (locale.scriptCode) {
          case 'Hans':
            return AppLocalizationsZhHans();
          case 'Hant':
            return AppLocalizationsZhHant();
        }
        break;
      }
  }

  // Lookup logic when only language code is specified.
  switch (locale.languageCode) {
    case 'en':
      return AppLocalizationsEn();
    case 'ja':
      return AppLocalizationsJa();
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
