import 'package:flutter_test/flutter_test.dart';
import 'package:lemakin_app/domain/entities/expense.dart';
import 'package:lemakin_app/domain/entities/menu_category.dart';
import 'package:lemakin_app/domain/entities/menu_item.dart';
import 'package:lemakin_app/domain/entities/order.dart';
import 'package:lemakin_app/domain/entities/cart_item.dart';
import 'package:lemakin_app/domain/repositories/expense_repository.dart';
import 'package:lemakin_app/domain/repositories/menu_repository.dart';
import 'package:lemakin_app/domain/repositories/order_repository.dart';
import 'package:lemakin_app/presentation/admin/dashboard/cubit/admin_dashboard_cubit.dart';
import 'package:lemakin_app/presentation/admin/dashboard/cubit/admin_dashboard_state.dart';

class FakeMenuRepository implements MenuRepository {
  List<MenuItem> items = [];

  @override
  Future<List<MenuItem>> getMenuItems({String? categoryId, String? searchQuery, bool includeInactive = false}) async {
    return items;
  }

  @override
  Future<List<MenuCategory>> getCategories() async => [];
  @override
  Future<List<MenuItem>> getRecommendedItems({bool includeInactive = false}) async => [];
  @override
  Future<MenuItem?> getMenuItemDetail(String id) async => null;
  @override
  Future<void> addMenuItem(MenuItem item) async {}
  @override
  Future<void> updateMenuItem(MenuItem item) async {}
  @override
  Future<void> deleteMenuItem(String id) async {}
  @override
  Future<void> addCategory(MenuCategory category) async {}
  @override
  Future<void> updateCategory(MenuCategory category) async {}
  @override
  Future<void> deleteCategory(String id) async {}
  @override
  Future<List<MenuVariant>> getVariants() async => [];
  @override
  Future<void> addVariant(MenuVariant variant) async {}
  @override
  Future<void> updateVariant(MenuVariant variant) async {}
  @override
  Future<void> deleteVariant(String id) async {}
}

class FakeOrderRepository implements OrderRepository {
  List<OrderEntity> orders = [];

  @override
  Future<List<OrderEntity>> getOrders() async => orders;
  @override
  Future<void> createOrder(OrderEntity order) async {}
  @override
  Future<void> updateOrder(OrderEntity order) async {}
  @override
  Future<void> deleteOrder(String id) async {}
}

class FakeExpenseRepository implements ExpenseRepository {
  List<Expense> expenses = [];

  @override
  Future<List<Expense>> getExpenses({String? category, String? searchQuery, DateTime? startDate, DateTime? endDate}) async => expenses;
  @override
  Future<void> addExpense(Expense expense) async {}
  @override
  Future<void> updateExpense(Expense expense) async {}
  @override
  Future<void> deleteExpense(String id) async {}
}

void main() {
  late FakeMenuRepository fakeMenuRepo;
  late FakeOrderRepository fakeOrderRepo;
  late FakeExpenseRepository fakeExpenseRepo;
  late AdminDashboardCubit cubit;

  setUp(() {
    fakeMenuRepo = FakeMenuRepository();
    fakeOrderRepo = FakeOrderRepository();
    fakeExpenseRepo = FakeExpenseRepository();
    cubit = AdminDashboardCubit(
      menuRepository: fakeMenuRepo,
      orderRepository: fakeOrderRepo,
      expenseRepository: fakeExpenseRepo,
    );
  });

  tearDown(() {
    cubit.close();
  });

  test('loadDashboard computes period revenue, orders, and expenses for Last 30 Days', () async {
    final now = DateTime.now();
    final fiveDaysAgo = now.subtract(const Duration(days: 5));
    final tenDaysAgo = now.subtract(const Duration(days: 10));

    final item1 = const MenuItem(
      id: 'm1',
      name: 'Item 1',
      description: 'Desc 1',
      price: 20000,
      imageUrl: '',
      categoryId: 'cat1',
      isActive: true,
      stock: 10,
    );

    fakeOrderRepo.orders = [
      OrderEntity(
        id: 'ord1',
        customer: const CustomerInfo(name: 'A', phone: '', address: ''),
        items: [CartItem(id: 'c1', menuItem: item1, quantity: 2, selectedVariants: const {})],
        total: 40000,
        createdAt: fiveDaysAgo,
        status: 'Success',
      ),
      OrderEntity(
        id: 'ord2',
        customer: const CustomerInfo(name: 'B', phone: '', address: ''),
        items: [CartItem(id: 'c2', menuItem: item1, quantity: 1, selectedVariants: const {})],
        total: 20000,
        createdAt: tenDaysAgo,
        status: 'Success',
      ),
    ];

    fakeExpenseRepo.expenses = [
      Expense(
        id: 'exp1',
        description: 'Beli Bahan',
        amount: 15000,
        category: 'Bahan Baku',
        date: fiveDaysAgo,
        createdBy: 'Admin',
      ),
    ];

    // Load Last 30 Days
    await cubit.loadDashboard(period: 'Last 30 Days');

    expect(cubit.state, isA<AdminDashboardLoaded>());
    final state = cubit.state as AdminDashboardLoaded;

    expect(state.totalTransactions, 2);
    expect(state.todaySales, 60000);
    expect(state.todayIncome, 60000);
    expect(state.todayExpenses, 15000);
    expect(state.bestSellers.isNotEmpty, true);
    expect(state.bestSellers[0].soldCount, 3);
  });
}
