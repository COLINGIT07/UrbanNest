// ignore: unused_import
import 'package:intl/intl.dart' as intl;
import 'app_localizations.dart';

// ignore_for_file: type=lint

/// The translations for English (`en`).
class AppLocalizationsEn extends AppLocalizations {
  AppLocalizationsEn([String locale = 'en']) : super(locale);

  @override
  String get appTitle => 'UrbanNest';

  @override
  String get home => 'Home';

  @override
  String get shoppingCart => 'Shopping Cart';

  @override
  String get orders => 'Orders';

  @override
  String get rewards => 'Rewards';

  @override
  String get profile => 'Profile';

  @override
  String get loginRegister => 'Login / Register';

  @override
  String get signInRequired => 'Sign In Required';

  @override
  String get pleaseSignInToContinue => 'Please sign in to access this feature.';

  @override
  String get signIn => 'Sign In';

  @override
  String get signUp => 'Sign Up';

  @override
  String get deliveryAddresses => 'Delivery Addresses';

  @override
  String get addAddress => 'Add New Address';

  @override
  String get editAddress => 'Edit Shipping Address';

  @override
  String get saveAddress => 'Save Address';

  @override
  String get saveChanges => 'Save Changes';

  @override
  String get addressLine => 'Address Line';

  @override
  String get postcode => 'Postcode';

  @override
  String get addressSchemaUpdateRequired =>
      'Apply the address database migration in Supabase, then try again.';

  @override
  String get label => 'Label';

  @override
  String get optional => 'Optional';

  @override
  String get addressHomeLabel => 'Home';

  @override
  String get addressOfficeLabel => 'Office';

  @override
  String get addressApartmentLabel => 'Apartment';

  @override
  String get addressOtherLabel => 'Other';

  @override
  String get recipientName => 'Recipient name';

  @override
  String get contactNumber => 'Contact number';

  @override
  String get city => 'City';

  @override
  String get state => 'State';

  @override
  String get customAddressLabelHint => 'Custom label (e.g. My Studio)';

  @override
  String get recipientNameRequired => 'Recipient name is required';

  @override
  String get chooseState => 'Choose a state';

  @override
  String get chooseCity => 'Choose a city';

  @override
  String get selectStateFirst => 'Select a state first';

  @override
  String get cityRequired => 'City is required';

  @override
  String get stateRequired => 'State is required';

  @override
  String get streetAddressHint =>
      'Street address, house/unit number, building...';

  @override
  String get digits => 'digits';

  @override
  String get postcodeExample => 'e.g. 50450';

  @override
  String get selectLanguage => 'Select Language';

  @override
  String get language => 'Language';

  @override
  String get english => 'English';

  @override
  String get chinese => 'Chinese';

  @override
  String get malay => 'Malay';

  @override
  String get cartEmpty => 'Your cart is empty';

  @override
  String get cartEmptyDesc =>
      'Explore our modern furniture catalog and add items to your cart.';

  @override
  String get checkout => 'Checkout';

  @override
  String get total => 'Total';

  @override
  String get subtotal => 'Subtotal';

  @override
  String get deliveryFee => 'Delivery Fee';

  @override
  String get applyVoucher => 'Apply Voucher';

  @override
  String get cancel => 'Cancel';

  @override
  String get confirm => 'Confirm';

  @override
  String get retry => 'Retry';

  @override
  String get failedToLoadCart => 'Failed to load cart items';

  @override
  String get myProfile => 'My Profile';

  @override
  String get adminDashboard => 'Admin Dashboard';

  @override
  String get logout => 'Log Out';

  @override
  String get theme => 'Theme';

  @override
  String get dark => 'Dark';

  @override
  String get light => 'Light';

  @override
  String get classicGold => 'Classic Gold';

  @override
  String get emeraldNight => 'Emerald Night';

  @override
  String get oceanBlue => 'Ocean Blue';

  @override
  String get rosePlum => 'Rose Plum';

  @override
  String get terracotta => 'Terracotta';

  @override
  String get forest => 'Forest';

  @override
  String get oceanLight => 'Ocean Light';

  @override
  String get shopByCategory => 'Shop by category';

  @override
  String get seeAll => 'See All';

  @override
  String get tapTileToBrowse => 'Tap a tile to browse furniture';

  @override
  String get trendingProducts => 'Trending Products';

  @override
  String get hot => 'HOT';

  @override
  String get searchFurniture => 'Search furniture, decor...';

  @override
  String get allFurniture => 'All Furniture';

  @override
  String get noFurnitureCategory => 'No furniture available in this category.';

  @override
  String get addToCart => 'Add to Cart';

  @override
  String get buyNow => 'Buy Now';

  @override
  String get description => 'Description';

  @override
  String get reviews => 'Reviews';

  @override
  String get writeAReview => 'Write a Review';

  @override
  String get editYourReview => 'Edit Your Review';

  @override
  String get viewIn3D => 'View in 3D';

  @override
  String get viewInAR => 'View in AR';

  @override
  String get memberVouchers => 'Member Vouchers';

  @override
  String get enterVoucherCode => 'Enter Voucher Code';

  @override
  String get apply => 'Apply';

  @override
  String get noAvailableVouchers => 'No available vouchers';

  @override
  String get applied => 'APPLIED';

  @override
  String needMoreToUnlock(Object amount) {
    return 'Need RM $amount more to unlock';
  }

  @override
  String minSpendMet(Object amount) {
    return '✓ Minimum spend met (RM $amount)';
  }

  @override
  String get shippingAddress => 'Shipping Address';

  @override
  String get change => 'Change';

  @override
  String get paymentMethod => 'Payment Method';

  @override
  String get confirmAndPlaceOrder => 'Confirm & Place Order';

  @override
  String get totalAmountToPay => 'Total Amount to Pay:';

  @override
  String get freeDelivery => 'FREE';

  @override
  String voucherDiscount(Object code) {
    return 'Voucher Discount ($code)';
  }

  @override
  String get deleteAddress => 'Delete Address';

  @override
  String get deleteAddressConfirm =>
      'Are you sure you want to delete this address?';

  @override
  String get delete => 'Delete';

  @override
  String get mainAddress => 'MAIN';

  @override
  String get setAsMain => 'Set as main';

  @override
  String get editProfileAndSecurity => 'Edit Profile & Security';

  @override
  String get personalInformation => 'Personal Information';

  @override
  String get fullName => 'Full Name';

  @override
  String get phoneNumber => 'Phone Number';

  @override
  String get dateOfBirth => 'Date of Birth';

  @override
  String get security => 'Security';

  @override
  String get sendPasswordResetEmail => 'Send Password Reset Email';

  @override
  String get topUp => 'Top Up';

  @override
  String get urbanNestBalanceTopUp => 'UrbanNest Balance Top Up';

  @override
  String get selectTopUpAmount => 'Select Top Up Amount';

  @override
  String get customAmount => 'Custom Amount';

  @override
  String get proceedToPayment => 'Proceed to Payment';

  @override
  String get helpAndSupport => 'Help & Support';

  @override
  String get liveChatSupport => 'Live Chat Support';

  @override
  String get emailSupport => 'Email Support';

  @override
  String get myOrders => 'My Orders';

  @override
  String get myWishlist => 'My Wishlist';

  @override
  String get yourWishlistIsEmpty => 'Your Wishlist is empty';

  @override
  String get myVouchersAndRewards => 'My Vouchers & Rewards';

  @override
  String get pushNotifications => 'Push Notifications';

  @override
  String get privacyPolicy => 'Privacy Policy';

  @override
  String get termsAndConditions => 'Terms & Conditions';

  @override
  String get aboutUrbanNest => 'About UrbanNest';

  @override
  String get close => 'Close';

  @override
  String get liveStylishLiveBetter => 'Live Stylish. Live Better.';

  @override
  String get welcomeBack => 'Welcome Back';

  @override
  String get email => 'Email';

  @override
  String get password => 'Password';

  @override
  String get confirmPassword => 'Confirm Password';

  @override
  String get passwordRuleLength => '8+ characters';

  @override
  String get passwordRuleUppercase => 'Uppercase letter';

  @override
  String get passwordRuleLowercase => 'Lowercase letter';

  @override
  String get passwordRuleNumber => 'Number';

  @override
  String get passwordRuleSymbol => 'Symbol';

  @override
  String get passwordRequirementsError =>
      'Meet all password requirements before continuing.';

  @override
  String get malaysiaPhoneInvalid => 'Enter 9 or 10 digits after +60.';

  @override
  String get forgotPassword => 'Forgot Password?';

  @override
  String get dontHaveAccount => 'Don\'t have an account? Sign Up';

  @override
  String get alreadyHaveAccount => 'Already have an account? Sign In';

  @override
  String get resetPassword => 'Reset Password';

  @override
  String get enterEmailToReset =>
      'Enter your email to receive a password reset link.';

  @override
  String get sendResetLink => 'Send Reset Link';

  @override
  String get backToLogin => 'Back to Login';

  @override
  String get statusPending => 'Pending';

  @override
  String get statusProcessing => 'Processing';

  @override
  String get statusShipped => 'Shipped';

  @override
  String get statusDelivered => 'Delivered';

  @override
  String get statusCancelled => 'Cancelled';

  @override
  String get statusRejected => 'Rejected';

  @override
  String get statusRefunded => 'Refunded';

  @override
  String get catChairs => 'Chairs';

  @override
  String get catTables => 'Tables';

  @override
  String get catSofas => 'Sofas';

  @override
  String get catBeds => 'Beds';

  @override
  String get catLighting => 'Lighting';

  @override
  String get catDecor => 'Decor';

  @override
  String get catStorage => 'Storage';

  @override
  String get adminConsole => 'Admin Console';

  @override
  String get storeControlCenter => 'UrbanNest Store Control Center';

  @override
  String get totalSales => 'Total Sales';

  @override
  String get totalOrders => 'Total Orders';

  @override
  String get totalProducts => 'Total Products';

  @override
  String get totalUsers => 'Total Users';

  @override
  String get dashboard => 'Dashboard';

  @override
  String get manageProducts => 'Products';

  @override
  String get manageOrders => 'Orders';

  @override
  String get manageUsers => 'Users';

  @override
  String get manageVouchers => 'Vouchers';

  @override
  String get settings => 'Settings';

  @override
  String get addNewProduct => 'Add New Product';

  @override
  String get editProduct => 'Edit Product';

  @override
  String get productName => 'Product Name';

  @override
  String get price => 'Price';

  @override
  String get stock => 'Stock';

  @override
  String get category => 'Category';

  @override
  String get save => 'Save';

  @override
  String get status => 'Status';

  @override
  String get actions => 'Actions';

  @override
  String get search => 'Search';

  @override
  String get filter => 'Filter';

  @override
  String get all => 'All';

  @override
  String get orderTracking => 'Order Tracking';

  @override
  String get deliveryStatus => 'Delivery Status';

  @override
  String get trackOrder => 'Track Order';

  @override
  String get estimatedDelivery => 'Estimated Delivery';

  @override
  String get orderID => 'Order ID';

  @override
  String get items => 'Items';

  @override
  String get viewDetails => 'View Details';

  @override
  String get notifications => 'Notifications';

  @override
  String get markAllAsRead => 'Mark all as read';

  @override
  String get noNotifications => 'No notifications yet';

  @override
  String get messages => 'Messages';

  @override
  String get typeAMessage => 'Type a message...';

  @override
  String get send => 'Send';

  @override
  String get contactSupport => 'Contact Support';

  @override
  String get subject => 'Subject';

  @override
  String get message => 'Message';

  @override
  String get submit => 'Submit';

  @override
  String get checkDelivery => 'Check Delivery';

  @override
  String get enterPostcodeToCheck =>
      'Enter postcode to check delivery availability.';

  @override
  String get availableForDelivery => 'Available for Delivery';

  @override
  String get notAvailableForDelivery => 'Not Available for Delivery';

  @override
  String get model3DViewer => '3D Model Viewer';

  @override
  String get arViewer => 'AR Viewer';

  @override
  String get rotate360 => 'Rotate 360°';

  @override
  String get tapToPlaceInRoom => 'Tap to place furniture in your room';

  @override
  String get pushNotificationsSub => 'Receive order updates & promotions';

  @override
  String get appLanguage => 'App Language';

  @override
  String get colorTheme => 'Color Theme';

  @override
  String get darkThemes => 'Dark Themes';

  @override
  String get lightThemes => 'Light Themes';

  @override
  String get privacyPolicyTitle => 'UrbanNest Privacy Policy:';

  @override
  String get termsOfService => 'Terms of Service';

  @override
  String get termsOfServiceTitle => 'UrbanNest Terms of Service:';

  @override
  String get repliesWithin1Day => 'Replies within 1 business day';

  @override
  String get notificationsEnabled => 'Notifications enabled';

  @override
  String get notificationsDisabled => 'Notifications disabled';

  @override
  String get welcomeGuest => 'Welcome, Guest!';

  @override
  String get guestLoginPrompt =>
      'Log in or register to manage orders, wishlist, delivery addresses, and chat with admin.';

  @override
  String get registerAccount => 'Register Account';

  @override
  String get urbanNestWallet => 'UrbanNest Wallet';

  @override
  String get topUpViaPaypal => 'Top Up via PayPal';

  @override
  String topUpSuccess(Object amount) {
    return 'Successfully added RM $amount to your wallet!';
  }

  @override
  String get topUpFailed => 'Top up failed';

  @override
  String get rewardsAndTiers => 'UrbanNest Rewards & Member Tiers 🌟';

  @override
  String get wishlist => 'Wishlist';

  @override
  String get topUpNow => 'Top Up Now';

  @override
  String get totalTopUpAmount => 'Total Top Up Amount';

  @override
  String get enterPreferredAmount => 'Enter your preferred amount';

  @override
  String get amountLimitHint =>
      'Enter the amount between RM 10.00 and RM 500.00';

  @override
  String get paySecurelyPaypal => 'Pay securely with PayPal';

  @override
  String get paymentCancelledFailed => 'Payment cancelled or failed';

  @override
  String get noOrdersYet => 'No orders yet';

  @override
  String get pleaseLoginWishlist => 'Please login to view your wishlist';

  @override
  String get loginNow => 'Login Now';

  @override
  String get removedFromWishlist => 'Removed from Wishlist';

  @override
  String get searchFurnitureHint => 'Search furniture (e.g. sofa, chair)...';

  @override
  String get catOutdoor => 'Outdoor Furniture';

  @override
  String get catTvStands => 'TV Stands';

  @override
  String get catBookshelves => 'Bookshelves';

  @override
  String get selectAll => 'Select All';

  @override
  String cartTypeAndQuantity(int types, int quantity) {
    return 'Product types: $types · Units: $quantity';
  }

  @override
  String get deliveryAndInstallation => 'Delivery & Installation';

  @override
  String proceedToCheckoutCount(int count) {
    return 'Proceed to Checkout ($count product types)';
  }

  @override
  String get selectItemsToCheckout => 'Select items to checkout';

  @override
  String get selectAtLeastOneCartItem =>
      'Please select at least one item to checkout';

  @override
  String get voucherAvailable => '🎁 Member voucher available! Tap to apply';

  @override
  String get applyVoucherOrRewards => 'Apply voucher / member rewards';

  @override
  String get voucherLabel => 'Voucher: ';

  @override
  String get freeShipping => '(Free shipping)';

  @override
  String get selectShippingAddress => 'Select shipping address';

  @override
  String get selectedShippingAddress => 'Selected shipping address';

  @override
  String get addNewAddress => '+ Add new address';

  @override
  String get addShippingAddress => '+ Add shipping address';

  @override
  String postcodeWithValue(String postcode) {
    return 'Postcode: $postcode';
  }

  @override
  String walletBalanceStatus(String amount, String status) {
    return 'Wallet balance: RM $amount · $status';
  }

  @override
  String get walletSufficient => 'Sufficient for this order';

  @override
  String get walletInsufficient => 'Not enough for this order';

  @override
  String get addShippingAddressToContinue =>
      'Add a shipping address to continue';

  @override
  String get addAddressToContinue => 'Add address to continue';

  @override
  String subtotalBreakdown(int types, int quantity) {
    return 'Subtotal ($types types, $quantity items)';
  }

  @override
  String get totalAmountToPayLabel => 'Total amount to pay:';

  @override
  String get aiDesigner => 'UrbanNest AI Designer';

  @override
  String get clearChat => 'Clear chat';

  @override
  String get aiWelcome =>
      'Ask about furniture, color matching, prices, or interior design.';

  @override
  String get aiExample =>
      'For example: “What modern sofa fits a small apartment?”';

  @override
  String get aiThinking => 'AI is thinking...';

  @override
  String get aiInputHint => 'Type your design question...';

  @override
  String get aiNotConfigured =>
      'The AI assistant is not connected yet. Configure an approved AI service to enable replies.';

  @override
  String get allOrderFilters => 'All';

  @override
  String noOrdersForStatus(String status) {
    return 'No $status orders';
  }

  @override
  String get exploreFurnitureMessage =>
      'Explore our collection and discover great furniture.';

  @override
  String get startShopping => 'Start shopping';

  @override
  String get freeGift => 'FREE GIFT';

  @override
  String orderItemsSummary(int count, String names) {
    return '$count items: $names';
  }

  @override
  String orderTotal(String amount) {
    return 'Total: RM $amount';
  }

  @override
  String get unknownProduct => 'Item';

  @override
  String get statusConfirmed => 'Confirmed';

  @override
  String get catalogueMatches => 'Matching items in our catalogue:';

  @override
  String get catalogueNoMatches =>
      'I couldn\'t find a matching product. Try a product name such as “sofa” or “barn lamp”.';

  @override
  String get catalogueUnavailable =>
      'Couldn\'t load the product catalogue. Check your connection and try again.';

  @override
  String get cataloguePriceNote =>
      'Prices are from the current UrbanNest catalogue.';

  @override
  String get newEnquiry => 'New enquiry';

  @override
  String get supportOnline => 'Support is online';

  @override
  String get supportOffline => 'Support is offline — we will reply from 9 AM';

  @override
  String get orderIssue => 'Order issue';

  @override
  String get productQuestion => 'Product question';

  @override
  String get deliveryTopic => 'Delivery';

  @override
  String get refundTopic => 'Refund';

  @override
  String get otherTopic => 'Other';

  @override
  String get tapToStartChatting => 'Tap to start chatting';

  @override
  String get deletedMessage => 'This message was deleted';

  @override
  String get photoAttachment => '[Photo]';

  @override
  String get urbanNestSupport => 'UrbanNest Support';

  @override
  String get officialSupport => 'Official Support';

  @override
  String get chatWithSupport => 'Chat with UrbanNest Support';

  @override
  String get howCanWeHelp => 'How can we help you today?';

  @override
  String get deleteForMe => 'Delete for me';

  @override
  String get deleteForEveryone => 'Delete for everyone';

  @override
  String get deleteMessage => 'Delete message';

  @override
  String get deleteMessageConfirm =>
      'Are you sure you want to delete this message?';

  @override
  String get photoFromGallery => 'Photo from gallery';

  @override
  String get takePhoto => 'Take photo';

  @override
  String get imageLoadFailed => '[Image failed to load]';

  @override
  String get seen => 'Seen';

  @override
  String get sendPhoto => 'Send photo';

  @override
  String orderSummaryLine(String number, String amount, String status) {
    return 'Order #$number · Total: RM $amount · $status';
  }

  @override
  String get supportHours =>
      'Support replies within business hours (9 AM – 6 PM)';

  @override
  String get supportMessagePrefix => 'Hi, I need help with: ';

  @override
  String get whereIsMyOrder => 'Where is my order?';

  @override
  String get returnItemRequest => 'I want to return an item';

  @override
  String get today => 'Today';

  @override
  String get yesterday => 'Yesterday';

  @override
  String get deleteMessageFailed => 'Could not delete the message';

  @override
  String orderTotalStatus(String amount, String status) {
    return 'Total: RM $amount · $status';
  }

  @override
  String get deleteReview => 'Delete review';

  @override
  String get deleteReviewConfirm =>
      'Are you sure you want to delete your review?';

  @override
  String get claimFreeGift => 'Claim free gift';

  @override
  String get selectAddress => 'Select address';

  @override
  String get productNotFound => 'Product not found';

  @override
  String get standardColor => 'Standard Color';

  @override
  String invalidVoucherCode(String code) {
    return 'Invalid voucher code “$code”.';
  }

  @override
  String voucherDisabled(String code) {
    return 'Voucher “$code” is currently disabled.';
  }

  @override
  String voucherMinSpend(String amount) {
    return 'Minimum spend of RM $amount is required.';
  }

  @override
  String voucherApplied(String code, String detail) {
    return 'Voucher $code applied successfully! ($detail)';
  }

  @override
  String giftClaimed(String number) {
    return 'Gift claimed! Order #$number is pending.';
  }

  @override
  String get claimGiftFailed => 'Could not claim the gift. Please try again.';

  @override
  String selectColorPrompt(String color) {
    return 'Please select: $color';
  }

  @override
  String get immersive360Title => 'Immersive 360° experience';

  @override
  String get immersive360Description =>
      'Inspect this furniture in the 3D studio viewer with dimensions and angle presets.';

  @override
  String get orderStatusLabel => 'Order Status';

  @override
  String get locked => 'Locked';

  @override
  String get orderItemsLabel => 'Order Items';

  @override
  String quantityPrice(String quantity, String price) {
    return 'Qty: $quantity · RM $price';
  }

  @override
  String get trackingHistory => 'Tracking History';

  @override
  String get orderPlaced => 'Order Placed';

  @override
  String get orderReceived => 'Your order has been received';

  @override
  String get contactSupportOrder => 'Contact Support regarding this order';

  @override
  String get cancelGiftOrder => 'Cancel Gift Order';

  @override
  String get cancelOrderRefundRequest => 'Cancel Order & Request Refund';

  @override
  String get viewCreditNote => 'View Credit Note / Sales Return';

  @override
  String itemsToLevelUp(int count) {
    return '$count more items to level up!';
  }

  @override
  String get highestTierReached => '🌟 Highest VIP Tier Reached!';

  @override
  String get upgradeVouchers => 'Upgrade Vouchers';

  @override
  String get rewardsSection => 'Rewards';

  @override
  String get giftComingSoon => 'Gift coming soon';

  @override
  String get membershipTermsTitle => 'Membership Tier Terms & Conditions';

  @override
  String get rewardsOverview => 'UrbanNest Rewards Overview';

  @override
  String get tierColumn => 'Tier';

  @override
  String get nameColumn => 'Name';

  @override
  String get itemsRequiredColumn => 'Items Required';

  @override
  String get privacyPolicyContent =>
      '1. Data Collection: We collect account details (name, email) and shipping addresses to process furniture orders.\n\n2. Usage: Information is used solely for order delivery, payment verification, and customer service.\n\n3. Security: Transactions and sensitive data are protected using Supabase Auth and SSL.\n\n4. Control: You may edit or delete your personal data in your profile settings.';

  @override
  String get termsContent =>
      '1. Orders: Orders are subject to product availability and confirmed payment.\n\n2. Delivery: Delivery times are estimates and may vary by location.\n\n3. Returns: Cancellation and refund eligibility depends on the order status and our return policy.\n\n4. Rewards: Vouchers and tier gifts are for the account holder and may be subject to eligibility requirements.';

  @override
  String topUpAmountLimit(String min, String max) {
    return 'Enter an amount from RM $min to RM $max.';
  }

  @override
  String newPromoVoucherWithCode(String code) {
    return 'New Promo Voucher: $code';
  }

  @override
  String promoVoucherBody(String code, String amount) {
    return 'Use code $code to get RM $amount off your next purchase!';
  }

  @override
  String get eInvoice => 'E-Invoice';

  @override
  String orderUpdateWithId(String id) {
    return 'Order $id update';
  }

  @override
  String orderStatusBody(String status) {
    return 'Your order is now $status.';
  }

  @override
  String get allNotificationsRead => 'All notifications marked as read';

  @override
  String orderWithId(String id) {
    return 'Order $id';
  }

  @override
  String get orderNotFound => 'Order not found';

  @override
  String get claimRewardAction => 'CLAIM';

  @override
  String get claimedRewardStatus => 'CLAIMED';

  @override
  String get unavailableRewardStatus => 'UNAVAILABLE';

  @override
  String get membershipTermsBody =>
      '• All members join the UrbanNest Rewards Club when they create an account, starting at Tier 1 (Urban Seeker).\n• Tiers depend on furniture items bought in completed orders.\n• Cancelled or refunded orders do not count towards progress.\n• Tier gifts can be claimed in a free order with free delivery.\n• Vouchers are non-transferable and can be used once per member.\n• If a gift order is cancelled, its stock and claim become available again.';

  @override
  String get availableMemberRewards => 'Available Member Rewards';

  @override
  String get selectVoucher => 'Select';

  @override
  String get removeVoucher => 'Remove';

  @override
  String voucherMinSpendMet(String amount) {
    return 'Minimum spend met (RM $amount)';
  }

  @override
  String voucherFixedDiscount(String amount) {
    return 'RM $amount off';
  }

  @override
  String voucherPercentDiscount(String amount) {
    return '$amount% off';
  }

  @override
  String get voucherFreeShipping => 'Free delivery';

  @override
  String voucherMinimumSpend(String amount) {
    return 'Minimum spend RM $amount';
  }

  @override
  String get voucherRemoved => 'Voucher removed';

  @override
  String voucherTierRequirement(int required, int current) {
    return 'This reward needs $required purchased items. Your completed order total is $current.';
  }

  @override
  String reviewCountSummary(int count) {
    return 'Based on $count reviews';
  }

  @override
  String get noDescriptionAvailable =>
      'No description available for this product.';

  @override
  String get specifications => 'Specifications';

  @override
  String get width => 'Width';

  @override
  String get height => 'Height';

  @override
  String get depth => 'Depth';

  @override
  String get weight => 'Weight';

  @override
  String get outOfStock => 'Out of stock';

  @override
  String get addedToCart => 'Added';

  @override
  String get showMore => 'Read more';

  @override
  String get showLess => 'Show less';

  @override
  String orderStatusUpdatedBy(String status) {
    return 'Order status updated to $status.';
  }

  @override
  String get orderCancelledRestocked =>
      'Order cancelled. Stock has been restored.';

  @override
  String voucherInvalidWithCode(String code) {
    return 'Invalid voucher code “$code”.';
  }

  @override
  String voucherDisabledWithCode(String code) {
    return 'Voucher “$code” is currently disabled.';
  }

  @override
  String voucherAppliedToast(String code, String detail) {
    return 'Voucher $code applied successfully ($detail).';
  }

  @override
  String get voucherReadyToUse => 'Ready to use';

  @override
  String get freeGiftDelivery => 'Free gift. Free delivery.';

  @override
  String get homeDeliveryAvailable => 'Home delivery available';

  @override
  String get verifiedBuyer => 'Verified Buyer';

  @override
  String get reviewAuthorYou => 'YOU';

  @override
  String get cancelGiftOrderConfirm =>
      'Cancel this gift order? Stock will be restored and you can claim the reward again.';

  @override
  String get cancelOrderRefundConfirm =>
      'Cancel this order? The full amount will be refunded to your UrbanNest Wallet and a credit note will be issued.';

  @override
  String get cancelOrderAction => 'Yes, Cancel';

  @override
  String get no => 'No';

  @override
  String directCheckoutTitle(int count) {
    return 'Direct Checkout ($count items)';
  }

  @override
  String get walletPaymentTitle => 'UrbanNest Wallet Balance';

  @override
  String get payFromWallet => 'Pay directly using your wallet balance';

  @override
  String colorAndQuantity(String color, int quantity) {
    return 'Color: $color · Qty: $quantity';
  }

  @override
  String quantityOnly(int quantity) {
    return 'Qty: $quantity';
  }

  @override
  String secureCheckoutTitle(int types, int quantity) {
    return 'Secure Checkout ($types products, $quantity items)';
  }

  @override
  String get enterVoucherCodePrompt => 'Please enter a voucher code.';

  @override
  String get voucherAlreadyUsed => 'This voucher has already been used.';

  @override
  String get claimRewardBeforeUse =>
      'Claim this reward from Member Rewards before using it.';

  @override
  String get insufficientBalanceTopUp =>
      'Insufficient wallet balance. Please top up.';

  @override
  String get pleaseLoginToPurchase => 'Please log in before purchasing.';

  @override
  String get dragRotateZoom => 'Drag to rotate · Pinch to zoom';

  @override
  String colorOption(String color) {
    return 'Color: $color';
  }

  @override
  String get favorite => 'Favorite';

  @override
  String switchedToColor(String color) {
    return 'Switched to $color';
  }

  @override
  String get modelCouldNotLoad =>
      'The 3D model could not be loaded. Try reloading.';

  @override
  String get previewReloadHint => 'Preview not loading? Reload the 3D model.';

  @override
  String get reloadModel => 'Reload 3D model';

  @override
  String get angleFront => 'Front';

  @override
  String get angleThreeQuarter => '3/4 Angle';

  @override
  String get angleSide => 'Side';

  @override
  String get angleBack => 'Back';

  @override
  String get productDimensions => 'Product Dimensions';

  @override
  String get addedToWishlist => 'Added to wishlist.';

  @override
  String get failedToUpdateWishlist => 'Could not update wishlist.';

  @override
  String orderItemsCompact(int count, String names) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '# items',
      one: '# item',
    );
    return '$_temp0 · $names';
  }

  @override
  String orderAmountCompact(String amount) {
    return 'RM $amount';
  }

  @override
  String get orderDetailsShort => 'Details';

  @override
  String orderPlacedToast(String number) {
    return 'Order $number placed successfully.';
  }
}
