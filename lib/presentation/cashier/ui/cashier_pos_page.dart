import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:go_router/go_router.dart';
import '../../../core/di/injection_container.dart';
import '../../../core/routes/app_routes.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/utils/app_toast.dart';
import '../../../core/utils/currency_formatter.dart';
import '../../../core/utils/fullscreen_helper.dart'
    if (dart.library.html) '../../../core/utils/fullscreen_helper_web.dart';
import '../../../core/utils/store_status_helper.dart';
import '../../../core/widgets/app_loading_indicator.dart';
import '../../../core/widgets/gradient_button.dart';
import '../../../domain/entities/cart_item.dart';
import '../../../domain/entities/menu_category.dart';
import '../../../domain/entities/menu_item.dart';
import '../../../domain/entities/order.dart';
import '../../../domain/usecases/create_order_usecase.dart';
import '../../admin/auth/cubit/admin_auth_cubit.dart';
import '../../customer/menu/cubit/menu_cubit.dart';
import '../../customer/menu/cubit/menu_state.dart';

class CashierPosPage extends StatefulWidget {
  const CashierPosPage({super.key});

  @override
  State<CashierPosPage> createState() => _CashierPosPageState();
}

class _CashierPosPageState extends State<CashierPosPage> {
  late final MenuCubit _menuCubit;
  final TextEditingController _searchController = TextEditingController();
  final TextEditingController _customerNameController = TextEditingController();

  final List<CartItem> _orderItems = [];
  String _selectedPaymentMethod = 'Cash';
  late String _orderId;
  bool _isSubmitting = false;
  bool _isFullscreen = false;

  static const List<String> _paymentMethods = ['Cash', 'QRIS', 'Transfer'];

  @override
  void initState() {
    super.initState();
    _menuCubit = sl<MenuCubit>()..fetchMenu();
    _orderId = _generateOrderId();
    _isFullscreen = FullscreenHelper.isFullscreen;

    if (!kIsWeb) {
      SystemChrome.setPreferredOrientations([
        DeviceOrientation.landscapeLeft,
        DeviceOrientation.landscapeRight,
      ]);
    }
  }

  @override
  void dispose() {
    if (!kIsWeb) {
      SystemChrome.setPreferredOrientations([
        DeviceOrientation.portraitUp,
        DeviceOrientation.portraitDown,
        DeviceOrientation.landscapeLeft,
        DeviceOrientation.landscapeRight,
      ]);
    }
    _searchController.dispose();
    _customerNameController.dispose();
    _menuCubit.close();
    super.dispose();
  }

  String _generateOrderId() {
    final now = DateTime.now();
    final d =
        '${now.day.toString().padLeft(2, '0')}${now.month.toString().padLeft(2, '0')}${now.year.toString().substring(2)}';
    final t =
        '${now.hour.toString().padLeft(2, '0')}${now.minute.toString().padLeft(2, '0')}${now.second.toString().padLeft(2, '0')}';
    return 'POS-$d$t';
  }

  int _getTotalItemsCount() {
    return _orderItems.fold<int>(0, (acc, item) => acc + item.quantity);
  }

  double _getSubtotal() {
    return _orderItems.fold<double>(0, (acc, item) => acc + item.subtotal);
  }

  int _getMenuItemQty(String menuItemId) {
    return _orderItems
        .where((i) => i.menuItem.id == menuItemId)
        .fold<int>(0, (acc, item) => acc + item.quantity);
  }

  void _addItemDirect(
    MenuItem item, {
    Map<String, VariantOption> selectedVariants = const {},
  }) {
    if (!item.isActive || item.stock == 0) return;

    final variantKeys = selectedVariants.entries.toList()
      ..sort((a, b) => a.key.compareTo(b.key));
    final compositeId = variantKeys.isEmpty
        ? item.id
        : '${item.id}_${variantKeys.map((e) => e.value.id).join('_')}';

    setState(() {
      final index = _orderItems.indexWhere((e) => e.id == compositeId);
      if (index != -1) {
        final existing = _orderItems[index];
        final isUnlimited = item.stock < 0;
        if (isUnlimited || existing.quantity < item.stock) {
          _orderItems[index] = existing.copyWith(
            quantity: existing.quantity + 1,
          );
        } else {
          showAppToast(
            context,
            'Stok ${item.name} tidak mencukupi',
            type: AppToastType.error,
          );
        }
      } else {
        _orderItems.add(
          CartItem(
            id: compositeId,
            menuItem: item,
            quantity: 1,
            selectedVariants: Map<String, VariantOption>.from(selectedVariants),
          ),
        );
      }
    });
  }

  void _handleAddTap(MenuItem item) {
    if (!item.isActive || item.stock == 0) return;
    if (item.variants.isNotEmpty) {
      _showVariantPickerDialog(item);
    } else {
      _addItemDirect(item);
    }
  }

  void _decrementMenuItem(String menuItemId) {
    setState(() {
      final index = _orderItems.lastIndexWhere(
        (e) => e.menuItem.id == menuItemId,
      );
      if (index == -1) return;
      final existing = _orderItems[index];
      if (existing.quantity <= 1) {
        _orderItems.removeAt(index);
      } else {
        _orderItems[index] = existing.copyWith(quantity: existing.quantity - 1);
      }
    });
  }

  void _removeOrderItem(String cartItemId) {
    setState(() {
      _orderItems.removeWhere((e) => e.id == cartItemId);
    });
  }

  void _updateOrderItemQty(String cartItemId, int delta) {
    setState(() {
      final index = _orderItems.indexWhere((e) => e.id == cartItemId);
      if (index == -1) return;
      final existing = _orderItems[index];
      final nextQty = existing.quantity + delta;
      if (nextQty <= 0) {
        _orderItems.removeAt(index);
      } else if (existing.menuItem.stock < 0 ||
          nextQty <= existing.menuItem.stock) {
        _orderItems[index] = existing.copyWith(quantity: nextQty);
      }
    });
  }

  void _resetOrder({bool showToast = true}) {
    if (_orderItems.isEmpty) return;
    setState(() {
      _orderItems.clear();
      _customerNameController.clear();
      _orderId = _generateOrderId();
    });
    if (showToast) {
      showAppToast(
        context,
        'Pesanan berhasil direset',
        type: AppToastType.info,
      );
    }
  }

  Future<void> _showVariantPickerDialog(MenuItem item) async {
    final Map<String, VariantOption> selected = {};
    for (final variant in item.variants) {
      if (variant.isRequired && variant.options.isNotEmpty) {
        selected[variant.name] = variant.options.first;
      }
    }

    await showDialog<void>(
      context: context,
      builder: (dialogContext) {
        return StatefulBuilder(
          builder: (context, setDialogState) {
            double extraPrice = 0;
            for (final opt in selected.values) {
              extraPrice += opt.additionalPrice;
            }
            final unitPrice = item.price + extraPrice;

            return Dialog(
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(20),
              ),
              child: ConstrainedBox(
                constraints: const BoxConstraints(
                  maxWidth: 440,
                  maxHeight: 540,
                ),
                child: Padding(
                  padding: const EdgeInsets.all(20),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          ClipRRect(
                            borderRadius: BorderRadius.circular(12),
                            child: _PosMenuImage(
                              imageUrl: item.imageUrl,
                              width: 56,
                              height: 56,
                            ),
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  item.name,
                                  style: const TextStyle(
                                    fontSize: 16,
                                    fontWeight: FontWeight.bold,
                                    color: AppColors.textDark,
                                  ),
                                  maxLines: 2,
                                  overflow: TextOverflow.ellipsis,
                                ),
                                const SizedBox(height: 2),
                                Text(
                                  CurrencyFormatter.format(unitPrice),
                                  style: const TextStyle(
                                    fontSize: 14,
                                    fontWeight: FontWeight.w700,
                                    color: AppColors.primary,
                                  ),
                                ),
                              ],
                            ),
                          ),
                          IconButton(
                            onPressed: () => Navigator.of(dialogContext).pop(),
                            icon: const Icon(Icons.close_rounded),
                          ),
                        ],
                      ),
                      const SizedBox(height: 12),
                      const Divider(color: AppColors.border),
                      Flexible(
                        child: SingleChildScrollView(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: item.variants.map((variant) {
                              return Padding(
                                padding: const EdgeInsets.only(top: 12),
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Row(
                                      children: [
                                        Text(
                                          variant.name,
                                          style: const TextStyle(
                                            fontSize: 14,
                                            fontWeight: FontWeight.bold,
                                            color: AppColors.textDark,
                                          ),
                                        ),
                                        if (variant.isRequired) ...[
                                          const SizedBox(width: 6),
                                          Container(
                                            padding: const EdgeInsets.symmetric(
                                              horizontal: 6,
                                              vertical: 2,
                                            ),
                                            decoration: BoxDecoration(
                                              color: AppColors.primarySoft,
                                              borderRadius:
                                                  BorderRadius.circular(6),
                                            ),
                                            child: const Text(
                                              'Wajib',
                                              style: TextStyle(
                                                fontSize: 10,
                                                fontWeight: FontWeight.bold,
                                                color: AppColors.primary,
                                              ),
                                            ),
                                          ),
                                        ],
                                      ],
                                    ),
                                    const SizedBox(height: 8),
                                    Wrap(
                                      spacing: 8,
                                      runSpacing: 8,
                                      children: variant.options.map((opt) {
                                        final isSelected =
                                            selected[variant.name]?.id ==
                                            opt.id;
                                        return ChoiceChip(
                                          label: Text(
                                            opt.additionalPrice > 0
                                                ? '${opt.name} (+${CurrencyFormatter.format(opt.additionalPrice)})'
                                                : opt.name,
                                          ),
                                          selected: isSelected,
                                          selectedColor: AppColors.primarySoft,
                                          backgroundColor: AppColors.grey100,
                                          side: BorderSide(
                                            color: isSelected
                                                ? AppColors.primary
                                                : AppColors.border,
                                          ),
                                          labelStyle: TextStyle(
                                            fontSize: 12,
                                            fontWeight: isSelected
                                                ? FontWeight.bold
                                                : FontWeight.w500,
                                            color: isSelected
                                                ? AppColors.primary
                                                : AppColors.textDark,
                                          ),
                                          onSelected: (_) {
                                            setDialogState(() {
                                              if (isSelected &&
                                                  !variant.isRequired) {
                                                selected.remove(variant.name);
                                              } else {
                                                selected[variant.name] = opt;
                                              }
                                            });
                                          },
                                        );
                                      }).toList(),
                                    ),
                                  ],
                                ),
                              );
                            }).toList(),
                          ),
                        ),
                      ),
                      const SizedBox(height: 18),
                      GradientButton(
                        height: 46,
                        borderRadius: 12,
                        onPressed: () {
                          Navigator.of(dialogContext).pop();
                          _addItemDirect(item, selectedVariants: selected);
                        },
                        child: Text(
                          'Tambahkan • ${CurrencyFormatter.format(unitPrice)}',
                          style: const TextStyle(
                            color: Colors.white,
                            fontWeight: FontWeight.bold,
                            fontSize: 14,
                          ),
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
    );
  }

  Future<void> _confirmOrder() async {
    if (_orderItems.isEmpty || _isSubmitting) return;

    setState(() => _isSubmitting = true);

    try {
      final now = DateTime.now();
      final total = _getSubtotal();
      final customerName = _customerNameController.text.trim().isEmpty
          ? 'Walk-in Customer'
          : _customerNameController.text.trim();

      final order = OrderEntity(
        id: _orderId,
        customer: CustomerInfo(
          name: customerName,
          phone: '',
          address: 'Cashier POS',
        ),
        items: List<CartItem>.from(_orderItems),
        total: total,
        createdAt: now,
        paymentMethod: _selectedPaymentMethod,
        status: 'Success',
      );

      await sl<CreateOrderUseCase>().execute(order);

      if (!mounted) return;
      await _showReceiptDialog(order);

      setState(() {
        _orderItems.clear();
        _customerNameController.clear();
        _orderId = _generateOrderId();
      });
    } catch (e) {
      if (mounted) {
        showAppToast(
          context,
          'Gagal menyimpan pesanan: $e',
          type: AppToastType.error,
        );
      }
    } finally {
      if (mounted) {
        setState(() => _isSubmitting = false);
      }
    }
  }

  Future<void> _showReceiptDialog(OrderEntity order) async {
    await showDialog<void>(
      context: context,
      barrierDismissible: false,
      builder: (dialogContext) {
        return Dialog(
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(24),
          ),
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 400),
            child: Padding(
              padding: const EdgeInsets.all(24),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Container(
                    width: 60,
                    height: 60,
                    decoration: const BoxDecoration(
                      gradient: AppColors.primaryGradient,
                      shape: BoxShape.circle,
                    ),
                    child: const Icon(
                      Icons.check_rounded,
                      color: Colors.white,
                      size: 34,
                    ),
                  ),
                  const SizedBox(height: 14),
                  const Text(
                    'Order Confirmed!',
                    style: TextStyle(
                      fontSize: 20,
                      fontWeight: FontWeight.w800,
                      color: AppColors.textDark,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    '${order.id} • ${order.paymentMethod}',
                    style: const TextStyle(
                      fontSize: 13,
                      color: AppColors.textSecondary,
                      fontWeight: FontWeight.w500,
                    ),
                  ),
                  const SizedBox(height: 16),
                  Container(
                    padding: const EdgeInsets.all(14),
                    decoration: BoxDecoration(
                      color: AppColors.grey100,
                      borderRadius: BorderRadius.circular(14),
                      border: Border.all(color: AppColors.border),
                    ),
                    child: Column(
                      children: [
                        ...order.items.map(
                          (item) => Padding(
                            padding: const EdgeInsets.symmetric(vertical: 4),
                            child: Row(
                              children: [
                                Text(
                                  '${item.quantity}x',
                                  style: const TextStyle(
                                    fontWeight: FontWeight.bold,
                                    color: AppColors.primary,
                                    fontSize: 13,
                                  ),
                                ),
                                const SizedBox(width: 8),
                                Expanded(
                                  child: Text(
                                    item.menuItem.name,
                                    style: const TextStyle(
                                      fontSize: 13,
                                      color: AppColors.textDark,
                                      fontWeight: FontWeight.w500,
                                    ),
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                  ),
                                ),
                                Text(
                                  CurrencyFormatter.format(item.subtotal),
                                  style: const TextStyle(
                                    fontSize: 13,
                                    fontWeight: FontWeight.w600,
                                    color: AppColors.textDark,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
                        const Padding(
                          padding: EdgeInsets.symmetric(vertical: 8),
                          child: Divider(height: 1, color: AppColors.border),
                        ),
                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            const Text(
                              'Total',
                              style: TextStyle(
                                fontSize: 15,
                                fontWeight: FontWeight.bold,
                                color: AppColors.textDark,
                              ),
                            ),
                            Text(
                              CurrencyFormatter.format(order.total),
                              style: const TextStyle(
                                fontSize: 16,
                                fontWeight: FontWeight.w800,
                                color: AppColors.primary,
                              ),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 20),
                  GradientButton(
                    height: 48,
                    borderRadius: 14,
                    onPressed: () => Navigator.of(dialogContext).pop(),
                    child: const Text(
                      'Pesanan Baru',
                      style: TextStyle(
                        color: Colors.white,
                        fontWeight: FontWeight.bold,
                        fontSize: 15,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        );
      },
    );
  }

  IconData _categoryIcon(String name) {
    final lower = name.toLowerCase();
    if (lower == 'all' || lower.contains('semua')) {
      return Icons.restaurant_rounded;
    }
    if (lower.contains('minum') ||
        lower.contains('drink') ||
        lower.contains('kopi') ||
        lower.contains('teh') ||
        lower.contains('es')) {
      return Icons.local_bar_rounded;
    }
    if (lower.contains('dessert') ||
        lower.contains('manis') ||
        lower.contains('kue') ||
        lower.contains('cake')) {
      return Icons.icecream_rounded;
    }
    if (lower.contains('snack') ||
        lower.contains('cemilan') ||
        lower.contains('jajan') ||
        lower.contains('goreng')) {
      return Icons.fastfood_rounded;
    }
    if (lower.contains('paket') ||
        lower.contains('combo') ||
        lower.contains('special')) {
      return Icons.local_fire_department_rounded;
    }
    return Icons.lunch_dining_rounded;
  }

  @override
  Widget build(BuildContext context) {
    return BlocProvider.value(
      value: _menuCubit,
      child: StreamBuilder<DocumentSnapshot>(
        stream: StoreStatusHelper.stream,
        builder: (context, storeSnapshot) {
          String restaurantName = StoreStatusHelper.initialRestaurantName;
          String displayPhone = '0838-1930-9651';
          if (storeSnapshot.hasData && storeSnapshot.data!.exists) {
            final sData = storeSnapshot.data!.data() as Map<String, dynamic>?;
            if (sData != null) {
              if ((sData['restaurantName'] as String?)?.isNotEmpty == true) {
                restaurantName = sData['restaurantName'] as String;
              }
              if ((sData['displayPhone'] as String?)?.isNotEmpty == true) {
                displayPhone = sData['displayPhone'] as String;
              }
            }
          }

          return Scaffold(
            backgroundColor: const Color(0xFFF4F6F9),
            body: SafeArea(
              child: LayoutBuilder(
                builder: (context, constraints) {
                  final isWide = constraints.maxWidth >= 780;
                  final rightPanelWidth = constraints.maxWidth >= 1200
                      ? 380.0
                      : 335.0;

                  if (!isWide) {
                    return _buildCompactFallback(
                      restaurantName: restaurantName,
                      displayPhone: displayPhone,
                      maxWidth: constraints.maxWidth,
                    );
                  }

                  return Row(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      // Left Main Catalog Area
                      Expanded(
                        child: Container(
                          color: Colors.white,
                          child: _buildLeftCatalog(
                            restaurantName: restaurantName,
                            displayPhone: displayPhone,
                            availableWidth:
                                constraints.maxWidth - rightPanelWidth,
                          ),
                        ),
                      ),

                      // Right Floating Order Summary Panel
                      Container(
                        width: rightPanelWidth,
                        padding: const EdgeInsets.fromLTRB(16, 16, 16, 16),
                        color: const Color(0xFFF4F6F9),
                        child: _buildOrderSummaryPanel(),
                      ),
                    ],
                  );
                },
              ),
            ),
          );
        },
      ),
    );
  }

  Widget _buildCompactFallback({
    required String restaurantName,
    required String displayPhone,
    required double maxWidth,
  }) {
    return Stack(
      children: [
        Container(
          color: Colors.white,
          child: _buildLeftCatalog(
            restaurantName: restaurantName,
            displayPhone: displayPhone,
            availableWidth: maxWidth,
            bottomPadding: 96,
          ),
        ),
        if (_orderItems.isNotEmpty)
          Positioned(
            left: 16,
            right: 16,
            bottom: 16,
            child: GradientButton(
              height: 54,
              borderRadius: 16,
              onPressed: () {
                showModalBottomSheet<void>(
                  context: context,
                  isScrollControlled: true,
                  backgroundColor: Colors.transparent,
                  builder: (_) => FractionallySizedBox(
                    heightFactor: 0.85,
                    child: Padding(
                      padding: const EdgeInsets.all(12),
                      child: _buildOrderSummaryPanel(),
                    ),
                  ),
                );
              },
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 18),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text(
                      'Order Summary (${_getTotalItemsCount()})',
                      style: const TextStyle(
                        color: Colors.white,
                        fontWeight: FontWeight.bold,
                        fontSize: 15,
                      ),
                    ),
                    Text(
                      CurrencyFormatter.format(_getSubtotal()),
                      style: const TextStyle(
                        color: Colors.white,
                        fontWeight: FontWeight.w800,
                        fontSize: 15,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
      ],
    );
  }

  Widget _buildLeftCatalog({
    required String restaurantName,
    required String displayPhone,
    required double availableWidth,
    double bottomPadding = 24,
  }) {
    final crossAxisCount = availableWidth >= 1020
        ? 4
        : availableWidth >= 600
        ? 3
        : 2;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        // Top Header Bar
        _buildTopHeader(
          restaurantName: restaurantName,
          displayPhone: displayPhone,
          availableWidth: availableWidth,
        ),

        // Main Scrollable Content
        Expanded(
          child: BlocBuilder<MenuCubit, MenuState>(
            builder: (context, menuState) {
              if (menuState is MenuLoading) {
                return const Center(
                  child: AppLoadingIndicator(width: 100, height: 100),
                );
              }

              if (menuState is MenuError) {
                return Center(
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      const Icon(
                        Icons.error_outline_rounded,
                        size: 48,
                        color: AppColors.error,
                      ),
                      const SizedBox(height: 12),
                      Text(
                        menuState.message,
                        style: const TextStyle(color: AppColors.textSecondary),
                      ),
                      const SizedBox(height: 14),
                      ElevatedButton.icon(
                        onPressed: () => _menuCubit.fetchMenu(),
                        icon: const Icon(Icons.refresh_rounded, size: 18),
                        label: const Text('Coba Lagi'),
                      ),
                    ],
                  ),
                );
              }

              if (menuState is! MenuLoaded) {
                return const SizedBox.shrink();
              }

              final availableBestSellers = menuState.bestSellers
                  .where((i) => i.isActive && i.stock != 0)
                  .toList();
              final availableRecommended = menuState.recommendedItems
                  .where((i) => i.isActive && i.stock != 0)
                  .toList();
              final availableAll = menuState.allMenuItems
                  .where((i) => i.isActive && i.stock != 0)
                  .toList();

              final featuredItems = availableBestSellers.isNotEmpty
                  ? availableBestSellers
                  : availableRecommended.isNotEmpty
                  ? availableRecommended
                  : availableAll.isNotEmpty
                  ? availableAll.take(4).toList()
                  : menuState.allMenuItems.take(4).toList();

              final showFeatured =
                  menuState.searchQuery.trim().isEmpty &&
                  featuredItems.isNotEmpty;

              return CustomScrollView(
                physics: const ClampingScrollPhysics(),
                slivers: [
                  // Category Pills Row
                  SliverToBoxAdapter(
                    child: _buildCategoryBar(
                      categories: menuState.categories,
                      selectedCategoryId: menuState.selectedCategoryId,
                    ),
                  ),

                  // Featured Horizontal Cards (like reference photo)
                  if (showFeatured)
                    SliverToBoxAdapter(
                      child: _buildFeaturedStrip(featuredItems),
                    ),

                  // Menu Grid
                  if (menuState.isLoading)
                    const SliverFillRemaining(
                      child: Center(
                        child: AppLoadingIndicator(width: 80, height: 80),
                      ),
                    )
                  else if (menuState.menuItems.isEmpty)
                    SliverFillRemaining(
                      hasScrollBody: false,
                      child: Center(
                        child: Column(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Container(
                              width: 68,
                              height: 68,
                              decoration: const BoxDecoration(
                                color: AppColors.primarySoft,
                                shape: BoxShape.circle,
                              ),
                              child: const Icon(
                                Icons.search_off_rounded,
                                size: 34,
                                color: AppColors.primary,
                              ),
                            ),
                            const SizedBox(height: 12),
                            const Text(
                              'Menu tidak ditemukan',
                              style: TextStyle(
                                fontSize: 16,
                                fontWeight: FontWeight.bold,
                                color: AppColors.textDark,
                              ),
                            ),
                            const SizedBox(height: 4),
                            const Text(
                              'Coba kata kunci atau kategori lain',
                              style: TextStyle(
                                fontSize: 13,
                                color: AppColors.textSecondary,
                              ),
                            ),
                          ],
                        ),
                      ),
                    )
                  else
                    SliverPadding(
                      padding: EdgeInsets.fromLTRB(22, 6, 22, bottomPadding),
                      sliver: SliverGrid(
                        gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
                          crossAxisCount: crossAxisCount,
                          mainAxisSpacing: 16,
                          crossAxisSpacing: 16,
                          mainAxisExtent: 242,
                        ),
                        delegate: SliverChildBuilderDelegate((context, index) {
                          final item = menuState.menuItems[index];
                          final qty = _getMenuItemQty(item.id);
                          final isBestSeller = menuState.bestSellers.any(
                            (b) => b.id == item.id,
                          );
                          return _PosMenuGridCard(
                            item: item,
                            quantityInOrder: qty,
                            isBestSeller: isBestSeller,
                            onAdd: () => _handleAddTap(item),
                            onDecrement: () => _decrementMenuItem(item.id),
                          );
                        }, childCount: menuState.menuItems.length),
                      ),
                    ),
                ],
              );
            },
          ),
        ),
      ],
    );
  }

  Widget _buildTopHeader({
    required String restaurantName,
    required String displayPhone,
    required double availableWidth,
  }) {
    final isCompactHeader = availableWidth < 620;

    return Container(
      padding: EdgeInsets.fromLTRB(
        isCompactHeader ? 16 : 22,
        16,
        isCompactHeader ? 16 : 22,
        10,
      ),
      decoration: const BoxDecoration(color: Colors.white),
      child: Column(
        children: [
          Row(
            children: [
              // Welcome & Store Title
              Flexible(
                flex: isCompactHeader ? 1 : 0,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Welcome',
                      style: TextStyle(
                        fontSize: isCompactHeader ? 22 : 25,
                        fontWeight: FontWeight.w800,
                        color: AppColors.textDark,
                        letterSpacing: -0.4,
                        height: 1.1,
                      ),
                    ),
                    const SizedBox(height: 3),
                    Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Container(
                          width: 7,
                          height: 7,
                          decoration: const BoxDecoration(
                            color: AppColors.success,
                            shape: BoxShape.circle,
                          ),
                        ),
                        const SizedBox(width: 6),
                        Flexible(
                          child: Text(
                            '$restaurantName • Cashier POS',
                            style: const TextStyle(
                              fontSize: 12.5,
                              color: AppColors.textSecondary,
                              fontWeight: FontWeight.w500,
                            ),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),

              if (!isCompactHeader) ...[
                const SizedBox(width: 20),
                // Search Bar (Pill-shaped like reference)
                Expanded(
                  child: Center(
                    child: ConstrainedBox(
                      constraints: const BoxConstraints(maxWidth: 360),
                      child: _buildSearchField(),
                    ),
                  ),
                ),
                const SizedBox(width: 16),
              ] else
                const Spacer(),

              // Cashier Profile Chip + Action Icon
              Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Container(
                    width: 38,
                    height: 38,
                    decoration: const BoxDecoration(
                      color: AppColors.primarySoft,
                      shape: BoxShape.circle,
                    ),
                    child: const Icon(
                      Icons.person_rounded,
                      color: AppColors.primary,
                      size: 21,
                    ),
                  ),
                  if (!isCompactHeader) ...[
                    const SizedBox(width: 10),
                    Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Text(
                          'Kasir Lemakin',
                          style: TextStyle(
                            fontSize: 13.5,
                            fontWeight: FontWeight.w700,
                            color: AppColors.textDark,
                          ),
                        ),
                        Text(
                          displayPhone,
                          style: const TextStyle(
                            fontSize: 11.5,
                            color: AppColors.textSecondary,
                          ),
                        ),
                      ],
                    ),
                  ],
                  const SizedBox(width: 10),
                  Tooltip(
                    message: _isFullscreen
                        ? 'Keluar Fullscreen'
                        : 'Mode Fullscreen',
                    child: Material(
                      color: _isFullscreen
                          ? AppColors.primarySoft
                          : AppColors.grey100,
                      borderRadius: BorderRadius.circular(12),
                      child: InkWell(
                        borderRadius: BorderRadius.circular(12),
                        onTap: () async {
                          final active =
                              await FullscreenHelper.toggleFullscreen();
                          if (mounted) {
                            setState(() => _isFullscreen = active);
                          }
                        },
                        child: Container(
                          width: 38,
                          height: 38,
                          alignment: Alignment.center,
                          decoration: BoxDecoration(
                            borderRadius: BorderRadius.circular(12),
                            border: Border.all(
                              color: _isFullscreen
                                  ? AppColors.primary
                                  : AppColors.border,
                            ),
                          ),
                          child: Icon(
                            _isFullscreen
                                ? Icons.fullscreen_exit_rounded
                                : Icons.fullscreen_rounded,
                            size: 20,
                            color: _isFullscreen
                                ? AppColors.primary
                                : AppColors.textDark,
                          ),
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(width: 8),
                  Tooltip(
                    message: 'Logout',
                    child: Material(
                      color: AppColors.grey100,
                      borderRadius: BorderRadius.circular(12),
                      child: InkWell(
                        borderRadius: BorderRadius.circular(12),
                        onTap: () async {
                          final router = GoRouter.of(context);
                          await context.read<AdminAuthCubit>().logout();
                          if (mounted) {
                            router.go(AppRoutes.root);
                          }
                        },
                        child: Container(
                          width: 38,
                          height: 38,
                          alignment: Alignment.center,
                          decoration: BoxDecoration(
                            borderRadius: BorderRadius.circular(12),
                            border: Border.all(color: AppColors.border),
                          ),
                          child: const Icon(
                            Icons.logout_rounded,
                            size: 19,
                            color: AppColors.textDark,
                          ),
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ],
          ),
          if (isCompactHeader) ...[
            const SizedBox(height: 12),
            _buildSearchField(),
          ],
        ],
      ),
    );
  }

  Widget _buildSearchField() {
    return Container(
      height: 44,
      decoration: BoxDecoration(
        color: const Color(0xFFF8F9FA),
        borderRadius: BorderRadius.circular(28),
        border: Border.all(color: AppColors.border),
      ),
      child: TextField(
        controller: _searchController,
        onChanged: (val) {
          setState(() {});
          _menuCubit.searchMenu(val);
        },
        style: const TextStyle(fontSize: 14, color: AppColors.textDark),
        decoration: InputDecoration(
          hintText: 'Search menu',
          hintStyle: const TextStyle(
            color: AppColors.textSecondary,
            fontSize: 14,
          ),
          prefixIcon: const Icon(
            Icons.search_rounded,
            color: AppColors.textDark,
            size: 20,
          ),
          suffixIcon: _searchController.text.isNotEmpty
              ? IconButton(
                  icon: const Icon(
                    Icons.close_rounded,
                    size: 18,
                    color: AppColors.textSecondary,
                  ),
                  onPressed: () {
                    _searchController.clear();
                    setState(() {});
                    _menuCubit.searchMenu('');
                  },
                )
              : null,
          filled: false,
          border: InputBorder.none,
          enabledBorder: InputBorder.none,
          focusedBorder: InputBorder.none,
          contentPadding: const EdgeInsets.symmetric(
            horizontal: 14,
            vertical: 11,
          ),
        ),
      ),
    );
  }

  Widget _buildCategoryBar({
    required List<MenuCategory> categories,
    required String selectedCategoryId,
  }) {
    final allCategories = <MenuCategory>[
      const MenuCategory(id: 'All', name: 'All Menu'),
      ...categories.where((c) => c.id.toLowerCase() != 'all'),
    ];

    return SizedBox(
      height: 58,
      child: ListView.separated(
        padding: const EdgeInsets.symmetric(horizontal: 22, vertical: 8),
        scrollDirection: Axis.horizontal,
        itemCount: allCategories.length,
        separatorBuilder: (_, _) => const SizedBox(width: 10),
        itemBuilder: (context, index) {
          final cat = allCategories[index];
          final isSelected = selectedCategoryId == cat.id;

          return AnimatedContainer(
            duration: const Duration(milliseconds: 180),
            decoration: BoxDecoration(
              color: isSelected ? AppColors.primarySoft : Colors.white,
              borderRadius: BorderRadius.circular(28),
              border: Border.all(
                color: isSelected ? AppColors.primary : AppColors.border,
                width: isSelected ? 1.5 : 1,
              ),
              boxShadow: isSelected
                  ? [
                      BoxShadow(
                        color: AppColors.primary.withValues(alpha: 0.14),
                        blurRadius: 10,
                        offset: const Offset(0, 3),
                      ),
                    ]
                  : null,
            ),
            child: Material(
              color: Colors.transparent,
              child: InkWell(
                borderRadius: BorderRadius.circular(28),
                onTap: () => _menuCubit.selectCategory(cat.id),
                child: Padding(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 16,
                    vertical: 8,
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(
                        _categoryIcon(cat.name),
                        size: 17,
                        color: isSelected
                            ? AppColors.primary
                            : AppColors.textDark,
                      ),
                      const SizedBox(width: 8),
                      Text(
                        cat.name,
                        style: TextStyle(
                          fontSize: 13.5,
                          fontWeight: isSelected
                              ? FontWeight.w700
                              : FontWeight.w600,
                          color: isSelected
                              ? AppColors.primary
                              : AppColors.textDark,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          );
        },
      ),
    );
  }

  Widget _buildFeaturedStrip(List<MenuItem> items) {
    return SizedBox(
      height: 138,
      child: ListView.separated(
        padding: const EdgeInsets.fromLTRB(22, 8, 22, 14),
        scrollDirection: Axis.horizontal,
        itemCount: items.length,
        separatorBuilder: (_, _) => const SizedBox(width: 14),
        itemBuilder: (context, index) {
          final item = items[index];
          final isAvailable = item.isActive && item.stock != 0;

          return Container(
            width: 285,
            decoration: BoxDecoration(
              gradient: const LinearGradient(
                colors: [Color(0xFFFFF8F4), Color(0xFFF6F7F9)],
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
              ),
              borderRadius: BorderRadius.circular(18),
              border: Border.all(color: AppColors.border),
              boxShadow: [
                BoxShadow(
                  color: Colors.black.withValues(alpha: 0.04),
                  blurRadius: 12,
                  offset: const Offset(0, 4),
                ),
              ],
            ),
            child: Material(
              color: Colors.transparent,
              child: InkWell(
                borderRadius: BorderRadius.circular(18),
                onTap: isAvailable ? () => _handleAddTap(item) : null,
                child: Padding(
                  padding: const EdgeInsets.all(14),
                  child: Row(
                    children: [
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Container(
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 8,
                                    vertical: 3,
                                  ),
                                  decoration: BoxDecoration(
                                    gradient: isAvailable
                                        ? AppColors.primaryGradient
                                        : null,
                                    color: isAvailable
                                        ? null
                                        : AppColors.grey400,
                                    borderRadius: BorderRadius.circular(20),
                                  ),
                                  child: Text(
                                    isAvailable
                                        ? 'Available Now'
                                        : 'Not Available',
                                    style: const TextStyle(
                                      color: Colors.white,
                                      fontSize: 9.5,
                                      fontWeight: FontWeight.w700,
                                    ),
                                  ),
                                ),
                                const SizedBox(height: 6),
                                Text(
                                  item.name,
                                  style: const TextStyle(
                                    fontSize: 15,
                                    fontWeight: FontWeight.w800,
                                    color: AppColors.textDark,
                                    height: 1.15,
                                  ),
                                  maxLines: 2,
                                  overflow: TextOverflow.ellipsis,
                                ),
                              ],
                            ),
                            Row(
                              children: [
                                Text(
                                  'Order Now',
                                  style: TextStyle(
                                    fontSize: 12.5,
                                    fontWeight: FontWeight.w700,
                                    color: isAvailable
                                        ? AppColors.primary
                                        : AppColors.textSecondary,
                                  ),
                                ),
                                const SizedBox(width: 4),
                                Icon(
                                  Icons.arrow_forward_rounded,
                                  size: 14,
                                  color: isAvailable
                                      ? AppColors.primary
                                      : AppColors.textSecondary,
                                ),
                              ],
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(width: 10),
                      ClipRRect(
                        borderRadius: BorderRadius.circular(14),
                        child: _PosMenuImage(
                          imageUrl: item.imageUrl,
                          width: 92,
                          height: 92,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          );
        },
      ),
    );
  }

  Widget _buildOrderSummaryPanel() {
    final totalCount = _getTotalItemsCount();
    final subtotal = _getSubtotal();

    return Container(
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(24),
        border: Border.all(color: AppColors.border.withValues(alpha: 0.7)),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.05),
            blurRadius: 20,
            offset: const Offset(0, 6),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          // Header
          Padding(
            padding: const EdgeInsets.fromLTRB(20, 20, 16, 12),
            child: Row(
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text(
                        'Order Summary',
                        style: TextStyle(
                          fontSize: 19,
                          fontWeight: FontWeight.w800,
                          color: AppColors.textDark,
                          letterSpacing: -0.3,
                        ),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        'Order ID $_orderId',
                        style: const TextStyle(
                          fontSize: 12,
                          color: AppColors.textSecondary,
                          fontWeight: FontWeight.w500,
                        ),
                      ),
                    ],
                  ),
                ),
                Tooltip(
                  message: 'Reset Pesanan',
                  child: Material(
                    color: AppColors.grey100,
                    shape: const CircleBorder(),
                    child: InkWell(
                      customBorder: const CircleBorder(),
                      onTap: () => _resetOrder(),
                      child: Container(
                        width: 38,
                        height: 38,
                        alignment: Alignment.center,
                        decoration: BoxDecoration(
                          shape: BoxShape.circle,
                          border: Border.all(color: AppColors.border),
                        ),
                        child: const Icon(
                          Icons.refresh_rounded,
                          size: 19,
                          color: AppColors.textDark,
                        ),
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),

          // Customer Name Quick Input
          Padding(
            padding: const EdgeInsets.fromLTRB(20, 0, 20, 12),
            child: SizedBox(
              height: 40,
              child: TextField(
                controller: _customerNameController,
                style: const TextStyle(fontSize: 13, color: AppColors.textDark),
                decoration: InputDecoration(
                  hintText: 'Nama pelanggan (opsional)',
                  hintStyle: const TextStyle(
                    fontSize: 12.5,
                    color: AppColors.textSecondary,
                  ),
                  prefixIcon: const Icon(
                    Icons.badge_outlined,
                    size: 17,
                    color: AppColors.textSecondary,
                  ),
                  filled: true,
                  fillColor: AppColors.grey100,
                  contentPadding: const EdgeInsets.symmetric(
                    horizontal: 12,
                    vertical: 0,
                  ),
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(12),
                    borderSide: const BorderSide(color: AppColors.border),
                  ),
                  enabledBorder: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(12),
                    borderSide: const BorderSide(color: AppColors.border),
                  ),
                  focusedBorder: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(12),
                    borderSide: const BorderSide(
                      color: AppColors.primary,
                      width: 1.4,
                    ),
                  ),
                ),
              ),
            ),
          ),

          // Subheader: Your orders (N)
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 20),
            child: Row(
              children: [
                const Text(
                  'Your orders',
                  style: TextStyle(
                    fontSize: 14,
                    fontWeight: FontWeight.w700,
                    color: AppColors.textDark,
                  ),
                ),
                const SizedBox(width: 6),
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 8,
                    vertical: 2,
                  ),
                  decoration: BoxDecoration(
                    color: AppColors.primarySoft,
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Text(
                    '$totalCount',
                    style: const TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.w800,
                      color: AppColors.primary,
                    ),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 10),

          // Order Items List
          Expanded(
            child: _orderItems.isEmpty
                ? Center(
                    child: Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 24),
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Container(
                            width: 64,
                            height: 64,
                            decoration: const BoxDecoration(
                              color: AppColors.primarySoft,
                              shape: BoxShape.circle,
                            ),
                            child: const Icon(
                              Icons.shopping_bag_outlined,
                              size: 30,
                              color: AppColors.primary,
                            ),
                          ),
                          const SizedBox(height: 12),
                          const Text(
                            'Belum ada pesanan',
                            style: TextStyle(
                              fontSize: 14.5,
                              fontWeight: FontWeight.bold,
                              color: AppColors.textDark,
                            ),
                          ),
                          const SizedBox(height: 4),
                          const Text(
                            'Pilih menu di sebelah kiri untuk mulai mencatat transaksi',
                            textAlign: TextAlign.center,
                            style: TextStyle(
                              fontSize: 12,
                              color: AppColors.textSecondary,
                              height: 1.4,
                            ),
                          ),
                        ],
                      ),
                    ),
                  )
                : ListView.separated(
                    physics: const ClampingScrollPhysics(),
                    padding: const EdgeInsets.fromLTRB(16, 2, 16, 12),
                    itemCount: _orderItems.length,
                    separatorBuilder: (_, _) => const SizedBox(height: 10),
                    itemBuilder: (context, index) {
                      final cartItem = _orderItems[index];
                      final variantText = cartItem.selectedVariants.values
                          .map((v) => v.name)
                          .join(', ');

                      return Container(
                        padding: const EdgeInsets.all(10),
                        decoration: BoxDecoration(
                          color: Colors.white,
                          borderRadius: BorderRadius.circular(14),
                          border: Border.all(color: AppColors.border),
                          boxShadow: [
                            BoxShadow(
                              color: Colors.black.withValues(alpha: 0.025),
                              blurRadius: 8,
                              offset: const Offset(0, 2),
                            ),
                          ],
                        ),
                        child: Row(
                          children: [
                            Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 7,
                                vertical: 4,
                              ),
                              decoration: BoxDecoration(
                                color: AppColors.primarySoft,
                                borderRadius: BorderRadius.circular(8),
                              ),
                              child: Text(
                                'x${cartItem.quantity}',
                                style: const TextStyle(
                                  fontSize: 12,
                                  fontWeight: FontWeight.w800,
                                  color: AppColors.primary,
                                ),
                              ),
                            ),
                            const SizedBox(width: 8),
                            ClipRRect(
                              borderRadius: BorderRadius.circular(10),
                              child: _PosMenuImage(
                                imageUrl: cartItem.menuItem.imageUrl,
                                width: 44,
                                height: 44,
                              ),
                            ),
                            const SizedBox(width: 10),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    cartItem.menuItem.name,
                                    style: const TextStyle(
                                      fontSize: 13.5,
                                      fontWeight: FontWeight.w700,
                                      color: AppColors.textDark,
                                    ),
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                  ),
                                  if (variantText.isNotEmpty)
                                    Text(
                                      variantText,
                                      style: const TextStyle(
                                        fontSize: 11,
                                        color: AppColors.textSecondary,
                                      ),
                                      maxLines: 1,
                                      overflow: TextOverflow.ellipsis,
                                    ),
                                  const SizedBox(height: 2),
                                  Text(
                                    CurrencyFormatter.format(cartItem.subtotal),
                                    style: const TextStyle(
                                      fontSize: 12.5,
                                      fontWeight: FontWeight.w600,
                                      color: AppColors.textSecondary,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                            Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                _MiniIconBtn(
                                  icon: Icons.remove_rounded,
                                  onTap: () =>
                                      _updateOrderItemQty(cartItem.id, -1),
                                ),
                                const SizedBox(width: 4),
                                _MiniIconBtn(
                                  icon: Icons.delete_outline_rounded,
                                  color: AppColors.error,
                                  bgColor: AppColors.error.withValues(
                                    alpha: 0.08,
                                  ),
                                  onTap: () => _removeOrderItem(cartItem.id),
                                ),
                              ],
                            ),
                          ],
                        ),
                      );
                    },
                  ),
          ),

          // Payment Summary Bottom Card
          Container(
            padding: const EdgeInsets.fromLTRB(20, 14, 20, 20),
            decoration: BoxDecoration(
              color: const Color(0xFFFAFAFC),
              borderRadius: const BorderRadius.vertical(
                bottom: Radius.circular(24),
              ),
              border: Border(
                top: BorderSide(color: AppColors.border.withValues(alpha: 0.9)),
              ),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                const Text(
                  'Payment Summary',
                  style: TextStyle(
                    fontSize: 14.5,
                    fontWeight: FontWeight.w800,
                    color: AppColors.textDark,
                  ),
                ),
                const SizedBox(height: 10),

                // Payment Method Pills
                Row(
                  children: _paymentMethods.map((method) {
                    final isSelected = _selectedPaymentMethod == method;
                    return Expanded(
                      child: Padding(
                        padding: EdgeInsets.only(
                          right: method == _paymentMethods.last ? 0 : 8,
                        ),
                        child: InkWell(
                          borderRadius: BorderRadius.circular(10),
                          onTap: () =>
                              setState(() => _selectedPaymentMethod = method),
                          child: AnimatedContainer(
                            duration: const Duration(milliseconds: 160),
                            padding: const EdgeInsets.symmetric(vertical: 8),
                            alignment: Alignment.center,
                            decoration: BoxDecoration(
                              color: isSelected
                                  ? AppColors.primarySoft
                                  : Colors.white,
                              borderRadius: BorderRadius.circular(10),
                              border: Border.all(
                                color: isSelected
                                    ? AppColors.primary
                                    : AppColors.border,
                                width: isSelected ? 1.4 : 1,
                              ),
                            ),
                            child: Text(
                              method,
                              style: TextStyle(
                                fontSize: 12,
                                fontWeight: isSelected
                                    ? FontWeight.w700
                                    : FontWeight.w600,
                                color: isSelected
                                    ? AppColors.primary
                                    : AppColors.textSecondary,
                              ),
                            ),
                          ),
                        ),
                      ),
                    );
                  }).toList(),
                ),
                const SizedBox(height: 14),

                // Price Row
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    const Text(
                      'Price',
                      style: TextStyle(
                        fontSize: 13,
                        color: AppColors.textSecondary,
                      ),
                    ),
                    Text(
                      CurrencyFormatter.format(subtotal),
                      style: const TextStyle(
                        fontSize: 13.5,
                        fontWeight: FontWeight.w700,
                        color: AppColors.textDark,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 6),
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    const Text(
                      'Payment Method',
                      style: TextStyle(
                        fontSize: 13,
                        color: AppColors.textSecondary,
                      ),
                    ),
                    Text(
                      _selectedPaymentMethod,
                      style: const TextStyle(
                        fontSize: 13,
                        fontWeight: FontWeight.w600,
                        color: AppColors.textDark,
                      ),
                    ),
                  ],
                ),
                const Padding(
                  padding: EdgeInsets.symmetric(vertical: 10),
                  child: Divider(height: 1, color: AppColors.border),
                ),
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    const Text(
                      'Total',
                      style: TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.w800,
                        color: AppColors.textDark,
                      ),
                    ),
                    Text(
                      CurrencyFormatter.format(subtotal),
                      style: const TextStyle(
                        fontSize: 18,
                        fontWeight: FontWeight.w900,
                        color: AppColors.primary,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 14),

                // Confirm Order CTA
                GradientButton(
                  height: 50,
                  borderRadius: 14,
                  onPressed: _orderItems.isEmpty || _isSubmitting
                      ? null
                      : _confirmOrder,
                  child: _isSubmitting
                      ? const SizedBox(
                          width: 22,
                          height: 22,
                          child: CircularProgressIndicator(
                            strokeWidth: 2.5,
                            color: Colors.white,
                          ),
                        )
                      : const Text(
                          'Confirm Order',
                          style: TextStyle(
                            color: Colors.white,
                            fontSize: 15,
                            fontWeight: FontWeight.w800,
                            letterSpacing: 0.2,
                          ),
                        ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _PosMenuGridCard extends StatelessWidget {
  final MenuItem item;
  final int quantityInOrder;
  final bool isBestSeller;
  final VoidCallback onAdd;
  final VoidCallback onDecrement;

  const _PosMenuGridCard({
    required this.item,
    required this.quantityInOrder,
    required this.isBestSeller,
    required this.onAdd,
    required this.onDecrement,
  });

  @override
  Widget build(BuildContext context) {
    final isAvailable = item.isActive && item.stock != 0;
    final hasDiscount =
        item.originalPrice != null && item.originalPrice! > item.price;
    final discountPercent = hasDiscount
        ? (((item.originalPrice! - item.price) / item.originalPrice!) * 100)
              .round()
        : 0;
    final isSelected = quantityInOrder > 0;

    return AnimatedContainer(
      duration: const Duration(milliseconds: 180),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(
          color: isSelected ? AppColors.primary : AppColors.border,
          width: isSelected ? 1.8 : 1,
        ),
        boxShadow: [
          BoxShadow(
            color: isSelected
                ? AppColors.primary.withValues(alpha: 0.14)
                : Colors.black.withValues(alpha: 0.04),
            blurRadius: isSelected ? 14 : 10,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          borderRadius: BorderRadius.circular(18),
          onTap: isAvailable ? onAdd : null,
          child: Padding(
            padding: const EdgeInsets.all(10),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // Product Image
                Expanded(
                  child: Stack(
                    fit: StackFit.expand,
                    children: [
                      ClipRRect(
                        borderRadius: BorderRadius.circular(13),
                        child: ColorFiltered(
                          colorFilter: isAvailable
                              ? const ColorFilter.mode(
                                  Colors.transparent,
                                  BlendMode.multiply,
                                )
                              : const ColorFilter.mode(
                                  Colors.grey,
                                  BlendMode.saturation,
                                ),
                          child: Opacity(
                            opacity: isAvailable ? 1.0 : 0.55,
                            child: _PosMenuImage(imageUrl: item.imageUrl),
                          ),
                        ),
                      ),
                      if (hasDiscount && isAvailable)
                        Positioned(
                          right: 8,
                          bottom: 8,
                          child: Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 8,
                              vertical: 4,
                            ),
                            decoration: BoxDecoration(
                              color: AppColors.warning,
                              borderRadius: BorderRadius.circular(20),
                            ),
                            child: Text(
                              '$discountPercent% OFF',
                              style: const TextStyle(
                                fontSize: 10,
                                fontWeight: FontWeight.w800,
                                color: AppColors.textDark,
                              ),
                            ),
                          ),
                        )
                      else if (isBestSeller && isAvailable)
                        Positioned(
                          left: 8,
                          top: 8,
                          child: Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 8,
                              vertical: 4,
                            ),
                            decoration: BoxDecoration(
                              gradient: AppColors.primaryGradient,
                              borderRadius: BorderRadius.circular(20),
                            ),
                            child: const Text(
                              'Best Seller',
                              style: TextStyle(
                                fontSize: 9.5,
                                fontWeight: FontWeight.w700,
                                color: Colors.white,
                              ),
                            ),
                          ),
                        ),
                      if (!isAvailable)
                        Positioned(
                          right: 8,
                          bottom: 8,
                          child: Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 10,
                              vertical: 5,
                            ),
                            decoration: BoxDecoration(
                              color: Colors.white.withValues(alpha: 0.94),
                              borderRadius: BorderRadius.circular(20),
                              boxShadow: [
                                BoxShadow(
                                  color: Colors.black.withValues(alpha: 0.08),
                                  blurRadius: 6,
                                ),
                              ],
                            ),
                            child: const Text(
                              'Not Available',
                              style: TextStyle(
                                fontSize: 10.5,
                                fontWeight: FontWeight.w700,
                                color: AppColors.textDark,
                              ),
                            ),
                          ),
                        ),
                    ],
                  ),
                ),
                const SizedBox(height: 10),

                // Item Name
                Text(
                  item.name,
                  style: const TextStyle(
                    fontSize: 14.5,
                    fontWeight: FontWeight.w700,
                    color: AppColors.textDark,
                  ),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
                const SizedBox(height: 6),

                // Price + Inline Stepper
                Row(
                  crossAxisAlignment: CrossAxisAlignment.end,
                  children: [
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          if (hasDiscount)
                            Text(
                              CurrencyFormatter.format(item.originalPrice!),
                              style: const TextStyle(
                                fontSize: 10.5,
                                color: AppColors.textSecondary,
                                decoration: TextDecoration.lineThrough,
                              ),
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                            ),
                          Text(
                            CurrencyFormatter.format(item.price),
                            style: const TextStyle(
                              fontSize: 13.5,
                              fontWeight: FontWeight.w800,
                              color: AppColors.textDark,
                            ),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(width: 6),
                    if (isAvailable)
                      _PosStepper(
                        quantity: quantityInOrder,
                        onAdd: onAdd,
                        onDecrement: onDecrement,
                      ),
                  ],
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _PosStepper extends StatelessWidget {
  final int quantity;
  final VoidCallback onAdd;
  final VoidCallback onDecrement;

  const _PosStepper({
    required this.quantity,
    required this.onAdd,
    required this.onDecrement,
  });

  @override
  Widget build(BuildContext context) {
    if (quantity == 0) {
      return Material(
        color: Colors.transparent,
        child: InkWell(
          customBorder: const CircleBorder(),
          onTap: onAdd,
          child: Container(
            width: 30,
            height: 30,
            alignment: Alignment.center,
            decoration: const BoxDecoration(
              gradient: AppColors.primaryGradient,
              shape: BoxShape.circle,
            ),
            child: const Icon(Icons.add_rounded, size: 18, color: Colors.white),
          ),
        ),
      );
    }

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 3),
      decoration: BoxDecoration(
        color: AppColors.grey100,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: AppColors.border),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          InkWell(
            customBorder: const CircleBorder(),
            onTap: onDecrement,
            child: Container(
              width: 24,
              height: 24,
              alignment: Alignment.center,
              decoration: const BoxDecoration(
                color: Colors.white,
                shape: BoxShape.circle,
              ),
              child: const Icon(
                Icons.remove_rounded,
                size: 15,
                color: AppColors.textDark,
              ),
            ),
          ),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 8),
            child: Text(
              '$quantity',
              style: const TextStyle(
                fontSize: 13,
                fontWeight: FontWeight.w800,
                color: AppColors.textDark,
              ),
            ),
          ),
          InkWell(
            customBorder: const CircleBorder(),
            onTap: onAdd,
            child: Container(
              width: 24,
              height: 24,
              alignment: Alignment.center,
              decoration: const BoxDecoration(
                gradient: AppColors.primaryGradient,
                shape: BoxShape.circle,
              ),
              child: const Icon(
                Icons.add_rounded,
                size: 15,
                color: Colors.white,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _MiniIconBtn extends StatelessWidget {
  final IconData icon;
  final VoidCallback onTap;
  final Color color;
  final Color bgColor;

  const _MiniIconBtn({
    required this.icon,
    required this.onTap,
    this.color = AppColors.textSecondary,
    this.bgColor = AppColors.grey100,
  });

  @override
  Widget build(BuildContext context) {
    return Material(
      color: bgColor,
      borderRadius: BorderRadius.circular(8),
      child: InkWell(
        borderRadius: BorderRadius.circular(8),
        onTap: onTap,
        child: SizedBox(
          width: 28,
          height: 28,
          child: Icon(icon, size: 16, color: color),
        ),
      ),
    );
  }
}

class _PosMenuImage extends StatelessWidget {
  final String imageUrl;
  final double? width;
  final double? height;

  const _PosMenuImage({required this.imageUrl, this.width, this.height});

  @override
  Widget build(BuildContext context) {
    if (imageUrl.isEmpty) {
      return Container(
        width: width,
        height: height,
        color: AppColors.primarySoft,
        alignment: Alignment.center,
        child: const Icon(
          Icons.restaurant_rounded,
          color: AppColors.primary,
          size: 28,
        ),
      );
    }

    return Image.network(
      imageUrl,
      width: width,
      height: height,
      fit: BoxFit.cover,
      errorBuilder: (context, error, stackTrace) {
        return Container(
          width: width,
          height: height,
          color: AppColors.primarySoft,
          alignment: Alignment.center,
          child: const Icon(
            Icons.restaurant_rounded,
            color: AppColors.primary,
            size: 28,
          ),
        );
      },
    );
  }
}
