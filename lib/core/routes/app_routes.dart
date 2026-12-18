import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import '../di/injection_container.dart' as di;
import '../utils/analytics_service.dart';
import '../../domain/entities/order.dart';
import '../../domain/entities/menu_item.dart';
import '../../domain/repositories/admin_auth_repository.dart';

// Portal root page
import '../../presentation/portal/ui/root_portal_page.dart';

// Customer pages
import '../../presentation/customer/landing/ui/landing_page.dart';
import '../../presentation/customer/menu/ui/menu_page.dart';
import '../../presentation/customer/menu_detail/ui/menu_detail_page.dart';
import '../../presentation/customer/checkout/ui/checkout_page.dart';
import '../../presentation/customer/checkout/ui/order_success_page.dart';
import '../../presentation/customer/qris/ui/qris_page.dart';

// Cashier POS page
import '../../presentation/cashier/ui/cashier_pos_page.dart';

// Admin pages & cubits
import '../../presentation/admin/auth/ui/admin_login_page.dart';
import '../../presentation/admin/dashboard/ui/admin_dashboard_page.dart';
import '../../presentation/admin/dashboard/cubit/admin_dashboard_cubit.dart';
import '../../presentation/admin/menu/ui/admin_menu_list_page.dart';
import '../../presentation/admin/menu/ui/admin_add_edit_menu_page.dart';
import '../../presentation/admin/menu/cubit/admin_menu_cubit.dart';
import '../../presentation/admin/layout/admin_layout.dart';
import '../../presentation/admin/reports/ui/income_reports_page.dart';
import '../../presentation/admin/reports/ui/expense_reports_page.dart';
import '../../presentation/admin/reports/ui/admin_add_edit_expense_page.dart';
import '../../presentation/admin/reports/ui/admin_edit_order_page.dart';
import '../../presentation/admin/reports/cubit/admin_reports_cubit.dart';
import '../../presentation/admin/landing_config/ui/admin_landing_config_page.dart';
import '../../domain/entities/expense.dart';

class AppRoutes {
  static const String root = '/root';
  static const String landing = '/landing';
  static const String menu = '/menu';
  static const String menuDetail = '/menu/:id';
  static const String checkout = '/checkout';
  static const String success = '/success';
  static const String qris = '/qris';

  // Cashier POS route
  static const String cashier = '/cashier';

  // Admin routes
  static const String adminLogin = '/admin/login';
  static const String adminDashboard = '/admin/dashboard';
  static const String adminLandingConfig = '/admin/landing-config';
  static const String adminMenu = '/admin/menu';
  static const String adminMenuAdd = '/admin/menu/add';
  static const String adminMenuEdit = '/admin/menu/edit/:id';
  static const String adminIncomeReports = '/admin/reports/income';
  static const String adminIncomeAdd = '/admin/reports/income/add';
  static const String adminOrderEdit = '/admin/reports/income/edit';
  static const String adminExpenseReports = '/admin/reports/expense';
  static const String adminExpenseAdd = '/admin/reports/expense/add';
  static const String adminExpenseEdit = '/admin/reports/expense/edit/:id';

  static final GoRouter router = GoRouter(
    initialLocation: menu,
    observers: AnalyticsService.observers,
    routes: [
      // ----------------- Default Empty Path -> Menu -----------------
      GoRoute(
        path: '/',
        redirect: (context, state) => menu,
      ),

      // ----------------- Root Portal Route (/root) -----------------
      GoRoute(
        path: root,
        builder: (context, state) => const RootPortalPage(),
      ),

      // ----------------- Customer Routes -----------------
      GoRoute(path: landing, builder: (context, state) => const LandingPage()),
      GoRoute(
        path: menu,
        builder: (context, state) {
          final location = state.uri.queryParameters['location'];
          return MenuPage(location: location);
        },
      ),
      GoRoute(
        path: menuDetail,
        builder: (context, state) {
          final id = state.pathParameters['id'] ?? '';
          final editCartItemId = state.uri.queryParameters['editCartItemId'];
          final location = state.uri.queryParameters['location'];
          return MenuDetailPage(
            menuItemId: id,
            editCartItemId: editCartItemId,
            location: location,
          );
        },
      ),
      GoRoute(
        path: checkout,
        builder: (context, state) => const CheckoutPage(),
      ),
      GoRoute(
        path: success,
        builder: (context, state) {
          final order = state.extra as OrderEntity?;
          return OrderSuccessPage(order: order);
        },
      ),
      GoRoute(path: qris, builder: (context, state) => const QrisPage()),

      // ----------------- Cashier POS Route -----------------
      GoRoute(
        path: cashier,
        redirect: (context, state) async {
          final isLoggedIn = await di.sl<AdminAuthRepository>().isLoggedIn();
          if (!isLoggedIn) {
            return '$adminLogin?redirect=$cashier';
          }
          return null;
        },
        builder: (context, state) => const CashierPosPage(),
      ),

      // ----------------- Admin Routes -----------------
      GoRoute(
        path: adminLogin,
        builder: (context, state) {
          final redirectTo =
              state.uri.queryParameters['redirect'] ?? adminDashboard;
          return AdminLoginPage(redirectTo: redirectTo);
        },
      ),
      GoRoute(
        path: adminLandingConfig,
        builder: (context, state) => const AdminLandingConfigPage(),
      ),

      StatefulShellRoute.indexedStack(
        builder: (context, state, navigationShell) {
          String title = 'Admin Overview';
          final path = state.uri.path;
          if (path == adminDashboard) {
            title = 'Dashboard Overview';
          } else if (path.startsWith(adminMenu)) {
            title = 'Menu Management';
          } else if (path == adminIncomeReports) {
            title = 'Income Reports';
          } else if (path == adminExpenseReports) {
            title = 'Expense Reports';
          }

          return BlocProvider<AdminReportsCubit>(
            create: (_) => di.sl<AdminReportsCubit>(),
            child: AdminLayout(navigationShell: navigationShell, title: title),
          );
        },
        branches: [
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: adminDashboard,
                pageBuilder: (context, state) => NoTransitionPage(
                  child: BlocProvider<AdminDashboardCubit>(
                    create: (_) => di.sl<AdminDashboardCubit>(),
                    child: const AdminDashboardPage(),
                  ),
                ),
              ),
            ],
          ),
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: adminMenu,
                pageBuilder: (context, state) => NoTransitionPage(
                  child: BlocProvider<AdminMenuCubit>(
                    create: (_) => di.sl<AdminMenuCubit>(),
                    child: const AdminMenuListPage(),
                  ),
                ),
              ),
              GoRoute(
                path: adminMenuAdd,
                builder: (context, state) => BlocProvider<AdminMenuCubit>(
                  create: (_) => di.sl<AdminMenuCubit>(),
                  child: const AdminAddEditMenuPage(),
                ),
              ),
              GoRoute(
                path: '/admin/menu/edit/:id',
                builder: (context, state) {
                  final item = state.extra as MenuItem?;
                  return BlocProvider<AdminMenuCubit>(
                    create: (_) => di.sl<AdminMenuCubit>(),
                    child: AdminAddEditMenuPage(menuItem: item),
                  );
                },
              ),
            ],
          ),
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: adminIncomeReports,
                pageBuilder: (context, state) =>
                    const NoTransitionPage(child: IncomeReportsPage()),
                routes: [
                  GoRoute(
                    path: 'add',
                    builder: (context, state) => const AdminEditOrderPage(),
                  ),
                  GoRoute(
                    path: 'edit',
                    builder: (context, state) {
                      final order = state.extra as OrderEntity?;
                      return AdminEditOrderPage(order: order);
                    },
                  ),
                  GoRoute(
                    path: 'edit/:id',
                    builder: (context, state) {
                      final order = state.extra as OrderEntity?;
                      return AdminEditOrderPage(order: order);
                    },
                  ),
                ],
              ),
            ],
          ),
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: adminExpenseReports,
                pageBuilder: (context, state) =>
                    const NoTransitionPage(child: ExpenseReportsPage()),
                routes: [
                  GoRoute(
                    path: 'add',
                    builder: (context, state) =>
                        const AdminAddEditExpensePage(),
                  ),
                  GoRoute(
                    path: 'edit/:id',
                    builder: (context, state) {
                      final item = state.extra as Expense?;
                      return AdminAddEditExpensePage(expense: item);
                    },
                  ),
                ],
              ),
            ],
          ),
        ],
      ),
    ],
  );
}
