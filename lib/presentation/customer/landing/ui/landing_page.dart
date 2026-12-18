import 'dart:math' as math;
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:go_router/go_router.dart';
import 'package:url_launcher/url_launcher.dart';
import 'package:share_plus/share_plus.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/utils/analytics_service.dart';
import '../../../../core/utils/app_toast.dart';
import '../../../../core/utils/store_status_helper.dart';

class LandingPage extends StatelessWidget {
  const LandingPage({super.key});

  static const String _defaultDisplayPhone = '0838-1930-9651';
  static const String _defaultWaNumber = '6283819309651';
  static const String _defaultWaMessage =
      'Halo Admin Lemakin, saya ingin bertanya tentang menu dan pemesanan';
  static const String _defaultWaCateringMessage =
      'Halo Admin Lemakin, saya ingin bertanya tentang pesanan Catering & Snack Box';
  static const String _defaultOpeningTime = '09.00';
  static const String _defaultClosingTime = '21.00';
  static const String _defaultInstagramUrl = 'https://instagram.com/lemakin_';
  static const String _defaultMapsUrl = 'https://maps.google.com/?q=Lemakin';
  static const String _defaultShopeeFoodUrl =
      'https://shopee.co.id/universal-link/now-food/shop/23483840?deep_and_deferred=1&shareChannel=whatsapp';
  static const String _defaultGrabFoodUrl =
      'https://r.grab.com/g/6-20260811_155400_8094d016a858438cb4964fb57e401dc8_MEXMPS-6-C8DBATAYC7D2AN';
  static const String _defaultGoFoodUrl = 'https://gofood.link/a/UfsYYaJ';
  static const String _defaultCateringTitle = 'Catering & Snack Box';
  static const String _defaultCateringSubtitle =
      'Menerima pesanan porsi besar untuk acara keluarga & kantor.';

  Future<void> _launchExternalUrl(
    BuildContext context,
    String urlString,
  ) async {
    final uri = Uri.parse(urlString);
    try {
      if (await canLaunchUrl(uri)) {
        await launchUrl(uri, mode: LaunchMode.externalApplication);
      } else {
        if (context.mounted) {
          showAppToast(
            context,
            'Tidak dapat membuka tautan',
            type: AppToastType.error,
          );
        }
      }
    } catch (_) {
      if (context.mounted) {
        showAppToast(context, 'Gagal membuka tautan', type: AppToastType.error);
      }
    }
  }

  void _handleShare(BuildContext context) {
    AnalyticsService.logLandingClick('share');
    try {
      SharePlus.instance.share(
        ShareParams(
          text:
              'Nikmati aneka jajanan dan kuliner nikmat by Lemakin! Kunjungi menu kami di: https://lemakin.web.app/landing',
          subject: 'Jajanan by Lemakin',
        ),
      );
    } catch (_) {
      Clipboard.setData(
        const ClipboardData(text: 'https://lemakin.web.app/landing'),
      );
      showAppToast(
        context,
        'Link berhasil disalin ke clipboard!',
        type: AppToastType.success,
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFF0F1A36),
      body: Container(
        decoration: const BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [Color(0xFF132247), Color(0xFF0F1A36), Color(0xFF0A1024)],
          ),
        ),
        child: SafeArea(
          child: Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 500),
              child: StreamBuilder<DocumentSnapshot>(
                stream: StoreStatusHelper.stream,
                builder: (context, snapshot) {
                  String restaurantName = 'LEMAKIN';
                  String logoUrl = '';
                  String displayPhone = _defaultDisplayPhone;
                  String waNumber = _defaultWaNumber;
                  String waMessage = _defaultWaMessage;
                  String waCateringMessage = _defaultWaCateringMessage;
                  String openingTime = _defaultOpeningTime;
                  String closingTime = _defaultClosingTime;
                  String instagramUrl = _defaultInstagramUrl;
                  String mapsUrl = _defaultMapsUrl;
                  String shopeeFoodUrl = _defaultShopeeFoodUrl;
                  String grabFoodUrl = _defaultGrabFoodUrl;
                  String goFoodUrl = _defaultGoFoodUrl;
                  String cateringTitle = _defaultCateringTitle;
                  String cateringSubtitle = _defaultCateringSubtitle;

                  if (snapshot.hasData && snapshot.data!.exists) {
                    final sData =
                        snapshot.data!.data() as Map<String, dynamic>? ?? {};

                    if ((sData['restaurantName'] as String?)?.isNotEmpty ==
                        true) {
                      restaurantName = sData['restaurantName'] as String;
                    }
                    if ((sData['logoUrl'] as String?)?.isNotEmpty == true) {
                      logoUrl = sData['logoUrl'] as String;
                    }
                    if ((sData['displayPhone'] as String?)?.isNotEmpty ==
                        true) {
                      displayPhone = sData['displayPhone'] as String;
                    }
                    if ((sData['waNumber'] as String?)?.isNotEmpty == true) {
                      waNumber = sData['waNumber'] as String;
                    }
                    if ((sData['waMessage'] as String?)?.isNotEmpty == true) {
                      waMessage = sData['waMessage'] as String;
                    }
                    if ((sData['cateringWaMessage'] as String?)?.isNotEmpty ==
                        true) {
                      waCateringMessage =
                          sData['cateringWaMessage'] as String;
                    }
                    if ((sData['openingTime'] as String?)?.isNotEmpty == true) {
                      openingTime = (sData['openingTime'] as String).replaceAll(
                        ':',
                        '.',
                      );
                    }
                    if ((sData['closingTime'] as String?)?.isNotEmpty == true) {
                      closingTime = (sData['closingTime'] as String).replaceAll(
                        ':',
                        '.',
                      );
                    }
                    if ((sData['instagramUrl'] as String?)?.isNotEmpty ==
                        true) {
                      instagramUrl = sData['instagramUrl'] as String;
                    }
                    if ((sData['mapsUrl'] as String?)?.isNotEmpty == true) {
                      mapsUrl = sData['mapsUrl'] as String;
                    }
                    if ((sData['shopeeFoodUrl'] as String?)?.isNotEmpty ==
                        true) {
                      shopeeFoodUrl = sData['shopeeFoodUrl'] as String;
                    }
                    if ((sData['grabFoodUrl'] as String?)?.isNotEmpty == true) {
                      grabFoodUrl = sData['grabFoodUrl'] as String;
                    }
                    if ((sData['goFoodUrl'] as String?)?.isNotEmpty == true) {
                      goFoodUrl = sData['goFoodUrl'] as String;
                    }
                    if ((sData['cateringTitle'] as String?)?.isNotEmpty ==
                        true) {
                      cateringTitle = sData['cateringTitle'] as String;
                    }
                    if ((sData['cateringSubtitle'] as String?)?.isNotEmpty ==
                        true) {
                      cateringSubtitle = sData['cateringSubtitle'] as String;
                    }
                  }

                  final waUrl =
                      'https://wa.me/$waNumber?text=${Uri.encodeComponent(waMessage)}';
                  final waCateringUrl =
                      'https://wa.me/$waNumber?text=${Uri.encodeComponent(waCateringMessage)}';
                  final operationalHoursText =
                      'Buka: $openingTime - $closingTime WIB';

                  return CustomScrollView(
                    physics: const BouncingScrollPhysics(),
                    slivers: [
                      // Top App Bar with Share Icon
                      SliverToBoxAdapter(
                        child: Padding(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 16.0,
                            vertical: 8.0,
                          ),
                          child: Align(
                            alignment: Alignment.centerRight,
                            child: Material(
                              color: Colors.white.withValues(alpha: 0.12),
                              shape: const CircleBorder(),
                              clipBehavior: Clip.antiAlias,
                              child: IconButton(
                                icon: const Icon(
                                  Icons.share_outlined,
                                  color: Colors.white,
                                  size: 20,
                                ),
                                tooltip: 'Bagikan Link',
                                onPressed: () => _handleShare(context),
                              ),
                            ),
                          ),
                        ),
                      ),

                      // Header Profile Section
                      SliverToBoxAdapter(
                        child: Padding(
                          padding: const EdgeInsets.fromLTRB(24, 12, 24, 20),
                          child: Column(
                            children: [
                              // Circular Logo
                              Container(
                                width: 100,
                                height: 100,
                                padding: const EdgeInsets.all(4),
                                decoration: BoxDecoration(
                                  shape: BoxShape.circle,
                                  gradient: const LinearGradient(
                                    colors: [
                                      Color(0xFFFF5E62),
                                      Color(0xFFFF9966),
                                    ],
                                  ),
                                  boxShadow: [
                                    BoxShadow(
                                      color: AppColors.primary.withValues(
                                        alpha: 0.35,
                                      ),
                                      blurRadius: 20,
                                      offset: const Offset(0, 8),
                                    ),
                                  ],
                                ),
                                child: Container(
                                  decoration: const BoxDecoration(
                                    shape: BoxShape.circle,
                                    color: Colors.white,
                                  ),
                                  clipBehavior: Clip.antiAlias,
                                  child: logoUrl.isNotEmpty
                                      ? Image.network(
                                          logoUrl,
                                          fit: BoxFit.contain,
                                          errorBuilder: (
                                            context,
                                            error,
                                            stackTrace,
                                          ) => Image.asset(
                                            'assets/images/logo.png',
                                            fit: BoxFit.contain,
                                            errorBuilder: (
                                              context,
                                              error,
                                              stackTrace,
                                            ) => const Center(
                                              child: Icon(
                                                Icons.restaurant,
                                                color: AppColors.primary,
                                                size: 48,
                                              ),
                                            ),
                                          ),
                                        )
                                      : Image.asset(
                                          'assets/images/logo.png',
                                          fit: BoxFit.contain,
                                          errorBuilder: (
                                            context,
                                            error,
                                            stackTrace,
                                          ) => const Center(
                                            child: Icon(
                                              Icons.restaurant,
                                              color: AppColors.primary,
                                              size: 48,
                                            ),
                                          ),
                                        ),
                                ),
                              ),
                              const SizedBox(height: 16),

                              // Tagline
                              const Text(
                                'Jajanan by',
                                textAlign: TextAlign.center,
                                style: TextStyle(
                                  color: Color(0xFFCBD5E1),
                                  fontSize: 13,
                                  fontWeight: FontWeight.w500,
                                ),
                              ),

                              const SizedBox(height: 4),

                              // Brand Title
                              Text(
                                restaurantName.toUpperCase(),
                                textAlign: TextAlign.center,
                                style: const TextStyle(
                                  color: Colors.white,
                                  fontSize: 24,
                                  fontWeight: FontWeight.w900,
                                  letterSpacing: 1.5,
                                ),
                              ),

                              const SizedBox(height: 12),

                              // Contact Info Row
                              Container(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 14,
                                  vertical: 8,
                                ),
                                decoration: BoxDecoration(
                                  color: Colors.white.withValues(alpha: 0.08),
                                  borderRadius: BorderRadius.circular(12),
                                  border: Border.all(
                                    color: Colors.white.withValues(alpha: 0.1),
                                  ),
                                ),
                                child: Wrap(
                                  alignment: WrapAlignment.center,
                                  crossAxisAlignment: WrapCrossAlignment.center,
                                  spacing: 12,
                                  runSpacing: 6,
                                  children: [
                                    Row(
                                      mainAxisSize: MainAxisSize.min,
                                      children: [
                                        const Icon(
                                          Icons.phone_android,
                                          size: 13,
                                          color: Color(0xFF94A3B8),
                                        ),
                                        const SizedBox(width: 4),
                                        Text(
                                          displayPhone,
                                          style: const TextStyle(
                                            fontSize: 11,
                                            color: Color(0xFFE2E8F0),
                                          ),
                                        ),
                                      ],
                                    ),
                                    Row(
                                      mainAxisSize: MainAxisSize.min,
                                      children: [
                                        const Icon(
                                          Icons.access_time_filled,
                                          size: 13,
                                          color: Color(0xFF94A3B8),
                                        ),
                                        const SizedBox(width: 4),
                                        Text(
                                          operationalHoursText,
                                          style: const TextStyle(
                                            fontSize: 11,
                                            color: Color(0xFFE2E8F0),
                                          ),
                                        ),
                                      ],
                                    ),
                                  ],
                                ),
                              ),
                              const SizedBox(height: 18),

                              // Social Media Icons Row
                              Row(
                                mainAxisAlignment: MainAxisAlignment.center,
                                children: [
                                  _buildSocialIcon(
                                    assetPath: 'assets/images/ic_wa.png',
                                    tooltip: 'WhatsApp',
                                    onTap: () {
                                      AnalyticsService.logLandingClick(
                                        'whatsapp',
                                      );
                                      _launchExternalUrl(context, waUrl);
                                    },
                                  ),
                                  const SizedBox(width: 14),
                                  _buildSocialIcon(
                                    assetPath: 'assets/images/ic_ig.webp',
                                    tooltip: 'Instagram',
                                    onTap: () {
                                      AnalyticsService.logLandingClick(
                                        'instagram',
                                      );
                                      _launchExternalUrl(context, instagramUrl);
                                    },
                                  ),
                                  const SizedBox(width: 14),
                                  _buildSocialIcon(
                                    icon: Icons.location_on_outlined,
                                    tooltip: 'Google Maps',
                                    onTap: () {
                                      AnalyticsService.logLandingClick(
                                        'google_maps',
                                      );
                                      _launchExternalUrl(context, mapsUrl);
                                    },
                                  ),
                                ],
                              ),
                            ],
                          ),
                        ),
                      ),

                      // Action Link Cards Section
                      SliverPadding(
                        padding: const EdgeInsets.symmetric(horizontal: 20),
                        sliver: SliverList(
                          delegate: SliverChildListDelegate([
                            // 1. Highlight Action Button (Pesan Sekarang)
                            _BlinkingOrderCard(
                              onTap: () {
                                AnalyticsService.logLandingClick(
                                  'pesan_sekarang',
                                );
                                context.push('/menu?location=near');
                              },
                            ),

                            // Divider "atau"
                            Padding(
                              padding: const EdgeInsets.symmetric(vertical: 16),
                              child: Row(
                                children: [
                                  Expanded(
                                    child: Divider(
                                      color: Colors.white.withValues(
                                        alpha: 0.2,
                                      ),
                                      thickness: 1,
                                    ),
                                  ),
                                  const Padding(
                                    padding: EdgeInsets.symmetric(
                                      horizontal: 12,
                                    ),
                                    child: Text(
                                      'atau',
                                      style: TextStyle(
                                        color: Color(0xFF94A3B8),
                                        fontSize: 12,
                                        fontWeight: FontWeight.w500,
                                      ),
                                    ),
                                  ),
                                  Expanded(
                                    child: Divider(
                                      color: Colors.white.withValues(
                                        alpha: 0.2,
                                      ),
                                      thickness: 1,
                                    ),
                                  ),
                                ],
                              ),
                            ),

                            // 2. Order via ShopeeFood
                            _buildLinkCard(
                              title: 'Order via ShopeeFood',
                              assetPath: 'assets/images/ic_shopee.png',
                              iconBgColor: const Color(
                                0xFFEE4D2D,
                              ).withValues(alpha: 0.12),
                              onTap: () {
                                AnalyticsService.logLandingClick('shopee_food');
                                _launchExternalUrl(context, shopeeFoodUrl);
                              },
                            ),
                            const SizedBox(height: 12),

                            // 3. Order via GrabFood
                            _buildLinkCard(
                              title: 'Order via GrabFood',
                              assetPath: 'assets/images/ic_grab.png',
                              iconBgColor: const Color(
                                0xFF00B14F,
                              ).withValues(alpha: 0.12),
                              onTap: () {
                                AnalyticsService.logLandingClick('grab_food');
                                _launchExternalUrl(context, grabFoodUrl);
                              },
                            ),
                            const SizedBox(height: 12),

                            // 4. Order via GoFood
                            _buildLinkCard(
                              title: 'Order via GoFood',
                              assetPath: 'assets/images/ic_gojek.webp',
                              iconBgColor: const Color(
                                0xFFED2736,
                              ).withValues(alpha: 0.12),
                              onTap: () {
                                AnalyticsService.logLandingClick('go_food');
                                _launchExternalUrl(context, goFoodUrl);
                              },
                            ),
                            const SizedBox(height: 20),

                            // Promo / Highlight Banner Card (Catering & Snack Box)
                            Container(
                              decoration: BoxDecoration(
                                borderRadius: BorderRadius.circular(16),
                                gradient: const LinearGradient(
                                  colors: [
                                    Color(0xFF1E3A8A),
                                    Color(0xFF2563EB),
                                  ],
                                  begin: Alignment.topLeft,
                                  end: Alignment.bottomRight,
                                ),
                                boxShadow: [
                                  BoxShadow(
                                    color: const Color(
                                      0xFF2563EB,
                                    ).withValues(alpha: 0.25),
                                    blurRadius: 16,
                                    offset: const Offset(0, 6),
                                  ),
                                ],
                                border: Border.all(
                                  color: Colors.white.withValues(alpha: 0.2),
                                ),
                              ),
                              child: Material(
                                color: Colors.transparent,
                                child: InkWell(
                                  onTap: () {
                                    AnalyticsService.logLandingClick(
                                      'catering_snack_box',
                                    );
                                    _launchExternalUrl(context, waCateringUrl);
                                  },
                                  borderRadius: BorderRadius.circular(16),
                                  child: Padding(
                                    padding: const EdgeInsets.all(18),
                                    child: Row(
                                      children: [
                                        Container(
                                          width: 46,
                                          height: 46,
                                          decoration: BoxDecoration(
                                            color: Colors.white.withValues(
                                              alpha: 0.2,
                                            ),
                                            borderRadius:
                                                BorderRadius.circular(12),
                                          ),
                                          child: const Icon(
                                            Icons.celebration,
                                            color: Colors.white,
                                            size: 24,
                                          ),
                                        ),
                                        const SizedBox(width: 14),
                                        Expanded(
                                          child: Column(
                                            crossAxisAlignment:
                                                CrossAxisAlignment.start,
                                            children: [
                                              Text(
                                                cateringTitle,
                                                style: const TextStyle(
                                                  color: Colors.white,
                                                  fontSize: 14,
                                                  fontWeight: FontWeight.bold,
                                                ),
                                              ),
                                              const SizedBox(height: 2),
                                              Text(
                                                cateringSubtitle,
                                                style: const TextStyle(
                                                  color: Color(0xFFE0E7FF),
                                                  fontSize: 11,
                                                ),
                                              ),
                                            ],
                                          ),
                                        ),
                                        const SizedBox(width: 8),
                                        const Icon(
                                          Icons.chevron_right,
                                          color: Colors.white70,
                                          size: 22,
                                        ),
                                      ],
                                    ),
                                  ),
                                ),
                              ),
                            ),
                            const SizedBox(height: 36),

                            // Footer
                            Center(
                              child: Text(
                                '© ${DateTime.now().year} Jajanan by $restaurantName • All rights reserved',
                                style: const TextStyle(
                                  color: Color(0xFF64748B),
                                  fontSize: 11,
                                  fontWeight: FontWeight.w500,
                                ),
                              ),
                            ),
                            const SizedBox(height: 24),
                          ]),
                        ),
                      ),
                    ],
                  );
                },
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildSocialIcon({
    IconData? icon,
    String? assetPath,
    required String tooltip,
    required VoidCallback onTap,
  }) {
    return Material(
      color: Colors.white.withValues(alpha: 0.1),
      shape: const CircleBorder(),
      clipBehavior: Clip.antiAlias,
      child: Tooltip(
        message: tooltip,
        child: InkWell(
          onTap: onTap,
          child: Container(
            width: 44,
            height: 44,
            alignment: Alignment.center,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              border: Border.all(color: Colors.white.withValues(alpha: 0.15)),
            ),
            child: assetPath != null
                ? ColorFiltered(
                    colorFilter: const ColorFilter.mode(
                      Colors.white,
                      BlendMode.srcIn,
                    ),
                    child: Image.asset(
                      assetPath,
                      width: 22,
                      height: 22,
                      fit: BoxFit.contain,
                      errorBuilder: (context, error, stackTrace) => Icon(
                        icon ?? Icons.link,
                        color: Colors.white,
                        size: 20,
                      ),
                    ),
                  )
                : Icon(icon, color: Colors.white, size: 20),
          ),
        ),
      ),
    );
  }

  Widget _buildLinkCard({
    required String title,
    IconData? icon,
    String? assetPath,
    Color? iconColor,
    required Color iconBgColor,
    bool colorizeAsset = false,
    String? badge,
    Color? badgeColor,
    required VoidCallback onTap,
  }) {
    return Container(
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(14),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.12),
            blurRadius: 12,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          onTap: onTap,
          borderRadius: BorderRadius.circular(14),
          child: Padding(
            padding: const EdgeInsets.symmetric(
              horizontal: 16.0,
              vertical: 14.0,
            ),
            child: Row(
              children: [
                // Icon / Logo
                Container(
                  width: 48,
                  height: 48,
                  padding: const EdgeInsets.symmetric(
                    horizontal: 6,
                    vertical: 8,
                  ),
                  alignment: Alignment.center,
                  decoration: BoxDecoration(
                    color: iconBgColor,
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: assetPath != null
                      ? (colorizeAsset && iconColor != null
                            ? ColorFiltered(
                                colorFilter: ColorFilter.mode(
                                  iconColor,
                                  BlendMode.srcIn,
                                ),
                                child: Image.asset(
                                  assetPath,
                                  fit: BoxFit.contain,
                                  errorBuilder: (context, error, stackTrace) =>
                                      Icon(
                                        icon ?? Icons.restaurant,
                                        color: iconColor,
                                        size: 22,
                                      ),
                                ),
                              )
                            : Image.asset(
                                assetPath,
                                fit: BoxFit.contain,
                                errorBuilder: (context, error, stackTrace) =>
                                    Icon(
                                      icon ?? Icons.restaurant,
                                      color: iconColor ?? AppColors.primary,
                                      size: 22,
                                    ),
                              ))
                      : Icon(
                          icon,
                          color: iconColor ?? AppColors.primary,
                          size: 22,
                        ),
                ),
                const SizedBox(width: 14),

                // Title & Subtitle
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Flexible(
                            child: Text(
                              title,
                              style: const TextStyle(
                                fontSize: 15,
                                fontWeight: FontWeight.bold,
                                color: Color(0xFF1E293B),
                              ),
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                            ),
                          ),
                          if (badge != null) ...[
                            const SizedBox(width: 6),
                            Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 6,
                                vertical: 2,
                              ),
                              decoration: BoxDecoration(
                                color: (badgeColor ?? AppColors.primary)
                                    .withValues(alpha: 0.1),
                                borderRadius: BorderRadius.circular(4),
                              ),
                              child: Text(
                                badge,
                                style: TextStyle(
                                  fontSize: 9,
                                  fontWeight: FontWeight.bold,
                                  color: badgeColor ?? AppColors.primary,
                                ),
                              ),
                            ),
                          ],
                        ],
                      ),
                    ],
                  ),
                ),

                // Arrow Right
                const Icon(
                  Icons.chevron_right,
                  color: Color(0xFF94A3B8),
                  size: 20,
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _BlinkingOrderCard extends StatefulWidget {
  final VoidCallback onTap;

  const _BlinkingOrderCard({required this.onTap});

  @override
  State<_BlinkingOrderCard> createState() => _BlinkingOrderCardState();
}

class _BlinkingOrderCardState extends State<_BlinkingOrderCard>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1600),
    )..repeat();
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: _controller,
      builder: (context, child) {
        final t = _controller.value;
        final isSweeping = t < 0.72;
        final sweep = (t / 0.72).clamp(0.0, 1.0);
        final slide = -1.8 + (sweep * 3.6);
        final glow = isSweeping ? math.sin(sweep * math.pi) : 0.0;

        return Transform.scale(
          scale: 1.0 + (glow * 0.015),
          child: Container(
            decoration: BoxDecoration(
              gradient: AppColors.primaryGradient,
              borderRadius: BorderRadius.circular(14),
              border: Border.all(
                color: Colors.white.withValues(alpha: 0.25 + (glow * 0.75)),
                width: 1.8,
              ),
              boxShadow: [
                BoxShadow(
                  color: const Color(
                    0xFFFF5E62,
                  ).withValues(alpha: 0.30 + (glow * 0.50)),
                  blurRadius: 12 + (glow * 16),
                  spreadRadius: glow * 2.5,
                  offset: const Offset(0, 4),
                ),
              ],
            ),
            child: ClipRRect(
              borderRadius: BorderRadius.circular(12.2),
              child: Stack(
                children: [
                  child!,
                  if (isSweeping)
                    Positioned.fill(
                      child: IgnorePointer(
                        child: DecoratedBox(
                          decoration: BoxDecoration(
                            gradient: LinearGradient(
                              begin: Alignment(slide - 0.55, -0.4),
                              end: Alignment(slide + 0.55, 0.4),
                              colors: [
                                Colors.white.withValues(alpha: 0.0),
                                Colors.white.withValues(alpha: 0.22),
                                Colors.white.withValues(alpha: 0.62),
                                Colors.white.withValues(alpha: 0.22),
                                Colors.white.withValues(alpha: 0.0),
                              ],
                              stops: const [0.0, 0.3, 0.5, 0.7, 1.0],
                            ),
                          ),
                        ),
                      ),
                    ),
                ],
              ),
            ),
          ),
        );
      },
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          onTap: widget.onTap,
          borderRadius: BorderRadius.circular(14),
          child: Padding(
            padding: const EdgeInsets.symmetric(
              horizontal: 16.0,
              vertical: 14.0,
            ),
            child: Row(
              children: [
                Container(
                  width: 48,
                  height: 48,
                  padding: const EdgeInsets.symmetric(
                    horizontal: 6,
                    vertical: 8,
                  ),
                  alignment: Alignment.center,
                  decoration: BoxDecoration(
                    color: Colors.white.withValues(alpha: 0.22),
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: const Icon(
                    Icons.restaurant,
                    color: Colors.white,
                    size: 22,
                  ),
                ),
                const SizedBox(width: 14),
                const Expanded(
                  child: Text(
                    'Pesan Sekarang',
                    style: TextStyle(
                      fontSize: 15,
                      fontWeight: FontWeight.bold,
                      color: Colors.white,
                    ),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
                const SizedBox(width: 6),
                const Icon(Icons.chevron_right, color: Colors.white, size: 20),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
