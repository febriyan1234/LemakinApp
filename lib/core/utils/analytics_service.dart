import 'package:firebase_analytics/firebase_analytics.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/widgets.dart';
import '../config/firebase_config.dart';
import '../../domain/entities/cart_item.dart';
import '../../domain/entities/order.dart';

class AnalyticsService {
  AnalyticsService._();

  static String _currentLocation = 'standard';

  static String get currentLocation => _currentLocation;

  static bool get _isReady =>
      FirebaseConfig.useFirebase && Firebase.apps.isNotEmpty;

  static FirebaseAnalytics? get instance {
    if (!_isReady) return null;
    try {
      return FirebaseAnalytics.instance;
    } catch (_) {
      return null;
    }
  }

  static List<NavigatorObserver> get observers {
    final analytics = instance;
    if (analytics == null) return const [];
    return [FirebaseAnalyticsObserver(analytics: analytics)];
  }

  static String _truncate(String value, int maxLength) {
    final trimmed = value.trim();
    if (trimmed.length <= maxLength) return trimmed;
    return trimmed.substring(0, maxLength);
  }

  static String _normalizeLocation(String? location) {
    final value = location?.trim().toLowerCase() ?? '';
    return value.isEmpty ? 'standard' : _truncate(value, 36);
  }

  static Future<void> logEvent({
    required String name,
    Map<String, Object>? parameters,
  }) async {
    final analytics = instance;
    if (analytics == null) return;
    try {
      await analytics.logEvent(name: name, parameters: parameters);
    } catch (_) {
      // Ignore analytics errors (e.g., ad blockers on web)
    }
  }

  static Future<void> logScreenView(String screenName) {
    return logEvent(
      name: 'screen_view',
      parameters: {'screen_name': _truncate(screenName, 100)},
    );
  }

  // -------------------- User & Location Context --------------------

  static Future<void> setUserLocation(String? location) async {
    final normalized = _normalizeLocation(location);
    _currentLocation = normalized;

    final analytics = instance;
    if (analytics == null) return;
    try {
      await analytics.setUserProperty(
        name: 'user_location',
        value: normalized,
      );
    } catch (_) {}
  }

  static Future<void> setUserContext({
    String? name,
    String? phone,
    String? address,
    String? location,
  }) async {
    if (location != null) {
      _currentLocation = _normalizeLocation(location);
    }

    final analytics = instance;
    if (analytics == null) return;
    try {
      await analytics.setUserProperty(
        name: 'user_location',
        value: _currentLocation,
      );
      if (name != null && name.trim().isNotEmpty) {
        await analytics.setUserProperty(
          name: 'customer_name',
          value: _truncate(name, 36),
        );
      }
      if (address != null && address.trim().isNotEmpty) {
        await analytics.setUserProperty(
          name: 'customer_address',
          value: _truncate(address, 36),
        );
      }
      await analytics.setUserProperty(
        name: 'has_phone',
        value: (phone != null && phone.trim().isNotEmpty) ? 'true' : 'false',
      );
    } catch (_) {}
  }

  // -------------------- Landing Events --------------------

  static Future<void> logLandingClick(String buttonName) {
    return logEvent(
      name: 'landing_button_click',
      parameters: {'button_name': _truncate(buttonName, 100)},
    );
  }

  // -------------------- Menu & Search Events --------------------

  static Future<void> logMenuView({String? location}) async {
    await setUserLocation(location);
    await logEvent(
      name: 'menu_view',
      parameters: {'location': _currentLocation},
    );
  }

  static Future<void> logMenuCategorySelect({
    required String categoryId,
    String? categoryName,
    String? location,
  }) {
    final loc =
        location != null ? _normalizeLocation(location) : _currentLocation;
    return logEvent(
      name: 'menu_category_select',
      parameters: {
        'category_id': _truncate(categoryId, 100),
        'category_name': _truncate(categoryName ?? categoryId, 100),
        'location': loc,
      },
    );
  }

  static Future<void> logMenuSearch({
    required String query,
    required int resultCount,
    String? location,
  }) async {
    final trimmed = query.trim();
    if (trimmed.isEmpty) return;

    final loc =
        location != null ? _normalizeLocation(location) : _currentLocation;
    await logEvent(
      name: 'search',
      parameters: {
        'search_term': _truncate(trimmed, 100),
        'result_count': resultCount,
        'location': loc,
      },
    );
  }

  static Future<void> logMenuItemView({
    required String itemId,
    required String itemName,
    required String categoryId,
    required double price,
    String? location,
  }) {
    final loc =
        location != null ? _normalizeLocation(location) : _currentLocation;
    return logEvent(
      name: 'view_item',
      parameters: {
        'currency': 'IDR',
        'value': price,
        'location': loc,
        'menu_id': _truncate(itemId, 100),
        'menu_name': _truncate(itemName, 100),
        'menu_category': _truncate(categoryId, 100),
        'menu_price': price,
      },
    );
  }

  static Future<void> logAddToCart({
    required CartItem item,
    String? location,
  }) {
    final loc =
        location != null ? _normalizeLocation(location) : _currentLocation;
    final variantsSummary = item.selectedVariants.values
        .map((v) => v.name)
        .join(', ');
    return logEvent(
      name: 'add_to_cart',
      parameters: {
        'currency': 'IDR',
        'value': item.unitPrice * item.quantity,
        'location': loc,
        'menu_id': _truncate(item.menuItem.id, 100),
        'menu_name': _truncate(item.menuItem.name, 100),
        'menu_category': _truncate(item.menuItem.categoryId, 100),
        'menu_variant': variantsSummary.isNotEmpty
            ? _truncate(variantsSummary, 100)
            : 'default',
        'menu_price': item.unitPrice,
        'menu_quantity': item.quantity,
      },
    );
  }

  // -------------------- Checkout & Payment Events --------------------

  static Future<void> logBeginCheckout({
    required List<CartItem> items,
    required double total,
    String? location,
  }) {
    final loc =
        location != null ? _normalizeLocation(location) : _currentLocation;
    final totalQty = items.fold<int>(0, (sum, i) => sum + i.quantity);

    return logEvent(
      name: 'begin_checkout',
      parameters: {
        'currency': 'IDR',
        'value': total,
        'item_count': totalQty,
        'location': loc,
      },
    );
  }

  static Future<void> logPaymentSubmit({
    required OrderEntity order,
    String paymentMethod = 'whatsapp_qris',
    String? location,
  }) async {
    final loc =
        location != null ? _normalizeLocation(location) : _currentLocation;

    await setUserContext(
      name: order.customer.name,
      phone: order.customer.phone,
      address: order.customer.address,
      location: loc,
    );

    final totalQty = order.items.fold<int>(0, (sum, i) => sum + i.quantity);
    final deliverySchedule = order.scheduledAt != null ? 'scheduled' : 'now';

    await logEvent(
      name: 'payment_submit',
      parameters: {
        'order_id': _truncate(order.id, 100),
        'currency': 'IDR',
        'value': order.total,
        'total': order.total,
        'item_count': totalQty,
        'payment_method': _truncate(paymentMethod, 100),
        'delivery_schedule': deliverySchedule,
        'location': loc,
        'customer_name': _truncate(order.customer.name, 100),
        'customer_address': _truncate(order.customer.address, 100),
        'has_phone': order.customer.phone.trim().isNotEmpty ? 'true' : 'false',
      },
    );
  }

  static Future<void> logQrisView() {
    return logEvent(
      name: 'payment_qris_view',
      parameters: {'location': _currentLocation},
    );
  }

  static Future<void> logQrisDownload() {
    return logEvent(
      name: 'payment_qris_download',
      parameters: {'location': _currentLocation},
    );
  }
}
