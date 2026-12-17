import 'package:flutter_test/flutter_test.dart';
import 'package:lemakin_app/domain/entities/order.dart';
import 'package:lemakin_app/domain/entities/expense.dart';
import 'package:lemakin_app/domain/repositories/order_repository.dart';
import 'package:lemakin_app/domain/repositories/expense_repository.dart';
import 'package:lemakin_app/presentation/admin/reports/cubit/admin_reports_cubit.dart';
import 'package:lemakin_app/presentation/admin/reports/cubit/admin_reports_state.dart';

class FakeOrderRepository implements OrderRepository {
  List<OrderEntity> orders = [];

  @override
  Future<void> createOrder(OrderEntity order) async {
    orders.add(order);
  }

  @override
  Future<List<OrderEntity>> getOrders() async {
    return List.from(orders);
  }

  @override
  Future<void> updateOrder(OrderEntity order) async {
    final idx = orders.indexWhere((o) => o.id == order.id);
    if (idx != -1) {
      orders[idx] = order;
    }
  }

  @override
  Future<void> deleteOrder(String id) async {
    orders.removeWhere((o) => o.id == id);
  }
}

class FakeExpenseRepository implements ExpenseRepository {
  List<Expense> expenses = [];

  @override
  Future<void> addExpense(Expense expense) async {
    expenses.add(expense);
  }

  @override
  Future<void> deleteExpense(String id) async {
    expenses.removeWhere((e) => e.id == id);
  }

  @override
  Future<List<Expense>> getExpenses({
    String? category,
    String? searchQuery,
    DateTime? startDate,
    DateTime? endDate,
  }) async {
    return List.from(expenses);
  }

  @override
  Future<void> updateExpense(Expense expense) async {
    final idx = expenses.indexWhere((e) => e.id == expense.id);
    if (idx != -1) {
      expenses[idx] = expense;
    }
  }
}

void main() {
  late FakeOrderRepository fakeOrderRepo;
  late FakeExpenseRepository fakeExpenseRepo;
  late AdminReportsCubit cubit;

  setUp(() {
    fakeOrderRepo = FakeOrderRepository();
    fakeExpenseRepo = FakeExpenseRepository();
    cubit = AdminReportsCubit(
      orderRepository: fakeOrderRepo,
      expenseRepository: fakeExpenseRepo,
    );
  });

  tearDown(() {
    cubit.close();
  });

  test('addOrder adds order with custom date and recomputes income', () async {
    final customDate = DateTime(2026, 5, 20);
    final newOrder = OrderEntity(
      id: 'ORD_123',
      customer: const CustomerInfo(name: 'John', phone: '123', address: 'Table 1'),
      items: const [],
      total: 150000,
      createdAt: customDate,
      status: 'Success',
      paymentMethod: 'QRIS',
    );

    await cubit.addOrder(newOrder);

    expect(cubit.state, isA<AdminReportsLoaded>());
    final loaded = cubit.state as AdminReportsLoaded;
    expect(loaded.incomeOrders.length, 1);
    expect(loaded.incomeOrders.first.createdAt, customDate);
    expect(loaded.totalIncomeSum, 150000);
  });

  test('updateOrder updates order date and details properly', () async {
    final initialDate = DateTime(2026, 5, 20);
    final updatedDate = DateTime(2026, 6, 15);
    final order = OrderEntity(
      id: 'ORD_123',
      customer: const CustomerInfo(name: 'John', phone: '123', address: 'Table 1'),
      items: const [],
      total: 100000,
      createdAt: initialDate,
      status: 'Success',
      paymentMethod: 'Cash',
    );

    await cubit.addOrder(order);

    final updated = order.copyWith(
      createdAt: updatedDate,
      total: 200000,
    );
    await cubit.updateOrder(updated);

    final loaded = cubit.state as AdminReportsLoaded;
    expect(loaded.incomeOrders.first.createdAt, updatedDate);
    expect(loaded.totalIncomeSum, 200000);
  });
}
