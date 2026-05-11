// ignore: unused_import
import 'package:intl/intl.dart' as intl;
import 'app_localizations.dart';

// ignore_for_file: type=lint

/// The translations for English (`en`).
class AppLocalizationsEn extends AppLocalizations {
  AppLocalizationsEn([String locale = 'en']) : super(locale);

  @override
  String get appTitle => 'CamMenu';

  @override
  String get myOrders => 'My Orders';

  @override
  String get selectedPhotos => 'Selected Photos';

  @override
  String get clearAll => 'Clear All';

  @override
  String processPhotos(Object count) {
    return 'Translate $count Photos';
  }

  @override
  String get newOrder => 'New Order';

  @override
  String get noOrdersYet => 'No orders yet';

  @override
  String get tapToAddPhotos => 'Tap + to add photos';

  @override
  String get settings => 'Settings';

  @override
  String get passExpiredTitle => 'Pass Expired';

  @override
  String get passExpiredMessage =>
      'Your pass has expired. Renew now to keep using premium features.';

  @override
  String get renew => 'Renew';

  @override
  String get darkMode => 'Dark Mode';

  @override
  String get clearHistory => 'Clear History';

  @override
  String get clear => 'Clear';

  @override
  String get camera => 'Camera';

  @override
  String get gallery => 'Gallery (Multiple)';

  @override
  String get addPhotos => 'Add Photos';

  @override
  String processingFailed(Object error) {
    return 'Processing Failed: $error';
  }

  @override
  String get dismiss => 'Dismiss';

  @override
  String get analyzingMenu => 'Analyzing Menu...';

  @override
  String get analyzingDescription =>
      'AI is extracting text & translating to your language';

  @override
  String get orderingTitle => 'Ordering';

  @override
  String reviewOrder(Object count) {
    return 'Review Order ($count)';
  }

  @override
  String get total => 'Total';

  @override
  String get reviewTitle => 'Review Order';

  @override
  String get confirmShow => 'Confirm & Show';

  @override
  String get waiterCount => 'Qty';

  @override
  String get waiterOriginal => 'Name';

  @override
  String get waiterView => 'WAITER VIEW';

  @override
  String get showStaff => 'Show this screen to staff';

  @override
  String get doneClose => 'Done / Close';

  @override
  String get language => 'Language';

  @override
  String get followSystem => 'Follow System';

  @override
  String get targetCurrency => 'Convert menu currency to';

  @override
  String get editItem => 'Edit Item';

  @override
  String get itemName => 'Name (Translated)';

  @override
  String get originalName => 'Name (Original)';

  @override
  String get price => 'Price';

  @override
  String get delete => 'Delete';

  @override
  String get cancel => 'Cancel';

  @override
  String get save => 'Save';

  @override
  String get lightMode => 'Light Mode';

  @override
  String get orderDetails => 'Order Details';

  @override
  String get backToHome => 'Back to Home';

  @override
  String get errorComplexMenu =>
      'Menu is complex. Try splitting into multiple photos.';

  @override
  String get paywallTitle => 'Travel Pass';

  @override
  String get paywallSubtitle => 'Unlimited AI Scans & Premium Features';

  @override
  String get viewPrivileges => 'View Privileges & Features';

  @override
  String get restorePurchases => 'Restore Purchases';

  @override
  String get autoRenewable => 'Auto-renewable. Cancel anytime.';

  @override
  String get mostPopular => 'MOST POPULAR';

  @override
  String get bestValue => 'BEST VALUE';

  @override
  String get boosterPack => 'Booster Pack';

  @override
  String extraScans(Object count) {
    return '$count Extra Scans';
  }

  @override
  String get dailyScans => 'Daily Scans';

  @override
  String get unlimited => 'Unlimited';

  @override
  String get ads => 'Ads';

  @override
  String get noAds => 'No Ads';

  @override
  String get speed => 'Speed';

  @override
  String get standard => 'Standard';

  @override
  String get priority => 'Priority';

  @override
  String get features => 'Features';

  @override
  String get basic => 'Basic';

  @override
  String get allUnlocked => 'All Unlocked';

  @override
  String get free => 'FREE';

  @override
  String get pass => 'PASS';

  @override
  String get welcomePro => 'Welcome to Travel Pass! ✈️';

  @override
  String get restoreSent => 'Restore request sent.';

  @override
  String get pointsExhaustedTitle => 'Daily Limit Reached';

  @override
  String get pointsExhaustedMessage =>
      'You\'ve used your free scan for today. Upgrade to Travel Pass for unlimited scans!';

  @override
  String get getImmediately => 'Upgrade Now';

  @override
  String get featureLocked => 'Feature Locked';

  @override
  String get unlockGlobalFeatures =>
      'Upgrade to Travel Pass to unlock voice & currency features!';

  @override
  String get unlock => 'Unlock';

  @override
  String get whyUpgrade => 'Why Upgrade?';

  @override
  String get currencyConverter => 'Currency Converter';

  @override
  String get voicePronunciation => 'Voice Pronunciation';

  @override
  String get manageSubscription => 'Manage Subscription';

  @override
  String get signInGoogle => 'Sign In with Google';

  @override
  String get signInApple => 'Sign In with Apple';

  @override
  String get signOut => 'Sign Out';

  @override
  String get processingComplete => 'Processing Complete';

  @override
  String get profile => 'Profile';

  @override
  String get yourOrder => 'Your Order';

  @override
  String get undo => 'Undo';

  @override
  String get itemDeleted => 'Item deleted';

  @override
  String get deleteConfirm => 'Delete this record?';

  @override
  String get deleteIrreversible => 'This action cannot be undone.';

  @override
  String get deleteRecord => 'Delete Record';

  @override
  String get scanLimitFree => '1 Scan / Day';

  @override
  String get scanLimitPro => 'Unlimited';

  @override
  String get adSupported => 'Ad Supported';

  @override
  String get noAdsDetailed => 'No Ads';

  @override
  String get menuSaveFeature => 'Full Menu Save';

  @override
  String get currencyFeature => 'Currency Converter';

  @override
  String get voiceFeature => 'AI Pronunciation';

  @override
  String get lockedStatus => 'Locked';

  @override
  String get unlockedStatus => 'Unlocked';

  @override
  String get welcomeTitle => 'Welcome to CamMenu';

  @override
  String get welcomeSlogan => 'Translate Menus Instantly with AI';

  @override
  String get termsDisclaimer =>
      'By signing in, you agree to our Terms of Service & Privacy Policy.';

  @override
  String get tutorialScanTitle => 'Snap & Translate';

  @override
  String get tutorialScanDesc =>
      'Point at any menu to identify dishes instantly.';

  @override
  String get tutorialTranslateTitle => 'Know What You Eat';

  @override
  String get tutorialTranslateDesc =>
      'Ingredients & allergens, translated for you.';

  @override
  String get tutorialHistoryTitle => 'Track & Remember';

  @override
  String get tutorialHistoryDesc =>
      'Auto-calculate totals & save your food journey.';

  @override
  String get paywallTitleOnboarding => 'Unlock CamMenu Pro';

  @override
  String get paywallSubtitleOnboarding => 'Start your 7-Day Free Trial';

  @override
  String get startFreeTrial => 'Start Free Trial';

  @override
  String get freeTrialBadge => '7-Day Free Trial';

  @override
  String cancelAnytime(Object price) {
    return 'Then $price/week. Cancel anytime.';
  }

  @override
  String get skip => 'Skip';

  @override
  String get getStarted => 'Get Started';

  @override
  String get privacyPolicy => 'Privacy Policy';

  @override
  String get termsOfUse => 'Terms of Use';

  @override
  String get deleteAccount => 'Delete Account';

  @override
  String get deleteAccountConfirm =>
      'Are you sure you want to delete your account? This action is permanent and cannot be undone.';

  @override
  String get deleteAccountSuccess => 'Account deleted successfully.';

  @override
  String get signInPromptTitle => 'Sign In to Sync';

  @override
  String get signInPromptDesc => 'Save your scans and access them anywhere.';

  @override
  String get dailyPass => 'Daily Pass';

  @override
  String get weeklyPass => 'Weekly Pass';

  @override
  String get monthlyPass => 'Monthly Pass';

  @override
  String get dailyPassDesc => '24 Hours Access';

  @override
  String get weeklyPassDesc => '7 Days Access';

  @override
  String get monthlyPassDesc => '30 Days Access';

  @override
  String get monthlyPassProDesc => 'Pro access for 30 days';

  @override
  String get saveBig => 'Save Big';

  @override
  String get popular => 'Popular';

  @override
  String get autoRenew => 'Auto-renew';

  @override
  String get guestModeLabel => 'Guest Mode (Local Data Only)';

  @override
  String get guestNameDefault => 'Visitor';

  @override
  String get editGuestProfile => 'Edit Guest Profile';

  @override
  String get displayName => 'Display Name';

  @override
  String get enterNameHint => 'Enter your name';

  @override
  String get avatarChangeTip => 'Tap avatar to change';

  @override
  String get exitGuestMode => 'Exit Guest Mode';

  @override
  String get guestIdLabel => 'ID: Guest Device';

  @override
  String get confirmClearHistory => 'Are you sure you want to clear history?';

  @override
  String get fullMenu => 'Full Scanned Menu';

  @override
  String get guestLoginLabel => 'Guest Login (Visitor)';

  @override
  String get visitorModeTitle => 'Visitor Mode Warning';

  @override
  String get visitorModeDesc =>
      'Data will be stored locally on this device only.\n\n⚠️ Warning: If you delete the app, all data (favorites, history) will be lost and cannot be recovered.';

  @override
  String get continueAsGuest => 'Continue as Guest';
}
