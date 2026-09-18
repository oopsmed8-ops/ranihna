import 'package:flutter/material.dart';
import '../core/tracking_manager.dart';
import '../models/cart_item_model.dart';
import '../services/cart_service.dart';
import '../theme/app_colors.dart';
import '../theme/app_text_styles.dart';
import '../widgets/cart/cart_bottom_bar.dart';
import '../widgets/cart/cart_item_card.dart';
import '../widgets/common/app_empty.dart';
import '../widgets/common/app_error.dart';
import '../widgets/common/app_loader.dart';
import 'checkout_screen.dart';

class CartScreen extends StatefulWidget {
  const CartScreen({super.key});

  @override
  State<CartScreen> createState() => _CartScreenState();
}

class _CartScreenState extends State<CartScreen> {
  List<CartItemModel> _items = [];
  double _total = 0;
  bool _loading = true;
  bool _checkingOut = false;
  String? _error;

  final Set<int> _updatingIds = {};

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    setState(() {
      _loading = true;
      _error = null;
    });

    final res = await CartService.fetchCart();

    if (!mounted) return;

    if (res['success'] != true) {
      setState(() {
        _loading = false;
        _error = 'تعذّر تحميل السلة';
      });
      return;
    }

    setState(() {
      _items = (res['cart'] as List).cast<CartItemModel>();
      _total = (res['total'] as num).toDouble();
      _loading = false;
    });

    TrackingManager.trackScreen('CartScreen');
  }

  Future<void> _updateQuantity(CartItemModel item, int newQty) async {
    if (_updatingIds.contains(item.id)) return;
    if (newQty < 1 || newQty > item.stock) return;

    setState(() => _updatingIds.add(item.id));

    final res = await CartService.updateQuantity(
      cartId: item.id,
      quantity: newQty,
    );

    if (!mounted) return;
    setState(() => _updatingIds.remove(item.id));

    if (res['success'] == true) {
      _load();
    } else {
      _snack(res['message']?.toString() ?? 'فشل التحديث');
    }
  }

  Future<void> _removeItem(CartItemModel item) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (_) => AlertDialog(
        shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(20)),
        title: const Text('إزالة من السلة'),
        content: Text('إزالة "${item.name}" من السلة؟'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('إلغاء'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(context, true),
            style: TextButton.styleFrom(foregroundColor: AppColors.error),
            child: const Text('إزالة'),
          ),
        ],
      ),
    );

    if (confirmed != true) return;

    TrackingManager.trackClick(
        'cart_remove_${item.id}', item.name, 'CartScreen');

    final res = await CartService.removeItem(item.id);
    if (!mounted) return;

    if (res['success'] == true) {
      _snack('✅ أُزيل من السلة');
      _load();
    } else {
      _snack(res['message']?.toString() ?? 'فشل الحذف');
    }
  }

  Future<void> _clearCart() async {
    if (_items.isEmpty) return;

    final confirmed = await showDialog<bool>(
      context: context,
      builder: (_) => AlertDialog(
        shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(20)),
        title: const Text('تفريغ السلة'),
        content: const Text('هل أنت متأكد من حذف كل المنتجات؟'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('إلغاء'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(context, true),
            style: TextButton.styleFrom(foregroundColor: AppColors.error),
            child: const Text('تفريغ'),
          ),
        ],
      ),
    );

    if (confirmed != true) return;

    final res = await CartService.clearCart();
    if (!mounted) return;

    if (res['success'] == true) {
      _snack('✅ تم تفريغ السلة');
      _load();
    } else {
      _snack(res['message']?.toString() ?? 'فشل');
    }
  }

  Future<void> _checkout() async {
    if (_items.isEmpty) return;
    if (_checkingOut) return;

    TrackingManager.trackClick(
        'cart_checkout', 'إتمام الطلب', 'CartScreen');

    setState(() => _checkingOut = true);

    final result = await Navigator.push<bool>(
      context,
      MaterialPageRoute(
        builder: (_) => CheckoutScreen(
          items: _items,
          total: _total,
        ),
      ),
    );

    if (!mounted) return;
    setState(() => _checkingOut = false);

    if (result == true) {
      // ✅ نجح الطلب — نرجع للصفحة السابقة مع إشارة النجاح
      Navigator.pop(context, true);
    } else {
      // ❌ فشل أو تم الإلغاء — نحدّث السلة
      _load();
    }
  }

  void _snack(String msg) {
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(msg),
        duration: const Duration(seconds: 2),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.bg,
      appBar: AppBar(
        title: const Text('🛒 سلتي'),
        backgroundColor: AppColors.primary,
        foregroundColor: Colors.white,
        actions: [
          if (_items.isNotEmpty)
            IconButton(
              tooltip: 'تفريغ',
              icon: const Icon(Icons.delete_sweep_rounded),
              onPressed: _clearCart,
            ),
        ],
      ),
      body: SafeArea(
        child: _loading
            ? const AppLoader()
            : _error != null
                ? AppError(message: _error!, onRetry: _load)
                : _items.isEmpty
                    ? _buildEmpty()
                    : _buildContent(),
      ),
      bottomNavigationBar: _items.isEmpty
          ? null
          : CartBottomBar(
              itemCount: _items.length,
              total: _total,
              loading: _checkingOut,
              onCheckout: _checkout,
            ),
    );
  }

  Widget _buildEmpty() {
    return RefreshIndicator(
      onRefresh: _load,
      child: ListView(
        children: const [
          SizedBox(height: 120),
          AppEmpty(
            message: '🛒 سلتك فارغة\nأضف منتجات لتبدأ',
            icon: Icons.shopping_cart_outlined,
          ),
        ],
      ),
    );
  }

  Widget _buildContent() {
    return RefreshIndicator(
      color: AppColors.primary,
      onRefresh: _load,
      child: ListView.builder(
        padding: const EdgeInsets.all(12),
        itemCount: _items.length,
        itemBuilder: (_, i) {
          final item = _items[i];
          return CartItemCard(
            item: item,
            updating: _updatingIds.contains(item.id),
            onIncrement: () => _updateQuantity(item, item.quantity + 1),
            onDecrement: () => _updateQuantity(item, item.quantity - 1),
            onDelete: () => _removeItem(item),
          );
        },
      ),
    );
  }
}