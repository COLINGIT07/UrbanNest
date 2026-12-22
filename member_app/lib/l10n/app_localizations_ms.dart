// ignore: unused_import
import 'package:intl/intl.dart' as intl;
import 'app_localizations.dart';

// ignore_for_file: type=lint

/// The translations for Malay (`ms`).
class AppLocalizationsMs extends AppLocalizations {
  AppLocalizationsMs([String locale = 'ms']) : super(locale);

  @override
  String get appTitle => 'UrbanNest';

  @override
  String get home => 'Laman Utama';

  @override
  String get shoppingCart => 'Troli Membeli-belah';

  @override
  String get orders => 'Pesanan Saya';

  @override
  String get rewards => 'Ganjaran Ahli';

  @override
  String get profile => 'Profil Saya';

  @override
  String get loginRegister => 'Log Masuk / Daftar';

  @override
  String get signInRequired => 'Log Masuk Diperlukan';

  @override
  String get pleaseSignInToContinue =>
      'Sila log masuk untuk menggunakan ciri ini.';

  @override
  String get signIn => 'Log Masuk';

  @override
  String get signUp => 'Daftar';

  @override
  String get deliveryAddresses => 'Alamat Penghantaran';

  @override
  String get addAddress => 'Tambah Alamat Baru';

  @override
  String get editAddress => 'Sunting Alamat Penghantaran';

  @override
  String get saveAddress => 'Simpan Alamat';

  @override
  String get saveChanges => 'Simpan Perubahan';

  @override
  String get addressLine => 'Alamat Terperinci';

  @override
  String get postcode => 'Poskod';

  @override
  String get addressSchemaUpdateRequired =>
      'Jalankan migrasi pangkalan data alamat di Supabase, kemudian cuba lagi.';

  @override
  String get label => 'Label';

  @override
  String get optional => 'Pilihan';

  @override
  String get addressHomeLabel => 'Rumah';

  @override
  String get addressOfficeLabel => 'Pejabat';

  @override
  String get addressApartmentLabel => 'Apartmen';

  @override
  String get addressOtherLabel => 'Lain-lain';

  @override
  String get recipientName => 'Nama penerima';

  @override
  String get contactNumber => 'Nombor untuk dihubungi';

  @override
  String get city => 'Bandar';

  @override
  String get state => 'Negeri';

  @override
  String get customAddressLabelHint => 'Label tersuai (cth. Studio Saya)';

  @override
  String get recipientNameRequired => 'Nama penerima diperlukan';

  @override
  String get chooseState => 'Pilih negeri';

  @override
  String get chooseCity => 'Pilih bandar';

  @override
  String get selectStateFirst => 'Pilih negeri dahulu';

  @override
  String get cityRequired => 'Bandar diperlukan';

  @override
  String get stateRequired => 'Negeri diperlukan';

  @override
  String get streetAddressHint =>
      'Alamat jalan, nombor rumah/unit, bangunan...';

  @override
  String get digits => 'digit';

  @override
  String get postcodeExample => 'cth. 50450';

  @override
  String get selectLanguage => 'Pilih Bahasa';

  @override
  String get language => 'Bahasa';

  @override
  String get english => 'Bahasa Inggeris';

  @override
  String get chinese => 'Bahasa Cina';

  @override
  String get malay => 'Bahasa Melayu';

  @override
  String get cartEmpty => 'Troli anda kosong';

  @override
  String get cartEmptyDesc =>
      'Terokai katalog perabot moden kami dan tambah barang ke dalam troli anda.';

  @override
  String get checkout => 'Pembayaran';

  @override
  String get total => 'Jumlah Besar';

  @override
  String get subtotal => 'Jumlah Kecil';

  @override
  String get deliveryFee => 'Yuran Penghantaran';

  @override
  String get applyVoucher => 'Gunakan Baucar';

  @override
  String get cancel => 'Batal';

  @override
  String get confirm => 'Sahkan';

  @override
  String get retry => 'Cuba Lagi';

  @override
  String get failedToLoadCart => 'Gagal memuatkan item troli';

  @override
  String get myProfile => 'Profil Saya';

  @override
  String get adminDashboard => 'Papan Pemuka Pentadbir';

  @override
  String get logout => 'Log Keluar';

  @override
  String get theme => 'Tema';

  @override
  String get dark => 'Gelap';

  @override
  String get light => 'Cerah';

  @override
  String get classicGold => 'Emas Klasik';

  @override
  String get emeraldNight => 'Malam Zamrud';

  @override
  String get oceanBlue => 'Biru Lautan';

  @override
  String get rosePlum => 'Plum Ros';

  @override
  String get terracotta => 'Terakota';

  @override
  String get forest => 'Hutan';

  @override
  String get oceanLight => 'Cerah Lautan';

  @override
  String get shopByCategory => 'Beli mengikut kategori';

  @override
  String get seeAll => 'Lihat Semua';

  @override
  String get tapTileToBrowse => 'Ketik jubin untuk melayari perabot';

  @override
  String get trendingProducts => 'Produk Tumpuan';

  @override
  String get hot => 'HOT';

  @override
  String get searchFurniture => 'Cari perabot, hiasan...';

  @override
  String get allFurniture => 'Semua Perabot';

  @override
  String get noFurnitureCategory => 'Tiada perabot dalam kategori ini.';

  @override
  String get addToCart => 'Tambah ke Troli';

  @override
  String get buyNow => 'Beli Sekarang';

  @override
  String get description => 'Penerangan';

  @override
  String get reviews => 'Ulasan';

  @override
  String get writeAReview => 'Tulis Ulasan';

  @override
  String get editYourReview => 'Sunting Ulasan Anda';

  @override
  String get viewIn3D => 'Lihat dalam 3D';

  @override
  String get viewInAR => 'Lihat dalam AR';

  @override
  String get memberVouchers => 'Baucar Ahli';

  @override
  String get enterVoucherCode => 'Masukkan Kod Baucar';

  @override
  String get apply => 'Guna';

  @override
  String get noAvailableVouchers => 'Tiada baucar tersedia';

  @override
  String get applied => 'DIGUNAKAN';

  @override
  String needMoreToUnlock(Object amount) {
    return 'Perlu RM $amount lagi untuk buka';
  }

  @override
  String minSpendMet(Object amount) {
    return '✓ Perbelanjaan minimum dipenuhi (RM $amount)';
  }

  @override
  String get shippingAddress => 'Alamat Penghantaran';

  @override
  String get change => 'Tukar';

  @override
  String get paymentMethod => 'Kaedah Pembayaran';

  @override
  String get confirmAndPlaceOrder => 'Sahkan & Buat Pesanan';

  @override
  String get totalAmountToPay => 'Jumlah Bayaran:';

  @override
  String get freeDelivery => 'PERCUMA';

  @override
  String voucherDiscount(Object code) {
    return 'Diskaun Baucar ($code)';
  }

  @override
  String get deleteAddress => 'Padam Alamat';

  @override
  String get deleteAddressConfirm =>
      'Adakah anda pasti ingin memadam alamat ini?';

  @override
  String get delete => 'Padam';

  @override
  String get mainAddress => 'UTAMA';

  @override
  String get setAsMain => 'Tetapkan sebagai utama';

  @override
  String get editProfileAndSecurity => 'Sunting Profil & Keselamatan';

  @override
  String get personalInformation => 'Maklumat Peribadi';

  @override
  String get fullName => 'Nama Penuh';

  @override
  String get phoneNumber => 'Nombor Telefon';

  @override
  String get dateOfBirth => 'Tarikh Lahir';

  @override
  String get security => 'Keselamatan';

  @override
  String get sendPasswordResetEmail => 'Hantar Emel Tetap Semula Kata Laluan';

  @override
  String get topUp => 'Tambah Nilai';

  @override
  String get urbanNestBalanceTopUp => 'Tambah Nilai Baki UrbanNest';

  @override
  String get selectTopUpAmount => 'Pilih Jumlah Tambah Nilai';

  @override
  String get customAmount => 'Jumlah Tersuai';

  @override
  String get proceedToPayment => 'Teruskan ke Pembayaran';

  @override
  String get helpAndSupport => 'Bantuan & Sokongan';

  @override
  String get liveChatSupport => 'Sokongan Sembang Langsung';

  @override
  String get emailSupport => 'Sokongan Emel';

  @override
  String get myOrders => 'Pesanan Saya';

  @override
  String get myWishlist => 'Senarai Hajat Saya';

  @override
  String get yourWishlistIsEmpty => 'Senarai Hajat anda kosong';

  @override
  String get myVouchersAndRewards => 'Baucar & Ganjaran Saya';

  @override
  String get pushNotifications => 'Pemberitahuan Tolak';

  @override
  String get privacyPolicy => 'Dasar Privasi';

  @override
  String get termsAndConditions => 'Terma & Syarat';

  @override
  String get aboutUrbanNest => 'Mengenai UrbanNest';

  @override
  String get close => 'Tutup';

  @override
  String get liveStylishLiveBetter =>
      'Gaya Hidup Anggun. Kehidupan Lebih Baik.';

  @override
  String get welcomeBack => 'Selamat Kembali';

  @override
  String get email => 'Emel';

  @override
  String get password => 'Kata Laluan';

  @override
  String get confirmPassword => 'Sahkan Kata Laluan';

  @override
  String get passwordRuleLength => 'Sekurang-kurangnya 8 aksara';

  @override
  String get passwordRuleUppercase => 'Huruf besar';

  @override
  String get passwordRuleLowercase => 'Huruf kecil';

  @override
  String get passwordRuleNumber => 'Nombor';

  @override
  String get passwordRuleSymbol => 'Simbol';

  @override
  String get passwordRequirementsError =>
      'Penuhi semua syarat kata laluan sebelum meneruskan.';

  @override
  String get malaysiaPhoneInvalid => 'Masukkan 9 atau 10 digit selepas +60.';

  @override
  String get forgotPassword => 'Lupa Kata Laluan?';

  @override
  String get dontHaveAccount => 'Belum ada akaun? Daftar';

  @override
  String get alreadyHaveAccount => 'Sudah ada akaun? Log Masuk';

  @override
  String get resetPassword => 'Tetap Semula Kata Laluan';

  @override
  String get enterEmailToReset =>
      'Masukkan emel anda untuk menerima pautan tetap semula kata laluan.';

  @override
  String get sendResetLink => 'Hantar Pautan Tetap Semula';

  @override
  String get backToLogin => 'Kembali ke Log Masuk';

  @override
  String get statusPending => 'Belum Selesai';

  @override
  String get statusProcessing => 'Diproses';

  @override
  String get statusShipped => 'Dihantar';

  @override
  String get statusDelivered => 'Selesai Dihantar';

  @override
  String get statusCancelled => 'Dibatalkan';

  @override
  String get statusRejected => 'Ditolak';

  @override
  String get statusRefunded => 'Dipulangkan';

  @override
  String get catChairs => 'Kerusi';

  @override
  String get catTables => 'Meja';

  @override
  String get catSofas => 'Sofa';

  @override
  String get catBeds => 'Katil';

  @override
  String get catLighting => 'Pencahayaan';

  @override
  String get catDecor => 'Hiasan';

  @override
  String get catStorage => 'Penyimpanan';

  @override
  String get adminConsole => 'Konsol Pentadbir';

  @override
  String get storeControlCenter => 'Pusat Kawalan Kedai UrbanNest';

  @override
  String get totalSales => 'Jumlah Jualan';

  @override
  String get totalOrders => 'Jumlah Pesanan';

  @override
  String get totalProducts => 'Jumlah Produk';

  @override
  String get totalUsers => 'Jumlah Pengguna';

  @override
  String get dashboard => 'Papan Pemuka';

  @override
  String get manageProducts => 'Produk';

  @override
  String get manageOrders => 'Pesanan';

  @override
  String get manageUsers => 'Pengguna';

  @override
  String get manageVouchers => 'Baucar';

  @override
  String get settings => 'Tetapan';

  @override
  String get addNewProduct => 'Tambah Produk Baru';

  @override
  String get editProduct => 'Sunting Produk';

  @override
  String get productName => 'Nama Produk';

  @override
  String get price => 'Harga';

  @override
  String get stock => 'Stok';

  @override
  String get category => 'Kategori';

  @override
  String get save => 'Simpan';

  @override
  String get status => 'Status';

  @override
  String get actions => 'Tindakan';

  @override
  String get search => 'Cari';

  @override
  String get filter => 'Penapis';

  @override
  String get all => 'Semua';

  @override
  String get orderTracking => 'Penjejakan Pesanan';

  @override
  String get deliveryStatus => 'Status Penghantaran';

  @override
  String get trackOrder => 'Jejak Pesanan';

  @override
  String get estimatedDelivery => 'Jangkaan Penghantaran';

  @override
  String get orderID => 'ID Pesanan';

  @override
  String get items => 'Item';

  @override
  String get viewDetails => 'Lihat Butiran';

  @override
  String get notifications => 'Pemberitahuan';

  @override
  String get markAllAsRead => 'Tanda semua sebagai dibaca';

  @override
  String get noNotifications => 'Tiada pemberitahuan lagi';

  @override
  String get messages => 'Mesej';

  @override
  String get typeAMessage => 'Taip mesej...';

  @override
  String get send => 'Hantar';

  @override
  String get contactSupport => 'Hubungi Sokongan';

  @override
  String get subject => 'Subjek';

  @override
  String get message => 'Mesej';

  @override
  String get submit => 'Hantar';

  @override
  String get checkDelivery => 'Semak Penghantaran';

  @override
  String get enterPostcodeToCheck =>
      'Masukkan poskod untuk menyemak ketersediaan penghantaran.';

  @override
  String get availableForDelivery => 'Tersedia untuk Penghantaran';

  @override
  String get notAvailableForDelivery => 'Tidak Tersedia untuk Penghantaran';

  @override
  String get model3DViewer => 'Pelihat Model 3D';

  @override
  String get arViewer => 'Pelihat AR';

  @override
  String get rotate360 => 'Putar 360°';

  @override
  String get tapToPlaceInRoom =>
      'Ketik untuk meletakkan perabot di dalam bilik anda';

  @override
  String get pushNotificationsSub => 'Terima kemas kini pesanan & promosi';

  @override
  String get appLanguage => 'Bahasa Aplikasi';

  @override
  String get colorTheme => 'Tema Warna';

  @override
  String get darkThemes => 'Tema Gelap';

  @override
  String get lightThemes => 'Tema Cerah';

  @override
  String get privacyPolicyTitle => 'Dasar Privasi UrbanNest:';

  @override
  String get termsOfService => 'Terma Perkhidmatan';

  @override
  String get termsOfServiceTitle => 'Terma Perkhidmatan UrbanNest:';

  @override
  String get repliesWithin1Day => 'Maklum balas dalam 1 hari bekerja';

  @override
  String get notificationsEnabled => 'Pemberitahuan diaktifkan';

  @override
  String get notificationsDisabled => 'Pemberitahuan dinyahaktifkan';

  @override
  String get welcomeGuest => 'Selamat Datang, Tetamu!';

  @override
  String get guestLoginPrompt =>
      'Log masuk atau daftar untuk menguruskan pesanan, senarai hajat, alamat penghantaran, dan sembang dengan pentadbir.';

  @override
  String get registerAccount => 'Daftar Akaun';

  @override
  String get urbanNestWallet => 'Dompet UrbanNest';

  @override
  String get topUpViaPaypal => 'Tambah Nilai melalui PayPal';

  @override
  String topUpSuccess(Object amount) {
    return 'Berjaya menambah RM $amount ke dompet anda!';
  }

  @override
  String get topUpFailed => 'Gagal menambah nilai';

  @override
  String get rewardsAndTiers => 'Ganjaran & Tahap Ahli UrbanNest 🌟';

  @override
  String get wishlist => 'Senarai Hajat';

  @override
  String get topUpNow => 'Tambah Nilai Sekarang';

  @override
  String get totalTopUpAmount => 'Jumlah Tambah Nilai';

  @override
  String get enterPreferredAmount => 'Masukkan jumlah pilihan anda';

  @override
  String get amountLimitHint => 'Masukkan jumlah antara RM 10.00 dan RM 500.00';

  @override
  String get paySecurelyPaypal => 'Bayar dengan selamat menggunakan PayPal';

  @override
  String get paymentCancelledFailed => 'Pembayaran dibatalkan atau gagal';

  @override
  String get noOrdersYet => 'Tiada pesanan lagi';

  @override
  String get pleaseLoginWishlist =>
      'Sila log masuk untuk melihat senarai hajat anda';

  @override
  String get loginNow => 'Log Masuk Sekarang';

  @override
  String get removedFromWishlist => 'Dikeluarkan daripada Senarai Hajat';

  @override
  String get searchFurnitureHint => 'Cari perabot (cth. sofa, kerusi)...';

  @override
  String get catOutdoor => 'Perabot Luar';

  @override
  String get catTvStands => 'Kabinet TV';

  @override
  String get catBookshelves => 'Rak Buku';

  @override
  String get selectAll => 'Pilih Semua';

  @override
  String cartTypeAndQuantity(int types, int quantity) {
    return 'Jenis produk: $types · Jumlah unit: $quantity';
  }

  @override
  String get deliveryAndInstallation => 'Penghantaran & Pemasangan';

  @override
  String proceedToCheckoutCount(int count) {
    return 'Teruskan ke Pembayaran ($count jenis produk)';
  }

  @override
  String get selectItemsToCheckout => 'Pilih item untuk pembayaran';

  @override
  String get selectAtLeastOneCartItem =>
      'Sila pilih sekurang-kurangnya satu item untuk pembayaran';

  @override
  String get voucherAvailable => '🎁 Baucar ahli tersedia! Ketik untuk guna';

  @override
  String get applyVoucherOrRewards => 'Guna baucar / ganjaran ahli';

  @override
  String get voucherLabel => 'Baucar: ';

  @override
  String get freeShipping => '(Penghantaran percuma)';

  @override
  String get selectShippingAddress => 'Pilih alamat penghantaran';

  @override
  String get selectedShippingAddress => 'Alamat penghantaran dipilih';

  @override
  String get addNewAddress => '+ Tambah alamat baharu';

  @override
  String get addShippingAddress => '+ Tambah alamat penghantaran';

  @override
  String postcodeWithValue(String postcode) {
    return 'Poskod: $postcode';
  }

  @override
  String walletBalanceStatus(String amount, String status) {
    return 'Baki dompet: RM $amount · $status';
  }

  @override
  String get walletSufficient => 'Mencukupi untuk pesanan ini';

  @override
  String get walletInsufficient => 'Tidak mencukupi untuk pesanan ini';

  @override
  String get addShippingAddressToContinue =>
      'Tambah alamat penghantaran untuk meneruskan';

  @override
  String get addAddressToContinue => 'Tambah alamat untuk meneruskan';

  @override
  String subtotalBreakdown(int types, int quantity) {
    return 'Subjumlah ($types jenis, $quantity item)';
  }

  @override
  String get totalAmountToPayLabel => 'Jumlah perlu dibayar:';

  @override
  String get aiDesigner => 'Pereka AI UrbanNest';

  @override
  String get clearChat => 'Kosongkan sembang';

  @override
  String get aiWelcome =>
      'Tanya tentang perabot, padanan warna, harga atau reka bentuk dalaman.';

  @override
  String get aiExample =>
      'Contoh: “Sofa moden apa sesuai untuk apartmen kecil?”';

  @override
  String get aiThinking => 'AI sedang berfikir...';

  @override
  String get aiInputHint => 'Taip soalan reka bentuk anda...';

  @override
  String get aiNotConfigured =>
      'Pembantu AI belum disambungkan. Konfigurasikan perkhidmatan AI yang diluluskan untuk mengaktifkan jawapan.';

  @override
  String get allOrderFilters => 'Semua';

  @override
  String noOrdersForStatus(String status) {
    return 'Tiada pesanan $status';
  }

  @override
  String get exploreFurnitureMessage =>
      'Terokai koleksi kami dan temui perabot yang menarik.';

  @override
  String get startShopping => 'Mula membeli-belah';

  @override
  String get freeGift => 'HADIAH PERCUMA';

  @override
  String orderItemsSummary(int count, String names) {
    return '$count item: $names';
  }

  @override
  String orderTotal(String amount) {
    return 'Jumlah: RM $amount';
  }

  @override
  String get unknownProduct => 'Produk';

  @override
  String get statusConfirmed => 'Disahkan';

  @override
  String get catalogueMatches => 'Produk sepadan dalam katalog kami:';

  @override
  String get catalogueNoMatches =>
      'Produk yang sepadan tidak ditemui. Cuba nama produk seperti “sofa” atau “barn lamp”.';

  @override
  String get catalogueUnavailable =>
      'Katalog produk tidak dapat dimuatkan. Semak sambungan anda dan cuba lagi.';

  @override
  String get cataloguePriceNote =>
      'Harga diambil daripada katalog UrbanNest semasa.';

  @override
  String get newEnquiry => 'Pertanyaan baharu';

  @override
  String get supportOnline => 'Sokongan dalam talian';

  @override
  String get supportOffline =>
      'Sokongan di luar talian — kami akan membalas mulai 9 pagi';

  @override
  String get orderIssue => 'Isu pesanan';

  @override
  String get productQuestion => 'Soalan produk';

  @override
  String get deliveryTopic => 'Penghantaran';

  @override
  String get refundTopic => 'Bayaran balik';

  @override
  String get otherTopic => 'Lain-lain';

  @override
  String get tapToStartChatting => 'Ketik untuk mula berbual';

  @override
  String get deletedMessage => 'Mesej ini telah dipadam';

  @override
  String get photoAttachment => '[Foto]';

  @override
  String get urbanNestSupport => 'Sokongan UrbanNest';

  @override
  String get officialSupport => 'Sokongan Rasmi';

  @override
  String get chatWithSupport => 'Berbual dengan Sokongan UrbanNest';

  @override
  String get howCanWeHelp => 'Bagaimana kami boleh membantu anda hari ini?';

  @override
  String get deleteForMe => 'Padam untuk saya';

  @override
  String get deleteForEveryone => 'Padam untuk semua';

  @override
  String get deleteMessage => 'Padam mesej';

  @override
  String get deleteMessageConfirm =>
      'Adakah anda pasti mahu memadam mesej ini?';

  @override
  String get photoFromGallery => 'Foto daripada galeri';

  @override
  String get takePhoto => 'Ambil foto';

  @override
  String get imageLoadFailed => '[Imej gagal dimuatkan]';

  @override
  String get seen => 'Dilihat';

  @override
  String get sendPhoto => 'Hantar foto';

  @override
  String orderSummaryLine(String number, String amount, String status) {
    return 'Pesanan #$number · Jumlah: RM $amount · $status';
  }

  @override
  String get supportHours =>
      'Sokongan membalas pada waktu operasi (9 pagi – 6 petang)';

  @override
  String get supportMessagePrefix => 'Hai, saya perlukan bantuan tentang: ';

  @override
  String get whereIsMyOrder => 'Di mana pesanan saya?';

  @override
  String get returnItemRequest => 'Saya ingin memulangkan item';

  @override
  String get today => 'Hari ini';

  @override
  String get yesterday => 'Semalam';

  @override
  String get deleteMessageFailed => 'Mesej tidak dapat dipadam';

  @override
  String orderTotalStatus(String amount, String status) {
    return 'Jumlah: RM $amount · $status';
  }

  @override
  String get deleteReview => 'Padam ulasan';

  @override
  String get deleteReviewConfirm =>
      'Adakah anda pasti mahu memadam ulasan anda?';

  @override
  String get claimFreeGift => 'Tuntut hadiah percuma';

  @override
  String get selectAddress => 'Pilih alamat';

  @override
  String get productNotFound => 'Produk tidak ditemui';

  @override
  String get standardColor => 'Warna Standard';

  @override
  String invalidVoucherCode(String code) {
    return 'Kod baucar “$code” tidak sah.';
  }

  @override
  String voucherDisabled(String code) {
    return 'Baucar “$code” telah dinyahaktifkan.';
  }

  @override
  String voucherMinSpend(String amount) {
    return 'Perbelanjaan minimum RM $amount diperlukan.';
  }

  @override
  String voucherApplied(String code, String detail) {
    return 'Baucar $code berjaya digunakan! ($detail)';
  }

  @override
  String giftClaimed(String number) {
    return 'Hadiah dituntut! Pesanan #$number sedang menunggu.';
  }

  @override
  String get claimGiftFailed => 'Hadiah tidak dapat dituntut. Sila cuba lagi.';

  @override
  String selectColorPrompt(String color) {
    return 'Sila pilih: $color';
  }

  @override
  String get immersive360Title => 'Pengalaman 360° imersif';

  @override
  String get immersive360Description =>
      'Lihat perabot ini dalam paparan studio 3D dengan dimensi dan pilihan sudut.';

  @override
  String get orderStatusLabel => 'Status Pesanan';

  @override
  String get locked => 'Dikunci';

  @override
  String get orderItemsLabel => 'Item Pesanan';

  @override
  String quantityPrice(String quantity, String price) {
    return 'Kuantiti: $quantity · RM $price';
  }

  @override
  String get trackingHistory => 'Sejarah Penjejakan';

  @override
  String get orderPlaced => 'Pesanan Dibuat';

  @override
  String get orderReceived => 'Pesanan anda telah diterima';

  @override
  String get contactSupportOrder => 'Hubungi Sokongan tentang pesanan ini';

  @override
  String get cancelGiftOrder => 'Batalkan Pesanan Hadiah';

  @override
  String get cancelOrderRefundRequest =>
      'Batalkan Pesanan & Minta Bayaran Balik';

  @override
  String get viewCreditNote => 'Lihat Nota Kredit / Pemulangan Jualan';

  @override
  String itemsToLevelUp(int count) {
    return '$count item lagi untuk naik tahap!';
  }

  @override
  String get highestTierReached => '🌟 Tahap VIP Tertinggi Dicapai!';

  @override
  String get upgradeVouchers => 'Baucar Kenaikan Tahap';

  @override
  String get rewardsSection => 'Ganjaran';

  @override
  String get giftComingSoon => 'Hadiah akan datang tidak lama lagi';

  @override
  String get membershipTermsTitle => 'Terma & Syarat Tahap Keahlian';

  @override
  String get rewardsOverview => 'Gambaran Keseluruhan Ganjaran UrbanNest';

  @override
  String get tierColumn => 'Tahap';

  @override
  String get nameColumn => 'Nama';

  @override
  String get itemsRequiredColumn => 'Item Diperlukan';

  @override
  String get privacyPolicyContent =>
      '1. Pengumpulan Data: Kami mengumpul butiran akaun (nama, e-mel) dan alamat penghantaran untuk memproses pesanan perabot.\n\n2. Penggunaan: Maklumat digunakan hanya untuk penghantaran pesanan, pengesahan pembayaran dan khidmat pelanggan.\n\n3. Keselamatan: Transaksi dan data sensitif dilindungi menggunakan Supabase Auth dan SSL.\n\n4. Kawalan: Anda boleh mengedit atau memadam data peribadi melalui tetapan profil.';

  @override
  String get termsContent =>
      '1. Pesanan: Pesanan tertakluk pada ketersediaan produk dan pembayaran yang disahkan.\n\n2. Penghantaran: Tempoh penghantaran ialah anggaran dan mungkin berbeza mengikut lokasi.\n\n3. Pemulangan: Kelayakan pembatalan dan bayaran balik bergantung pada status pesanan serta dasar pemulangan kami.\n\n4. Ganjaran: Baucar dan hadiah tahap adalah untuk pemilik akaun dan mungkin tertakluk pada syarat kelayakan.';

  @override
  String topUpAmountLimit(String min, String max) {
    return 'Masukkan jumlah antara RM $min hingga RM $max.';
  }

  @override
  String newPromoVoucherWithCode(String code) {
    return 'Baucar Promosi Baharu: $code';
  }

  @override
  String promoVoucherBody(String code, String amount) {
    return 'Gunakan kod $code untuk mendapat diskaun RM $amount bagi pembelian seterusnya!';
  }

  @override
  String get eInvoice => 'E-Invois';

  @override
  String orderUpdateWithId(String id) {
    return 'Kemas kini pesanan $id';
  }

  @override
  String orderStatusBody(String status) {
    return 'Pesanan anda kini $status.';
  }

  @override
  String get allNotificationsRead =>
      'Semua pemberitahuan ditandakan sebagai dibaca';

  @override
  String orderWithId(String id) {
    return 'Pesanan $id';
  }

  @override
  String get orderNotFound => 'Pesanan tidak ditemui';

  @override
  String get claimRewardAction => 'TUNTUT';

  @override
  String get claimedRewardStatus => 'DITUNTUT';

  @override
  String get unavailableRewardStatus => 'TIDAK TERSEDIA';

  @override
  String get membershipTermsBody =>
      '• Semua ahli menyertai Kelab Ganjaran UrbanNest apabila akaun dibuat dan bermula pada Tahap 1 (Urban Seeker).\n• Tahap ditentukan oleh jumlah perabot yang dibeli dalam pesanan yang selesai.\n• Pesanan yang dibatalkan atau dibayar balik tidak dikira dalam kemajuan tahap.\n• Hadiah tahap boleh dituntut melalui pesanan percuma dengan penghantaran percuma.\n• Baucar tidak boleh dipindah milik dan hanya boleh digunakan sekali bagi setiap ahli.\n• Jika pesanan hadiah dibatalkan, stok dan peluang tuntutan akan dipulihkan.';

  @override
  String get availableMemberRewards => 'Ganjaran Ahli yang Tersedia';

  @override
  String get selectVoucher => 'Pilih';

  @override
  String get removeVoucher => 'Buang';

  @override
  String voucherMinSpendMet(String amount) {
    return 'Perbelanjaan minimum dipenuhi (RM $amount)';
  }

  @override
  String voucherFixedDiscount(String amount) {
    return 'Diskaun RM $amount';
  }

  @override
  String voucherPercentDiscount(String amount) {
    return 'Diskaun $amount%';
  }

  @override
  String get voucherFreeShipping => 'Penghantaran percuma';

  @override
  String voucherMinimumSpend(String amount) {
    return 'Perbelanjaan minimum RM $amount';
  }

  @override
  String get voucherRemoved => 'Baucar dibuang';

  @override
  String voucherTierRequirement(int required, int current) {
    return 'Ganjaran ini memerlukan $required item yang dibeli. Jumlah pesanan selesai anda ialah $current.';
  }

  @override
  String reviewCountSummary(int count) {
    return 'Berdasarkan $count ulasan';
  }

  @override
  String get noDescriptionAvailable =>
      'Tiada penerangan tersedia untuk produk ini.';

  @override
  String get specifications => 'Spesifikasi';

  @override
  String get width => 'Lebar';

  @override
  String get height => 'Tinggi';

  @override
  String get depth => 'Kedalaman';

  @override
  String get weight => 'Berat';

  @override
  String get outOfStock => 'Stok habis';

  @override
  String get addedToCart => 'Ditambah';

  @override
  String get showMore => 'Baca lagi';

  @override
  String get showLess => 'Tunjukkan kurang';

  @override
  String orderStatusUpdatedBy(String status) {
    return 'Status pesanan dikemas kini kepada $status.';
  }

  @override
  String get orderCancelledRestocked =>
      'Pesanan dibatalkan. Stok telah dipulihkan.';

  @override
  String voucherInvalidWithCode(String code) {
    return 'Kod baucar “$code” tidak sah.';
  }

  @override
  String voucherDisabledWithCode(String code) {
    return 'Baucar “$code” kini dinyahaktifkan.';
  }

  @override
  String voucherAppliedToast(String code, String detail) {
    return 'Baucar $code berjaya digunakan ($detail).';
  }

  @override
  String get voucherReadyToUse => 'Boleh digunakan';

  @override
  String get freeGiftDelivery => 'Hadiah percuma. Penghantaran percuma.';

  @override
  String get homeDeliveryAvailable => 'Penghantaran ke rumah tersedia';

  @override
  String get verifiedBuyer => 'Pembeli Disahkan';

  @override
  String get reviewAuthorYou => 'ANDA';

  @override
  String get cancelGiftOrderConfirm =>
      'Batalkan pesanan hadiah ini? Stok akan dipulihkan dan anda boleh menuntut hadiah ganjaran semula.';

  @override
  String get cancelOrderRefundConfirm =>
      'Batalkan pesanan ini? Jumlah penuh akan dipulangkan ke Dompet UrbanNest anda dan nota kredit akan dikeluarkan.';

  @override
  String get cancelOrderAction => 'Ya, Batalkan';

  @override
  String get no => 'Tidak';

  @override
  String directCheckoutTitle(int count) {
    return 'Pembayaran Terus ($count item)';
  }

  @override
  String get walletPaymentTitle => 'Baki Dompet UrbanNest';

  @override
  String get payFromWallet => 'Bayar terus menggunakan baki dompet anda';

  @override
  String colorAndQuantity(String color, int quantity) {
    return 'Warna: $color · Kuantiti: $quantity';
  }

  @override
  String quantityOnly(int quantity) {
    return 'Kuantiti: $quantity';
  }

  @override
  String secureCheckoutTitle(int types, int quantity) {
    return 'Pembayaran Selamat ($types produk, $quantity item)';
  }

  @override
  String get enterVoucherCodePrompt => 'Sila masukkan kod baucar.';

  @override
  String get voucherAlreadyUsed => 'Baucar ini telah digunakan.';

  @override
  String get claimRewardBeforeUse =>
      'Tuntut ganjaran ini daripada Ganjaran Ahli sebelum menggunakannya.';

  @override
  String get insufficientBalanceTopUp =>
      'Baki dompet tidak mencukupi. Sila tambah nilai.';

  @override
  String get pleaseLoginToPurchase =>
      'Sila log masuk sebelum membuat pembelian.';

  @override
  String get dragRotateZoom => 'Seret untuk putar · Cubit untuk zum';

  @override
  String colorOption(String color) {
    return 'Warna: $color';
  }

  @override
  String get favorite => 'Kegemaran';

  @override
  String switchedToColor(String color) {
    return 'Ditukar kepada $color';
  }

  @override
  String get modelCouldNotLoad =>
      'Model 3D tidak dapat dimuatkan. Cuba muat semula.';

  @override
  String get previewReloadHint =>
      'Pratonton tidak muncul? Muat semula model 3D.';

  @override
  String get reloadModel => 'Muat semula model 3D';

  @override
  String get angleFront => 'Hadapan';

  @override
  String get angleThreeQuarter => 'Sudut 3/4';

  @override
  String get angleSide => 'Sisi';

  @override
  String get angleBack => 'Belakang';

  @override
  String get productDimensions => 'Dimensi Produk';

  @override
  String get addedToWishlist => 'Ditambah ke senarai hajat.';

  @override
  String get failedToUpdateWishlist =>
      'Senarai hajat tidak dapat dikemas kini.';

  @override
  String orderItemsCompact(int count, String names) {
    return '$count item · $names';
  }

  @override
  String orderAmountCompact(String amount) {
    return 'RM $amount';
  }

  @override
  String get orderDetailsShort => 'Butiran';

  @override
  String orderPlacedToast(String number) {
    return 'Pesanan $number berjaya dibuat.';
  }
}
