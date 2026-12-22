import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:intl/intl.dart' as intl;

import 'app_localizations_en.dart';
import 'app_localizations_ms.dart';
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
    Locale('ms'),
    Locale('zh')
  ];

  /// No description provided for @appTitle.
  ///
  /// In en, this message translates to:
  /// **'UrbanNest'**
  String get appTitle;

  /// No description provided for @home.
  ///
  /// In en, this message translates to:
  /// **'Home'**
  String get home;

  /// No description provided for @shoppingCart.
  ///
  /// In en, this message translates to:
  /// **'Shopping Cart'**
  String get shoppingCart;

  /// No description provided for @orders.
  ///
  /// In en, this message translates to:
  /// **'Orders'**
  String get orders;

  /// No description provided for @rewards.
  ///
  /// In en, this message translates to:
  /// **'Rewards'**
  String get rewards;

  /// No description provided for @profile.
  ///
  /// In en, this message translates to:
  /// **'Profile'**
  String get profile;

  /// No description provided for @loginRegister.
  ///
  /// In en, this message translates to:
  /// **'Login / Register'**
  String get loginRegister;

  /// No description provided for @signInRequired.
  ///
  /// In en, this message translates to:
  /// **'Sign In Required'**
  String get signInRequired;

  /// No description provided for @pleaseSignInToContinue.
  ///
  /// In en, this message translates to:
  /// **'Please sign in to access this feature.'**
  String get pleaseSignInToContinue;

  /// No description provided for @signIn.
  ///
  /// In en, this message translates to:
  /// **'Sign In'**
  String get signIn;

  /// No description provided for @signUp.
  ///
  /// In en, this message translates to:
  /// **'Sign Up'**
  String get signUp;

  /// No description provided for @deliveryAddresses.
  ///
  /// In en, this message translates to:
  /// **'Delivery Addresses'**
  String get deliveryAddresses;

  /// No description provided for @addAddress.
  ///
  /// In en, this message translates to:
  /// **'Add New Address'**
  String get addAddress;

  /// No description provided for @editAddress.
  ///
  /// In en, this message translates to:
  /// **'Edit Shipping Address'**
  String get editAddress;

  /// No description provided for @saveAddress.
  ///
  /// In en, this message translates to:
  /// **'Save Address'**
  String get saveAddress;

  /// No description provided for @saveChanges.
  ///
  /// In en, this message translates to:
  /// **'Save Changes'**
  String get saveChanges;

  /// No description provided for @addressLine.
  ///
  /// In en, this message translates to:
  /// **'Address Line'**
  String get addressLine;

  /// No description provided for @postcode.
  ///
  /// In en, this message translates to:
  /// **'Postcode'**
  String get postcode;

  /// No description provided for @addressSchemaUpdateRequired.
  ///
  /// In en, this message translates to:
  /// **'Apply the address database migration in Supabase, then try again.'**
  String get addressSchemaUpdateRequired;

  /// No description provided for @label.
  ///
  /// In en, this message translates to:
  /// **'Label'**
  String get label;

  /// No description provided for @optional.
  ///
  /// In en, this message translates to:
  /// **'Optional'**
  String get optional;

  /// No description provided for @addressHomeLabel.
  ///
  /// In en, this message translates to:
  /// **'Home'**
  String get addressHomeLabel;

  /// No description provided for @addressOfficeLabel.
  ///
  /// In en, this message translates to:
  /// **'Office'**
  String get addressOfficeLabel;

  /// No description provided for @addressApartmentLabel.
  ///
  /// In en, this message translates to:
  /// **'Apartment'**
  String get addressApartmentLabel;

  /// No description provided for @addressOtherLabel.
  ///
  /// In en, this message translates to:
  /// **'Other'**
  String get addressOtherLabel;

  /// No description provided for @recipientName.
  ///
  /// In en, this message translates to:
  /// **'Recipient name'**
  String get recipientName;

  /// No description provided for @contactNumber.
  ///
  /// In en, this message translates to:
  /// **'Contact number'**
  String get contactNumber;

  /// No description provided for @city.
  ///
  /// In en, this message translates to:
  /// **'City'**
  String get city;

  /// No description provided for @state.
  ///
  /// In en, this message translates to:
  /// **'State'**
  String get state;

  /// No description provided for @customAddressLabelHint.
  ///
  /// In en, this message translates to:
  /// **'Custom label (e.g. My Studio)'**
  String get customAddressLabelHint;

  /// No description provided for @recipientNameRequired.
  ///
  /// In en, this message translates to:
  /// **'Recipient name is required'**
  String get recipientNameRequired;

  /// No description provided for @chooseState.
  ///
  /// In en, this message translates to:
  /// **'Choose a state'**
  String get chooseState;

  /// No description provided for @chooseCity.
  ///
  /// In en, this message translates to:
  /// **'Choose a city'**
  String get chooseCity;

  /// No description provided for @selectStateFirst.
  ///
  /// In en, this message translates to:
  /// **'Select a state first'**
  String get selectStateFirst;

  /// No description provided for @cityRequired.
  ///
  /// In en, this message translates to:
  /// **'City is required'**
  String get cityRequired;

  /// No description provided for @stateRequired.
  ///
  /// In en, this message translates to:
  /// **'State is required'**
  String get stateRequired;

  /// No description provided for @streetAddressHint.
  ///
  /// In en, this message translates to:
  /// **'Street address, house/unit number, building...'**
  String get streetAddressHint;

  /// No description provided for @digits.
  ///
  /// In en, this message translates to:
  /// **'digits'**
  String get digits;

  /// No description provided for @postcodeExample.
  ///
  /// In en, this message translates to:
  /// **'e.g. 50450'**
  String get postcodeExample;

  /// No description provided for @selectLanguage.
  ///
  /// In en, this message translates to:
  /// **'Select Language'**
  String get selectLanguage;

  /// No description provided for @language.
  ///
  /// In en, this message translates to:
  /// **'Language'**
  String get language;

  /// No description provided for @english.
  ///
  /// In en, this message translates to:
  /// **'English'**
  String get english;

  /// No description provided for @chinese.
  ///
  /// In en, this message translates to:
  /// **'Chinese'**
  String get chinese;

  /// No description provided for @malay.
  ///
  /// In en, this message translates to:
  /// **'Malay'**
  String get malay;

  /// No description provided for @cartEmpty.
  ///
  /// In en, this message translates to:
  /// **'Your cart is empty'**
  String get cartEmpty;

  /// No description provided for @cartEmptyDesc.
  ///
  /// In en, this message translates to:
  /// **'Explore our modern furniture catalog and add items to your cart.'**
  String get cartEmptyDesc;

  /// No description provided for @checkout.
  ///
  /// In en, this message translates to:
  /// **'Checkout'**
  String get checkout;

  /// No description provided for @total.
  ///
  /// In en, this message translates to:
  /// **'Total'**
  String get total;

  /// No description provided for @subtotal.
  ///
  /// In en, this message translates to:
  /// **'Subtotal'**
  String get subtotal;

  /// No description provided for @deliveryFee.
  ///
  /// In en, this message translates to:
  /// **'Delivery Fee'**
  String get deliveryFee;

  /// No description provided for @applyVoucher.
  ///
  /// In en, this message translates to:
  /// **'Apply Voucher'**
  String get applyVoucher;

  /// No description provided for @cancel.
  ///
  /// In en, this message translates to:
  /// **'Cancel'**
  String get cancel;

  /// No description provided for @confirm.
  ///
  /// In en, this message translates to:
  /// **'Confirm'**
  String get confirm;

  /// No description provided for @retry.
  ///
  /// In en, this message translates to:
  /// **'Retry'**
  String get retry;

  /// No description provided for @failedToLoadCart.
  ///
  /// In en, this message translates to:
  /// **'Failed to load cart items'**
  String get failedToLoadCart;

  /// No description provided for @myProfile.
  ///
  /// In en, this message translates to:
  /// **'My Profile'**
  String get myProfile;

  /// No description provided for @adminDashboard.
  ///
  /// In en, this message translates to:
  /// **'Admin Dashboard'**
  String get adminDashboard;

  /// No description provided for @logout.
  ///
  /// In en, this message translates to:
  /// **'Log Out'**
  String get logout;

  /// No description provided for @theme.
  ///
  /// In en, this message translates to:
  /// **'Theme'**
  String get theme;

  /// No description provided for @dark.
  ///
  /// In en, this message translates to:
  /// **'Dark'**
  String get dark;

  /// No description provided for @light.
  ///
  /// In en, this message translates to:
  /// **'Light'**
  String get light;

  /// No description provided for @classicGold.
  ///
  /// In en, this message translates to:
  /// **'Classic Gold'**
  String get classicGold;

  /// No description provided for @emeraldNight.
  ///
  /// In en, this message translates to:
  /// **'Emerald Night'**
  String get emeraldNight;

  /// No description provided for @oceanBlue.
  ///
  /// In en, this message translates to:
  /// **'Ocean Blue'**
  String get oceanBlue;

  /// No description provided for @rosePlum.
  ///
  /// In en, this message translates to:
  /// **'Rose Plum'**
  String get rosePlum;

  /// No description provided for @terracotta.
  ///
  /// In en, this message translates to:
  /// **'Terracotta'**
  String get terracotta;

  /// No description provided for @forest.
  ///
  /// In en, this message translates to:
  /// **'Forest'**
  String get forest;

  /// No description provided for @oceanLight.
  ///
  /// In en, this message translates to:
  /// **'Ocean Light'**
  String get oceanLight;

  /// No description provided for @shopByCategory.
  ///
  /// In en, this message translates to:
  /// **'Shop by category'**
  String get shopByCategory;

  /// No description provided for @seeAll.
  ///
  /// In en, this message translates to:
  /// **'See All'**
  String get seeAll;

  /// No description provided for @tapTileToBrowse.
  ///
  /// In en, this message translates to:
  /// **'Tap a tile to browse furniture'**
  String get tapTileToBrowse;

  /// No description provided for @trendingProducts.
  ///
  /// In en, this message translates to:
  /// **'Trending Products'**
  String get trendingProducts;

  /// No description provided for @hot.
  ///
  /// In en, this message translates to:
  /// **'HOT'**
  String get hot;

  /// No description provided for @searchFurniture.
  ///
  /// In en, this message translates to:
  /// **'Search furniture, decor...'**
  String get searchFurniture;

  /// No description provided for @allFurniture.
  ///
  /// In en, this message translates to:
  /// **'All Furniture'**
  String get allFurniture;

  /// No description provided for @noFurnitureCategory.
  ///
  /// In en, this message translates to:
  /// **'No furniture available in this category.'**
  String get noFurnitureCategory;

  /// No description provided for @addToCart.
  ///
  /// In en, this message translates to:
  /// **'Add to Cart'**
  String get addToCart;

  /// No description provided for @buyNow.
  ///
  /// In en, this message translates to:
  /// **'Buy Now'**
  String get buyNow;

  /// No description provided for @description.
  ///
  /// In en, this message translates to:
  /// **'Description'**
  String get description;

  /// No description provided for @reviews.
  ///
  /// In en, this message translates to:
  /// **'Reviews'**
  String get reviews;

  /// No description provided for @writeAReview.
  ///
  /// In en, this message translates to:
  /// **'Write a Review'**
  String get writeAReview;

  /// No description provided for @editYourReview.
  ///
  /// In en, this message translates to:
  /// **'Edit Your Review'**
  String get editYourReview;

  /// No description provided for @viewIn3D.
  ///
  /// In en, this message translates to:
  /// **'View in 3D'**
  String get viewIn3D;

  /// No description provided for @viewInAR.
  ///
  /// In en, this message translates to:
  /// **'View in AR'**
  String get viewInAR;

  /// No description provided for @memberVouchers.
  ///
  /// In en, this message translates to:
  /// **'Member Vouchers'**
  String get memberVouchers;

  /// No description provided for @enterVoucherCode.
  ///
  /// In en, this message translates to:
  /// **'Enter Voucher Code'**
  String get enterVoucherCode;

  /// No description provided for @apply.
  ///
  /// In en, this message translates to:
  /// **'Apply'**
  String get apply;

  /// No description provided for @noAvailableVouchers.
  ///
  /// In en, this message translates to:
  /// **'No available vouchers'**
  String get noAvailableVouchers;

  /// No description provided for @applied.
  ///
  /// In en, this message translates to:
  /// **'APPLIED'**
  String get applied;

  /// No description provided for @needMoreToUnlock.
  ///
  /// In en, this message translates to:
  /// **'Need RM {amount} more to unlock'**
  String needMoreToUnlock(Object amount);

  /// No description provided for @minSpendMet.
  ///
  /// In en, this message translates to:
  /// **'✓ Minimum spend met (RM {amount})'**
  String minSpendMet(Object amount);

  /// No description provided for @shippingAddress.
  ///
  /// In en, this message translates to:
  /// **'Shipping Address'**
  String get shippingAddress;

  /// No description provided for @change.
  ///
  /// In en, this message translates to:
  /// **'Change'**
  String get change;

  /// No description provided for @paymentMethod.
  ///
  /// In en, this message translates to:
  /// **'Payment Method'**
  String get paymentMethod;

  /// No description provided for @confirmAndPlaceOrder.
  ///
  /// In en, this message translates to:
  /// **'Confirm & Place Order'**
  String get confirmAndPlaceOrder;

  /// No description provided for @totalAmountToPay.
  ///
  /// In en, this message translates to:
  /// **'Total Amount to Pay:'**
  String get totalAmountToPay;

  /// No description provided for @freeDelivery.
  ///
  /// In en, this message translates to:
  /// **'FREE'**
  String get freeDelivery;

  /// No description provided for @voucherDiscount.
  ///
  /// In en, this message translates to:
  /// **'Voucher Discount ({code})'**
  String voucherDiscount(Object code);

  /// No description provided for @deleteAddress.
  ///
  /// In en, this message translates to:
  /// **'Delete Address'**
  String get deleteAddress;

  /// No description provided for @deleteAddressConfirm.
  ///
  /// In en, this message translates to:
  /// **'Are you sure you want to delete this address?'**
  String get deleteAddressConfirm;

  /// No description provided for @delete.
  ///
  /// In en, this message translates to:
  /// **'Delete'**
  String get delete;

  /// No description provided for @mainAddress.
  ///
  /// In en, this message translates to:
  /// **'MAIN'**
  String get mainAddress;

  /// No description provided for @setAsMain.
  ///
  /// In en, this message translates to:
  /// **'Set as main'**
  String get setAsMain;

  /// No description provided for @editProfileAndSecurity.
  ///
  /// In en, this message translates to:
  /// **'Edit Profile & Security'**
  String get editProfileAndSecurity;

  /// No description provided for @personalInformation.
  ///
  /// In en, this message translates to:
  /// **'Personal Information'**
  String get personalInformation;

  /// No description provided for @fullName.
  ///
  /// In en, this message translates to:
  /// **'Full Name'**
  String get fullName;

  /// No description provided for @phoneNumber.
  ///
  /// In en, this message translates to:
  /// **'Phone Number'**
  String get phoneNumber;

  /// No description provided for @dateOfBirth.
  ///
  /// In en, this message translates to:
  /// **'Date of Birth'**
  String get dateOfBirth;

  /// No description provided for @security.
  ///
  /// In en, this message translates to:
  /// **'Security'**
  String get security;

  /// No description provided for @sendPasswordResetEmail.
  ///
  /// In en, this message translates to:
  /// **'Send Password Reset Email'**
  String get sendPasswordResetEmail;

  /// No description provided for @topUp.
  ///
  /// In en, this message translates to:
  /// **'Top Up'**
  String get topUp;

  /// No description provided for @urbanNestBalanceTopUp.
  ///
  /// In en, this message translates to:
  /// **'UrbanNest Balance Top Up'**
  String get urbanNestBalanceTopUp;

  /// No description provided for @selectTopUpAmount.
  ///
  /// In en, this message translates to:
  /// **'Select Top Up Amount'**
  String get selectTopUpAmount;

  /// No description provided for @customAmount.
  ///
  /// In en, this message translates to:
  /// **'Custom Amount'**
  String get customAmount;

  /// No description provided for @proceedToPayment.
  ///
  /// In en, this message translates to:
  /// **'Proceed to Payment'**
  String get proceedToPayment;

  /// No description provided for @helpAndSupport.
  ///
  /// In en, this message translates to:
  /// **'Help & Support'**
  String get helpAndSupport;

  /// No description provided for @liveChatSupport.
  ///
  /// In en, this message translates to:
  /// **'Live Chat Support'**
  String get liveChatSupport;

  /// No description provided for @emailSupport.
  ///
  /// In en, this message translates to:
  /// **'Email Support'**
  String get emailSupport;

  /// No description provided for @myOrders.
  ///
  /// In en, this message translates to:
  /// **'My Orders'**
  String get myOrders;

  /// No description provided for @myWishlist.
  ///
  /// In en, this message translates to:
  /// **'My Wishlist'**
  String get myWishlist;

  /// No description provided for @yourWishlistIsEmpty.
  ///
  /// In en, this message translates to:
  /// **'Your Wishlist is empty'**
  String get yourWishlistIsEmpty;

  /// No description provided for @myVouchersAndRewards.
  ///
  /// In en, this message translates to:
  /// **'My Vouchers & Rewards'**
  String get myVouchersAndRewards;

  /// No description provided for @pushNotifications.
  ///
  /// In en, this message translates to:
  /// **'Push Notifications'**
  String get pushNotifications;

  /// No description provided for @privacyPolicy.
  ///
  /// In en, this message translates to:
  /// **'Privacy Policy'**
  String get privacyPolicy;

  /// No description provided for @termsAndConditions.
  ///
  /// In en, this message translates to:
  /// **'Terms & Conditions'**
  String get termsAndConditions;

  /// No description provided for @aboutUrbanNest.
  ///
  /// In en, this message translates to:
  /// **'About UrbanNest'**
  String get aboutUrbanNest;

  /// No description provided for @close.
  ///
  /// In en, this message translates to:
  /// **'Close'**
  String get close;

  /// No description provided for @liveStylishLiveBetter.
  ///
  /// In en, this message translates to:
  /// **'Live Stylish. Live Better.'**
  String get liveStylishLiveBetter;

  /// No description provided for @welcomeBack.
  ///
  /// In en, this message translates to:
  /// **'Welcome Back'**
  String get welcomeBack;

  /// No description provided for @email.
  ///
  /// In en, this message translates to:
  /// **'Email'**
  String get email;

  /// No description provided for @password.
  ///
  /// In en, this message translates to:
  /// **'Password'**
  String get password;

  /// No description provided for @confirmPassword.
  ///
  /// In en, this message translates to:
  /// **'Confirm Password'**
  String get confirmPassword;

  /// No description provided for @passwordRuleLength.
  ///
  /// In en, this message translates to:
  /// **'8+ characters'**
  String get passwordRuleLength;

  /// No description provided for @passwordRuleUppercase.
  ///
  /// In en, this message translates to:
  /// **'Uppercase letter'**
  String get passwordRuleUppercase;

  /// No description provided for @passwordRuleLowercase.
  ///
  /// In en, this message translates to:
  /// **'Lowercase letter'**
  String get passwordRuleLowercase;

  /// No description provided for @passwordRuleNumber.
  ///
  /// In en, this message translates to:
  /// **'Number'**
  String get passwordRuleNumber;

  /// No description provided for @passwordRuleSymbol.
  ///
  /// In en, this message translates to:
  /// **'Symbol'**
  String get passwordRuleSymbol;

  /// No description provided for @passwordRequirementsError.
  ///
  /// In en, this message translates to:
  /// **'Meet all password requirements before continuing.'**
  String get passwordRequirementsError;

  /// No description provided for @malaysiaPhoneInvalid.
  ///
  /// In en, this message translates to:
  /// **'Enter 9 or 10 digits after +60.'**
  String get malaysiaPhoneInvalid;

  /// No description provided for @forgotPassword.
  ///
  /// In en, this message translates to:
  /// **'Forgot Password?'**
  String get forgotPassword;

  /// No description provided for @dontHaveAccount.
  ///
  /// In en, this message translates to:
  /// **'Don\'t have an account? Sign Up'**
  String get dontHaveAccount;

  /// No description provided for @alreadyHaveAccount.
  ///
  /// In en, this message translates to:
  /// **'Already have an account? Sign In'**
  String get alreadyHaveAccount;

  /// No description provided for @resetPassword.
  ///
  /// In en, this message translates to:
  /// **'Reset Password'**
  String get resetPassword;

  /// No description provided for @enterEmailToReset.
  ///
  /// In en, this message translates to:
  /// **'Enter your email to receive a password reset link.'**
  String get enterEmailToReset;

  /// No description provided for @sendResetLink.
  ///
  /// In en, this message translates to:
  /// **'Send Reset Link'**
  String get sendResetLink;

  /// No description provided for @backToLogin.
  ///
  /// In en, this message translates to:
  /// **'Back to Login'**
  String get backToLogin;

  /// No description provided for @statusPending.
  ///
  /// In en, this message translates to:
  /// **'Pending'**
  String get statusPending;

  /// No description provided for @statusProcessing.
  ///
  /// In en, this message translates to:
  /// **'Processing'**
  String get statusProcessing;

  /// No description provided for @statusShipped.
  ///
  /// In en, this message translates to:
  /// **'Shipped'**
  String get statusShipped;

  /// No description provided for @statusDelivered.
  ///
  /// In en, this message translates to:
  /// **'Delivered'**
  String get statusDelivered;

  /// No description provided for @statusCancelled.
  ///
  /// In en, this message translates to:
  /// **'Cancelled'**
  String get statusCancelled;

  /// No description provided for @statusRejected.
  ///
  /// In en, this message translates to:
  /// **'Rejected'**
  String get statusRejected;

  /// No description provided for @statusRefunded.
  ///
  /// In en, this message translates to:
  /// **'Refunded'**
  String get statusRefunded;

  /// No description provided for @catChairs.
  ///
  /// In en, this message translates to:
  /// **'Chairs'**
  String get catChairs;

  /// No description provided for @catTables.
  ///
  /// In en, this message translates to:
  /// **'Tables'**
  String get catTables;

  /// No description provided for @catSofas.
  ///
  /// In en, this message translates to:
  /// **'Sofas'**
  String get catSofas;

  /// No description provided for @catBeds.
  ///
  /// In en, this message translates to:
  /// **'Beds'**
  String get catBeds;

  /// No description provided for @catLighting.
  ///
  /// In en, this message translates to:
  /// **'Lighting'**
  String get catLighting;

  /// No description provided for @catDecor.
  ///
  /// In en, this message translates to:
  /// **'Decor'**
  String get catDecor;

  /// No description provided for @catStorage.
  ///
  /// In en, this message translates to:
  /// **'Storage'**
  String get catStorage;

  /// No description provided for @adminConsole.
  ///
  /// In en, this message translates to:
  /// **'Admin Console'**
  String get adminConsole;

  /// No description provided for @storeControlCenter.
  ///
  /// In en, this message translates to:
  /// **'UrbanNest Store Control Center'**
  String get storeControlCenter;

  /// No description provided for @totalSales.
  ///
  /// In en, this message translates to:
  /// **'Total Sales'**
  String get totalSales;

  /// No description provided for @totalOrders.
  ///
  /// In en, this message translates to:
  /// **'Total Orders'**
  String get totalOrders;

  /// No description provided for @totalProducts.
  ///
  /// In en, this message translates to:
  /// **'Total Products'**
  String get totalProducts;

  /// No description provided for @totalUsers.
  ///
  /// In en, this message translates to:
  /// **'Total Users'**
  String get totalUsers;

  /// No description provided for @dashboard.
  ///
  /// In en, this message translates to:
  /// **'Dashboard'**
  String get dashboard;

  /// No description provided for @manageProducts.
  ///
  /// In en, this message translates to:
  /// **'Products'**
  String get manageProducts;

  /// No description provided for @manageOrders.
  ///
  /// In en, this message translates to:
  /// **'Orders'**
  String get manageOrders;

  /// No description provided for @manageUsers.
  ///
  /// In en, this message translates to:
  /// **'Users'**
  String get manageUsers;

  /// No description provided for @manageVouchers.
  ///
  /// In en, this message translates to:
  /// **'Vouchers'**
  String get manageVouchers;

  /// No description provided for @settings.
  ///
  /// In en, this message translates to:
  /// **'Settings'**
  String get settings;

  /// No description provided for @addNewProduct.
  ///
  /// In en, this message translates to:
  /// **'Add New Product'**
  String get addNewProduct;

  /// No description provided for @editProduct.
  ///
  /// In en, this message translates to:
  /// **'Edit Product'**
  String get editProduct;

  /// No description provided for @productName.
  ///
  /// In en, this message translates to:
  /// **'Product Name'**
  String get productName;

  /// No description provided for @price.
  ///
  /// In en, this message translates to:
  /// **'Price'**
  String get price;

  /// No description provided for @stock.
  ///
  /// In en, this message translates to:
  /// **'Stock'**
  String get stock;

  /// No description provided for @category.
  ///
  /// In en, this message translates to:
  /// **'Category'**
  String get category;

  /// No description provided for @save.
  ///
  /// In en, this message translates to:
  /// **'Save'**
  String get save;

  /// No description provided for @status.
  ///
  /// In en, this message translates to:
  /// **'Status'**
  String get status;

  /// No description provided for @actions.
  ///
  /// In en, this message translates to:
  /// **'Actions'**
  String get actions;

  /// No description provided for @search.
  ///
  /// In en, this message translates to:
  /// **'Search'**
  String get search;

  /// No description provided for @filter.
  ///
  /// In en, this message translates to:
  /// **'Filter'**
  String get filter;

  /// No description provided for @all.
  ///
  /// In en, this message translates to:
  /// **'All'**
  String get all;

  /// No description provided for @orderTracking.
  ///
  /// In en, this message translates to:
  /// **'Order Tracking'**
  String get orderTracking;

  /// No description provided for @deliveryStatus.
  ///
  /// In en, this message translates to:
  /// **'Delivery Status'**
  String get deliveryStatus;

  /// No description provided for @trackOrder.
  ///
  /// In en, this message translates to:
  /// **'Track Order'**
  String get trackOrder;

  /// No description provided for @estimatedDelivery.
  ///
  /// In en, this message translates to:
  /// **'Estimated Delivery'**
  String get estimatedDelivery;

  /// No description provided for @orderID.
  ///
  /// In en, this message translates to:
  /// **'Order ID'**
  String get orderID;

  /// No description provided for @items.
  ///
  /// In en, this message translates to:
  /// **'Items'**
  String get items;

  /// No description provided for @viewDetails.
  ///
  /// In en, this message translates to:
  /// **'View Details'**
  String get viewDetails;

  /// No description provided for @notifications.
  ///
  /// In en, this message translates to:
  /// **'Notifications'**
  String get notifications;

  /// No description provided for @markAllAsRead.
  ///
  /// In en, this message translates to:
  /// **'Mark all as read'**
  String get markAllAsRead;

  /// No description provided for @noNotifications.
  ///
  /// In en, this message translates to:
  /// **'No notifications yet'**
  String get noNotifications;

  /// No description provided for @messages.
  ///
  /// In en, this message translates to:
  /// **'Messages'**
  String get messages;

  /// No description provided for @typeAMessage.
  ///
  /// In en, this message translates to:
  /// **'Type a message...'**
  String get typeAMessage;

  /// No description provided for @send.
  ///
  /// In en, this message translates to:
  /// **'Send'**
  String get send;

  /// No description provided for @contactSupport.
  ///
  /// In en, this message translates to:
  /// **'Contact Support'**
  String get contactSupport;

  /// No description provided for @subject.
  ///
  /// In en, this message translates to:
  /// **'Subject'**
  String get subject;

  /// No description provided for @message.
  ///
  /// In en, this message translates to:
  /// **'Message'**
  String get message;

  /// No description provided for @submit.
  ///
  /// In en, this message translates to:
  /// **'Submit'**
  String get submit;

  /// No description provided for @checkDelivery.
  ///
  /// In en, this message translates to:
  /// **'Check Delivery'**
  String get checkDelivery;

  /// No description provided for @enterPostcodeToCheck.
  ///
  /// In en, this message translates to:
  /// **'Enter postcode to check delivery availability.'**
  String get enterPostcodeToCheck;

  /// No description provided for @availableForDelivery.
  ///
  /// In en, this message translates to:
  /// **'Available for Delivery'**
  String get availableForDelivery;

  /// No description provided for @notAvailableForDelivery.
  ///
  /// In en, this message translates to:
  /// **'Not Available for Delivery'**
  String get notAvailableForDelivery;

  /// No description provided for @model3DViewer.
  ///
  /// In en, this message translates to:
  /// **'3D Model Viewer'**
  String get model3DViewer;

  /// No description provided for @arViewer.
  ///
  /// In en, this message translates to:
  /// **'AR Viewer'**
  String get arViewer;

  /// No description provided for @rotate360.
  ///
  /// In en, this message translates to:
  /// **'Rotate 360°'**
  String get rotate360;

  /// No description provided for @tapToPlaceInRoom.
  ///
  /// In en, this message translates to:
  /// **'Tap to place furniture in your room'**
  String get tapToPlaceInRoom;

  /// No description provided for @pushNotificationsSub.
  ///
  /// In en, this message translates to:
  /// **'Receive order updates & promotions'**
  String get pushNotificationsSub;

  /// No description provided for @appLanguage.
  ///
  /// In en, this message translates to:
  /// **'App Language'**
  String get appLanguage;

  /// No description provided for @colorTheme.
  ///
  /// In en, this message translates to:
  /// **'Color Theme'**
  String get colorTheme;

  /// No description provided for @darkThemes.
  ///
  /// In en, this message translates to:
  /// **'Dark Themes'**
  String get darkThemes;

  /// No description provided for @lightThemes.
  ///
  /// In en, this message translates to:
  /// **'Light Themes'**
  String get lightThemes;

  /// No description provided for @privacyPolicyTitle.
  ///
  /// In en, this message translates to:
  /// **'UrbanNest Privacy Policy:'**
  String get privacyPolicyTitle;

  /// No description provided for @termsOfService.
  ///
  /// In en, this message translates to:
  /// **'Terms of Service'**
  String get termsOfService;

  /// No description provided for @termsOfServiceTitle.
  ///
  /// In en, this message translates to:
  /// **'UrbanNest Terms of Service:'**
  String get termsOfServiceTitle;

  /// No description provided for @repliesWithin1Day.
  ///
  /// In en, this message translates to:
  /// **'Replies within 1 business day'**
  String get repliesWithin1Day;

  /// No description provided for @notificationsEnabled.
  ///
  /// In en, this message translates to:
  /// **'Notifications enabled'**
  String get notificationsEnabled;

  /// No description provided for @notificationsDisabled.
  ///
  /// In en, this message translates to:
  /// **'Notifications disabled'**
  String get notificationsDisabled;

  /// No description provided for @welcomeGuest.
  ///
  /// In en, this message translates to:
  /// **'Welcome, Guest!'**
  String get welcomeGuest;

  /// No description provided for @guestLoginPrompt.
  ///
  /// In en, this message translates to:
  /// **'Log in or register to manage orders, wishlist, delivery addresses, and chat with admin.'**
  String get guestLoginPrompt;

  /// No description provided for @registerAccount.
  ///
  /// In en, this message translates to:
  /// **'Register Account'**
  String get registerAccount;

  /// No description provided for @urbanNestWallet.
  ///
  /// In en, this message translates to:
  /// **'UrbanNest Wallet'**
  String get urbanNestWallet;

  /// No description provided for @topUpViaPaypal.
  ///
  /// In en, this message translates to:
  /// **'Top Up via PayPal'**
  String get topUpViaPaypal;

  /// No description provided for @topUpSuccess.
  ///
  /// In en, this message translates to:
  /// **'Successfully added RM {amount} to your wallet!'**
  String topUpSuccess(Object amount);

  /// No description provided for @topUpFailed.
  ///
  /// In en, this message translates to:
  /// **'Top up failed'**
  String get topUpFailed;

  /// No description provided for @rewardsAndTiers.
  ///
  /// In en, this message translates to:
  /// **'UrbanNest Rewards & Member Tiers 🌟'**
  String get rewardsAndTiers;

  /// No description provided for @wishlist.
  ///
  /// In en, this message translates to:
  /// **'Wishlist'**
  String get wishlist;

  /// No description provided for @topUpNow.
  ///
  /// In en, this message translates to:
  /// **'Top Up Now'**
  String get topUpNow;

  /// No description provided for @totalTopUpAmount.
  ///
  /// In en, this message translates to:
  /// **'Total Top Up Amount'**
  String get totalTopUpAmount;

  /// No description provided for @enterPreferredAmount.
  ///
  /// In en, this message translates to:
  /// **'Enter your preferred amount'**
  String get enterPreferredAmount;

  /// No description provided for @amountLimitHint.
  ///
  /// In en, this message translates to:
  /// **'Enter the amount between RM 10.00 and RM 500.00'**
  String get amountLimitHint;

  /// No description provided for @paySecurelyPaypal.
  ///
  /// In en, this message translates to:
  /// **'Pay securely with PayPal'**
  String get paySecurelyPaypal;

  /// No description provided for @paymentCancelledFailed.
  ///
  /// In en, this message translates to:
  /// **'Payment cancelled or failed'**
  String get paymentCancelledFailed;

  /// No description provided for @noOrdersYet.
  ///
  /// In en, this message translates to:
  /// **'No orders yet'**
  String get noOrdersYet;

  /// No description provided for @pleaseLoginWishlist.
  ///
  /// In en, this message translates to:
  /// **'Please login to view your wishlist'**
  String get pleaseLoginWishlist;

  /// No description provided for @loginNow.
  ///
  /// In en, this message translates to:
  /// **'Login Now'**
  String get loginNow;

  /// No description provided for @removedFromWishlist.
  ///
  /// In en, this message translates to:
  /// **'Removed from Wishlist'**
  String get removedFromWishlist;

  /// No description provided for @searchFurnitureHint.
  ///
  /// In en, this message translates to:
  /// **'Search furniture (e.g. sofa, chair)...'**
  String get searchFurnitureHint;

  /// No description provided for @catOutdoor.
  ///
  /// In en, this message translates to:
  /// **'Outdoor Furniture'**
  String get catOutdoor;

  /// No description provided for @catTvStands.
  ///
  /// In en, this message translates to:
  /// **'TV Stands'**
  String get catTvStands;

  /// No description provided for @catBookshelves.
  ///
  /// In en, this message translates to:
  /// **'Bookshelves'**
  String get catBookshelves;

  /// No description provided for @selectAll.
  ///
  /// In en, this message translates to:
  /// **'Select All'**
  String get selectAll;

  /// No description provided for @cartTypeAndQuantity.
  ///
  /// In en, this message translates to:
  /// **'Product types: {types} · Units: {quantity}'**
  String cartTypeAndQuantity(int types, int quantity);

  /// No description provided for @deliveryAndInstallation.
  ///
  /// In en, this message translates to:
  /// **'Delivery & Installation'**
  String get deliveryAndInstallation;

  /// No description provided for @proceedToCheckoutCount.
  ///
  /// In en, this message translates to:
  /// **'Proceed to Checkout ({count} product types)'**
  String proceedToCheckoutCount(int count);

  /// No description provided for @selectItemsToCheckout.
  ///
  /// In en, this message translates to:
  /// **'Select items to checkout'**
  String get selectItemsToCheckout;

  /// No description provided for @selectAtLeastOneCartItem.
  ///
  /// In en, this message translates to:
  /// **'Please select at least one item to checkout'**
  String get selectAtLeastOneCartItem;

  /// No description provided for @voucherAvailable.
  ///
  /// In en, this message translates to:
  /// **'🎁 Member voucher available! Tap to apply'**
  String get voucherAvailable;

  /// No description provided for @applyVoucherOrRewards.
  ///
  /// In en, this message translates to:
  /// **'Apply voucher / member rewards'**
  String get applyVoucherOrRewards;

  /// No description provided for @voucherLabel.
  ///
  /// In en, this message translates to:
  /// **'Voucher: '**
  String get voucherLabel;

  /// No description provided for @freeShipping.
  ///
  /// In en, this message translates to:
  /// **'(Free shipping)'**
  String get freeShipping;

  /// No description provided for @selectShippingAddress.
  ///
  /// In en, this message translates to:
  /// **'Select shipping address'**
  String get selectShippingAddress;

  /// No description provided for @selectedShippingAddress.
  ///
  /// In en, this message translates to:
  /// **'Selected shipping address'**
  String get selectedShippingAddress;

  /// No description provided for @addNewAddress.
  ///
  /// In en, this message translates to:
  /// **'+ Add new address'**
  String get addNewAddress;

  /// No description provided for @addShippingAddress.
  ///
  /// In en, this message translates to:
  /// **'+ Add shipping address'**
  String get addShippingAddress;

  /// No description provided for @postcodeWithValue.
  ///
  /// In en, this message translates to:
  /// **'Postcode: {postcode}'**
  String postcodeWithValue(String postcode);

  /// No description provided for @walletBalanceStatus.
  ///
  /// In en, this message translates to:
  /// **'Wallet balance: RM {amount} · {status}'**
  String walletBalanceStatus(String amount, String status);

  /// No description provided for @walletSufficient.
  ///
  /// In en, this message translates to:
  /// **'Sufficient for this order'**
  String get walletSufficient;

  /// No description provided for @walletInsufficient.
  ///
  /// In en, this message translates to:
  /// **'Not enough for this order'**
  String get walletInsufficient;

  /// No description provided for @addShippingAddressToContinue.
  ///
  /// In en, this message translates to:
  /// **'Add a shipping address to continue'**
  String get addShippingAddressToContinue;

  /// No description provided for @addAddressToContinue.
  ///
  /// In en, this message translates to:
  /// **'Add address to continue'**
  String get addAddressToContinue;

  /// No description provided for @subtotalBreakdown.
  ///
  /// In en, this message translates to:
  /// **'Subtotal ({types} types, {quantity} items)'**
  String subtotalBreakdown(int types, int quantity);

  /// No description provided for @totalAmountToPayLabel.
  ///
  /// In en, this message translates to:
  /// **'Total amount to pay:'**
  String get totalAmountToPayLabel;

  /// No description provided for @aiDesigner.
  ///
  /// In en, this message translates to:
  /// **'UrbanNest AI Designer'**
  String get aiDesigner;

  /// No description provided for @clearChat.
  ///
  /// In en, this message translates to:
  /// **'Clear chat'**
  String get clearChat;

  /// No description provided for @aiWelcome.
  ///
  /// In en, this message translates to:
  /// **'Ask about furniture, color matching, prices, or interior design.'**
  String get aiWelcome;

  /// No description provided for @aiExample.
  ///
  /// In en, this message translates to:
  /// **'For example: “What modern sofa fits a small apartment?”'**
  String get aiExample;

  /// No description provided for @aiThinking.
  ///
  /// In en, this message translates to:
  /// **'AI is thinking...'**
  String get aiThinking;

  /// No description provided for @aiInputHint.
  ///
  /// In en, this message translates to:
  /// **'Type your design question...'**
  String get aiInputHint;

  /// No description provided for @aiNotConfigured.
  ///
  /// In en, this message translates to:
  /// **'The AI assistant is not connected yet. Configure an approved AI service to enable replies.'**
  String get aiNotConfigured;

  /// No description provided for @allOrderFilters.
  ///
  /// In en, this message translates to:
  /// **'All'**
  String get allOrderFilters;

  /// No description provided for @noOrdersForStatus.
  ///
  /// In en, this message translates to:
  /// **'No {status} orders'**
  String noOrdersForStatus(String status);

  /// No description provided for @exploreFurnitureMessage.
  ///
  /// In en, this message translates to:
  /// **'Explore our collection and discover great furniture.'**
  String get exploreFurnitureMessage;

  /// No description provided for @startShopping.
  ///
  /// In en, this message translates to:
  /// **'Start shopping'**
  String get startShopping;

  /// No description provided for @freeGift.
  ///
  /// In en, this message translates to:
  /// **'FREE GIFT'**
  String get freeGift;

  /// No description provided for @orderItemsSummary.
  ///
  /// In en, this message translates to:
  /// **'{count} items: {names}'**
  String orderItemsSummary(int count, String names);

  /// No description provided for @orderTotal.
  ///
  /// In en, this message translates to:
  /// **'Total: RM {amount}'**
  String orderTotal(String amount);

  /// No description provided for @unknownProduct.
  ///
  /// In en, this message translates to:
  /// **'Item'**
  String get unknownProduct;

  /// No description provided for @statusConfirmed.
  ///
  /// In en, this message translates to:
  /// **'Confirmed'**
  String get statusConfirmed;

  /// No description provided for @catalogueMatches.
  ///
  /// In en, this message translates to:
  /// **'Matching items in our catalogue:'**
  String get catalogueMatches;

  /// No description provided for @catalogueNoMatches.
  ///
  /// In en, this message translates to:
  /// **'I couldn\'t find a matching product. Try a product name such as “sofa” or “barn lamp”.'**
  String get catalogueNoMatches;

  /// No description provided for @catalogueUnavailable.
  ///
  /// In en, this message translates to:
  /// **'Couldn\'t load the product catalogue. Check your connection and try again.'**
  String get catalogueUnavailable;

  /// No description provided for @cataloguePriceNote.
  ///
  /// In en, this message translates to:
  /// **'Prices are from the current UrbanNest catalogue.'**
  String get cataloguePriceNote;

  /// No description provided for @newEnquiry.
  ///
  /// In en, this message translates to:
  /// **'New enquiry'**
  String get newEnquiry;

  /// No description provided for @supportOnline.
  ///
  /// In en, this message translates to:
  /// **'Support is online'**
  String get supportOnline;

  /// No description provided for @supportOffline.
  ///
  /// In en, this message translates to:
  /// **'Support is offline — we will reply from 9 AM'**
  String get supportOffline;

  /// No description provided for @orderIssue.
  ///
  /// In en, this message translates to:
  /// **'Order issue'**
  String get orderIssue;

  /// No description provided for @productQuestion.
  ///
  /// In en, this message translates to:
  /// **'Product question'**
  String get productQuestion;

  /// No description provided for @deliveryTopic.
  ///
  /// In en, this message translates to:
  /// **'Delivery'**
  String get deliveryTopic;

  /// No description provided for @refundTopic.
  ///
  /// In en, this message translates to:
  /// **'Refund'**
  String get refundTopic;

  /// No description provided for @otherTopic.
  ///
  /// In en, this message translates to:
  /// **'Other'**
  String get otherTopic;

  /// No description provided for @tapToStartChatting.
  ///
  /// In en, this message translates to:
  /// **'Tap to start chatting'**
  String get tapToStartChatting;

  /// No description provided for @deletedMessage.
  ///
  /// In en, this message translates to:
  /// **'This message was deleted'**
  String get deletedMessage;

  /// No description provided for @photoAttachment.
  ///
  /// In en, this message translates to:
  /// **'[Photo]'**
  String get photoAttachment;

  /// No description provided for @urbanNestSupport.
  ///
  /// In en, this message translates to:
  /// **'UrbanNest Support'**
  String get urbanNestSupport;

  /// No description provided for @officialSupport.
  ///
  /// In en, this message translates to:
  /// **'Official Support'**
  String get officialSupport;

  /// No description provided for @chatWithSupport.
  ///
  /// In en, this message translates to:
  /// **'Chat with UrbanNest Support'**
  String get chatWithSupport;

  /// No description provided for @howCanWeHelp.
  ///
  /// In en, this message translates to:
  /// **'How can we help you today?'**
  String get howCanWeHelp;

  /// No description provided for @deleteForMe.
  ///
  /// In en, this message translates to:
  /// **'Delete for me'**
  String get deleteForMe;

  /// No description provided for @deleteForEveryone.
  ///
  /// In en, this message translates to:
  /// **'Delete for everyone'**
  String get deleteForEveryone;

  /// No description provided for @deleteMessage.
  ///
  /// In en, this message translates to:
  /// **'Delete message'**
  String get deleteMessage;

  /// No description provided for @deleteMessageConfirm.
  ///
  /// In en, this message translates to:
  /// **'Are you sure you want to delete this message?'**
  String get deleteMessageConfirm;

  /// No description provided for @photoFromGallery.
  ///
  /// In en, this message translates to:
  /// **'Photo from gallery'**
  String get photoFromGallery;

  /// No description provided for @takePhoto.
  ///
  /// In en, this message translates to:
  /// **'Take photo'**
  String get takePhoto;

  /// No description provided for @imageLoadFailed.
  ///
  /// In en, this message translates to:
  /// **'[Image failed to load]'**
  String get imageLoadFailed;

  /// No description provided for @seen.
  ///
  /// In en, this message translates to:
  /// **'Seen'**
  String get seen;

  /// No description provided for @sendPhoto.
  ///
  /// In en, this message translates to:
  /// **'Send photo'**
  String get sendPhoto;

  /// No description provided for @orderSummaryLine.
  ///
  /// In en, this message translates to:
  /// **'Order #{number} · Total: RM {amount} · {status}'**
  String orderSummaryLine(String number, String amount, String status);

  /// No description provided for @supportHours.
  ///
  /// In en, this message translates to:
  /// **'Support replies within business hours (9 AM – 6 PM)'**
  String get supportHours;

  /// No description provided for @supportMessagePrefix.
  ///
  /// In en, this message translates to:
  /// **'Hi, I need help with: '**
  String get supportMessagePrefix;

  /// No description provided for @whereIsMyOrder.
  ///
  /// In en, this message translates to:
  /// **'Where is my order?'**
  String get whereIsMyOrder;

  /// No description provided for @returnItemRequest.
  ///
  /// In en, this message translates to:
  /// **'I want to return an item'**
  String get returnItemRequest;

  /// No description provided for @today.
  ///
  /// In en, this message translates to:
  /// **'Today'**
  String get today;

  /// No description provided for @yesterday.
  ///
  /// In en, this message translates to:
  /// **'Yesterday'**
  String get yesterday;

  /// No description provided for @deleteMessageFailed.
  ///
  /// In en, this message translates to:
  /// **'Could not delete the message'**
  String get deleteMessageFailed;

  /// No description provided for @orderTotalStatus.
  ///
  /// In en, this message translates to:
  /// **'Total: RM {amount} · {status}'**
  String orderTotalStatus(String amount, String status);

  /// No description provided for @deleteReview.
  ///
  /// In en, this message translates to:
  /// **'Delete review'**
  String get deleteReview;

  /// No description provided for @deleteReviewConfirm.
  ///
  /// In en, this message translates to:
  /// **'Are you sure you want to delete your review?'**
  String get deleteReviewConfirm;

  /// No description provided for @claimFreeGift.
  ///
  /// In en, this message translates to:
  /// **'Claim free gift'**
  String get claimFreeGift;

  /// No description provided for @selectAddress.
  ///
  /// In en, this message translates to:
  /// **'Select address'**
  String get selectAddress;

  /// No description provided for @productNotFound.
  ///
  /// In en, this message translates to:
  /// **'Product not found'**
  String get productNotFound;

  /// No description provided for @standardColor.
  ///
  /// In en, this message translates to:
  /// **'Standard Color'**
  String get standardColor;

  /// No description provided for @invalidVoucherCode.
  ///
  /// In en, this message translates to:
  /// **'Invalid voucher code “{code}”.'**
  String invalidVoucherCode(String code);

  /// No description provided for @voucherDisabled.
  ///
  /// In en, this message translates to:
  /// **'Voucher “{code}” is currently disabled.'**
  String voucherDisabled(String code);

  /// No description provided for @voucherMinSpend.
  ///
  /// In en, this message translates to:
  /// **'Minimum spend of RM {amount} is required.'**
  String voucherMinSpend(String amount);

  /// No description provided for @voucherApplied.
  ///
  /// In en, this message translates to:
  /// **'Voucher {code} applied successfully! ({detail})'**
  String voucherApplied(String code, String detail);

  /// No description provided for @giftClaimed.
  ///
  /// In en, this message translates to:
  /// **'Gift claimed! Order #{number} is pending.'**
  String giftClaimed(String number);

  /// No description provided for @claimGiftFailed.
  ///
  /// In en, this message translates to:
  /// **'Could not claim the gift. Please try again.'**
  String get claimGiftFailed;

  /// No description provided for @selectColorPrompt.
  ///
  /// In en, this message translates to:
  /// **'Please select: {color}'**
  String selectColorPrompt(String color);

  /// No description provided for @immersive360Title.
  ///
  /// In en, this message translates to:
  /// **'Immersive 360° experience'**
  String get immersive360Title;

  /// No description provided for @immersive360Description.
  ///
  /// In en, this message translates to:
  /// **'Inspect this furniture in the 3D studio viewer with dimensions and angle presets.'**
  String get immersive360Description;

  /// No description provided for @orderStatusLabel.
  ///
  /// In en, this message translates to:
  /// **'Order Status'**
  String get orderStatusLabel;

  /// No description provided for @locked.
  ///
  /// In en, this message translates to:
  /// **'Locked'**
  String get locked;

  /// No description provided for @orderItemsLabel.
  ///
  /// In en, this message translates to:
  /// **'Order Items'**
  String get orderItemsLabel;

  /// No description provided for @quantityPrice.
  ///
  /// In en, this message translates to:
  /// **'Qty: {quantity} · RM {price}'**
  String quantityPrice(String quantity, String price);

  /// No description provided for @trackingHistory.
  ///
  /// In en, this message translates to:
  /// **'Tracking History'**
  String get trackingHistory;

  /// No description provided for @orderPlaced.
  ///
  /// In en, this message translates to:
  /// **'Order Placed'**
  String get orderPlaced;

  /// No description provided for @orderReceived.
  ///
  /// In en, this message translates to:
  /// **'Your order has been received'**
  String get orderReceived;

  /// No description provided for @contactSupportOrder.
  ///
  /// In en, this message translates to:
  /// **'Contact Support regarding this order'**
  String get contactSupportOrder;

  /// No description provided for @cancelGiftOrder.
  ///
  /// In en, this message translates to:
  /// **'Cancel Gift Order'**
  String get cancelGiftOrder;

  /// No description provided for @cancelOrderRefundRequest.
  ///
  /// In en, this message translates to:
  /// **'Cancel Order & Request Refund'**
  String get cancelOrderRefundRequest;

  /// No description provided for @viewCreditNote.
  ///
  /// In en, this message translates to:
  /// **'View Credit Note / Sales Return'**
  String get viewCreditNote;

  /// No description provided for @itemsToLevelUp.
  ///
  /// In en, this message translates to:
  /// **'{count} more items to level up!'**
  String itemsToLevelUp(int count);

  /// No description provided for @highestTierReached.
  ///
  /// In en, this message translates to:
  /// **'🌟 Highest VIP Tier Reached!'**
  String get highestTierReached;

  /// No description provided for @upgradeVouchers.
  ///
  /// In en, this message translates to:
  /// **'Upgrade Vouchers'**
  String get upgradeVouchers;

  /// No description provided for @rewardsSection.
  ///
  /// In en, this message translates to:
  /// **'Rewards'**
  String get rewardsSection;

  /// No description provided for @giftComingSoon.
  ///
  /// In en, this message translates to:
  /// **'Gift coming soon'**
  String get giftComingSoon;

  /// No description provided for @membershipTermsTitle.
  ///
  /// In en, this message translates to:
  /// **'Membership Tier Terms & Conditions'**
  String get membershipTermsTitle;

  /// No description provided for @rewardsOverview.
  ///
  /// In en, this message translates to:
  /// **'UrbanNest Rewards Overview'**
  String get rewardsOverview;

  /// No description provided for @tierColumn.
  ///
  /// In en, this message translates to:
  /// **'Tier'**
  String get tierColumn;

  /// No description provided for @nameColumn.
  ///
  /// In en, this message translates to:
  /// **'Name'**
  String get nameColumn;

  /// No description provided for @itemsRequiredColumn.
  ///
  /// In en, this message translates to:
  /// **'Items Required'**
  String get itemsRequiredColumn;

  /// No description provided for @privacyPolicyContent.
  ///
  /// In en, this message translates to:
  /// **'1. Data Collection: We collect account details (name, email) and shipping addresses to process furniture orders.\n\n2. Usage: Information is used solely for order delivery, payment verification, and customer service.\n\n3. Security: Transactions and sensitive data are protected using Supabase Auth and SSL.\n\n4. Control: You may edit or delete your personal data in your profile settings.'**
  String get privacyPolicyContent;

  /// No description provided for @termsContent.
  ///
  /// In en, this message translates to:
  /// **'1. Orders: Orders are subject to product availability and confirmed payment.\n\n2. Delivery: Delivery times are estimates and may vary by location.\n\n3. Returns: Cancellation and refund eligibility depends on the order status and our return policy.\n\n4. Rewards: Vouchers and tier gifts are for the account holder and may be subject to eligibility requirements.'**
  String get termsContent;

  /// No description provided for @topUpAmountLimit.
  ///
  /// In en, this message translates to:
  /// **'Enter an amount from RM {min} to RM {max}.'**
  String topUpAmountLimit(String min, String max);

  /// No description provided for @newPromoVoucherWithCode.
  ///
  /// In en, this message translates to:
  /// **'New Promo Voucher: {code}'**
  String newPromoVoucherWithCode(String code);

  /// No description provided for @promoVoucherBody.
  ///
  /// In en, this message translates to:
  /// **'Use code {code} to get RM {amount} off your next purchase!'**
  String promoVoucherBody(String code, String amount);

  /// No description provided for @eInvoice.
  ///
  /// In en, this message translates to:
  /// **'E-Invoice'**
  String get eInvoice;

  /// No description provided for @orderUpdateWithId.
  ///
  /// In en, this message translates to:
  /// **'Order {id} update'**
  String orderUpdateWithId(String id);

  /// No description provided for @orderStatusBody.
  ///
  /// In en, this message translates to:
  /// **'Your order is now {status}.'**
  String orderStatusBody(String status);

  /// No description provided for @allNotificationsRead.
  ///
  /// In en, this message translates to:
  /// **'All notifications marked as read'**
  String get allNotificationsRead;

  /// No description provided for @orderWithId.
  ///
  /// In en, this message translates to:
  /// **'Order {id}'**
  String orderWithId(String id);

  /// No description provided for @orderNotFound.
  ///
  /// In en, this message translates to:
  /// **'Order not found'**
  String get orderNotFound;

  /// No description provided for @claimRewardAction.
  ///
  /// In en, this message translates to:
  /// **'CLAIM'**
  String get claimRewardAction;

  /// No description provided for @claimedRewardStatus.
  ///
  /// In en, this message translates to:
  /// **'CLAIMED'**
  String get claimedRewardStatus;

  /// No description provided for @unavailableRewardStatus.
  ///
  /// In en, this message translates to:
  /// **'UNAVAILABLE'**
  String get unavailableRewardStatus;

  /// No description provided for @membershipTermsBody.
  ///
  /// In en, this message translates to:
  /// **'• All members join the UrbanNest Rewards Club when they create an account, starting at Tier 1 (Urban Seeker).\n• Tiers depend on furniture items bought in completed orders.\n• Cancelled or refunded orders do not count towards progress.\n• Tier gifts can be claimed in a free order with free delivery.\n• Vouchers are non-transferable and can be used once per member.\n• If a gift order is cancelled, its stock and claim become available again.'**
  String get membershipTermsBody;

  /// No description provided for @availableMemberRewards.
  ///
  /// In en, this message translates to:
  /// **'Available Member Rewards'**
  String get availableMemberRewards;

  /// No description provided for @selectVoucher.
  ///
  /// In en, this message translates to:
  /// **'Select'**
  String get selectVoucher;

  /// No description provided for @removeVoucher.
  ///
  /// In en, this message translates to:
  /// **'Remove'**
  String get removeVoucher;

  /// No description provided for @voucherMinSpendMet.
  ///
  /// In en, this message translates to:
  /// **'Minimum spend met (RM {amount})'**
  String voucherMinSpendMet(String amount);

  /// No description provided for @voucherFixedDiscount.
  ///
  /// In en, this message translates to:
  /// **'RM {amount} off'**
  String voucherFixedDiscount(String amount);

  /// No description provided for @voucherPercentDiscount.
  ///
  /// In en, this message translates to:
  /// **'{amount}% off'**
  String voucherPercentDiscount(String amount);

  /// No description provided for @voucherFreeShipping.
  ///
  /// In en, this message translates to:
  /// **'Free delivery'**
  String get voucherFreeShipping;

  /// No description provided for @voucherMinimumSpend.
  ///
  /// In en, this message translates to:
  /// **'Minimum spend RM {amount}'**
  String voucherMinimumSpend(String amount);

  /// No description provided for @voucherRemoved.
  ///
  /// In en, this message translates to:
  /// **'Voucher removed'**
  String get voucherRemoved;

  /// No description provided for @voucherTierRequirement.
  ///
  /// In en, this message translates to:
  /// **'This reward needs {required} purchased items. Your completed order total is {current}.'**
  String voucherTierRequirement(int required, int current);

  /// No description provided for @reviewCountSummary.
  ///
  /// In en, this message translates to:
  /// **'Based on {count} reviews'**
  String reviewCountSummary(int count);

  /// No description provided for @noDescriptionAvailable.
  ///
  /// In en, this message translates to:
  /// **'No description available for this product.'**
  String get noDescriptionAvailable;

  /// No description provided for @specifications.
  ///
  /// In en, this message translates to:
  /// **'Specifications'**
  String get specifications;

  /// No description provided for @width.
  ///
  /// In en, this message translates to:
  /// **'Width'**
  String get width;

  /// No description provided for @height.
  ///
  /// In en, this message translates to:
  /// **'Height'**
  String get height;

  /// No description provided for @depth.
  ///
  /// In en, this message translates to:
  /// **'Depth'**
  String get depth;

  /// No description provided for @weight.
  ///
  /// In en, this message translates to:
  /// **'Weight'**
  String get weight;

  /// No description provided for @outOfStock.
  ///
  /// In en, this message translates to:
  /// **'Out of stock'**
  String get outOfStock;

  /// No description provided for @addedToCart.
  ///
  /// In en, this message translates to:
  /// **'Added'**
  String get addedToCart;

  /// No description provided for @showMore.
  ///
  /// In en, this message translates to:
  /// **'Read more'**
  String get showMore;

  /// No description provided for @showLess.
  ///
  /// In en, this message translates to:
  /// **'Show less'**
  String get showLess;

  /// No description provided for @orderStatusUpdatedBy.
  ///
  /// In en, this message translates to:
  /// **'Order status updated to {status}.'**
  String orderStatusUpdatedBy(String status);

  /// No description provided for @orderCancelledRestocked.
  ///
  /// In en, this message translates to:
  /// **'Order cancelled. Stock has been restored.'**
  String get orderCancelledRestocked;

  /// No description provided for @voucherInvalidWithCode.
  ///
  /// In en, this message translates to:
  /// **'Invalid voucher code “{code}”.'**
  String voucherInvalidWithCode(String code);

  /// No description provided for @voucherDisabledWithCode.
  ///
  /// In en, this message translates to:
  /// **'Voucher “{code}” is currently disabled.'**
  String voucherDisabledWithCode(String code);

  /// No description provided for @voucherAppliedToast.
  ///
  /// In en, this message translates to:
  /// **'Voucher {code} applied successfully ({detail}).'**
  String voucherAppliedToast(String code, String detail);

  /// No description provided for @voucherReadyToUse.
  ///
  /// In en, this message translates to:
  /// **'Ready to use'**
  String get voucherReadyToUse;

  /// No description provided for @freeGiftDelivery.
  ///
  /// In en, this message translates to:
  /// **'Free gift. Free delivery.'**
  String get freeGiftDelivery;

  /// No description provided for @homeDeliveryAvailable.
  ///
  /// In en, this message translates to:
  /// **'Home delivery available'**
  String get homeDeliveryAvailable;

  /// No description provided for @verifiedBuyer.
  ///
  /// In en, this message translates to:
  /// **'Verified Buyer'**
  String get verifiedBuyer;

  /// No description provided for @reviewAuthorYou.
  ///
  /// In en, this message translates to:
  /// **'YOU'**
  String get reviewAuthorYou;

  /// No description provided for @cancelGiftOrderConfirm.
  ///
  /// In en, this message translates to:
  /// **'Cancel this gift order? Stock will be restored and you can claim the reward again.'**
  String get cancelGiftOrderConfirm;

  /// No description provided for @cancelOrderRefundConfirm.
  ///
  /// In en, this message translates to:
  /// **'Cancel this order? The full amount will be refunded to your UrbanNest Wallet and a credit note will be issued.'**
  String get cancelOrderRefundConfirm;

  /// No description provided for @cancelOrderAction.
  ///
  /// In en, this message translates to:
  /// **'Yes, Cancel'**
  String get cancelOrderAction;

  /// No description provided for @no.
  ///
  /// In en, this message translates to:
  /// **'No'**
  String get no;

  /// No description provided for @directCheckoutTitle.
  ///
  /// In en, this message translates to:
  /// **'Direct Checkout ({count} items)'**
  String directCheckoutTitle(int count);

  /// No description provided for @walletPaymentTitle.
  ///
  /// In en, this message translates to:
  /// **'UrbanNest Wallet Balance'**
  String get walletPaymentTitle;

  /// No description provided for @payFromWallet.
  ///
  /// In en, this message translates to:
  /// **'Pay directly using your wallet balance'**
  String get payFromWallet;

  /// No description provided for @colorAndQuantity.
  ///
  /// In en, this message translates to:
  /// **'Color: {color} · Qty: {quantity}'**
  String colorAndQuantity(String color, int quantity);

  /// No description provided for @quantityOnly.
  ///
  /// In en, this message translates to:
  /// **'Qty: {quantity}'**
  String quantityOnly(int quantity);

  /// No description provided for @secureCheckoutTitle.
  ///
  /// In en, this message translates to:
  /// **'Secure Checkout ({types} products, {quantity} items)'**
  String secureCheckoutTitle(int types, int quantity);

  /// No description provided for @enterVoucherCodePrompt.
  ///
  /// In en, this message translates to:
  /// **'Please enter a voucher code.'**
  String get enterVoucherCodePrompt;

  /// No description provided for @voucherAlreadyUsed.
  ///
  /// In en, this message translates to:
  /// **'This voucher has already been used.'**
  String get voucherAlreadyUsed;

  /// No description provided for @claimRewardBeforeUse.
  ///
  /// In en, this message translates to:
  /// **'Claim this reward from Member Rewards before using it.'**
  String get claimRewardBeforeUse;

  /// No description provided for @insufficientBalanceTopUp.
  ///
  /// In en, this message translates to:
  /// **'Insufficient wallet balance. Please top up.'**
  String get insufficientBalanceTopUp;

  /// No description provided for @pleaseLoginToPurchase.
  ///
  /// In en, this message translates to:
  /// **'Please log in before purchasing.'**
  String get pleaseLoginToPurchase;

  /// No description provided for @dragRotateZoom.
  ///
  /// In en, this message translates to:
  /// **'Drag to rotate · Pinch to zoom'**
  String get dragRotateZoom;

  /// No description provided for @colorOption.
  ///
  /// In en, this message translates to:
  /// **'Color: {color}'**
  String colorOption(String color);

  /// No description provided for @favorite.
  ///
  /// In en, this message translates to:
  /// **'Favorite'**
  String get favorite;

  /// No description provided for @switchedToColor.
  ///
  /// In en, this message translates to:
  /// **'Switched to {color}'**
  String switchedToColor(String color);

  /// No description provided for @modelCouldNotLoad.
  ///
  /// In en, this message translates to:
  /// **'The 3D model could not be loaded. Try reloading.'**
  String get modelCouldNotLoad;

  /// No description provided for @previewReloadHint.
  ///
  /// In en, this message translates to:
  /// **'Preview not loading? Reload the 3D model.'**
  String get previewReloadHint;

  /// No description provided for @reloadModel.
  ///
  /// In en, this message translates to:
  /// **'Reload 3D model'**
  String get reloadModel;

  /// No description provided for @angleFront.
  ///
  /// In en, this message translates to:
  /// **'Front'**
  String get angleFront;

  /// No description provided for @angleThreeQuarter.
  ///
  /// In en, this message translates to:
  /// **'3/4 Angle'**
  String get angleThreeQuarter;

  /// No description provided for @angleSide.
  ///
  /// In en, this message translates to:
  /// **'Side'**
  String get angleSide;

  /// No description provided for @angleBack.
  ///
  /// In en, this message translates to:
  /// **'Back'**
  String get angleBack;

  /// No description provided for @productDimensions.
  ///
  /// In en, this message translates to:
  /// **'Product Dimensions'**
  String get productDimensions;

  /// No description provided for @addedToWishlist.
  ///
  /// In en, this message translates to:
  /// **'Added to wishlist.'**
  String get addedToWishlist;

  /// No description provided for @failedToUpdateWishlist.
  ///
  /// In en, this message translates to:
  /// **'Could not update wishlist.'**
  String get failedToUpdateWishlist;

  /// No description provided for @orderItemsCompact.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{# item} other{# items}} · {names}'**
  String orderItemsCompact(int count, String names);

  /// No description provided for @orderAmountCompact.
  ///
  /// In en, this message translates to:
  /// **'RM {amount}'**
  String orderAmountCompact(String amount);

  /// No description provided for @orderDetailsShort.
  ///
  /// In en, this message translates to:
  /// **'Details'**
  String get orderDetailsShort;

  /// No description provided for @orderPlacedToast.
  ///
  /// In en, this message translates to:
  /// **'Order {number} placed successfully.'**
  String orderPlacedToast(String number);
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
      <String>['en', 'ms', 'zh'].contains(locale.languageCode);

  @override
  bool shouldReload(_AppLocalizationsDelegate old) => false;
}

AppLocalizations lookupAppLocalizations(Locale locale) {
  // Lookup logic when only language code is specified.
  switch (locale.languageCode) {
    case 'en':
      return AppLocalizationsEn();
    case 'ms':
      return AppLocalizationsMs();
    case 'zh':
      return AppLocalizationsZh();
  }

  throw FlutterError(
      'AppLocalizations.delegate failed to load unsupported locale "$locale". This is likely '
      'an issue with the localizations generation tool. Please file an issue '
      'on GitHub with a reproducible sample app and the gen-l10n configuration '
      'that was used.');
}
