import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import '../../../core/routes/app_routes.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/utils/store_status_helper.dart';
import '../../admin/auth/cubit/admin_auth_cubit.dart';
import '../../admin/auth/cubit/admin_auth_state.dart';

class RootPortalPage extends StatelessWidget {
  const RootPortalPage({super.key});

  @override
  Widget build(BuildContext context) {
    return StreamBuilder<DocumentSnapshot>(
      stream: StoreStatusHelper.stream,
      builder: (context, storeSnapshot) {
        String restaurantName = StoreStatusHelper.initialRestaurantName;
        String? logoUrl = StoreStatusHelper.initialLogoUrl;

        if (storeSnapshot.hasData && storeSnapshot.data!.exists) {
          final sData = storeSnapshot.data!.data() as Map<String, dynamic>?;
          if (sData != null) {
            if ((sData['restaurantName'] as String?)?.isNotEmpty == true) {
              restaurantName = sData['restaurantName'] as String;
            }
            if ((sData['logoUrl'] as String?)?.isNotEmpty == true) {
              logoUrl = sData['logoUrl'] as String;
            }
          }
        }

        return Scaffold(
          backgroundColor: const Color(0xFFF6F7FA),
          body: Container(
            width: double.infinity,
            height: double.infinity,
            decoration: const BoxDecoration(
              gradient: LinearGradient(
                begin: Alignment.topCenter,
                end: Alignment.bottomCenter,
                colors: [Color(0xFFFFF7F2), Color(0xFFF6F7FA)],
              ),
            ),
            child: SafeArea(
              child: BlocBuilder<AdminAuthCubit, AdminAuthState>(
                builder: (context, authState) {
                  final isLoggedIn = authState is AdminAuthAuthenticated;

                  return LayoutBuilder(
                    builder: (context, constraints) {
                      final isWide = constraints.maxWidth >= 780;

                      final cards = [
                        _PortalOptionCard(
                          title: 'Menu List',
                          subtitle:
                              'Lihat daftar menu, pilih varian, dan buat pesanan langsung',
                          icon: Icons.restaurant_menu_rounded,
                          iconGradient: AppColors.primaryGradient,
                          badgeText: 'Customer',
                          badgeColor: AppColors.primary,
                          badgeBgColor: AppColors.primarySoft,
                          isWide: isWide,
                          onTap: () => context.go(AppRoutes.menu),
                        ),
                        _PortalOptionCard(
                          title: 'Cashier',
                          subtitle:
                              'Mode kasir POS landscape untuk mencatat transaksi cepat',
                          icon: Icons.point_of_sale_rounded,
                          iconGradient: const LinearGradient(
                            colors: [Color(0xFFF59E0B), Color(0xFFFF6500)],
                            begin: Alignment.topLeft,
                            end: Alignment.bottomRight,
                          ),
                          badgeText: isLoggedIn ? 'Sudah Login' : 'Perlu Login',
                          badgeIcon: isLoggedIn
                              ? Icons.check_circle_outline_rounded
                              : Icons.lock_outline_rounded,
                          badgeColor: isLoggedIn
                              ? AppColors.success
                              : const Color(0xFFD97706),
                          badgeBgColor: isLoggedIn
                              ? AppColors.success.withValues(alpha: 0.12)
                              : const Color(0xFFFEF3C7),
                          isWide: isWide,
                          onTap: () {
                            if (isLoggedIn) {
                              context.go(AppRoutes.cashier);
                            } else {
                              context.go(
                                '${AppRoutes.adminLogin}?redirect=${AppRoutes.cashier}',
                              );
                            }
                          },
                        ),
                        _PortalOptionCard(
                          title: 'Admin',
                          subtitle:
                              'Kelola katalog menu, laporan pemasukan, pengeluaran & toko',
                          icon: Icons.manage_accounts_rounded,
                          iconGradient: AppColors.primaryGradient,
                          badgeText: isLoggedIn ? 'Sudah Login' : 'Perlu Login',
                          badgeIcon: isLoggedIn
                              ? Icons.check_circle_outline_rounded
                              : Icons.lock_outline_rounded,
                          badgeColor: isLoggedIn
                              ? AppColors.success
                              : const Color(0xFFD97706),
                          badgeBgColor: isLoggedIn
                              ? AppColors.success.withValues(alpha: 0.12)
                              : const Color(0xFFFEF3C7),
                          isWide: isWide,
                          onTap: () {
                            if (isLoggedIn) {
                              context.go(AppRoutes.adminDashboard);
                            } else {
                              context.go(AppRoutes.adminLogin);
                            }
                          },
                        ),
                      ];

                      return Center(
                        child: SingleChildScrollView(
                          padding: EdgeInsets.symmetric(
                            horizontal: isWide ? 32 : 20,
                            vertical: 28,
                          ),
                          child: ConstrainedBox(
                            constraints: BoxConstraints(
                              maxWidth: isWide ? 960 : 460,
                            ),
                            child: Column(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                // Brand Logo
                                Container(
                                  width: 88,
                                  height: 88,
                                  padding: const EdgeInsets.all(4),
                                  decoration: BoxDecoration(
                                    shape: BoxShape.circle,
                                    gradient: AppColors.primaryGradient,
                                    boxShadow: [
                                      BoxShadow(
                                        color: AppColors.primary.withValues(
                                          alpha: 0.28,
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
                                    child:
                                        logoUrl != null && logoUrl.isNotEmpty
                                        ? Image.network(
                                            logoUrl,
                                            fit: BoxFit.contain,
                                            errorBuilder: (_, _, _) =>
                                                _fallbackLogo(),
                                          )
                                        : _fallbackLogo(),
                                  ),
                                ),
                                const SizedBox(height: 16),

                                // Store Title
                                Text(
                                  restaurantName.toUpperCase(),
                                  textAlign: TextAlign.center,
                                  style: const TextStyle(
                                    fontSize: 24,
                                    fontWeight: FontWeight.w900,
                                    color: AppColors.textDark,
                                    letterSpacing: 1.0,
                                  ),
                                ),
                                const SizedBox(height: 6),
                                const Text(
                                  'Pilih halaman yang ingin dibuka',
                                  textAlign: TextAlign.center,
                                  style: TextStyle(
                                    fontSize: 14,
                                    color: AppColors.textSecondary,
                                    fontWeight: FontWeight.w500,
                                  ),
                                ),
                                SizedBox(height: isWide ? 36 : 26),

                                // 3 Portal Cards
                                if (isWide)
                                  IntrinsicHeight(
                                    child: Row(
                                      crossAxisAlignment:
                                          CrossAxisAlignment.stretch,
                                      children: [
                                        Expanded(child: cards[0]),
                                        const SizedBox(width: 20),
                                        Expanded(child: cards[1]),
                                        const SizedBox(width: 20),
                                        Expanded(child: cards[2]),
                                      ],
                                    ),
                                  )
                                else
                                  Column(
                                    children: [
                                      cards[0],
                                      const SizedBox(height: 14),
                                      cards[1],
                                      const SizedBox(height: 14),
                                      cards[2],
                                    ],
                                  ),

                                SizedBox(height: isWide ? 36 : 28),
                                Text(
                                  '© ${DateTime.now().year} $restaurantName • All rights reserved',
                                  style: const TextStyle(
                                    fontSize: 12,
                                    color: AppColors.textLight,
                                    fontWeight: FontWeight.w500,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
                      );
                    },
                  );
                },
              ),
            ),
          ),
        );
      },
    );
  }

  Widget _fallbackLogo() {
    return Image.asset(
      'assets/images/logo.png',
      fit: BoxFit.contain,
      errorBuilder: (_, _, _) => const Center(
        child: Icon(
          Icons.restaurant_rounded,
          color: AppColors.primary,
          size: 40,
        ),
      ),
    );
  }
}

class _PortalOptionCard extends StatefulWidget {
  final String title;
  final String subtitle;
  final IconData icon;
  final Gradient iconGradient;
  final String badgeText;
  final IconData? badgeIcon;
  final Color badgeColor;
  final Color badgeBgColor;
  final bool isWide;
  final VoidCallback onTap;

  const _PortalOptionCard({
    required this.title,
    required this.subtitle,
    required this.icon,
    required this.iconGradient,
    required this.badgeText,
    this.badgeIcon,
    required this.badgeColor,
    required this.badgeBgColor,
    required this.isWide,
    required this.onTap,
  });

  @override
  State<_PortalOptionCard> createState() => _PortalOptionCardState();
}

class _PortalOptionCardState extends State<_PortalOptionCard> {
  bool _isHovered = false;

  @override
  Widget build(BuildContext context) {
    return MouseRegion(
      onEnter: (_) => setState(() => _isHovered = true),
      onExit: (_) => setState(() => _isHovered = false),
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 180),
        transform: Matrix4.translationValues(0, _isHovered ? -4 : 0, 0),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(20),
          border: Border.all(
            color: _isHovered ? AppColors.primary : AppColors.border,
            width: _isHovered ? 1.6 : 1,
          ),
          boxShadow: [
            BoxShadow(
              color: _isHovered
                  ? AppColors.primary.withValues(alpha: 0.14)
                  : Colors.black.withValues(alpha: 0.05),
              blurRadius: _isHovered ? 22 : 14,
              offset: const Offset(0, 6),
            ),
          ],
        ),
        child: Material(
          color: Colors.transparent,
          child: InkWell(
            borderRadius: BorderRadius.circular(20),
            onTap: widget.onTap,
            child: Padding(
              padding: EdgeInsets.all(widget.isWide ? 24 : 18),
              child: widget.isWide
                  ? _buildVerticalContent()
                  : _buildHorizontalContent(),
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildBadge() {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
      decoration: BoxDecoration(
        color: widget.badgeBgColor,
        borderRadius: BorderRadius.circular(20),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (widget.badgeIcon != null) ...[
            Icon(widget.badgeIcon, size: 12, color: widget.badgeColor),
            const SizedBox(width: 4),
          ],
          Text(
            widget.badgeText,
            style: TextStyle(
              fontSize: 11,
              fontWeight: FontWeight.w700,
              color: widget.badgeColor,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildIconBox(double size, double iconSize) {
    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        gradient: widget.iconGradient,
        borderRadius: BorderRadius.circular(16),
        boxShadow: [
          BoxShadow(
            color: AppColors.primary.withValues(alpha: 0.18),
            blurRadius: 12,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Icon(widget.icon, color: Colors.white, size: iconSize),
    );
  }

  Widget _buildVerticalContent() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [_buildIconBox(58, 30), _buildBadge()],
        ),
        const SizedBox(height: 20),
        Text(
          widget.title,
          style: const TextStyle(
            fontSize: 19,
            fontWeight: FontWeight.w800,
            color: AppColors.textDark,
          ),
        ),
        const SizedBox(height: 6),
        Text(
          widget.subtitle,
          style: const TextStyle(
            fontSize: 13,
            color: AppColors.textSecondary,
            height: 1.45,
          ),
        ),
        const Spacer(),
        const SizedBox(height: 20),
        Row(
          children: [
            Text(
              'Buka ${widget.title}',
              style: const TextStyle(
                fontSize: 13.5,
                fontWeight: FontWeight.w700,
                color: AppColors.primary,
              ),
            ),
            const SizedBox(width: 6),
            const Icon(
              Icons.arrow_forward_rounded,
              size: 16,
              color: AppColors.primary,
            ),
          ],
        ),
      ],
    );
  }

  Widget _buildHorizontalContent() {
    return Row(
      children: [
        _buildIconBox(54, 28),
        const SizedBox(width: 16),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Flexible(
                    child: Text(
                      widget.title,
                      style: const TextStyle(
                        fontSize: 16.5,
                        fontWeight: FontWeight.w800,
                        color: AppColors.textDark,
                      ),
                    ),
                  ),
                  const SizedBox(width: 8),
                  _buildBadge(),
                ],
              ),
              const SizedBox(height: 4),
              Text(
                widget.subtitle,
                style: const TextStyle(
                  fontSize: 12.5,
                  color: AppColors.textSecondary,
                  height: 1.35,
                ),
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
              ),
            ],
          ),
        ),
        const SizedBox(width: 8),
        const Icon(
          Icons.chevron_right_rounded,
          color: AppColors.textLight,
          size: 24,
        ),
      ],
    );
  }
}
