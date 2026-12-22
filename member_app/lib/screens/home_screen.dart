import 'dart:async';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import '../l10n/l10n_extension.dart';
import '../utils/l10n_helpers.dart';
import '../services/api_service.dart';
import '../services/auth_service.dart';
import '../services/rewards_service.dart';
import '../services/notification_service.dart';
import '../services/badge_provider.dart';
import '../widgets/badge_widgets.dart';
import '../utils/constants.dart';
import 'product_detail_screen.dart';
import 'cart_screen.dart';
import 'messages_screen.dart';
import 'profile_screen.dart';
import 'login_screen.dart';
import 'rewards_screen.dart';
import 'orders_tab_screen.dart';
import 'notifications_screen.dart';


class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> with RouteAware {
  int _currentIndex = 0;
  late Future<List> _featuredFuture;
  late Future<List> _categoriesFuture;
  late Future<Map<String, dynamic>?> _bannerFuture;
  final _searchCtrl = TextEditingController();
  final _scrollController = ScrollController();
  bool _isVideoPlaying = true;
  bool hasUnreadMessages = false;

  RealtimeChannel? _bannerChannel;
  PageRoute<dynamic>? _subscribedRoute;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final route = ModalRoute.of(context);
    if (route is PageRoute<dynamic> && route != _subscribedRoute) {
      if (_subscribedRoute != null) appRouteObserver.unsubscribe(this);
      _subscribedRoute = route;
      appRouteObserver.subscribe(this, route);
    }
  }

  @override
  void didPopNext() {
    _refreshData();
  }

  @override
  void initState() {
    super.initState();
    final api = Provider.of<ApiService>(context, listen: false);
    _featuredFuture = api.getTrendingProducts(8);
    _categoriesFuture = api.getCategories();
    _bannerFuture = _fetchBannerSettings();
    _subscribeToBannerChanges();
    _checkUnreadMessages();

    WidgetsBinding.instance.addPostFrameCallback((_) {
      final auth = Provider.of<AuthService>(context, listen: false);
      if (auth.isLoggedIn) {
        Provider.of<RewardsService>(context, listen: false).fetchRewards(auth.userId);
        Provider.of<NotificationService>(context, listen: false).fetchNotifications(auth.userId);
      }
    });

    _scrollController.addListener(() {
      final shouldPlay = _scrollController.offset < 150;
      if (shouldPlay != _isVideoPlaying) {
        setState(() {
          _isVideoPlaying = shouldPlay;
        });
      }
    });
  }

  void _subscribeToBannerChanges() {
    try {
      _bannerChannel = Supabase.instance.client
          .channel('public:banners')
          .onPostgresChanges(
            event: PostgresChangeEvent.all,
            schema: 'public',
            table: 'banners',
            callback: (payload) {
              if (mounted) {
                setState(() {
                  _bannerFuture = _fetchBannerSettings();
                });
              }
            },
          )
          .subscribe();
    } catch (_) {}
  }

  Future<void> _refreshData() async {
    final api = Provider.of<ApiService>(context, listen: false);
    setState(() {
      _featuredFuture = api.getTrendingProducts(8);
      _categoriesFuture = api.getCategories();
      _bannerFuture = _fetchBannerSettings();
    });
    await _featuredFuture;
  }

  Future<void> _checkUnreadMessages() async {
    try {
      final auth = Provider.of<AuthService>(context, listen: false);
      final prefs = await SharedPreferences.getInstance();
      final lastReadMsg = prefs.getInt('last_read_messages_${auth.userId}') ?? 0;
      final msgs = await Supabase.instance.client
          .from('messages')
          .select('created_at')
          .eq('receiver_id', auth.userId)
          .order('created_at', ascending: false)
          .limit(1);
      if (msgs is List && msgs.isNotEmpty) {
        final dt = DateTime.tryParse(msgs[0]['created_at']?.toString() ?? '');
        if (dt != null && dt.millisecondsSinceEpoch > lastReadMsg) {
          setState(() => hasUnreadMessages = true);
        }
      }
    } catch (_) {}
  }

  @override
  void dispose() {
    appRouteObserver.unsubscribe(this);
    _bannerChannel?.unsubscribe();
    _scrollController.dispose();
    _searchCtrl.dispose();
    super.dispose();
  }

  Future<Map<String, dynamic>?> _fetchBannerSettings() async {
    try {
      // 1. Fetch active banner from 'banners' table
      try {
        final bannerRes = await Supabase.instance.client
            .from('banners')
            .select()
            .eq('is_active', true)
            .order('created_at', ascending: false)
            .limit(1)
            .maybeSingle();

        if (bannerRes != null) {
          final String url = bannerRes['url']?.toString() ?? '';
          final String type = bannerRes['type']?.toString() ?? 'photo';
          return {
            'title': bannerRes['title']?.toString() ?? 'Modern Living\nStarts Here',
            'subtitle': bannerRes['subtitle']?.toString() ?? 'Premium Furniture for Your Home',
            'image_url': type == 'photo' ? url : '',
            'video_url': type == 'video' ? url : '',
          };
        }
      } catch (_) {}

      // 2. Fallback to 'store_settings'
      try {
        final res = await Supabase.instance.client
            .from('store_settings')
            .select()
            .eq('key', 'home_banner')
            .maybeSingle();

        if (res != null) {
          return {
            'title': res['title'] ?? 'Modern Living\nStarts Here',
            'subtitle': res['subtitle'] ?? 'Premium Furniture for Your Home',
            'image_url': res['image_url'] ?? '',
            'video_url': res['video_url'] ?? '',
          };
        }
      } catch (_) {}

      // 3. Fallback to SharedPreferences
      final prefs = await SharedPreferences.getInstance();
      return {
        'title': prefs.getString('banner_title') ?? 'Modern Living\nStarts Here',
        'subtitle': prefs.getString('banner_subtitle') ?? 'Premium Furniture for Your Home',
        'image_url': prefs.getString('banner_image_url') ?? '',
        'video_url': prefs.getString('banner_video_url') ?? '',
      };
    } catch (_) {
      return null;
    }
  }

  void _performSearch(String query) {
    if (query.trim().isEmpty) return;
    setState(() => _isVideoPlaying = false);
    Navigator.push(
      context,
      MaterialPageRoute(builder: (_) => SearchResultsScreen(query: query.trim())),
    );
  }

  @override
  Widget build(BuildContext context) {
    final pages = [
      _buildHomeTab(),
      OrdersTabScreen(
        isRootTab: true,
        onStartShopping: () => setState(() => _currentIndex = 0),
      ),
      const MessagesScreen(),
      const ProfileScreen(),
    ];

    return PopScope(
      canPop: false,
      onPopInvoked: (didPop) {
        if (didPop) return;
        if (_currentIndex != 0) {
          setState(() {
            _currentIndex = 0;
            _isVideoPlaying = true;
          });
        } else {
          handleBackPress(context);
        }
      },
      child: Scaffold(
        body: IndexedStack(
          index: _currentIndex,
          children: pages,
        ),
        bottomNavigationBar: Consumer<BadgeProvider>(
          builder: (context, badgeProvider, _) => Container(
            decoration: BoxDecoration(
              color: AppTheme.card(context),
              border: Border(top: BorderSide(color: AppTheme.borderColor(context).withOpacity(0.2))),
            ),
            child: BottomNavigationBar(
              currentIndex: _currentIndex,
              onTap: (i) => setState(() {
                _currentIndex = i;
                if (i != 0) _isVideoPlaying = false;
              }),
              backgroundColor: Colors.transparent,
              elevation: 0,
              type: BottomNavigationBarType.fixed,
              selectedItemColor: AppTheme.borderColor(context),
              unselectedItemColor: Colors.grey[600],
              items: [
                BottomNavigationBarItem(
                  icon: const Icon(Icons.home_outlined),
                  activeIcon: const Icon(Icons.home),
                  label: context.l10n.home,
                ),
                BottomNavigationBarItem(
                  icon: Stack(
                    clipBehavior: Clip.none,
                    children: [
                      const Icon(Icons.receipt_long_outlined),
                      if (badgeProvider.hasUnseenOrders)
                        const Positioned(right: -2, top: -2, child: RedDot(size: 8)),
                    ],
                  ),
                  activeIcon: Stack(
                    clipBehavior: Clip.none,
                    children: [
                      const Icon(Icons.receipt_long),
                      if (badgeProvider.hasUnseenOrders)
                        const Positioned(right: -2, top: -2, child: RedDot(size: 8)),
                    ],
                  ),
                  label: context.l10n.orders,
                ),
                BottomNavigationBarItem(
                  icon: Stack(
                    clipBehavior: Clip.none,
                    children: [
                      const Icon(Icons.chat_bubble_outline),
                      if (badgeProvider.hasUnreadMessages)
                        const Positioned(right: -2, top: -2, child: RedDot(size: 8)),
                    ],
                  ),
                  activeIcon: Stack(
                    clipBehavior: Clip.none,
                    children: [
                      const Icon(Icons.chat_bubble),
                      if (badgeProvider.hasUnreadMessages)
                        const Positioned(right: -2, top: -2, child: RedDot(size: 8)),
                    ],
                  ),
                  label: context.l10n.messages,
                ),
                BottomNavigationBarItem(
                  icon: Stack(
                    clipBehavior: Clip.none,
                    children: [
                      const Icon(Icons.person_outline),
                      if (badgeProvider.hasUnclaimedRewards)
                        const Positioned(right: -2, top: -2, child: RedDot(size: 8)),
                    ],
                  ),
                  activeIcon: Stack(
                    clipBehavior: Clip.none,
                    children: [
                      const Icon(Icons.person),
                      if (badgeProvider.hasUnclaimedRewards)
                        const Positioned(right: -2, top: -2, child: RedDot(size: 8)),
                    ],
                  ),
                  label: context.l10n.profile,
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildHomeTab() {
    return RefreshIndicator(
      color: AppTheme.borderColor(context),
      backgroundColor: AppTheme.card(context),
      onRefresh: _refreshData,
      child: SafeArea(
        child: CustomScrollView(
          controller: _scrollController,
          slivers: [
          // App Bar
          SliverToBoxAdapter(
            child: Padding(
              padding: const EdgeInsets.fromLTRB(20, 16, 20, 0),
              child: Consumer<AuthService>(
                builder: (context, auth, _) => Row(
                  children: [
                    Icon(Icons.home_outlined, color: AppTheme.borderColor(context), size: 28),
                    SizedBox(width: 8),
                    Text('UrbanNest', style: TextStyle(fontSize: 22, fontWeight: FontWeight.bold, color: AppTheme.borderColor(context))),
                    const Spacer(),
                    if (!auth.isLoggedIn)
                      TextButton.icon(
                        style: TextButton.styleFrom(
                          backgroundColor: AppTheme.borderColor(context).withOpacity(0.15),
                          foregroundColor: AppTheme.borderColor(context),
                          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                        ),
                        icon: const Icon(Icons.login, size: 16),
                        label: const Text('Login'),
                        onPressed: () {
                          Navigator.push(context, MaterialPageRoute(builder: (_) => const LoginScreen()));
                        },
                      ),
                    const SizedBox(width: 4),
                    // Top Bar Cart Icon with Number Badge
                    Consumer<BadgeProvider>(
                      builder: (context, badgeProvider, _) => IconButton(
                        icon: Stack(
                          clipBehavior: Clip.none,
                          children: [
                            Icon(Icons.shopping_cart_outlined, color: AppTheme.borderColor(context)),
                            if (badgeProvider.hasCartItems)
                              Positioned(
                                right: -6,
                                top: -4,
                                child: CountBadge(count: badgeProvider.cartCount),
                              ),
                          ],
                        ),
                        tooltip: 'Shopping Cart',
                        onPressed: () {
                          Navigator.push(
                            context,
                            MaterialPageRoute(builder: (_) => const CartScreen()),
                          );
                        },
                      ),
                    ),
                    Consumer<BadgeProvider>(
                      builder: (context, badgeProvider, _) {
                        return IconButton(
                          icon: Stack(
                            clipBehavior: Clip.none,
                            children: [
                              Icon(Icons.card_giftcard_rounded, color: AppTheme.borderColor(context)),
                              if (badgeProvider.hasUnclaimedRewards)
                                const Positioned(
                                  right: 0,
                                  top: 0,
                                  child: RedDot(size: 8),
                                ),
                            ],
                          ),
                          tooltip: 'Member Rewards & Tiers',
                          onPressed: () async {
                            final auth = Provider.of<AuthService>(context, listen: false);
                            await Navigator.push(context, MaterialPageRoute(builder: (_) => const RewardsScreen()));
                            if (auth.isLoggedIn) {
                              Provider.of<RewardsService>(context, listen: false).fetchRewards(auth.userId);
                              Provider.of<BadgeProvider>(context, listen: false).refreshBadges();
                            }
                          },
                        );
                      },
                    ),
                  ],
                ),
              ),
            ),
          ),

          // Search
          SliverToBoxAdapter(
            child: Padding(
              padding: const EdgeInsets.all(20),
              child: TextField(
                controller: _searchCtrl,
                style: TextStyle(color: Theme.of(context).colorScheme.onSurface),
                cursorColor: AppTheme.borderColor(context),
                decoration: InputDecoration(
                  hintText: context.l10n.searchFurnitureHint,
                  hintStyle: TextStyle(color: AppTheme.subtext(context)),
                  prefixIcon: Icon(Icons.search, color: AppTheme.borderColor(context)),
                  suffixIcon: IconButton(
                    icon: Icon(Icons.arrow_forward, color: AppTheme.borderColor(context)),
                    onPressed: () => _performSearch(_searchCtrl.text),
                  ),
                  filled: true,
                  fillColor: AppTheme.card(context),
                  border: OutlineInputBorder(borderRadius: BorderRadius.circular(14), borderSide: BorderSide.none),
                ),
                onSubmitted: _performSearch,
              ),
            ),
          ),

          // Dynamic Clickable Hero Banner (Photo / YouTube Video Support)
          SliverToBoxAdapter(
            child: FutureBuilder<Map<String, dynamic>?>(
              future: _bannerFuture,
              builder: (context, snapshot) {
                final banner = snapshot.data;
                final rawImageUrl = banner?['image_url']?.toString().trim() ?? '';
                final rawVideoUrl = banner?['video_url']?.toString().trim() ?? '';
                final title = banner?['title']?.toString() ?? 'Modern Living\nStarts Here';
                final subtitle = banner?['subtitle']?.toString() ?? 'Premium Furniture for Your Home';

                final ytId = extractYouTubeId(rawVideoUrl);
                final isYouTube = ytId != null;
                final displayImageUrl = isYouTube
                    ? 'https://img.youtube.com/vi/$ytId/hqdefault.jpg'
                    : (rawImageUrl.isNotEmpty ? rawImageUrl : '');
                final hasBackground = displayImageUrl.isNotEmpty;

                return GestureDetector(
                  onTap: () {
                    Navigator.push(
                      context,
                      MaterialPageRoute(builder: (_) => const AllProductsScreen()),
                    );
                  },
                  child: Container(
                    margin: const EdgeInsets.symmetric(horizontal: 20),
                    height: 160,
                    clipBehavior: Clip.antiAlias,
                    decoration: BoxDecoration(
                      borderRadius: BorderRadius.circular(16),
                      color: (rawVideoUrl.isNotEmpty || hasBackground) ? Colors.black : null,
                      gradient: (rawVideoUrl.isNotEmpty || hasBackground)
                          ? null
                          : LinearGradient(
                              colors: [AppTheme.borderColor(context).withOpacity(0.35), AppTheme.card(context)],
                              begin: Alignment.topLeft,
                              end: Alignment.bottomRight,
                            ),
                      border: Border.all(color: AppTheme.borderColor(context).withOpacity(0.4), width: 1.5),
                    ),
                    child: Stack(
                      children: [
                        // Background Video / Photo
                        if (rawVideoUrl.isNotEmpty)
                          Positioned.fill(
                            child: BannerVideoPlayer(videoUrl: rawVideoUrl, isPlaying: _isVideoPlaying),
                          )
                        else if (hasBackground)
                          Positioned.fill(
                            child: buildProductImage(
                              displayImageUrl,
                              height: 160,
                              width: double.infinity,
                              fit: BoxFit.cover,
                            ),
                          ),

                        // Dark Gradient Overlay
                        Positioned.fill(
                          child: IgnorePointer(
                            child: Container(
                              decoration: BoxDecoration(
                                gradient: LinearGradient(
                                  colors: (hasBackground || rawVideoUrl.isNotEmpty)
                                      ? [
                                          Colors.black.withOpacity(0.70),
                                          Colors.black.withOpacity(0.40),
                                          Colors.black.withOpacity(0.20),
                                        ]
                                      : [
                                          AppTheme.borderColor(context).withOpacity(0.3),
                                          AppTheme.card(context),
                                        ],
                                  begin: Alignment.centerLeft,
                                  end: Alignment.centerRight,
                                ),
                              ),
                            ),
                          ),
                        ),

                        // Watermark Icon if no background photo
                        if (!hasBackground && rawVideoUrl.isEmpty)
                          Positioned(
                            right: 10,
                            bottom: 0,
                            child: Icon(Icons.weekend, size: 100, color: AppTheme.borderColor(context).withOpacity(0.2)),
                          ),

                        // Banner Text Content (Entire card is clickable, "Shop Now" button removed as requested)
                        Padding(
                          padding: const EdgeInsets.all(20),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              Text(
                                title,
                                style: const TextStyle(fontSize: 22, fontWeight: FontWeight.bold, height: 1.2, color: Colors.white),
                              ),
                              const SizedBox(height: 6),
                              Text(
                                subtitle,
                                style: TextStyle(color: Colors.grey[300], fontSize: 13),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),
                );
              },
            ),
          ),

          // Shop by category Section (2-Column Tiles Grid)
          SliverToBoxAdapter(
            child: Padding(
              padding: const EdgeInsets.fromLTRB(20, 28, 20, 12),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Text(
                        context.l10n.shopByCategory,
                        style: TextStyle(fontSize: 22, fontWeight: FontWeight.bold, color: AppTheme.borderColor(context)),
                      ),
                      GestureDetector(
                        onTap: () => _showAllCategoriesModal(context),
                        child: Text(context.l10n.seeAll, style: TextStyle(color: AppTheme.borderColor(context), fontSize: 13, fontWeight: FontWeight.bold)),
                      ),
                    ],
                  ),
                  const SizedBox(height: 4),
                  Text(
                    context.l10n.tapTileToBrowse,
                    style: TextStyle(color: Colors.grey[400], fontSize: 13),
                  ),
                ],
              ),
            ),
          ),

          // 2-Column Square Category Tiles Grid
          SliverToBoxAdapter(
            child: FutureBuilder<List>(
              future: _categoriesFuture,
              builder: (context, snap) {
                if (!snap.hasData) return SizedBox(height: 150, child: Center(child: CircularProgressIndicator(color: AppTheme.borderColor(context))));
                final cats = snap.data!;
                final displayCats = cats.where((c) => !c['name'].toString().toLowerCase().contains('more')).toList();
                
                return Container(
                  padding: const EdgeInsets.symmetric(horizontal: 20),
                  child: GridView.builder(
                    shrinkWrap: true,
                    physics: const NeverScrollableScrollPhysics(),
                    gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                      crossAxisCount: 2,
                      childAspectRatio: 1.45,
                      crossAxisSpacing: 12,
                      mainAxisSpacing: 12,
                    ),
                    itemCount: displayCats.length > 4 ? 4 : displayCats.length,
                    itemBuilder: (_, i) {
                      final cat = displayCats[i];
                      return GestureDetector(
                        onTap: () {
                          setState(() => _isVideoPlaying = false);
                          Navigator.push(
                            context,
                            MaterialPageRoute(
                              builder: (_) => AllProductsScreen(
                                initialCategoryId: cat['id'],
                                categoryName: cat['name'],
                              ),
                            ),
                          );
                        },
                        child: Container(
                          decoration: BoxDecoration(
                            color: AppTheme.card(context),
                            borderRadius: BorderRadius.circular(18),
                            border: Border.all(color: AppTheme.borderColor(context).withOpacity(0.35), width: 1.5),
                            boxShadow: [
                              BoxShadow(
                                color: Colors.black.withOpacity(0.2),
                                blurRadius: 6,
                                spreadRadius: 1,
                              ),
                            ],
                          ),
                          child: Column(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              Icon(_getCategoryIcon(cat), color: AppTheme.borderColor(context), size: 30),
                              const SizedBox(height: 6),
                              Padding(
                                padding: const EdgeInsets.symmetric(horizontal: 8),
                                child: Text(
                                  getLocalizedCategoryName(cat, context),
                                  style: TextStyle(fontSize: 13, fontWeight: FontWeight.bold, color: AppTheme.text(context)),
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  textAlign: TextAlign.center,
                                ),
                              ),
                            ],
                          ),
                        ),
                      );
                    },
                  ),
                );
              },
            ),
          ),

          // Trending Products Header
          SliverToBoxAdapter(
            child: Padding(
              padding: const EdgeInsets.fromLTRB(20, 24, 20, 12),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text(context.l10n.trendingProducts, style: TextStyle(fontSize: 18, fontWeight: FontWeight.w600, color: AppTheme.text(context))),
                  GestureDetector(
                    onTap: () {
                      Navigator.push(context, MaterialPageRoute(builder: (_) => const AllProductsScreen()));
                    },
                    child: Text(context.l10n.seeAll, style: TextStyle(color: AppTheme.borderColor(context), fontSize: 13, fontWeight: FontWeight.bold)),
                  ),
                ],
              ),
            ),
          ),

          // Trending Products Grid
          FutureBuilder<List>(
            future: _featuredFuture,
            builder: (context, snap) {
              if (snap.connectionState == ConnectionState.waiting) {
                return SliverToBoxAdapter(child: Center(child: CircularProgressIndicator(color: AppTheme.borderColor(context))));
              }
              final products = snap.data ?? [];
              if (products.isEmpty) {
                return const SliverToBoxAdapter(child: Center(child: Text('No products available')));
              }
              return SliverPadding(
                padding: const EdgeInsets.symmetric(horizontal: 20),
                sliver: SliverGrid(
                  delegate: SliverChildBuilderDelegate(
                    (context, index) {
                      final product = products[index];
                      return GestureDetector(
                        onTap: () {
                          Navigator.push(
                            context,
                            MaterialPageRoute(builder: (_) => ProductDetailScreen(productId: product['id'])),
                          );
                        },
                        child: Container(
                          decoration: BoxDecoration(
                            color: AppTheme.card(context),
                            borderRadius: BorderRadius.circular(16),
                            border: Border.all(color: AppTheme.borderColor(context).withOpacity(0.15)),
                          ),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Expanded(
                                child: Container(
                                  width: double.infinity,
                                  decoration: BoxDecoration(
                                    borderRadius: const BorderRadius.vertical(top: Radius.circular(16)),
                                    color: Colors.grey[900],
                                  ),
                                  child: Stack(
                                    fit: StackFit.expand,
                                    children: [
                                      ClipRRect(
                                        borderRadius: const BorderRadius.vertical(top: Radius.circular(16)),
                                        child: buildProductImage(product['image'], fit: BoxFit.cover),
                                      ),
                                      if (product['trending_reason'] == 'featured' || product['is_featured'] == true)
                                        Positioned(
                                          top: 8,
                                          left: 8,
                                          child: Container(
                                            padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                                            decoration: BoxDecoration(
                                              color: AppTheme.borderColor(context),
                                              borderRadius: BorderRadius.circular(4),
                                            ),
                                            child: Text(
                                              context.l10n.hot,
                                              style: TextStyle(
                                                color: AppTheme.onAccent(context),
                                                fontWeight: FontWeight.bold,
                                                fontSize: 9,
                                              ),
                                            ),
                                          ),
                                        ),
                                      if (((product['stock'] as num?)?.toInt() ?? 0) <= 0)
                                        Container(
                                          color: Colors.black54,
                                          child: Center(
                                            child: Container(
                                              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                                              decoration: BoxDecoration(
                                                color: Colors.red,
                                                borderRadius: BorderRadius.circular(6),
                                              ),
                                              child: Text(
                                                context.l10n.outOfStock.toUpperCase(),
                                                style: const TextStyle(
                                                  color: Colors.white,
                                                  fontWeight: FontWeight.bold,
                                                  fontSize: 11,
                                                ),
                                              ),
                                            ),
                                          ),
                                        ),
                                    ],
                                  ),
                                ),
                              ),
                              Padding(
                                padding: const EdgeInsets.all(12),
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                      getLocalizedProductName(product, context),
                                      maxLines: 1,
                                      overflow: TextOverflow.ellipsis,
                                      style: const TextStyle(fontWeight: FontWeight.w600, fontSize: 13),
                                    ),
                                    const SizedBox(height: 4),
                                    Text(
                                      'RM ${product['price']}',
                                      style: TextStyle(color: AppTheme.borderColor(context), fontWeight: FontWeight.bold, fontSize: 13),
                                    ),
                                  ],
                                ),
                              ),
                            ],
                          ),
                        ),
                      );
                    },
                    childCount: products.length,
                  ),
                  gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                    crossAxisCount: 2,
                    childAspectRatio: 0.78,
                    crossAxisSpacing: 14,
                    mainAxisSpacing: 14,
                  ),
                ),
              );
            },
          ),
          const SliverToBoxAdapter(child: SizedBox(height: 30)),
        ],
      ),
    ),
  );
}

  void _showAllCategoriesModal(BuildContext context) {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: AppTheme.bg(context),
      shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(28))),
      builder: (ctx) {
        return Material(
          color: AppTheme.bg(ctx),
          borderRadius: const BorderRadius.vertical(top: Radius.circular(28)),
          clipBehavior: Clip.antiAlias,
          child: DraggableScrollableSheet(
          initialChildSize: 0.75,
          maxChildSize: 0.9,
          minChildSize: 0.5,
          expand: false,
          builder: (sheetCtx, scrollController) {
            return FutureBuilder<List>(
              future: _categoriesFuture,
              builder: (context, snap) {
                final cats = snap.data ?? [
                  {'id': 1, 'name': 'Chairs', 'icon': 'chair'},
                  {'id': 2, 'name': 'Tables', 'icon': 'table_restaurant'},
                  {'id': 3, 'name': 'Sofas', 'icon': 'weekend'},
                  {'id': 4, 'name': 'Beds', 'icon': 'bed'},
                  {'id': 5, 'name': 'Wardrobes', 'icon': 'wardrobe'},
                  {'id': 6, 'name': 'Cabinets', 'icon': 'kitchen'},
                  {'id': 7, 'name': 'Desks', 'icon': 'desk'},
                  {'id': 8, 'name': 'Bookshelves', 'icon': 'bookshelf'},
                  {'id': 9, 'name': 'TV Stands', 'icon': 'tv_stand'},
                  {'id': 10, 'name': 'Outdoor Furniture', 'icon': 'deck'},
                ];

                return Container(
                  padding: const EdgeInsets.all(24),
                  child: SingleChildScrollView(
                    controller: scrollController,
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  context.l10n.shopByCategory,
                                  style: TextStyle(color: AppTheme.borderColor(context), fontSize: 22, fontWeight: FontWeight.bold),
                                ),
                                SizedBox(height: 4),
                                Text(
                                  context.l10n.tapTileToBrowse,
                                  style: TextStyle(color: Colors.grey, fontSize: 13),
                                ),
                              ],
                            ),
                            IconButton(
                              icon: const Icon(Icons.close, color: Colors.grey),
                              onPressed: () => Navigator.pop(ctx),
                            ),
                          ],
                        ),
                        const SizedBox(height: 20),
                        GridView.builder(
                          shrinkWrap: true,
                          physics: const NeverScrollableScrollPhysics(),
                          gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                            crossAxisCount: 2,
                            childAspectRatio: 1.45,
                            crossAxisSpacing: 12,
                            mainAxisSpacing: 12,
                          ),
                          itemCount: cats.length,
                          itemBuilder: (_, i) {
                            final cat = cats[i];
                            return GestureDetector(
                              onTap: () {
                                Navigator.pop(ctx);
                                Navigator.push(
                                  context,
                                  MaterialPageRoute(
                                    builder: (_) => AllProductsScreen(
                                      initialCategoryId: cat['id'],
                                      categoryName: getLocalizedCategoryName(cat, context),
                                    ),
                                  ),
                                );
                              },
                              child: Container(
                                decoration: BoxDecoration(
                                  color: AppTheme.card(context),
                                  borderRadius: BorderRadius.circular(18),
                                  border: Border.all(color: AppTheme.borderColor(context).withOpacity(0.35), width: 1.5),
                                  boxShadow: [
                                    BoxShadow(
                                      color: Colors.black.withOpacity(0.2),
                                      blurRadius: 6,
                                      spreadRadius: 1,
                                    ),
                                  ],
                                ),
                                child: Column(
                                  mainAxisAlignment: MainAxisAlignment.center,
                                  children: [
                                    Icon(_getCategoryIcon(cat), color: AppTheme.borderColor(context), size: 30),
                                    const SizedBox(height: 6),
                                    Padding(
                                      padding: const EdgeInsets.symmetric(horizontal: 8),
                                      child: Text(
                                        getLocalizedCategoryName(cat, context),
                                        style: TextStyle(fontSize: 13, fontWeight: FontWeight.bold, color: AppTheme.text(context)),
                                        maxLines: 1,
                                        overflow: TextOverflow.ellipsis,
                                        textAlign: TextAlign.center,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            );
                          },
                        ),
                        const SizedBox(height: 20),
                      ],
                    ),
                  ),
                );
              },
            );
          },
        ),
        );
      },
    );
  }

  IconData _getCategoryIcon(dynamic cat) {
    if (cat is Map && cat['icon'] != null) {
      final iconKey = cat['icon'].toString();
      if (iconKey == 'chair') return Icons.chair;
      if (iconKey == 'table_restaurant' || iconKey == 'table') return Icons.table_restaurant;
      if (iconKey == 'weekend' || iconKey == 'sofa') return Icons.weekend;
      if (iconKey == 'bed') return Icons.bed;
      if (iconKey == 'wardrobe' || iconKey == 'door_sliding') return Icons.door_sliding;
      if (iconKey == 'cabinet' || iconKey == 'kitchen') return Icons.kitchen;
      if (iconKey == 'desk') return Icons.desk;
      if (iconKey == 'bookshelf' || iconKey == 'menu_book') return Icons.menu_book;
      if (iconKey == 'tv_stand' || iconKey == 'tv') return Icons.tv;
      if (iconKey == 'deck' || iconKey == 'outdoor') return Icons.deck;
      if (iconKey == 'lightbulb_outline') return Icons.lightbulb_outline;
      if (iconKey == 'local_florist') return Icons.local_florist;
      if (iconKey == 'grid_view_rounded') return Icons.grid_view_rounded;
    }
    final name = cat is Map ? (cat['name'] ?? '').toString() : cat.toString();
    final lower = name.toLowerCase();
    if (lower.contains('chair') || lower.contains('armchair')) return Icons.chair;
    if (lower.contains('table') || lower.contains('dining')) return Icons.table_restaurant;
    if (lower.contains('sofa') || lower.contains('couch') || lower.contains('sectional')) return Icons.weekend;
    if (lower.contains('bed') || lower.contains('storage')) return Icons.bed;
    if (lower.contains('wardrobe')) return Icons.door_sliding;
    if (lower.contains('cabinet')) return Icons.kitchen;
    if (lower.contains('desk') || lower.contains('office')) return Icons.desk;
    if (lower.contains('bookshelf') || lower.contains('book')) return Icons.menu_book;
    if (lower.contains('tv') || lower.contains('stand')) return Icons.tv;
    if (lower.contains('outdoor') || lower.contains('patio')) return Icons.deck;
    if (lower.contains('lamp') || lower.contains('light')) return Icons.lightbulb_outline;
    if (lower.contains('decor')) return Icons.local_florist;
    if (lower.contains('more') || lower.contains('other')) return Icons.grid_view_rounded;
    return Icons.category;
  }
}

// Search Results Screen
class SearchResultsScreen extends StatefulWidget {
  final String query;
  const SearchResultsScreen({super.key, required this.query});

  @override
  State<SearchResultsScreen> createState() => _SearchResultsScreenState();
}

class _SearchResultsScreenState extends State<SearchResultsScreen> {
  List results = [];
  bool loading = true;

  @override
  void initState() {
    super.initState();
    _search();
  }

  Future<void> _search() async {
    final api = Provider.of<ApiService>(context, listen: false);
    final list = await api.getProducts(search: widget.query);
    setState(() {
      results = list;
      loading = false;
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppTheme.bg(context),
      appBar: AppBar(
        backgroundColor: AppTheme.bg(context),
        title: Text('Search: "${widget.query}"', style: TextStyle(color: AppTheme.borderColor(context))),
        iconTheme: IconThemeData(color: AppTheme.borderColor(context)),
      ),
      body: loading
          ? Center(child: CircularProgressIndicator(color: AppTheme.borderColor(context)))
          : results.isEmpty
              ? const Center(child: Text('No furniture found matching your search.', style: TextStyle(color: Colors.grey)))
              : GridView.builder(
                  padding: const EdgeInsets.all(20),
                  gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                    crossAxisCount: 2,
                    childAspectRatio: 0.78,
                    crossAxisSpacing: 14,
                    mainAxisSpacing: 14,
                  ),
                  itemCount: results.length,
                  itemBuilder: (_, i) {
                    final product = results[i];
                    return GestureDetector(
                      onTap: () {
                        Navigator.push(context, MaterialPageRoute(builder: (_) => ProductDetailScreen(productId: product['id'])));
                      },
                      child: Container(
                        decoration: BoxDecoration(
                          color: AppTheme.card(context),
                          borderRadius: BorderRadius.circular(16),
                          border: Border.all(color: AppTheme.borderColor(context).withOpacity(0.15)),
                        ),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Expanded(
                              child: Container(
                                width: double.infinity,
                                decoration: BoxDecoration(
                                  borderRadius: const BorderRadius.vertical(top: Radius.circular(16)),
                                  color: Colors.grey[900],
                                ),
                                child: ClipRRect(
                                  borderRadius: const BorderRadius.vertical(top: Radius.circular(16)),
                                  child: buildProductImage(product['image'], fit: BoxFit.cover),
                                ),
                              ),
                            ),
                            Padding(
                              padding: const EdgeInsets.all(12),
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(getLocalizedProductName(product, context), maxLines: 1, overflow: TextOverflow.ellipsis, style: const TextStyle(fontWeight: FontWeight.w600, fontSize: 13)),
                                  SizedBox(height: 4),
                                  Text('RM ${product['price']}', style: TextStyle(color: AppTheme.borderColor(context), fontWeight: FontWeight.bold, fontSize: 13)),
                                ],
                              ),
                            ),
                          ],
                        ),
                      ),
                    );
                  },
                ),
    );
  }
}

// All Products Screen ("See All")
class AllProductsScreen extends StatefulWidget {
  final int? initialCategoryId;
  final String? categoryName;
  const AllProductsScreen({super.key, this.initialCategoryId, this.categoryName});

  @override
  State<AllProductsScreen> createState() => _AllProductsScreenState();
}

class _AllProductsScreenState extends State<AllProductsScreen> {
  List products = [];
  bool loading = true;
  int? selectedCategory;

  @override
  void initState() {
    super.initState();
    selectedCategory = widget.initialCategoryId;
    _loadProducts();
  }

  Future<void> _loadProducts() async {
    setState(() => loading = true);
    final api = Provider.of<ApiService>(context, listen: false);
    final list = await api.getProducts(categoryId: selectedCategory);
    setState(() {
      products = list;
      loading = false;
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppTheme.bg(context),
      appBar: AppBar(
        backgroundColor: AppTheme.card(context),
        title: Text(widget.categoryName ?? 'All Furniture', style: TextStyle(color: AppTheme.text(context), fontWeight: FontWeight.bold)),
        iconTheme: IconThemeData(color: AppTheme.borderColor(context)),
      ),
      body: loading
          ? Center(child: CircularProgressIndicator(color: AppTheme.borderColor(context)))
          : products.isEmpty
              ? Center(child: Text('No furniture available in this category.', style: TextStyle(color: AppTheme.subtext(context))))
              : GridView.builder(
                  padding: const EdgeInsets.all(20),
                  gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                    crossAxisCount: 2,
                    childAspectRatio: 0.78,
                    crossAxisSpacing: 14,
                    mainAxisSpacing: 14,
                  ),
                  itemCount: products.length,
                  itemBuilder: (_, i) {
                    final product = products[i];
                    return GestureDetector(
                      onTap: () {
                        Navigator.push(context, MaterialPageRoute(builder: (_) => ProductDetailScreen(productId: product['id'])));
                      },
                      child: Container(
                        decoration: BoxDecoration(
                          color: AppTheme.card(context),
                          borderRadius: BorderRadius.circular(16),
                          border: Border.all(color: AppTheme.borderColor(context)),
                        ),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Expanded(
                              child: Container(
                                width: double.infinity,
                                decoration: BoxDecoration(
                                  borderRadius: const BorderRadius.vertical(top: Radius.circular(16)),
                                  color: Colors.grey[200],
                                ),
                                child: ClipRRect(
                                  borderRadius: const BorderRadius.vertical(top: Radius.circular(16)),
                                  child: buildProductImage(product['image'], fit: BoxFit.cover),
                                ),
                              ),
                            ),
                            Padding(
                              padding: const EdgeInsets.all(12),
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(getLocalizedProductName(product, context), maxLines: 1, overflow: TextOverflow.ellipsis, style: TextStyle(fontWeight: FontWeight.w600, fontSize: 13, color: AppTheme.text(context))),
                                  SizedBox(height: 4),
                                  Text('RM ${product['price']}', style: TextStyle(color: AppTheme.borderColor(context), fontWeight: FontWeight.bold, fontSize: 13)),
                                ],
                              ),
                            ),
                          ],
                        ),
                      ),
                    );
                  },
                ),
    );
  }
}

// Banner Video Viewer Screen
class BannerVideoScreen extends StatelessWidget {
  final String videoUrl;
  final String title;

  const BannerVideoScreen({super.key, required this.videoUrl, required this.title});

  @override
  Widget build(BuildContext context) {
    final ytId = extractYouTubeId(videoUrl);

    return Scaffold(
      backgroundColor: AppTheme.bg(context),
      appBar: AppBar(
        backgroundColor: AppTheme.bg(context),
        leading: IconButton(
          icon: Icon(Icons.arrow_back, color: AppTheme.borderColor(context)),
          onPressed: () => Navigator.pop(context),
        ),
        title: Text(title, style: TextStyle(color: AppTheme.borderColor(context), fontWeight: FontWeight.bold, fontSize: 16)),
      ),
      body: Center(
        child: Padding(
          padding: const EdgeInsets.all(20),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              if (ytId != null) ...[
                ClipRRect(
                  borderRadius: BorderRadius.circular(16),
                  child: Stack(
                    alignment: Alignment.center,
                    children: [
                      Image.network(
                        'https://img.youtube.com/vi/$ytId/hqdefault.jpg',
                        fit: BoxFit.cover,
                        width: double.infinity,
                        height: 220,
                        errorBuilder: (_, __, ___) => Icon(Icons.video_library_rounded, size: 80, color: AppTheme.borderColor(context)),
                      ),
                      Container(
                        padding: const EdgeInsets.all(16),
                        decoration: BoxDecoration(
                          color: AppTheme.borderColor(context),
                          shape: BoxShape.circle,
                          boxShadow: [
                            BoxShadow(color: Colors.black.withOpacity(0.5), blurRadius: 10),
                          ],
                        ),
                        child: const Icon(Icons.play_arrow_rounded, color: Colors.black, size: 40),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 20),
                Text('YouTube Video ID: $ytId', style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 16)),
              ] else ...[
                Icon(Icons.video_collection_outlined, size: 80, color: AppTheme.borderColor(context)),
                const SizedBox(height: 16),
                Text(videoUrl, textAlign: TextAlign.center, style: const TextStyle(color: Colors.white, fontSize: 15)),
              ],
              const SizedBox(height: 24),
              ElevatedButton.icon(
                style: ElevatedButton.styleFrom(
                  backgroundColor: AppTheme.borderColor(context),
                  foregroundColor: AppTheme.onAccent(context),
                  padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 14),
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                ),
                icon: const Icon(Icons.play_circle_fill_rounded),
                label: const Text('Playing Live Promo Video', style: TextStyle(fontWeight: FontWeight.bold)),
                onPressed: () {},
              ),
            ],
          ),
        ),
      ),
    );
  }
}
