import 'dart:async';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'menu_state.dart';
import '../../../../core/utils/analytics_service.dart';
import '../../../../domain/usecases/get_menu_usecase.dart';
import '../../../../domain/entities/menu_item.dart';
import '../../../../domain/repositories/order_repository.dart';

class MenuCubit extends Cubit<MenuState> {
  final GetMenuUseCase getMenuUseCase;
  final OrderRepository orderRepository;
  Timer? _searchAnalyticsDebounce;

  MenuCubit({required this.getMenuUseCase, required this.orderRepository})
    : super(MenuInitial());

  @override
  Future<void> close() {
    _searchAnalyticsDebounce?.cancel();
    return super.close();
  }

  Future<Map<String, int>> _getSoldCounts() async {
    try {
      final orders = await orderRepository.getOrders();
      final Map<String, int> salesCountMap = {};
      for (final order in orders) {
        if (order.status.toLowerCase() == 'success') {
          for (final item in order.items) {
            final itemId = item.menuItem.id;
            salesCountMap[itemId] =
                (salesCountMap[itemId] ?? 0) + item.quantity;
            if (item.menuItem.name.isNotEmpty) {
              salesCountMap[item.menuItem.name] =
                  (salesCountMap[item.menuItem.name] ?? 0) + item.quantity;
            }
          }
        }
      }
      return salesCountMap;
    } catch (_) {
      return {};
    }
  }

  List<MenuItem> _computeBestSellers(
    List<MenuItem> allItems,
    Map<String, int> salesCountMap,
  ) {
    final bestSellers = allItems
        .where(
          (item) =>
              item.isActive &&
              item.stock != 0 &&
              ((salesCountMap[item.id] ?? salesCountMap[item.name] ?? 0) > 0),
        )
        .toList();
    bestSellers.sort((a, b) {
      final countA = salesCountMap[a.id] ?? salesCountMap[a.name] ?? 0;
      final countB = salesCountMap[b.id] ?? salesCountMap[b.name] ?? 0;
      return countB.compareTo(countA); // descending
    });
    return bestSellers.take(3).toList();
  }

  Future<void> fetchMenu() async {
    emit(MenuLoading());
    try {
      final categories = await getMenuUseCase.getCategories();
      final items = await getMenuUseCase.getMenuItems(
        categoryId: 'All',
        includeInactive: false,
      );
      final recommended = await getMenuUseCase.getRecommendedItems(
        includeInactive: false,
      );
      final soldCounts = await _getSoldCounts();
      final bestSellers = _computeBestSellers(items, soldCounts);

      emit(
        MenuLoaded(
          categories: categories,
          menuItems: items,
          allMenuItems: items,
          recommendedItems: recommended,
          bestSellers: bestSellers,
          soldCounts: soldCounts,
          selectedCategoryId: 'All',
          searchQuery: '',
        ),
      );
    } catch (e) {
      emit(MenuError(e.toString()));
    }
  }

  Future<void> refreshMenu() async {
    final currentState = state;
    if (currentState is MenuLoaded) {
      try {
        final categories = await getMenuUseCase.getCategories();
        final items = await getMenuUseCase.getMenuItems(
          categoryId: currentState.selectedCategoryId,
          searchQuery: currentState.searchQuery,
          includeInactive: false,
        );
        final allItems = await getMenuUseCase.getMenuItems(
          categoryId: 'All',
          includeInactive: false,
        );
        final recommended = await getMenuUseCase.getRecommendedItems(
          includeInactive: false,
        );
        final soldCounts = await _getSoldCounts();
        final bestSellers = _computeBestSellers(allItems, soldCounts);

        emit(
          currentState.copyWith(
            categories: categories,
            menuItems: items,
            allMenuItems: allItems,
            recommendedItems: recommended,
            bestSellers: bestSellers,
            soldCounts: soldCounts,
          ),
        );
      } catch (e) {
        emit(MenuError(e.toString()));
      }
    } else {
      await fetchMenu();
    }
  }

  Future<void> selectCategory(String categoryId) async {
    final currentState = state;
    if (currentState is MenuLoaded) {
      String categoryName = categoryId;
      for (final cat in currentState.categories) {
        if (cat.id == categoryId) {
          categoryName = cat.name;
          break;
        }
      }
      AnalyticsService.logMenuCategorySelect(
        categoryId: categoryId,
        categoryName: categoryName,
      );

      emit(
        currentState.copyWith(isLoading: true, selectedCategoryId: categoryId),
      );
      try {
        final items = await getMenuUseCase.getMenuItems(
          categoryId: categoryId,
          searchQuery: currentState.searchQuery,
          includeInactive: false,
        );
        emit(
          currentState.copyWith(
            menuItems: items,
            selectedCategoryId: categoryId,
            isLoading: false,
          ),
        );
      } catch (e) {
        emit(MenuError(e.toString()));
      }
    }
  }

  Future<void> searchMenu(String query) async {
    final currentState = state;
    if (currentState is MenuLoaded) {
      emit(currentState.copyWith(isLoading: true, searchQuery: query));
      try {
        final items = await getMenuUseCase.getMenuItems(
          categoryId: query.trim().isNotEmpty
              ? 'All'
              : currentState.selectedCategoryId,
          searchQuery: query,
          includeInactive: false,
        );
        emit(
          currentState.copyWith(
            menuItems: items,
            selectedCategoryId: query.trim().isNotEmpty
                ? 'All'
                : currentState.selectedCategoryId,
            searchQuery: query,
            isLoading: false,
          ),
        );

        _searchAnalyticsDebounce?.cancel();
        if (query.trim().isNotEmpty) {
          _searchAnalyticsDebounce = Timer(
            const Duration(milliseconds: 700),
            () {
              AnalyticsService.logMenuSearch(
                query: query,
                resultCount: items.length,
              );
            },
          );
        }
      } catch (e) {
        emit(MenuError(e.toString()));
      }
    }
  }
}
