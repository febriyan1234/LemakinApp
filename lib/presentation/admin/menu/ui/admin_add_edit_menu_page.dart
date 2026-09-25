import 'package:flutter/material.dart';
import 'package:lemakin_app/core/utils/app_toast.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:lemakin_app/core/utils/currency_formatter.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/widgets/gradient_button.dart';
import '../../../../domain/entities/menu_item.dart';
import '../../../../domain/entities/menu_category.dart';
import '../cubit/admin_menu_cubit.dart';
import '../cubit/admin_menu_state.dart';
import '../../../../core/widgets/app_loading_indicator.dart';

class AdminAddEditMenuPage extends StatefulWidget {
  final MenuItem? menuItem;

  const AdminAddEditMenuPage({super.key, this.menuItem});

  @override
  State<AdminAddEditMenuPage> createState() => _AdminAddEditMenuPageState();
}

class _AdminAddEditMenuPageState extends State<AdminAddEditMenuPage> {
  final _formKey = GlobalKey<FormState>();

  late final TextEditingController _nameController;
  late final TextEditingController _descriptionController;
  late final TextEditingController _priceController;
  late final TextEditingController _upgradedPriceController;
  late final TextEditingController _discountController;
  late final TextEditingController _stockController;
  late final TextEditingController _imageUrlController;
  late final TextEditingController _poNotesController;

  String? _selectedCategoryId;
  bool _isActive = true;
  bool _isRecommended = false;
  bool _isOpenPo = false;
  String _pickedImageUrl = '';
  final List<MenuVariant> _selectedVariants = [];
  bool _isUnlimitedStock = false;
  String _variantSearchQuery = '';

  bool get _isEditMode => widget.menuItem != null;

  @override
  void initState() {
    super.initState();
    final item = widget.menuItem;

    // Fetch menus/categories on entry to populate dropdown lists immediately
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) {
        context.read<AdminMenuCubit>().fetchMenus();
      }
    });

    _nameController = TextEditingController(text: item?.name ?? '');
    _descriptionController = TextEditingController(
      text: item?.description ?? '',
    );
    final normalPrice = item != null ? (item.originalPrice ?? item.price) : 0.0;
    final discount = (item != null && item.originalPrice != null) ? (item.originalPrice! - item.price) : 0.0;

    _priceController = TextEditingController(
      text: item != null ? CurrencyFormatter.formatString('${normalPrice.toInt()}') : '',
    );
    _upgradedPriceController = TextEditingController(
      text: (item != null && item.upgradedPrice != null)
          ? CurrencyFormatter.formatString('${item.upgradedPrice!.toInt()}')
          : '',
    );
    _discountController = TextEditingController(
      text: (item != null && item.originalPrice != null)
          ? CurrencyFormatter.formatString('${discount.toInt()}')
          : '',
    );
    _stockController = TextEditingController(
      text: item != null ? (item.stock == -1 ? '' : '${item.stock}') : '50',
    );
    _isUnlimitedStock = item != null ? (item.stock == -1) : false;
    _imageUrlController = TextEditingController(
      text:
          item?.imageUrl ??
          'https://images.unsplash.com/photo-1546069901-ba9599a7e63c?q=80&w=600',
    );
    _poNotesController = TextEditingController(
      text: item?.poNotes ?? '',
    );

    _selectedCategoryId = item?.categoryId;
    _isActive = item?.isActive ?? true;
    _isRecommended = item?.isRecommended ?? false;
    _isOpenPo = item?.isOpenPo ?? false;
    if (item?.variants != null) {
      _selectedVariants.addAll(item!.variants);
    }
  }

  @override
  void dispose() {
    _nameController.dispose();
    _descriptionController.dispose();
    _priceController.dispose();
    _upgradedPriceController.dispose();
    _discountController.dispose();
    _stockController.dispose();
    _imageUrlController.dispose();
    _poNotesController.dispose();
    super.dispose();
  }

  void _submitForm() {
    if (_formKey.currentState!.validate()) {
      final name = _nameController.text.trim();
      final desc = _descriptionController.text.trim();
      final normalPrice = double.parse(_priceController.text.replaceAll('.', ''));
      final upgradedPriceStr = _upgradedPriceController.text.trim().replaceAll('.', '');
      final double? upgradedPrice = upgradedPriceStr.isNotEmpty ? double.tryParse(upgradedPriceStr) : null;
      final discountStr = _discountController.text.trim().replaceAll('.', '');
      final discount = discountStr.isNotEmpty ? (double.tryParse(discountStr) ?? 0.0) : 0.0;

      final finalPrice = normalPrice - discount;
      final double? originalPrice = discount > 0 ? normalPrice : null;
      final stock = _isUnlimitedStock ? -1 : int.parse(_stockController.text);
      final imageUrl = _pickedImageUrl.isNotEmpty
          ? _pickedImageUrl
          : _imageUrlController.text.trim();
      final poNotes = _isOpenPo ? (_poNotesController.text.trim().isNotEmpty ? _poNotesController.text.trim() : null) : null;

      if (_isEditMode) {
        final updatedItem = widget.menuItem!.copyWith(
          name: name,
          description: desc,
          price: finalPrice,
          upgradedPrice: upgradedPrice,
          originalPrice: originalPrice,
          stock: stock,
          imageUrl: imageUrl,
          categoryId: _selectedCategoryId!,
          isActive: _isActive,
          isRecommended: _isRecommended,
          isOpenPo: _isOpenPo,
          poNotes: poNotes,
          variants: _selectedVariants,
        );
        context.read<AdminMenuCubit>().updateMenu(updatedItem);
      } else {
        final newItem = MenuItem(
          id: 'item_${DateTime.now().millisecondsSinceEpoch}',
          name: name,
          description: desc,
          price: finalPrice,
          upgradedPrice: upgradedPrice,
          originalPrice: originalPrice,
          stock: stock,
          imageUrl: imageUrl,
          categoryId: _selectedCategoryId!,
          isActive: _isActive,
          isRecommended: _isRecommended,
          isOpenPo: _isOpenPo,
          poNotes: poNotes,
          variants: _selectedVariants,
        );
        context.read<AdminMenuCubit>().addMenu(newItem);
      }

      context.go('/admin/menu');
    }
  }

  Widget _buildMinimalistSwitch({
    required bool value,
    required ValueChanged<bool> onChanged,
  }) {
    return GestureDetector(
      onTap: () => onChanged(!value),
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 200),
        width: 36,
        height: 20,
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(10),
          color: value ? AppColors.primary : Colors.grey[300],
        ),
        padding: const EdgeInsets.all(2),
        child: AnimatedAlign(
          duration: const Duration(milliseconds: 200),
          alignment: value ? Alignment.centerRight : Alignment.centerLeft,
          child: Container(
            width: 16,
            height: 16,
            decoration: const BoxDecoration(
              shape: BoxShape.circle,
              color: Colors.white,
            ),
          ),
        ),
      ),
    );
  }

  void _showAddCategoryDialog(BuildContext context) {
    final controller = TextEditingController();
    showDialog(
      context: context,
      builder: (dialogCtx) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        title: const Text('Add New Category'),
        content: TextField(
          controller: controller,
          decoration: const InputDecoration(
            hintText: 'Enter category name...',
            border: OutlineInputBorder(),
          ),
          autofocus: true,
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogCtx),
            child: const Text(
              'Cancel',
              style: TextStyle(color: AppColors.textSecondary),
            ),
          ),
          GradientButton(
            onPressed: () {
              final name = controller.text.trim();
              if (name.isNotEmpty) {
                context.read<AdminMenuCubit>().addCategory(name).then((_) {
                  final menuState = context.read<AdminMenuCubit>().state;
                  if (menuState is AdminMenuLoaded) {
                    final newCat = menuState.categories.firstWhere(
                      (c) => c.name.toLowerCase() == name.toLowerCase(),
                      orElse: () => menuState.categories.last,
                    );
                    setState(() {
                      _selectedCategoryId = newCat.id;
                    });
                  }
                });
                Navigator.pop(dialogCtx);
              }
            },
            borderRadius: 8,
            height: 38,
            child: const Text(
              'Add Category',
              style: TextStyle(
                color: Colors.white,
                fontWeight: FontWeight.bold,
                fontSize: 13,
              ),
            ),
          ),
        ],
      ),
    );
  }

  void _showImagePickerDialog(BuildContext context) {
    showModalBottomSheet(
      context: context,
      backgroundColor: Colors.transparent,
      builder: (sheetCtx) => Container(
        decoration: const BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
        ),
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              'Upload Dish Photo',
              style: TextStyle(
                fontSize: 16,
                fontWeight: FontWeight.bold,
                color: AppColors.textDark,
              ),
            ),
            const SizedBox(height: 20),
            Row(
              children: [
                Expanded(
                  child: InkWell(
                    onTap: () {
                      Navigator.pop(sheetCtx);
                      setState(() {
                        _pickedImageUrl =
                            'https://images.unsplash.com/photo-1504674900247-0877df9cc836?q=80&w=600';
                        _imageUrlController.clear();
                      });
                      showAppToast(context, 'Mock photo captured from Camera successfully!', type: AppToastType.success);
                    },
                    child: Container(
                      padding: const EdgeInsets.symmetric(vertical: 20),
                      decoration: BoxDecoration(
                        color: AppColors.primarySoft,
                        borderRadius: BorderRadius.circular(16),
                        border: Border.all(
                          color: AppColors.primary.withOpacity(0.2),
                        ),
                      ),
                      child: const Column(
                        children: [
                          Icon(
                            Icons.camera_alt,
                            size: 32,
                            color: AppColors.primary,
                          ),
                          SizedBox(height: 8),
                          Text(
                            'Camera',
                            style: TextStyle(
                              fontWeight: FontWeight.bold,
                              color: AppColors.primary,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
                const SizedBox(width: 16),
                Expanded(
                  child: InkWell(
                    onTap: () {
                      Navigator.pop(sheetCtx);
                      _showGalleryPhotosDialog(context);
                    },
                    child: Container(
                      padding: const EdgeInsets.symmetric(vertical: 20),
                      decoration: BoxDecoration(
                        color: Colors.grey[100],
                        borderRadius: BorderRadius.circular(16),
                        border: Border.all(color: Colors.grey[300]!),
                      ),
                      child: Column(
                        children: [
                          Icon(
                            Icons.photo_library,
                            size: 32,
                            color: Colors.grey[700],
                          ),
                          SizedBox(height: 8),
                          Text(
                            'Gallery',
                            style: TextStyle(
                              fontWeight: FontWeight.bold,
                              color: Colors.grey[700],
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  void _showGalleryPhotosDialog(BuildContext context) {
    final List<Map<String, String>> mockFoodGallery = [
      {
        'name': 'Fried Rice',
        'url':
            'https://images.unsplash.com/photo-1512058564366-18510be2db19?q=80&w=600',
      },
      {
        'name': 'Noodle Soup',
        'url':
            'https://images.unsplash.com/photo-1569718212165-3a8278d5f624?q=80&w=600',
      },
      {
        'name': 'Burger & Fries',
        'url':
            'https://images.unsplash.com/photo-1568901346375-23c9450c58cd?q=80&w=600',
      },
      {
        'name': 'Steak Salad',
        'url':
            'https://images.unsplash.com/photo-1546069901-ba9599a7e63c?q=80&w=600',
      },
      {
        'name': 'Fruit Dessert',
        'url':
            'https://images.unsplash.com/photo-1551024601-bec78aea704b?q=80&w=600',
      },
      {
        'name': 'Fruit Juice',
        'url':
            'https://images.unsplash.com/photo-1513558161293-cdaf765ed2fd?q=80&w=600',
      },
    ];

    showDialog(
      context: context,
      builder: (dialogCtx) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        title: const Text('Select Food Picture'),
        content: SizedBox(
          width: 400,
          height: 300,
          child: GridView.builder(
            gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
              crossAxisCount: 3,
              crossAxisSpacing: 10,
              mainAxisSpacing: 10,
            ),
            itemCount: mockFoodGallery.length,
            itemBuilder: (context, index) {
              final photo = mockFoodGallery[index];
              return InkWell(
                onTap: () {
                  setState(() {
                    _pickedImageUrl = photo['url']!;
                    _imageUrlController.clear();
                  });
                  Navigator.pop(dialogCtx);
                },
                child: ClipRRect(
                  borderRadius: BorderRadius.circular(12),
                  child: Stack(
                    fit: StackFit.expand,
                    children: [
                      Image.network(photo['url']!, fit: BoxFit.cover),
                      Positioned(
                        bottom: 0,
                        left: 0,
                        right: 0,
                        child: Container(
                          color: Colors.black.withOpacity(0.6),
                          padding: const EdgeInsets.symmetric(vertical: 4),
                          child: Text(
                            photo['name']!,
                            style: const TextStyle(
                              color: Colors.white,
                              fontSize: 10,
                              fontWeight: FontWeight.bold,
                            ),
                            textAlign: TextAlign.center,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              );
            },
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return BlocBuilder<AdminMenuCubit, AdminMenuState>(
      builder: (context, state) {
        if (state is AdminMenuLoading || state is AdminMenuInitial) {
          return const SizedBox(
            height: 300,
            child: Center(
            child: AppLoadingIndicator(
              width: 100,
              height: 100,
            ),
            ),
          );
        }

        List<MenuCategory> categoriesList = [];
        if (state is AdminMenuLoaded) {
          categoriesList = state.categories;
        }

        return SingleChildScrollView(
          padding: const EdgeInsets.all(24.0),
          child: Center(
            child: Container(
              constraints: const BoxConstraints(maxWidth: 600),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      IconButton(
                        icon: const Icon(
                          Icons.arrow_back,
                          color: AppColors.textDark,
                        ),
                        onPressed: () => context.go('/admin/menu'),
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: Text(
                          _isEditMode
                              ? 'Update Dish Details'
                              : 'Add New Menu Item',
                          style: const TextStyle(
                            fontSize: 18,
                            fontWeight: FontWeight.bold,
                            color: AppColors.textDark,
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 16),
                  Container(
                    width: double.infinity,
                    decoration: BoxDecoration(
                      color: Colors.white,
                      borderRadius: BorderRadius.circular(16),
                      boxShadow: [
                        BoxShadow(
                          color: Colors.black.withOpacity(0.02),
                          blurRadius: 16,
                          offset: const Offset(0, 4),
                        ),
                      ],
                    ),
                    padding: const EdgeInsets.all(32.0),
                    child: Form(
                      key: _formKey,
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [

                    // Food Banner Image Preview Card
                    GestureDetector(
                      onTap: () => _showImagePickerDialog(context),
                      child: ListenableBuilder(
                        listenable: _imageUrlController,
                        builder: (context, _) {
                          final showPicked = _pickedImageUrl.isNotEmpty;
                          final showUrl = _imageUrlController.text.isNotEmpty;
                          final hasImage = showPicked || showUrl;
                          final displayUrl = showPicked ? _pickedImageUrl : _imageUrlController.text;

                          return Container(
                            height: 180,
                            width: double.infinity,
                            decoration: BoxDecoration(
                              color: Colors.grey[50],
                              borderRadius: BorderRadius.circular(16),
                              border: Border.all(
                                color: Colors.grey[200]!,
                                width: 1.5,
                              ),
                              image: hasImage
                                  ? DecorationImage(
                                      image: NetworkImage(
                                        displayUrl,
                                      ),
                                      fit: BoxFit.cover,
                                    )
                                  : null,
                            ),
                            child: Stack(
                              children: [
                                if (hasImage)
                                  Positioned(
                                    bottom: 12,
                                    right: 12,
                                    child: Container(
                                      padding: const EdgeInsets.symmetric(
                                        horizontal: 12,
                                        vertical: 6,
                                      ),
                                      decoration: BoxDecoration(
                                        color: Colors.black.withValues(alpha: 0.6),
                                        borderRadius: BorderRadius.circular(20),
                                      ),
                                      child: const Row(
                                        mainAxisSize: MainAxisSize.min,
                                        children: [
                                          Icon(
                                            Icons.camera_alt_outlined,
                                            color: Colors.white,
                                            size: 14,
                                          ),
                                          SizedBox(width: 4),
                                          Text(
                                            'Change Image',
                                            style: TextStyle(
                                              color: Colors.white,
                                              fontSize: 11,
                                              fontWeight: FontWeight.bold,
                                            ),
                                          ),
                                        ],
                                      ),
                                    ),
                                  )
                                else
                                  Center(
                                    child: Column(
                                      mainAxisAlignment:
                                          MainAxisAlignment.center,
                                      children: [
                                        Icon(
                                          Icons.add_photo_alternate_outlined,
                                          size: 36,
                                          color: Colors.grey[400],
                                        ),
                                        const SizedBox(height: 8),
                                        Text(
                                          'Upload Menu Image',
                                          style: TextStyle(
                                            color: Colors.grey[600],
                                            fontSize: 13,
                                            fontWeight: FontWeight.bold,
                                          ),
                                        ),
                                        const SizedBox(height: 4),
                                        Text(
                                          'Tap to select from Gallery or Camera',
                                          style: TextStyle(
                                            color: Colors.grey[400],
                                            fontSize: 11,
                                          ),
                                        ),
                                      ],
                                    ),
                                  ),
                              ],
                            ),
                          );
                        },
                      ),
                    ),
                    const SizedBox(height: 20),

                    // Image URL Input field (positioned directly below the image preview card)
                    Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Text(
                          'Image URL',
                          style: TextStyle(
                            fontSize: 13,
                            fontWeight: FontWeight.bold,
                            color: AppColors.textDark,
                          ),
                        ),
                        const SizedBox(height: 8),
                        TextFormField(
                          controller: _imageUrlController,
                          onChanged: (val) {
                            if (val.isNotEmpty && _pickedImageUrl.isNotEmpty) {
                              setState(() {
                                _pickedImageUrl = '';
                              });
                            }
                          },
                          decoration: const InputDecoration(
                            hintText: 'Paste unsplash/web link...',
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 24),

                    // Menu Name
                    const Text(
                      'Menu Name *',
                      style: TextStyle(
                        fontSize: 13,
                        fontWeight: FontWeight.bold,
                        color: AppColors.textDark,
                      ),
                    ),
                    const SizedBox(height: 8),
                    TextFormField(
                      controller: _nameController,
                      validator: (val) {
                        if (val == null || val.trim().isEmpty) {
                          return 'Menu name is required';
                        }
                        return null;
                      },
                      decoration: const InputDecoration(
                        hintText: 'e.g. Special Fried Rice',
                      ),
                    ),
                    const SizedBox(height: 20),

                    // Description
                    const Text(
                      'Description',
                      style: TextStyle(
                        fontSize: 13,
                        fontWeight: FontWeight.bold,
                        color: AppColors.textDark,
                      ),
                    ),
                    const SizedBox(height: 8),
                    TextFormField(
                      controller: _descriptionController,
                      maxLines: 3,
                      decoration: const InputDecoration(
                        hintText:
                            'Describe ingredients, prep style, or sides...',
                      ),
                    ),
                    const SizedBox(height: 20),

                    // Category Selector (Full Width)
                    Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Text(
                          'Category *',
                          style: TextStyle(
                            fontSize: 13,
                            fontWeight: FontWeight.bold,
                            color: AppColors.textDark,
                          ),
                        ),
                        const SizedBox(height: 8),
                        Row(
                          children: [
                            Expanded(
                              child: DropdownButtonFormField<String>(
                                value: _selectedCategoryId,
                                validator: (val) {
                                  if (val == null || val.isEmpty) {
                                    return 'Required';
                                  }
                                  return null;
                                },
                                items: categoriesList.map((c) {
                                  return DropdownMenuItem(
                                    value: c.id,
                                    child: Text(c.name),
                                  );
                                }).toList(),
                                onChanged: (val) {
                                  setState(() {
                                    _selectedCategoryId = val;
                                  });
                                },
                                decoration: const InputDecoration(
                                  contentPadding: EdgeInsets.symmetric(
                                    horizontal: 16,
                                    vertical: 12,
                                  ),
                                ),
                              ),
                            ),
                            const SizedBox(width: 8),
                            IconButton(
                              icon: const Icon(
                                Icons.add_circle_outline,
                                color: AppColors.primary,
                              ),
                              onPressed: () =>
                                  _showAddCategoryDialog(context),
                              tooltip: 'Add Category',
                              padding: EdgeInsets.zero,
                              constraints: const BoxConstraints(),
                            ),
                          ],
                        ),
                      ],
                    ),
                    const SizedBox(height: 20),

                    // Price Section: Original Price & Upgraded Price
                    Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        // Original Price Input
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              const Text(
                                'Original Price (IDR) *',
                                style: TextStyle(
                                  fontSize: 13,
                                  fontWeight: FontWeight.bold,
                                  color: AppColors.textDark,
                                ),
                              ),
                              const SizedBox(height: 8),
                              ValueListenableBuilder<TextEditingValue>(
                                valueListenable: _priceController,
                                builder: (context, value, child) {
                                  return TextFormField(
                                    controller: _priceController,
                                    keyboardType: TextInputType.number,
                                    inputFormatters: [ThousandsSeparatorFormatter()],
                                    validator: (val) {
                                      if (val == null || val.isEmpty) {
                                        return 'Required';
                                      }
                                      final parsed = double.tryParse(val.replaceAll('.', ''));
                                      if (parsed == null || parsed <= 0) {
                                        return 'Must be greater than 0';
                                      }
                                      return null;
                                    },
                                    decoration: InputDecoration(
                                      hintText: 'e.g. 8.000',
                                      prefixText: value.text.isNotEmpty ? 'Rp ' : null,
                                    ),
                                  );
                                },
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(width: 16),
                        // Upgraded Price Input (Optional)
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              const Text(
                                'Upgraded Price (IDR)',
                                style: TextStyle(
                                  fontSize: 13,
                                  fontWeight: FontWeight.bold,
                                  color: AppColors.textDark,
                                ),
                              ),
                              const SizedBox(height: 8),
                              ValueListenableBuilder<TextEditingValue>(
                                valueListenable: _upgradedPriceController,
                                builder: (context, value, child) {
                                  return TextFormField(
                                    controller: _upgradedPriceController,
                                    keyboardType: TextInputType.number,
                                    inputFormatters: [ThousandsSeparatorFormatter()],
                                    validator: (val) {
                                      if (val == null || val.trim().isEmpty) return null;
                                      final parsed = double.tryParse(val.trim().replaceAll('.', ''));
                                      if (parsed == null || parsed <= 0) {
                                        return 'Must be > 0';
                                      }
                                      return null;
                                    },
                                    decoration: InputDecoration(
                                      hintText: 'Optional (e.g. 10.000)',
                                      helperText: 'Default: Original Price',
                                      helperStyle: const TextStyle(fontSize: 11, color: AppColors.textLight),
                                      prefixText: value.text.isNotEmpty ? 'Rp ' : null,
                                    ),
                                  );
                                },
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 16),

                    // Discount Cut Row (Optional)
                    Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Text(
                          'Discount Cut (Optional)',
                          style: TextStyle(
                            fontSize: 13,
                            fontWeight: FontWeight.bold,
                            color: AppColors.textDark,
                          ),
                        ),
                        const SizedBox(height: 8),
                        ValueListenableBuilder<TextEditingValue>(
                          valueListenable: _discountController,
                          builder: (context, value, child) {
                            return TextFormField(
                              controller: _discountController,
                              keyboardType: TextInputType.number,
                              inputFormatters: [ThousandsSeparatorFormatter()],
                              validator: (val) {
                                if (val == null || val.trim().isEmpty) return null;
                                final parsed = double.tryParse(val.trim().replaceAll('.', ''));
                                if (parsed == null || parsed < 0) {
                                  return 'Cannot be negative';
                                }
                                final normalPriceStr = _priceController.text.trim().replaceAll('.', '');
                                final normalPrice = double.tryParse(normalPriceStr);
                                if (normalPrice != null && parsed >= normalPrice) {
                                  return 'Must be < Original Price';
                                }
                                return null;
                              },
                              decoration: InputDecoration(
                                hintText: 'e.g. 2.000',
                                prefixText: value.text.isNotEmpty ? 'Rp ' : null,
                              ),
                            );
                          },
                        ),
                      ],
                    ),
                    const SizedBox(height: 20),

                    // Stock Input & Unlimited Stock Section
                    Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Text(
                          'Stock Availability *',
                          style: TextStyle(
                            fontSize: 13,
                            fontWeight: FontWeight.bold,
                            color: AppColors.textDark,
                          ),
                        ),
                        const SizedBox(height: 8),
                        // Unlimited Stock option
                        InkWell(
                          onTap: () {
                            setState(() {
                              _isUnlimitedStock = true;
                              _stockController.text = '';
                            });
                          },
                          child: Padding(
                            padding: const EdgeInsets.symmetric(vertical: 4.0),
                            child: Row(
                              children: [
                                Radio<bool>(
                                  value: true,
                                  groupValue: _isUnlimitedStock,
                                  activeColor: AppColors.primary,
                                  onChanged: (val) {
                                    if (val != null) {
                                      setState(() {
                                        _isUnlimitedStock = val;
                                        _stockController.text = '';
                                      });
                                    }
                                  },
                                ),
                                const SizedBox(width: 8),
                                const Text(
                                  'Unlimited Stock',
                                  style: TextStyle(
                                    fontSize: 13,
                                    color: AppColors.textDark,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
                        // Limited Stock option
                        InkWell(
                          onTap: () {
                            setState(() {
                              _isUnlimitedStock = false;
                              _stockController.text = '50';
                            });
                          },
                          child: Padding(
                            padding: const EdgeInsets.symmetric(vertical: 4.0),
                            child: Row(
                              children: [
                                Radio<bool>(
                                  value: false,
                                  groupValue: _isUnlimitedStock,
                                  activeColor: AppColors.primary,
                                  onChanged: (val) {
                                    if (val != null) {
                                      setState(() {
                                        _isUnlimitedStock = val;
                                        _stockController.text = '50';
                                      });
                                    }
                                  },
                                ),
                                const SizedBox(width: 8),
                                const Text(
                                  'Limited Stock',
                                  style: TextStyle(
                                    fontSize: 13,
                                    color: AppColors.textDark,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
                        if (!_isUnlimitedStock) ...[
                          const SizedBox(height: 12),
                          const Text(
                            'Initial Stock *',
                            style: TextStyle(
                              fontSize: 13,
                              fontWeight: FontWeight.bold,
                              color: AppColors.textDark,
                            ),
                          ),
                          const SizedBox(height: 8),
                          TextFormField(
                            controller: _stockController,
                            keyboardType: TextInputType.number,
                            validator: (val) {
                              if (_isUnlimitedStock) return null;
                              if (val == null || val.isEmpty) {
                                return 'Required';
                              }
                              final parsed = int.tryParse(val);
                              if (parsed == null || parsed < 0) {
                                return 'Cannot be negative';
                              }
                              return null;
                            },
                            decoration: const InputDecoration(
                              hintText: 'e.g. 50',
                            ),
                          ),
                        ],
                      ],
                    ),
                    const SizedBox(height: 24),

                    // Toggles Block (Minimalist Style)
                    Container(
                      padding: const EdgeInsets.all(16),
                      decoration: BoxDecoration(
                        color: Colors.white,
                        borderRadius: BorderRadius.circular(16),
                        border: Border.all(color: Colors.grey[200]!),
                      ),
                      child: Column(
                        children: [
                          // Menu Visibility / Active Status
                          Row(
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            children: [
                              const Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    'Tampilkan Menu (Visibility)',
                                    style: TextStyle(
                                      fontSize: 13,
                                      fontWeight: FontWeight.bold,
                                      color: AppColors.textDark,
                                    ),
                                  ),
                                  Text(
                                    'Matikan untuk hide/sembunyikan dari pelanggan',
                                    style: TextStyle(
                                      fontSize: 11,
                                      color: AppColors.textSecondary,
                                    ),
                                  ),
                                ],
                              ),
                              _buildMinimalistSwitch(
                                value: _isActive,
                                onChanged: (val) {
                                  setState(() {
                                    _isActive = val;
                                  });
                                },
                              ),
                            ],
                          ),
                          const SizedBox(height: 16),
                          // Recommended Status
                          Row(
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            children: [
                              const Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    'Recommend Item',
                                    style: TextStyle(
                                      fontSize: 13,
                                      fontWeight: FontWeight.bold,
                                      color: AppColors.textDark,
                                    ),
                                  ),
                                  Text(
                                    'Feature on homepage carousel',
                                    style: TextStyle(
                                      fontSize: 11,
                                      color: AppColors.textSecondary,
                                    ),
                                  ),
                                ],
                              ),
                              _buildMinimalistSwitch(
                                value: _isRecommended,
                                onChanged: (val) {
                                  setState(() {
                                    _isRecommended = val;
                                  });
                                },
                              ),
                            ],
                          ),
                          const Divider(height: 32, color: AppColors.border),
                          // Open PO (Pre-Order) Toggle
                          Row(
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            children: [
                              Row(
                                children: [
                                  Container(
                                    padding: const EdgeInsets.all(6),
                                    decoration: BoxDecoration(
                                      color: const Color(0xFF8B5CF6).withOpacity(0.12),
                                      borderRadius: BorderRadius.circular(8),
                                    ),
                                    child: const Icon(
                                      Icons.schedule_send,
                                      size: 16,
                                      color: Color(0xFF8B5CF6),
                                    ),
                                  ),
                                  const SizedBox(width: 10),
                                  const Column(
                                    crossAxisAlignment: CrossAxisAlignment.start,
                                    children: [
                                      Text(
                                        'Open PO (Pre-Order)',
                                        style: TextStyle(
                                          fontSize: 13,
                                          fontWeight: FontWeight.bold,
                                          color: AppColors.textDark,
                                        ),
                                      ),
                                      Text(
                                        'Tandai menu ini untuk sistem Pre-Order',
                                        style: TextStyle(
                                          fontSize: 11,
                                          color: AppColors.textSecondary,
                                        ),
                                      ),
                                    ],
                                  ),
                                ],
                              ),
                              _buildMinimalistSwitch(
                                value: _isOpenPo,
                                onChanged: (val) {
                                  setState(() {
                                    _isOpenPo = val;
                                  });
                                },
                              ),
                            ],
                          ),
                          if (_isOpenPo) ...[
                            const SizedBox(height: 14),
                            Container(
                              padding: const EdgeInsets.all(12),
                              decoration: BoxDecoration(
                                color: const Color(0xFF8B5CF6).withOpacity(0.04),
                                borderRadius: BorderRadius.circular(10),
                                border: Border.all(
                                  color: const Color(0xFF8B5CF6).withOpacity(0.2),
                                ),
                              ),
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  const Text(
                                    'Catatan / Jadwal Pengiriman PO (Opsional)',
                                    style: TextStyle(
                                      fontSize: 12,
                                      fontWeight: FontWeight.bold,
                                      color: Color(0xFF6D28D9),
                                    ),
                                  ),
                                  const SizedBox(height: 6),
                                  TextFormField(
                                    controller: _poNotesController,
                                    decoration: InputDecoration(
                                      hintText: 'e.g. Ready Jumat, 28 Sep atau Kirim H+2',
                                      hintStyle: const TextStyle(fontSize: 12, color: AppColors.textLight),
                                      filled: true,
                                      fillColor: Colors.white,
                                      contentPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
                                      border: OutlineInputBorder(
                                        borderRadius: BorderRadius.circular(8),
                                        borderSide: BorderSide(color: Colors.grey[300]!),
                                      ),
                                      enabledBorder: OutlineInputBorder(
                                        borderRadius: BorderRadius.circular(8),
                                        borderSide: BorderSide(color: Colors.grey[300]!),
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ],
                        ],
                      ),
                    ),
                    const SizedBox(height: 24),

                    // Dish Variants Section
                    const Text(
                      'Dish Variants',
                      style: TextStyle(
                        fontSize: 14,
                        fontWeight: FontWeight.bold,
                        color: AppColors.textDark,
                      ),
                    ),
                    const SizedBox(height: 6),
                    const Text(
                      'Select variants that apply to this dish. Manage variants globally in the Variant tab.',
                      style: TextStyle(
                        fontSize: 12,
                        color: AppColors.textSecondary,
                      ),
                    ),
                    const SizedBox(height: 12),
                    if (state is AdminMenuLoaded && state.variants.isEmpty)
                      Container(
                        padding: const EdgeInsets.all(16),
                        width: double.infinity,
                        decoration: BoxDecoration(
                          color: Colors.grey[50],
                          borderRadius: BorderRadius.circular(12),
                          border: Border.all(color: Colors.grey[200]!),
                        ),
                        child: const Center(
                          child: Text(
                            'No global variants created yet. Go to Variant tab to create one.',
                            style: TextStyle(
                              fontSize: 12,
                              color: AppColors.textSecondary,
                              fontStyle: FontStyle.italic,
                            ),
                          ),
                        ),
                      )
                    else if (state is AdminMenuLoaded) ...[
                      Container(
                        decoration: BoxDecoration(
                          color: Colors.white,
                          borderRadius: BorderRadius.circular(10),
                          border: Border.all(color: AppColors.border, width: 1),
                        ),
                        padding: const EdgeInsets.symmetric(horizontal: 12),
                        margin: const EdgeInsets.only(bottom: 12),
                        child: Row(
                          children: [
                            const Icon(Icons.search, size: 16, color: AppColors.textSecondary),
                            const SizedBox(width: 8),
                            Expanded(
                              child: TextField(
                                onChanged: (val) {
                                  setState(() {
                                    _variantSearchQuery = val.trim().toLowerCase();
                                  });
                                },
                                decoration: const InputDecoration(
                                  filled: false,
                                  hintText: 'Search variants...',
                                  hintStyle: TextStyle(
                                    fontSize: 12,
                                    color: AppColors.textSecondary,
                                  ),
                                  border: InputBorder.none,
                                  enabledBorder: InputBorder.none,
                                  focusedBorder: InputBorder.none,
                                  isDense: true,
                                  contentPadding: EdgeInsets.symmetric(vertical: 10),
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                      Builder(
                        builder: (context) {
                          final filteredVariants = state.variants.where((v) {
                            return v.name.toLowerCase().contains(_variantSearchQuery);
                          }).toList();

                          if (filteredVariants.isEmpty) {
                            return Container(
                              padding: const EdgeInsets.all(16),
                              width: double.infinity,
                              decoration: BoxDecoration(
                                color: Colors.grey[50],
                                borderRadius: BorderRadius.circular(12),
                                border: Border.all(color: Colors.grey[200]!),
                              ),
                              child: const Center(
                                child: Text(
                                  'No matching variants found.',
                                  style: TextStyle(
                                    fontSize: 12,
                                    color: AppColors.textSecondary,
                                    fontStyle: FontStyle.italic,
                                  ),
                                ),
                              ),
                            );
                          }

                          return ListView.builder(
                            shrinkWrap: true,
                            physics: const NeverScrollableScrollPhysics(),
                            itemCount: filteredVariants.length,
                            itemBuilder: (context, index) {
                              final variant = filteredVariants[index];
                              final isSelected = _selectedVariants.any((v) => v.id == variant.id);

                              return Container(
                                margin: const EdgeInsets.only(bottom: 12),
                                decoration: BoxDecoration(
                                  color: isSelected ? const Color(0xFFFF5E62).withValues(alpha: 0.02) : Colors.white,
                                  borderRadius: BorderRadius.circular(12),
                                  border: Border.all(
                                    color: isSelected ? const Color(0xFFFF5E62) : Colors.grey[200]!,
                                    width: isSelected ? 1.5 : 1,
                                  ),
                                ),
                                child: CheckboxListTile(
                                  activeColor: const Color(0xFFFF5E62),
                                  contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
                                  title: Text(
                                    variant.name,
                                    style: const TextStyle(
                                      fontSize: 14,
                                      fontWeight: FontWeight.bold,
                                      color: AppColors.textDark,
                                    ),
                                  ),
                                  subtitle: Text(
                                    '${variant.isRequired ? "Required" : "Optional"} • Options: ${variant.options.map((o) => '${o.name} (+Rp ${o.additionalPrice.toInt()})').join(', ')}',
                                    style: const TextStyle(
                                      fontSize: 11,
                                      color: AppColors.textSecondary,
                                    ),
                                  ),
                                  value: isSelected,
                                  onChanged: (checked) {
                                    setState(() {
                                      if (checked == true) {
                                        _selectedVariants.add(variant);
                                      } else {
                                        _selectedVariants.removeWhere((v) => v.id == variant.id);
                                      }
                                    });
                                  },
                                ),
                              );
                            },
                          );
                        }
                      ),
                    ],
                    const SizedBox(height: 32),

                    // Submit & Cancel Action Buttons
                    Row(
                      children: [
                        Expanded(
                          child: SizedBox(
                            height: 48,
                            child: OutlinedButton(
                              onPressed: () => context.go('/admin/menu'),
                              style: OutlinedButton.styleFrom(
                                padding: EdgeInsets.zero,
                              ),
                              child: const Text('Cancel'),
                            ),
                          ),
                        ),
                        const SizedBox(width: 16),
                        Expanded(
                          child: GradientButton(
                            onPressed: _submitForm,
                            borderRadius: 12,
                            child: Text(
                              _isEditMode
                                  ? 'Save'
                                  : 'Publish Menu',
                              style: const TextStyle(
                                color: Colors.white,
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                          ),
                        ),
                      ],
                    ),
                  ],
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
}
