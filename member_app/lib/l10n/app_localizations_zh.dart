// ignore: unused_import
import 'package:intl/intl.dart' as intl;
import 'app_localizations.dart';

// ignore_for_file: type=lint

/// The translations for Chinese (`zh`).
class AppLocalizationsZh extends AppLocalizations {
  AppLocalizationsZh([String locale = 'zh']) : super(locale);

  @override
  String get appTitle => 'UrbanNest';

  @override
  String get home => '首页';

  @override
  String get shoppingCart => '购物车';

  @override
  String get orders => '我的订单';

  @override
  String get rewards => '会员奖励';

  @override
  String get profile => '个人中心';

  @override
  String get loginRegister => '登录 / 注册';

  @override
  String get signInRequired => '需要登录';

  @override
  String get pleaseSignInToContinue => '请登录以使用此功能。';

  @override
  String get signIn => '登录';

  @override
  String get signUp => '注册';

  @override
  String get deliveryAddresses => '收货地址';

  @override
  String get addAddress => '添加新地址';

  @override
  String get editAddress => '编辑收货地址';

  @override
  String get saveAddress => '保存地址';

  @override
  String get saveChanges => '保存修改';

  @override
  String get addressLine => '详细地址';

  @override
  String get postcode => '邮政编码';

  @override
  String get addressSchemaUpdateRequired => '请先在 Supabase 应用地址数据库迁移，然后重试。';

  @override
  String get label => '标签';

  @override
  String get optional => '可选';

  @override
  String get addressHomeLabel => '家庭';

  @override
  String get addressOfficeLabel => '办公室';

  @override
  String get addressApartmentLabel => '公寓';

  @override
  String get addressOtherLabel => '其他';

  @override
  String get recipientName => '收件人姓名';

  @override
  String get contactNumber => '联系电话';

  @override
  String get city => '城市';

  @override
  String get state => '州属';

  @override
  String get customAddressLabelHint => '自定义标签（例如：我的工作室）';

  @override
  String get recipientNameRequired => '请填写收件人姓名';

  @override
  String get chooseState => '选择州属';

  @override
  String get chooseCity => '选择城市';

  @override
  String get selectStateFirst => '请先选择州属';

  @override
  String get cityRequired => '请填写城市';

  @override
  String get stateRequired => '请填写州属';

  @override
  String get streetAddressHint => '街道地址、门牌号/单元号、建筑物...';

  @override
  String get digits => '位数字';

  @override
  String get postcodeExample => '例如 50450';

  @override
  String get selectLanguage => '选择语言';

  @override
  String get language => '语言';

  @override
  String get english => '英文';

  @override
  String get chinese => '中文';

  @override
  String get malay => '马来文';

  @override
  String get cartEmpty => '您的购物车是空的';

  @override
  String get cartEmptyDesc => '探索我们现代化的家具目录，并将喜欢的商品加入购物车。';

  @override
  String get checkout => '结算';

  @override
  String get total => '总计';

  @override
  String get subtotal => '小计';

  @override
  String get deliveryFee => '运费';

  @override
  String get applyVoucher => '使用优惠券';

  @override
  String get cancel => '取消';

  @override
  String get confirm => '确认';

  @override
  String get retry => '重试';

  @override
  String get failedToLoadCart => '加载购物车失败';

  @override
  String get myProfile => '我的资料';

  @override
  String get adminDashboard => '管理后台';

  @override
  String get logout => '退出登录';

  @override
  String get theme => '主题';

  @override
  String get dark => '深色';

  @override
  String get light => '浅色';

  @override
  String get classicGold => '经典金';

  @override
  String get emeraldNight => '翡翠夜';

  @override
  String get oceanBlue => '深海蓝';

  @override
  String get rosePlum => '玫瑰梅';

  @override
  String get terracotta => '陶土色';

  @override
  String get forest => '森林绿';

  @override
  String get oceanLight => '明海蓝';

  @override
  String get shopByCategory => '按分类选购';

  @override
  String get seeAll => '查看全部';

  @override
  String get tapTileToBrowse => '点击磁贴浏览家具';

  @override
  String get trendingProducts => '热门商品';

  @override
  String get hot => '热卖';

  @override
  String get searchFurniture => '搜索家具、饰品...';

  @override
  String get allFurniture => '所有家具';

  @override
  String get noFurnitureCategory => '该分类暂无家具商品。';

  @override
  String get addToCart => '加入购物车';

  @override
  String get buyNow => '立即购买';

  @override
  String get description => '商品详情';

  @override
  String get reviews => '买家评价';

  @override
  String get writeAReview => '撰写评价';

  @override
  String get editYourReview => '修改您的评价';

  @override
  String get viewIn3D => '3D预览';

  @override
  String get viewInAR => 'AR实景展示';

  @override
  String get memberVouchers => '会员优惠券';

  @override
  String get enterVoucherCode => '输入优惠券代码';

  @override
  String get apply => '使用';

  @override
  String get noAvailableVouchers => '暂无可用优惠券';

  @override
  String get applied => '已使用';

  @override
  String needMoreToUnlock(Object amount) {
    return '还需消费 RM $amount 即可解锁';
  }

  @override
  String minSpendMet(Object amount) {
    return '✓ 已满足最低消费 (RM $amount)';
  }

  @override
  String get shippingAddress => '配送地址';

  @override
  String get change => '更换';

  @override
  String get paymentMethod => '支付方式';

  @override
  String get confirmAndPlaceOrder => '确认并提交订单';

  @override
  String get totalAmountToPay => '应付总金额：';

  @override
  String get freeDelivery => '免费';

  @override
  String voucherDiscount(Object code) {
    return '优惠券折扣 ($code)';
  }

  @override
  String get deleteAddress => '删除地址';

  @override
  String get deleteAddressConfirm => '您确定要删除此收货地址吗？';

  @override
  String get delete => '删除';

  @override
  String get mainAddress => '默认';

  @override
  String get setAsMain => '设为默认';

  @override
  String get editProfileAndSecurity => '修改资料与安全设置';

  @override
  String get personalInformation => '个人信息';

  @override
  String get fullName => '姓名';

  @override
  String get phoneNumber => '电话号码';

  @override
  String get dateOfBirth => '出生日期';

  @override
  String get security => '账号安全';

  @override
  String get sendPasswordResetEmail => '发送重置密码邮件';

  @override
  String get topUp => '充值';

  @override
  String get urbanNestBalanceTopUp => 'UrbanNest 余额充值';

  @override
  String get selectTopUpAmount => '选择充值金额';

  @override
  String get customAmount => '自定义金额';

  @override
  String get proceedToPayment => '前往支付';

  @override
  String get helpAndSupport => '帮助与支持';

  @override
  String get liveChatSupport => '在线客服';

  @override
  String get emailSupport => '邮件支持';

  @override
  String get myOrders => '我的订单';

  @override
  String get myWishlist => '我的收藏';

  @override
  String get yourWishlistIsEmpty => '您的收藏夹是空的';

  @override
  String get myVouchersAndRewards => '我的优惠券与奖励';

  @override
  String get pushNotifications => '推送通知';

  @override
  String get privacyPolicy => '隐私政策';

  @override
  String get termsAndConditions => '服务条款与条件';

  @override
  String get aboutUrbanNest => '关于 UrbanNest';

  @override
  String get close => '关闭';

  @override
  String get liveStylishLiveBetter => '格调生活，美居同在。';

  @override
  String get welcomeBack => '欢迎回来';

  @override
  String get email => '电子邮箱';

  @override
  String get password => '密码';

  @override
  String get confirmPassword => '确认密码';

  @override
  String get passwordRuleLength => '至少 8 个字符';

  @override
  String get passwordRuleUppercase => '大写字母';

  @override
  String get passwordRuleLowercase => '小写字母';

  @override
  String get passwordRuleNumber => '数字';

  @override
  String get passwordRuleSymbol => '符号';

  @override
  String get passwordRequirementsError => '请先满足所有密码要求。';

  @override
  String get malaysiaPhoneInvalid => '请在 +60 后输入 9 至 10 位数字。';

  @override
  String get forgotPassword => '忘记密码？';

  @override
  String get dontHaveAccount => '还没有账号？立即注册';

  @override
  String get alreadyHaveAccount => '已有账号？立即登录';

  @override
  String get resetPassword => '重置密码';

  @override
  String get enterEmailToReset => '输入您的邮箱以接收重置密码链接。';

  @override
  String get sendResetLink => '发送重置链接';

  @override
  String get backToLogin => '返回登录';

  @override
  String get statusPending => '待处理';

  @override
  String get statusProcessing => '处理中';

  @override
  String get statusShipped => '已发货';

  @override
  String get statusDelivered => '已送达';

  @override
  String get statusCancelled => '已取消';

  @override
  String get statusRejected => '已拒绝';

  @override
  String get statusRefunded => '已退款';

  @override
  String get catChairs => '椅子';

  @override
  String get catTables => '桌子';

  @override
  String get catSofas => '沙发';

  @override
  String get catBeds => '床';

  @override
  String get catLighting => '灯具';

  @override
  String get catDecor => '装饰';

  @override
  String get catStorage => '收纳';

  @override
  String get adminConsole => '管理员控制台';

  @override
  String get storeControlCenter => 'UrbanNest 门店控制中心';

  @override
  String get totalSales => '总销售额';

  @override
  String get totalOrders => '总订单数';

  @override
  String get totalProducts => '商品总数';

  @override
  String get totalUsers => '用户总数';

  @override
  String get dashboard => '仪表盘';

  @override
  String get manageProducts => '商品管理';

  @override
  String get manageOrders => '订单管理';

  @override
  String get manageUsers => '用户管理';

  @override
  String get manageVouchers => '优惠券管理';

  @override
  String get settings => '设置';

  @override
  String get addNewProduct => '添加新商品';

  @override
  String get editProduct => '编辑商品';

  @override
  String get productName => '商品名称';

  @override
  String get price => '价格';

  @override
  String get stock => '库存';

  @override
  String get category => '分类';

  @override
  String get save => '保存';

  @override
  String get status => '状态';

  @override
  String get actions => '操作';

  @override
  String get search => '搜索';

  @override
  String get filter => '筛选';

  @override
  String get all => '全部';

  @override
  String get orderTracking => '订单追踪';

  @override
  String get deliveryStatus => '配送状态';

  @override
  String get trackOrder => '追踪订单';

  @override
  String get estimatedDelivery => '预计送达';

  @override
  String get orderID => '订单编号';

  @override
  String get items => '商品';

  @override
  String get viewDetails => '查看详情';

  @override
  String get notifications => '消息通知';

  @override
  String get markAllAsRead => '全部标记为已读';

  @override
  String get noNotifications => '暂无通知';

  @override
  String get messages => '客服消息';

  @override
  String get typeAMessage => '输入消息...';

  @override
  String get send => '发送';

  @override
  String get contactSupport => '联系客服';

  @override
  String get subject => '主题';

  @override
  String get message => '内容';

  @override
  String get submit => '提交';

  @override
  String get checkDelivery => '查询配送范围';

  @override
  String get enterPostcodeToCheck => '输入邮政编码查询是否可送达。';

  @override
  String get availableForDelivery => '支持配送';

  @override
  String get notAvailableForDelivery => '超出配送范围';

  @override
  String get model3DViewer => '3D模型展示';

  @override
  String get arViewer => 'AR实景体验';

  @override
  String get rotate360 => '360°旋转';

  @override
  String get tapToPlaceInRoom => '点击将家具放置在房间中';

  @override
  String get pushNotificationsSub => '接收订单动态与促销';

  @override
  String get appLanguage => '应用语言';

  @override
  String get colorTheme => '颜色主题';

  @override
  String get darkThemes => '深色主题';

  @override
  String get lightThemes => '浅色主题';

  @override
  String get privacyPolicyTitle => 'UrbanNest 隐私政策：';

  @override
  String get termsOfService => '服务条款';

  @override
  String get termsOfServiceTitle => 'UrbanNest 服务条款：';

  @override
  String get repliesWithin1Day => '1 个工作日内回复';

  @override
  String get notificationsEnabled => '已开启通知';

  @override
  String get notificationsDisabled => '已关闭通知';

  @override
  String get welcomeGuest => '欢迎，游客！';

  @override
  String get guestLoginPrompt => '登录或注册即可管理订单、收藏夹、收货地址，并与客服沟通。';

  @override
  String get registerAccount => '注册账号';

  @override
  String get urbanNestWallet => 'UrbanNest 钱包';

  @override
  String get topUpViaPaypal => '通过 PayPal 充值';

  @override
  String topUpSuccess(Object amount) {
    return '成功向您的钱包充值 RM $amount！';
  }

  @override
  String get topUpFailed => '充值失败';

  @override
  String get rewardsAndTiers => 'UrbanNest 奖励与会员等级 🌟';

  @override
  String get wishlist => '我的收藏';

  @override
  String get topUpNow => '立即充值';

  @override
  String get totalTopUpAmount => '充值总额';

  @override
  String get enterPreferredAmount => '输入充值金额';

  @override
  String get amountLimitHint => '请输入 RM 10.00 至 RM 500.00 之间的金额';

  @override
  String get paySecurelyPaypal => '使用 PayPal 安全支付';

  @override
  String get paymentCancelledFailed => '支付已被取消或失败';

  @override
  String get noOrdersYet => '暂无订单';

  @override
  String get pleaseLoginWishlist => '请登录后查看您的收藏夹';

  @override
  String get loginNow => '立即登录';

  @override
  String get removedFromWishlist => '已从收藏夹中移除';

  @override
  String get searchFurnitureHint => '搜索家具（如沙发、椅子）...';

  @override
  String get catOutdoor => '户外家具';

  @override
  String get catTvStands => '电视柜';

  @override
  String get catBookshelves => '书架';

  @override
  String get selectAll => '全选';

  @override
  String cartTypeAndQuantity(int types, int quantity) {
    return '商品款数：$types · 商品件数：$quantity';
  }

  @override
  String get deliveryAndInstallation => '配送与安装';

  @override
  String proceedToCheckoutCount(int count) {
    return '前往结账（$count款商品）';
  }

  @override
  String get selectItemsToCheckout => '选择商品结账';

  @override
  String get selectAtLeastOneCartItem => '请至少选择一件商品再结账';

  @override
  String get voucherAvailable => '🎁 可使用会员优惠券，点击领取';

  @override
  String get applyVoucherOrRewards => '使用优惠券 / 会员奖励';

  @override
  String get voucherLabel => '优惠券：';

  @override
  String get freeShipping => '（免运费）';

  @override
  String get selectShippingAddress => '选择配送地址';

  @override
  String get selectedShippingAddress => '已选配送地址';

  @override
  String get addNewAddress => '+ 添加新地址';

  @override
  String get addShippingAddress => '+ 添加配送地址';

  @override
  String postcodeWithValue(String postcode) {
    return '邮政编码：$postcode';
  }

  @override
  String walletBalanceStatus(String amount, String status) {
    return '钱包余额：RM $amount · $status';
  }

  @override
  String get walletSufficient => '余额足以支付此订单';

  @override
  String get walletInsufficient => '余额不足以支付此订单';

  @override
  String get addShippingAddressToContinue => '请添加配送地址以继续';

  @override
  String get addAddressToContinue => '添加地址以继续';

  @override
  String subtotalBreakdown(int types, int quantity) {
    return '小计（$types 款，$quantity 件）';
  }

  @override
  String get totalAmountToPayLabel => '应付总金额：';

  @override
  String get aiDesigner => 'UrbanNest AI 设计师';

  @override
  String get clearChat => '清空对话';

  @override
  String get aiWelcome => '可以咨询家具、配色、价格或室内设计。';

  @override
  String get aiExample => '例如：“小户型适合什么现代沙发？”';

  @override
  String get aiThinking => 'AI 正在思考…';

  @override
  String get aiInputHint => '输入您的设计问题…';

  @override
  String get aiNotConfigured => 'AI 助手尚未连接。配置已批准的 AI 服务后才能获得回复。';

  @override
  String get allOrderFilters => '全部';

  @override
  String noOrdersForStatus(String status) {
    return '没有$status订单';
  }

  @override
  String get exploreFurnitureMessage => '探索我们的家具系列，发现适合您的家具。';

  @override
  String get startShopping => '开始购物';

  @override
  String get freeGift => '赠品';

  @override
  String orderItemsSummary(int count, String names) {
    return '$count 件商品：$names';
  }

  @override
  String orderTotal(String amount) {
    return '总计：RM $amount';
  }

  @override
  String get unknownProduct => '商品';

  @override
  String get statusConfirmed => '已确认';

  @override
  String get catalogueMatches => '目录中的匹配商品：';

  @override
  String get catalogueNoMatches => '没有找到匹配商品。请尝试输入“沙发”或“barn lamp”等商品名称。';

  @override
  String get catalogueUnavailable => '无法加载商品目录。请检查网络连接后重试。';

  @override
  String get cataloguePriceNote => '价格来自当前 UrbanNest 商品目录。';

  @override
  String get newEnquiry => '新咨询';

  @override
  String get supportOnline => '客服在线';

  @override
  String get supportOffline => '客服暂时离线 — 将于上午 9 点开始回复';

  @override
  String get orderIssue => '订单问题';

  @override
  String get productQuestion => '商品咨询';

  @override
  String get deliveryTopic => '配送';

  @override
  String get refundTopic => '退款';

  @override
  String get otherTopic => '其他';

  @override
  String get tapToStartChatting => '点击开始聊天';

  @override
  String get deletedMessage => '此消息已删除';

  @override
  String get photoAttachment => '[照片]';

  @override
  String get urbanNestSupport => 'UrbanNest 客服';

  @override
  String get officialSupport => '官方客服';

  @override
  String get chatWithSupport => '联系 UrbanNest 客服';

  @override
  String get howCanWeHelp => '今天有什么可以帮您？';

  @override
  String get deleteForMe => '仅为我删除';

  @override
  String get deleteForEveryone => '为所有人删除';

  @override
  String get deleteMessage => '删除消息';

  @override
  String get deleteMessageConfirm => '确定要删除此消息吗？';

  @override
  String get photoFromGallery => '从相册选择照片';

  @override
  String get takePhoto => '拍摄照片';

  @override
  String get imageLoadFailed => '[图片加载失败]';

  @override
  String get seen => '已读';

  @override
  String get sendPhoto => '发送照片';

  @override
  String orderSummaryLine(String number, String amount, String status) {
    return '订单 #$number · 总计：RM $amount · $status';
  }

  @override
  String get supportHours => '客服将在工作时间回复（上午 9 点至下午 6 点）';

  @override
  String get supportMessagePrefix => '您好，我需要咨询：';

  @override
  String get whereIsMyOrder => '我的订单在哪里？';

  @override
  String get returnItemRequest => '我想退货';

  @override
  String get today => '今天';

  @override
  String get yesterday => '昨天';

  @override
  String get deleteMessageFailed => '无法删除消息';

  @override
  String orderTotalStatus(String amount, String status) {
    return '总计：RM $amount · $status';
  }

  @override
  String get deleteReview => '删除评价';

  @override
  String get deleteReviewConfirm => '确定要删除您的评价吗？';

  @override
  String get claimFreeGift => '领取免费赠品';

  @override
  String get selectAddress => '选择地址';

  @override
  String get productNotFound => '未找到商品';

  @override
  String get standardColor => '标准颜色';

  @override
  String invalidVoucherCode(String code) {
    return '优惠券代码“$code”无效。';
  }

  @override
  String voucherDisabled(String code) {
    return '优惠券“$code”当前已停用。';
  }

  @override
  String voucherMinSpend(String amount) {
    return '最低消费需达到 RM $amount。';
  }

  @override
  String voucherApplied(String code, String detail) {
    return '优惠券 $code 已成功使用！（$detail）';
  }

  @override
  String giftClaimed(String number) {
    return '赠品领取成功！订单 #$number 等待处理中。';
  }

  @override
  String get claimGiftFailed => '无法领取赠品，请重试。';

  @override
  String selectColorPrompt(String color) {
    return '请选择：$color';
  }

  @override
  String get immersive360Title => '沉浸式 360° 体验';

  @override
  String get immersive360Description => '在 3D 展示中查看家具尺寸与不同角度。';

  @override
  String get orderStatusLabel => '订单状态';

  @override
  String get locked => '已锁定';

  @override
  String get orderItemsLabel => '订单商品';

  @override
  String quantityPrice(String quantity, String price) {
    return '数量：$quantity · RM $price';
  }

  @override
  String get trackingHistory => '物流记录';

  @override
  String get orderPlaced => '订单已提交';

  @override
  String get orderReceived => '我们已收到您的订单';

  @override
  String get contactSupportOrder => '联系客户服务咨询此订单';

  @override
  String get cancelGiftOrder => '取消赠品订单';

  @override
  String get cancelOrderRefundRequest => '取消订单并申请退款';

  @override
  String get viewCreditNote => '查看贷项通知单 / 销售退货';

  @override
  String itemsToLevelUp(int count) {
    return '还需购买 $count 件商品即可升级！';
  }

  @override
  String get highestTierReached => '🌟 已达到最高 VIP 等级！';

  @override
  String get upgradeVouchers => '升级优惠券';

  @override
  String get rewardsSection => '奖励';

  @override
  String get giftComingSoon => '礼品即将推出';

  @override
  String get membershipTermsTitle => '会员等级条款与条件';

  @override
  String get rewardsOverview => 'UrbanNest 奖励计划简介';

  @override
  String get tierColumn => '等级';

  @override
  String get nameColumn => '名称';

  @override
  String get itemsRequiredColumn => '所需商品数';

  @override
  String get privacyPolicyContent =>
      '1. 数据收集：我们会收集账户资料（姓名、电子邮箱）和配送地址，以处理家具订单。\n\n2. 数据用途：信息仅用于订单配送、付款验证和客户服务。\n\n3. 安全：交易和敏感数据通过 Supabase Auth 与 SSL 保护。\n\n4. 数据管理：您可在个人资料设置中编辑或删除个人数据。';

  @override
  String get termsContent =>
      '1. 订单：订单需视商品库存情况并以付款确认为准。\n\n2. 配送：配送时间仅为估计，可能因地点而异。\n\n3. 退货：取消和退款资格取决于订单状态及退货政策。\n\n4. 奖励：优惠券和等级礼品仅限账户持有人使用，并可能需要符合资格条件。';

  @override
  String topUpAmountLimit(String min, String max) {
    return '请输入 RM $min 至 RM $max 之间的金额。';
  }

  @override
  String newPromoVoucherWithCode(String code) {
    return '新促销优惠券：$code';
  }

  @override
  String promoVoucherBody(String code, String amount) {
    return '使用代码 $code，下次购买可享 RM $amount 折扣！';
  }

  @override
  String get eInvoice => '电子发票';

  @override
  String orderUpdateWithId(String id) {
    return '订单 $id 更新';
  }

  @override
  String orderStatusBody(String status) {
    return '您的订单目前状态：$status。';
  }

  @override
  String get allNotificationsRead => '所有通知已标记为已读';

  @override
  String orderWithId(String id) {
    return '订单 $id';
  }

  @override
  String get orderNotFound => '未找到订单';

  @override
  String get claimRewardAction => '领取';

  @override
  String get claimedRewardStatus => '已领取';

  @override
  String get unavailableRewardStatus => '暂不可用';

  @override
  String get membershipTermsBody =>
      '• 所有会员创建账户后会自动加入 UrbanNest 奖励俱乐部，并从第 1 级（Urban Seeker）开始。\n• 等级依据已完成订单中购买的家具件数计算。\n• 已取消或退款的订单不计入等级进度。\n• 等级礼品可通过免费订单领取，并享有免费配送。\n• 优惠券不可转让，每位会员仅可使用一次。\n• 取消礼品订单后，库存和领取资格将恢复。';

  @override
  String get availableMemberRewards => '可用会员奖励';

  @override
  String get selectVoucher => '选择';

  @override
  String get removeVoucher => '移除';

  @override
  String voucherMinSpendMet(String amount) {
    return '已达到最低消费金额（RM $amount）';
  }

  @override
  String voucherFixedDiscount(String amount) {
    return '减 RM $amount';
  }

  @override
  String voucherPercentDiscount(String amount) {
    return '折扣 $amount%';
  }

  @override
  String get voucherFreeShipping => '免费配送';

  @override
  String voucherMinimumSpend(String amount) {
    return '最低消费 RM $amount';
  }

  @override
  String get voucherRemoved => '优惠券已移除';

  @override
  String voucherTierRequirement(int required, int current) {
    return '此奖励需要累计购买 $required 件商品；您已完成订单累计 $current 件。';
  }

  @override
  String reviewCountSummary(int count) {
    return '基于 $count 条评价';
  }

  @override
  String get noDescriptionAvailable => '暂无该商品的说明。';

  @override
  String get specifications => '商品规格';

  @override
  String get width => '宽度';

  @override
  String get height => '高度';

  @override
  String get depth => '深度';

  @override
  String get weight => '重量';

  @override
  String get outOfStock => '缺货';

  @override
  String get addedToCart => '已加入';

  @override
  String get showMore => '展开阅读';

  @override
  String get showLess => '收起';

  @override
  String orderStatusUpdatedBy(String status) {
    return '订单状态已更新为$status。';
  }

  @override
  String get orderCancelledRestocked => '订单已取消，库存已恢复。';

  @override
  String voucherInvalidWithCode(String code) {
    return '优惠券代码“$code”无效。';
  }

  @override
  String voucherDisabledWithCode(String code) {
    return '优惠券“$code”当前已停用。';
  }

  @override
  String voucherAppliedToast(String code, String detail) {
    return '优惠券 $code 已成功使用（$detail）。';
  }

  @override
  String get voucherReadyToUse => '可使用';

  @override
  String get freeGiftDelivery => '免费赠品，免费配送。';

  @override
  String get homeDeliveryAvailable => '提供送货上门';

  @override
  String get verifiedBuyer => '已验证买家';

  @override
  String get reviewAuthorYou => '本人';

  @override
  String get cancelGiftOrderConfirm => '确定取消此赠品订单吗？库存将恢复，您可以再次领取会员礼品。';

  @override
  String get cancelOrderRefundConfirm =>
      '确定取消此订单吗？全额将退回 UrbanNest 钱包，并开具贷项通知单。';

  @override
  String get cancelOrderAction => '是，取消订单';

  @override
  String get no => '否';

  @override
  String directCheckoutTitle(int count) {
    return '直接结账（$count件商品）';
  }

  @override
  String get walletPaymentTitle => 'UrbanNest 钱包余额';

  @override
  String get payFromWallet => '直接使用钱包余额支付';

  @override
  String colorAndQuantity(String color, int quantity) {
    return '颜色：$color · 数量：$quantity';
  }

  @override
  String quantityOnly(int quantity) {
    return '数量：$quantity';
  }

  @override
  String secureCheckoutTitle(int types, int quantity) {
    return '安全结账（$types款商品，共$quantity件）';
  }

  @override
  String get enterVoucherCodePrompt => '请输入优惠券代码。';

  @override
  String get voucherAlreadyUsed => '此优惠券已使用。';

  @override
  String get claimRewardBeforeUse => '请先在会员奖励中领取此奖励再使用。';

  @override
  String get insufficientBalanceTopUp => '钱包余额不足，请先充值。';

  @override
  String get pleaseLoginToPurchase => '请先登录再购买。';

  @override
  String get dragRotateZoom => '拖动旋转 · 双指缩放';

  @override
  String colorOption(String color) {
    return '颜色：$color';
  }

  @override
  String get favorite => '收藏';

  @override
  String switchedToColor(String color) {
    return '已切换为$color';
  }

  @override
  String get modelCouldNotLoad => '3D 模型无法加载，请重试。';

  @override
  String get previewReloadHint => '预览未加载？请重新加载 3D 模型。';

  @override
  String get reloadModel => '重新加载 3D 模型';

  @override
  String get angleFront => '正面';

  @override
  String get angleThreeQuarter => '斜前方';

  @override
  String get angleSide => '侧面';

  @override
  String get angleBack => '背面';

  @override
  String get productDimensions => '产品尺寸';

  @override
  String get addedToWishlist => '已加入收藏。';

  @override
  String get failedToUpdateWishlist => '无法更新收藏夹。';

  @override
  String orderItemsCompact(int count, String names) {
    return '$count件 · $names';
  }

  @override
  String orderAmountCompact(String amount) {
    return 'RM $amount';
  }

  @override
  String get orderDetailsShort => '详情';

  @override
  String orderPlacedToast(String number) {
    return '订单 $number 已成功提交。';
  }
}
