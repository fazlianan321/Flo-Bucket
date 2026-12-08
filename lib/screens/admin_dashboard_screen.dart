import 'dart:typed_data';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';

import '../models/flower_product.dart';
import '../services/product_service.dart';
import '../theme/app_theme.dart';
import '../utils/currency_formatter.dart';

class AdminDashboardScreen extends StatefulWidget {
  final VoidCallback onLogout;

  const AdminDashboardScreen({super.key, required this.onLogout});

  @override
  State<AdminDashboardScreen> createState() => _AdminDashboardScreenState();
}

class _AdminDashboardScreenState extends State<AdminDashboardScreen> {
  int _selectedIndex = 0;
  bool _seeding = false;

  static const _sections = [
    _AdminSection('Overview', Icons.space_dashboard_rounded),
    _AdminSection('Produk', Icons.local_florist_rounded),
    _AdminSection('Pesanan', Icons.shopping_bag_rounded),
    _AdminSection('Pelanggan', Icons.people_alt_rounded),
    _AdminSection('Kategori', Icons.category_rounded),
    _AdminSection('Laporan', Icons.insert_chart_rounded),
  ];

  @override
void initState() {
  super.initState();
}

  

  Future<void> _confirmLogout() async {
    final result = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        backgroundColor: AppColors.background,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(22),
        ),
        title: const Text(
          'Keluar dari Admin?',
          style: TextStyle(
            color: AppColors.text,
            fontWeight: FontWeight.w800,
          ),
        ),
        content: const Text(
          'Kamu akan keluar dari ruang pengelolaan Flo Bucket.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Batal'),
          ),
          FilledButton(
            style: FilledButton.styleFrom(
              backgroundColor: AppColors.pinkDark,
            ),
            onPressed: () => Navigator.pop(context, true),
            child: const Text('Keluar'),
          ),
        ],
      ),
    );

    if (result == true) widget.onLogout();
  }

  @override
  Widget build(BuildContext context) {
    final wide = MediaQuery.sizeOf(context).width >= 900;

    return Scaffold(
  backgroundColor: AppColors.background,
  appBar: AppBar(
    automaticallyImplyLeading: false,
    backgroundColor: Colors.white,
    surfaceTintColor: Colors.transparent,
    elevation: 0,
    title: Row(
          children: [
            Container(
              width: 38,
              height: 38,
              decoration: BoxDecoration(
                color: AppColors.pinkLight,
                borderRadius: BorderRadius.circular(13),
              ),
              child: const Icon(
                Icons.local_florist_rounded,
                color: AppColors.pinkDark,
              ),
            ),
            const SizedBox(width: 11),
            const Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Flo Bucket',
                  style: TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.w900,
                    color: AppColors.text,
                  ),
                ),
                Text(
                  'ADMIN WORKSPACE',
                  style: TextStyle(
                    fontSize: 8,
                    letterSpacing: 1.8,
                    color: AppColors.muted,
                    fontWeight: FontWeight.w800,
                  ),
                ),
              ],
            ),
          ],
        ),
        actions: [
          if (!wide)
            PopupMenuButton<int>(
              icon: const Icon(Icons.menu_rounded),
              onSelected: (value) {
                setState(() => _selectedIndex = value);
              },
              itemBuilder: (_) => [
                for (var i = 0; i < _sections.length; i++)
                  PopupMenuItem(
                    value: i,
                    child: Row(
                      children: [
                        Icon(
                          _sections[i].icon,
                          size: 19,
                          color: AppColors.pinkDark,
                        ),
                        const SizedBox(width: 10),
                        Text(_sections[i].title),
                      ],
                    ),
                  ),
              ],
            ),
          IconButton(
            tooltip: 'Keluar',
            onPressed: _confirmLogout,
            icon: const Icon(
              Icons.logout_rounded,
              color: AppColors.pinkDark,
            ),
          ),
          const SizedBox(width: 8),
        ],
      ),
      body: Row(
        children: [
          if (wide) _buildSidebar(),
          Expanded(
            child: AnimatedSwitcher(
              duration: const Duration(milliseconds: 280),
              switchInCurve: Curves.easeOutCubic,
              child: KeyedSubtree(
                key: ValueKey(_selectedIndex),
                child: _buildSelectedPage(),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildSidebar() {
    return Container(
      width: 238,
      color: Colors.white,
      padding: const EdgeInsets.fromLTRB(16, 24, 16, 18),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Padding(
            padding: EdgeInsets.fromLTRB(12, 0, 12, 18),
            child: Text(
              'MENU UTAMA',
              style: TextStyle(
                fontSize: 9,
                letterSpacing: 1.8,
                fontWeight: FontWeight.w900,
                color: AppColors.textLight,
              ),
            ),
          ),
          for (var i = 0; i < _sections.length; i++)
            Padding(
              padding: const EdgeInsets.only(bottom: 6),
              child: _SidebarItem(
                title: _sections[i].title,
                icon: _sections[i].icon,
                selected: _selectedIndex == i,
                onTap: () {
                  setState(() => _selectedIndex = i);
                },
              ),
            ),
          const Spacer(),
          Container(
            padding: const EdgeInsets.all(15),
            decoration: BoxDecoration(
              color: AppColors.background,
              borderRadius: BorderRadius.circular(18),
            ),
            child: const Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Icon(
                  Icons.spa_rounded,
                  color: AppColors.roseGold,
                  size: 23,
                ),
                SizedBox(height: 9),
                Text(
                  'Grow beautifully.',
                  style: TextStyle(
                    color: AppColors.text,
                    fontWeight: FontWeight.w800,
                    fontSize: 12,
                  ),
                ),
                SizedBox(height: 4),
                Text(
                  'Kelola toko dengan sentuhan personal.',
                  style: TextStyle(
                    color: AppColors.muted,
                    fontSize: 10,
                    height: 1.5,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildSelectedPage() {
    switch (_selectedIndex) {
      case 1:
        return const _ProductsPage();
      case 2:
        return const _OrdersPage();
      case 3:
        return const _CustomersPage();
      case 4:
        return const _CategoriesPage();
      case 5:
        return const _ReportsPage();
      default:
        return const _OverviewPage();
    }
  }
}

class _AdminSection {
  final String title;
  final IconData icon;

  const _AdminSection(this.title, this.icon);
}

class _SidebarItem extends StatelessWidget {
  final String title;
  final IconData icon;
  final bool selected;
  final VoidCallback onTap;

  const _SidebarItem({
    required this.title,
    required this.icon,
    required this.selected,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return Material(
      color: selected ? AppColors.pinkLight : Colors.transparent,
      borderRadius: BorderRadius.circular(13),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(13),
        child: Padding(
          padding: const EdgeInsets.symmetric(
            horizontal: 13,
            vertical: 13,
          ),
          child: Row(
            children: [
              Icon(
                icon,
                size: 19,
                color: selected ? AppColors.pinkDark : AppColors.muted,
              ),
              const SizedBox(width: 12),
              Text(
                title,
                style: TextStyle(
                  fontSize: 12,
                  fontWeight:
                      selected ? FontWeight.w800 : FontWeight.w600,
                  color: selected ? AppColors.pinkDark : AppColors.muted,
                ),
              ),
              const Spacer(),
              if (selected)
                Container(
                  width: 5,
                  height: 5,
                  decoration: const BoxDecoration(
                    color: AppColors.pinkDark,
                    shape: BoxShape.circle,
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }
}

class _AdminPage extends StatelessWidget {
  final String eyebrow;
  final String title;
  final String subtitle;
  final Widget child;
  final Widget? action;

  const _AdminPage({
    required this.eyebrow,
    required this.title,
    required this.subtitle,
    required this.child,
    this.action,
  });

  @override
  Widget build(BuildContext context) {
    final width = MediaQuery.sizeOf(context).width;
    final horizontal = width >= 1200
        ? 38.0
        : width >= 650
            ? 26.0
            : 17.0;

    return SingleChildScrollView(
      physics: const BouncingScrollPhysics(),
      padding: EdgeInsets.fromLTRB(horizontal, 28, horizontal, 36),
      child: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 1320),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                eyebrow.toUpperCase(),
                style: const TextStyle(
                  color: AppColors.roseGold,
                  fontSize: 9,
                  letterSpacing: 2,
                  fontWeight: FontWeight.w900,
                ),
              ),
              const SizedBox(height: 8),
              Row(
                crossAxisAlignment: CrossAxisAlignment.center,
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          title,
                          style: const TextStyle(
                            color: AppColors.text,
                            fontSize: 27,
                            fontWeight: FontWeight.w900,
                            letterSpacing: -0.8,
                          ),
                        ),
                        const SizedBox(height: 6),
                        Text(
                          subtitle,
                          style: const TextStyle(
                            color: AppColors.muted,
                            fontSize: 11,
                            height: 1.5,
                          ),
                        ),
                      ],
                    ),
                  ),
                  if (action != null) ...[
                    const SizedBox(width: 12),
                    action!,
                  ],
                ],
              ),
              const SizedBox(height: 25),
              child,
            ],
          ),
        ),
      ),
    );
  }
}

class _OverviewPage extends StatelessWidget {
  const _OverviewPage();

  @override
  Widget build(BuildContext context) {
    return _AdminPage(
      eyebrow: 'Flo Bucket / Overview',
      title: 'Dashboard Admin',
      subtitle: 'Pantau performa toko dan kelola aktivitas harianmu.',
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            width: double.infinity,
            padding: const EdgeInsets.all(25),
            decoration: BoxDecoration(
              gradient: const LinearGradient(
                colors: [
                  Color(0xFFAD496F),
                  Color(0xFFD96C91),
                  Color(0xFFE9A6BB),
                ],
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
              ),
              borderRadius: BorderRadius.circular(24),
              boxShadow: [
                BoxShadow(
                  color: AppColors.pinkDark.withValues(alpha: .15),
                  blurRadius: 25,
                  offset: const Offset(0, 10),
                ),
              ],
            ),
            child: Stack(
              children: [
                const Positioned(
                  right: 0,
                  top: -16,
                  child: Icon(
                    Icons.local_florist_rounded,
                    size: 125,
                    color: Color(0x25FFFFFF),
                  ),
                ),
                Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 11,
                        vertical: 7,
                      ),
                      decoration: BoxDecoration(
                        color: Colors.white.withValues(alpha: .18),
                        borderRadius: BorderRadius.circular(30),
                      ),
                      child: const Text(
                        'YOUR STORE, YOUR STORY',
                        style: TextStyle(
                          color: Colors.white,
                          fontSize: 8,
                          letterSpacing: 1.4,
                          fontWeight: FontWeight.w900,
                        ),
                      ),
                    ),
                    const SizedBox(height: 16),
                    const Text(
                      'Welcome back, Admin!',
                      style: TextStyle(
                        color: Colors.white,
                        fontSize: 25,
                        fontWeight: FontWeight.w900,
                        letterSpacing: -.6,
                      ),
                    ),
                    const SizedBox(height: 7),
                    const Text(
                      'Setiap rangkaian bunga punya cerita. Kelola semuanya dari satu tempat.',
                      style: TextStyle(
                        color: Colors.white,
                        fontSize: 11,
                        height: 1.6,
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
          const SizedBox(height: 25),
          LayoutBuilder(
            builder: (context, constraints) {
              final columns = constraints.maxWidth >= 850
                  ? 4
                  : constraints.maxWidth >= 480
                      ? 2
                      : 1;

              return GridView.count(
                crossAxisCount: columns,
                shrinkWrap: true,
                physics: const NeverScrollableScrollPhysics(),
                crossAxisSpacing: 13,
                mainAxisSpacing: 13,
                childAspectRatio: columns == 1 ? 3.2 : 1.55,
                children: [
                  _MetricCard(
                    title: 'Total Produk',
                    icon: Icons.local_florist_outlined,
                    color: AppColors.pinkDark,
                    stream: FirebaseFirestore.instance
                        .collection('products')
                        .snapshots(),
                    value: (s) => '${s.docs.length}',
                    foot: 'Produk dalam katalog',
                  ),
                  _MetricCard(
                    title: 'Pesanan',
                    icon: Icons.shopping_bag_outlined,
                    color: AppColors.roseGold,
                    stream: FirebaseFirestore.instance
                        .collection('orders')
                        .snapshots(),
                    value: (s) => '${s.docs.length}',
                    foot: 'Total pesanan masuk',
                  ),
                  _MetricCard(
                    title: 'Pelanggan',
                    icon: Icons.people_outline_rounded,
                    color: AppColors.green,
                    stream: FirebaseFirestore.instance
                        .collection('users')
                        .where('role', isEqualTo: 'customer')
                        .snapshots(),
                    value: (s) => '${s.docs.length}',
                    foot: 'Akun pelanggan',
                  ),
                  _MetricCard(
                    title: 'Menunggu',
                    icon: Icons.pending_actions_rounded,
                    color: const Color(0xFF8B83B8),
                    stream: FirebaseFirestore.instance
                        .collection('orders')
                        .where(
                          'status',
                          whereIn: ['pending', 'Menunggu', 'menunggu'],
                        )
                        .snapshots(),
                    value: (s) => '${s.docs.length}',
                    foot: 'Perlu diproses',
                  ),
                ],
              );
            },
          ),
          const SizedBox(height: 27),
          const _SectionHeading(
            title: 'Pesanan terbaru',
            subtitle: 'Aktivitas transaksi yang masuk ke toko.',
          ),
          const SizedBox(height: 13),
          const _RecentOrders(limit: 5),
        ],
      ),
    );
  }
}

class _MetricCard extends StatelessWidget {
  final String title;
  final IconData icon;
  final Color color;
  final Stream<QuerySnapshot<Map<String, dynamic>>> stream;
  final String Function(QuerySnapshot<Map<String, dynamic>>) value;
  final String foot;

  const _MetricCard({
    required this.title,
    required this.icon,
    required this.color,
    required this.stream,
    required this.value,
    required this.foot,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(19),
        border: Border.all(color: AppColors.divider),
        boxShadow: [
          BoxShadow(
            color: AppColors.text.withValues(alpha: .025),
            blurRadius: 16,
            offset: const Offset(0, 5),
          ),
        ],
      ),
      child: StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
        stream: stream,
        builder: (context, snapshot) {
          return Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Row(
                children: [
                  Container(
                    width: 37,
                    height: 37,
                    decoration: BoxDecoration(
                      color: color.withValues(alpha: .11),
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: Icon(icon, color: color, size: 20),
                  ),
                  const Spacer(),
                  const Icon(
                    Icons.north_east_rounded,
                    size: 16,
                    color: AppColors.textLight,
                  ),
                ],
              ),
              Text(
                snapshot.hasError
                    ? '—'
                    : snapshot.hasData
                        ? value(snapshot.data!)
                        : '...',
                style: const TextStyle(
                  color: AppColors.text,
                  fontSize: 22,
                  fontWeight: FontWeight.w900,
                  letterSpacing: -.6,
                ),
              ),
              Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    title,
                    style: const TextStyle(
                      color: AppColors.text,
                      fontSize: 11,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                  const SizedBox(height: 3),
                  Text(
                    foot,
                    style: const TextStyle(
                      color: AppColors.muted,
                      fontSize: 9,
                    ),
                  ),
                ],
              ),
            ],
          );
        },
      ),
    );
  }
}

class _SectionHeading extends StatelessWidget {
  final String title;
  final String subtitle;

  const _SectionHeading({
    required this.title,
    required this.subtitle,
  });

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          title,
          style: const TextStyle(
            color: AppColors.text,
            fontSize: 16,
            fontWeight: FontWeight.w900,
          ),
        ),
        const SizedBox(height: 4),
        Text(
          subtitle,
          style: const TextStyle(
            color: AppColors.muted,
            fontSize: 10,
          ),
        ),
      ],
    );
  }
}

class _RecentOrders extends StatelessWidget {
  final int limit;

  const _RecentOrders({required this.limit});

  @override
  Widget build(BuildContext context) {
    return StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
      stream: FirebaseFirestore.instance
          .collection('orders')
          .orderBy('createdAt', descending: true)
          .limit(limit)
          .snapshots(),
      builder: (context, snapshot) {
        if (snapshot.hasError) {
          return const _InfoPanel(
            text: 'Data pesanan belum dapat dimuat. Periksa Firestore Rules dan struktur koleksi orders.',
          );
        }

        if (!snapshot.hasData) {
          return const _LoadingPanel();
        }

        if (snapshot.data!.docs.isEmpty) {
          return const _InfoPanel(
            text: 'Belum ada pesanan yang masuk. Pesanan pelanggan akan tampil di sini.',
          );
        }

        return _Panel(
          child: Column(
            children: [
              for (final doc in snapshot.data!.docs) ...[
                _OrderRow(data: doc.data(), id: doc.id),
                if (doc.id != snapshot.data!.docs.last.id)
                  const Divider(
                    height: 1,
                    color: AppColors.divider,
                  ),
              ],
            ],
          ),
        );
      },
    );
  }
}

class _ProductsPage extends StatelessWidget {
  const _ProductsPage();

  @override
  Widget build(BuildContext context) {
    return _AdminPage(
      eyebrow: 'Catalog management',
      title: 'Kelola Produk',
      subtitle:
          'Tambah bunga baru, perbarui harga dan stok, atau sembunyikan produk dari pelanggan.',
      action: FilledButton.icon(
        onPressed: () => _showProductEditor(context),
        style: FilledButton.styleFrom(
          backgroundColor: AppColors.pinkDark,
          foregroundColor: Colors.white,
          padding: const EdgeInsets.symmetric(
            horizontal: 15,
            vertical: 13,
          ),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(13),
          ),
        ),
        icon: const Icon(Icons.add_rounded, size: 18),
        label: const Text(
          'Tambah Produk',
          style: TextStyle(
            fontSize: 11,
            fontWeight: FontWeight.w800,
          ),
        ),
      ),
      child: StreamBuilder<List<FlowerProduct>>(
        stream: ProductService.instance.watchAllProducts(),
        builder: (context, snapshot) {
          if (snapshot.hasError) {
            return const _InfoPanel(
              text: 'Produk gagal dimuat. Pastikan Firestore Rules mengizinkan admin membaca koleksi products.',
            );
          }

          if (!snapshot.hasData) {
            return const _LoadingPanel();
          }

          final products = snapshot.data!;

          if (products.isEmpty) {
            return const _InfoPanel(
              text: 'Belum ada produk. Tekan Tambah Produk untuk mulai mengisi katalog.',
            );
          }

          return LayoutBuilder(
            builder: (context, constraints) {
              final columns = constraints.maxWidth >= 1050
                  ? 3
                  : constraints.maxWidth >= 620
                      ? 2
                      : 1;

              return GridView.builder(
                itemCount: products.length,
                shrinkWrap: true,
                physics: const NeverScrollableScrollPhysics(),
                gridDelegate:
                    SliverGridDelegateWithFixedCrossAxisCount(
                  crossAxisCount: columns,
                  crossAxisSpacing: 14,
                  mainAxisSpacing: 14,
                  mainAxisExtent: 290,
                ),
                itemBuilder: (context, index) {
                  return _ProductAdminCard(
                    product: products[index],
                  );
                },
              );
            },
          );
        },
      ),
    );
  }
}

class _ProductAdminCard extends StatelessWidget {
  final FlowerProduct product;

  const _ProductAdminCard({required this.product});

  @override
  Widget build(BuildContext context) {
    return Container(
      clipBehavior: Clip.antiAlias,
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: AppColors.divider),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Expanded(
            child: Stack(
              fit: StackFit.expand,
              children: [
                product.image.isEmpty
                    ? Container(
                        color: AppColors.pinkLight,
                        child: const Icon(
                          Icons.local_florist_rounded,
                          size: 45,
                          color: AppColors.pinkDark,
                        ),
                      )
                    : Image.network(
                        product.image,
                        fit: BoxFit.cover,
                        errorBuilder: (_, _, _) {
                          return Container(
                            color: AppColors.pinkLight,
                            child: const Icon(
                              Icons.broken_image_outlined,
                              color: AppColors.pinkDark,
                              size: 36,
                            ),
                          );
                        },
                      ),
                Positioned(
                  left: 10,
                  top: 10,
                  child: _StatusPill(
                    label: product.isActive
                        ? 'Aktif'
                        : 'Disembunyikan',
                    active: product.isActive,
                  ),
                ),
                Positioned(
                  right: 8,
                  top: 8,
                  child: PopupMenuButton<String>(
                    color: Colors.white,
                    onSelected: (value) async {
                      switch (value) {
                        case 'edit':
                          await _showProductEditor(
                            context,
                            product: product,
                          );
                          break;

                        case 'delete':
                          if (!context.mounted) return;
                          await _deleteProduct(context, product);
                          break;

                        case 'toggle':
                          if (!context.mounted) return;
                          await _toggleProduct(context, product);
                          break;
                      }
                    },
                    itemBuilder: (_) => [
                      const PopupMenuItem(
                        value: 'edit',
                        child: Text('Edit produk'),
                      ),
                      PopupMenuItem(
                        value: 'toggle',
                        child: Text(
                          product.isActive
                              ? 'Sembunyikan'
                              : 'Tampilkan',
                        ),
                      ),
                      const PopupMenuItem(
                        value: 'delete',
                        child: Text('Hapus produk'),
                      ),
                    ],
                    child: Container(
                      padding: const EdgeInsets.all(7),
                      decoration: BoxDecoration(
                        color: Colors.white.withValues(alpha: .94),
                        shape: BoxShape.circle,
                      ),
                      child: const Icon(
                        Icons.more_horiz_rounded,
                        color: AppColors.text,
                        size: 20,
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(14, 12, 14, 13),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  product.name,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    color: AppColors.text,
                    fontWeight: FontWeight.w900,
                    fontSize: 13,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  product.category,
                  style: const TextStyle(
                    color: AppColors.muted,
                    fontSize: 10,
                  ),
                ),
                const SizedBox(height: 10),
                Row(
                  children: [
                    Expanded(
                      child: Text(
                        formatRupiah(product.price),
                        style: const TextStyle(
                          color: AppColors.pinkDark,
                          fontWeight: FontWeight.w900,
                          fontSize: 13,
                        ),
                      ),
                    ),
                    Text(
                      'Stok ${product.stock}',
                      style: const TextStyle(
                        color: AppColors.muted,
                        fontSize: 10,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

Future<void> _showProductEditor(
  BuildContext context, {
  FlowerProduct? product,
}) async {
  final formKey = GlobalKey<FormState>();

  final name = TextEditingController(
    text: product?.name ?? '',
  );

  final category = TextEditingController(
    text: product?.category ?? 'Bouquets',
  );

  final price = TextEditingController(
    text: product == null ? '' : '${product.price}',
  );

  final stock = TextEditingController(
    text: product == null ? '10' : '${product.stock}',
  );

  final description = TextEditingController(
    text: product?.description ?? '',
  );

  final imageUrl = TextEditingController(
    text: product?.image ?? '',
  );

  Uint8List? imageBytes;
  String imageName = '';
  bool active = product?.isActive ?? true;
  bool saving = false;
  String? error;

  final pageContext = context;

  await showDialog<void>(
    context: pageContext,
    barrierDismissible: !saving,
    builder: (dialogContext) {
      return StatefulBuilder(
        builder: (context, setDialogState) {
          return AlertDialog(
            backgroundColor: AppColors.background,
            surfaceTintColor: Colors.transparent,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(24),
            ),
            title: Text(
              product == null
                  ? 'Tambah Produk'
                  : 'Edit Produk',
              style: const TextStyle(
                color: AppColors.text,
                fontWeight: FontWeight.w900,
              ),
            ),
            content: SizedBox(
              width: 520,
              child: SingleChildScrollView(
                child: Form(
                  key: formKey,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      GestureDetector(
                        onTap: () async {
                          final file = await ImagePicker().pickImage(
                            source: ImageSource.gallery,
                            imageQuality: 82,
                            maxWidth: 1800,
                          );

                          if (file == null) return;

                          final bytes = await file.readAsBytes();

                          setDialogState(() {
                            imageBytes = bytes;
                            imageName = file.name;
                          });
                        },
                        child: Container(
                          height: 145,
                          width: double.infinity,
                          decoration: BoxDecoration(
                            color: AppColors.pinkLight,
                            borderRadius: BorderRadius.circular(17),
                            border: Border.all(
                              color: AppColors.divider,
                            ),
                          ),
                          clipBehavior: Clip.antiAlias,
                          child: imageBytes != null
                              ? Image.memory(
                                  imageBytes!,
                                  fit: BoxFit.cover,
                                )
                              : imageUrl.text.isNotEmpty
                                  ? Image.network(
                                      imageUrl.text,
                                      fit: BoxFit.cover,
                                      errorBuilder: (_, _, _) {
                                        return const _ImagePlaceholder();
                                      },
                                    )
                                  : const _ImagePlaceholder(),
                        ),
                      ),
                      const SizedBox(height: 7),
                      const Center(
                        child: Text(
                          'Pilih gambar dari perangkat (opsional)',
                          style: TextStyle(
                            color: AppColors.muted,
                            fontSize: 10,
                          ),
                        ),
                      ),
                      const SizedBox(height: 16),
                      _EditorField(
                        controller: name,
                        label: 'Nama bunga',
                        hint: 'Contoh: Blush Rose Bouquet',
                        validator: (v) {
                          if (v == null || v.trim().isEmpty) {
                            return 'Nama produk wajib diisi';
                          }
                          return null;
                        },
                      ),
                      _EditorField(
                        controller: category,
                        label: 'Kategori',
                        hint: 'Bouquets / Fresh Flower / Indoor Plant',
                        validator: (v) {
                          if (v == null || v.trim().isEmpty) {
                            return 'Kategori wajib diisi';
                          }
                          return null;
                        },
                      ),
                      Row(
                        children: [
                          Expanded(
                            child: _EditorField(
                              controller: price,
                              label: 'Harga (Rp)',
                              hint: '250000',
                              keyboardType: TextInputType.number,
                              validator: (v) {
                                if (int.tryParse(v ?? '') == null) {
                                  return 'Harga tidak valid';
                                }
                                return null;
                              },
                            ),
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            child: _EditorField(
                              controller: stock,
                              label: 'Stok',
                              hint: '10',
                              keyboardType: TextInputType.number,
                              validator: (v) {
                                if (int.tryParse(v ?? '') == null) {
                                  return 'Stok tidak valid';
                                }
                                return null;
                              },
                            ),
                          ),
                        ],
                      ),
                      _EditorField(
                        controller: description,
                        label: 'Deskripsi',
                        hint: 'Ceritakan keistimewaan bunga ini...',
                        maxLines: 3,
                        validator: (v) {
                          if (v == null || v.trim().isEmpty) {
                            return 'Deskripsi wajib diisi';
                          }
                          return null;
                        },
                      ),
                      _EditorField(
                        controller: imageUrl,
                        label: 'URL gambar (alternatif)',
                        hint: 'https://...',
                      ),
                      SwitchListTile.adaptive(
                        contentPadding: EdgeInsets.zero,
                        activeThumbColor: AppColors.pinkDark,
                        title: const Text(
                          'Tampilkan ke pelanggan',
                          style: TextStyle(
                            fontSize: 12,
                            fontWeight: FontWeight.w700,
                            color: AppColors.text,
                          ),
                        ),
                        value: active,
                        onChanged: (v) {
                          setDialogState(() => active = v);
                        },
                      ),
                      if (error != null)
                        Padding(
                          padding: const EdgeInsets.only(top: 8),
                          child: Text(
                            error!,
                            style: const TextStyle(
                              color: AppColors.error,
                              fontSize: 11,
                            ),
                          ),
                        ),
                    ],
                  ),
                ),
              ),
            ),
            actions: [
              TextButton(
                onPressed: saving
                    ? null
                    : () => Navigator.pop(dialogContext),
                child: const Text('Batal'),
              ),
              FilledButton(
                style: FilledButton.styleFrom(
                  backgroundColor: AppColors.pinkDark,
                  foregroundColor: Colors.white,
                ),
                onPressed: saving
                    ? null
                    : () async {
                        if (!formKey.currentState!.validate()) {
                          return;
                        }

                        setDialogState(() {
                          saving = true;
                          error = null;
                        });

                        try {
                          var image = imageUrl.text.trim();

                          if (imageBytes != null) {
                            image = await ProductService.instance
                                .uploadProductImage(
                              imageBytes!,
                              imageName,
                            );
                          }

                          final data = FlowerProduct(
                            id: product?.id ?? 0,
                            documentId: product?.documentId,
                            name: name.text.trim(),
                            category: category.text.trim(),
                            image: image,
                            price: int.parse(price.text.trim()),
                            stock: int.parse(stock.text.trim()),
                            rating: product?.rating ?? 5.0,
                            description: description.text.trim(),
                            isActive: active,
                          );

                          if (product == null) {
                            await ProductService.instance.createProduct(data);
                          } else {
                            await ProductService.instance.updateProduct(data);
                          }

                          if (dialogContext.mounted) {
                            Navigator.pop(dialogContext);
                          }

                          if (pageContext.mounted) {
                            ScaffoldMessenger.of(pageContext).showSnackBar(
                              SnackBar(
                                content: Text(
                                  product == null
                                      ? 'Produk berhasil ditambahkan.'
                                      : 'Produk berhasil diperbarui.',
                                ),
                                backgroundColor: AppColors.green,
                                behavior: SnackBarBehavior.floating,
                              ),
                            );
                          }
                        } catch (e) {
                          setDialogState(() {
                            saving = false;
                            error = 'Gagal menyimpan: $e';
                          });
                        }
                      },
                child: saving
                    ? const SizedBox(
                        width: 17,
                        height: 17,
                        child: CircularProgressIndicator(
                          strokeWidth: 2,
                          color: Colors.white,
                        ),
                      )
                    : const Text('Simpan Produk'),
              ),
            ],
          );
        },
      );
    },
  );

  name.dispose();
  category.dispose();
  price.dispose();
  stock.dispose();
  description.dispose();
  imageUrl.dispose();
}

Future<void> _deleteProduct(
  BuildContext context,
  FlowerProduct product,
) async {
  final yes = await showDialog<bool>(
    context: context,
    builder: (context) => AlertDialog(
      title: const Text('Hapus produk?'),
      content: Text(
        '${product.name} akan dihapus dari katalog.',
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context, false),
          child: const Text('Batal'),
        ),
        FilledButton(
          onPressed: () => Navigator.pop(context, true),
          child: const Text('Hapus'),
        ),
      ],
    ),
  );

  if (yes != true) return;

  try {
    await ProductService.instance.deleteProduct(product);

    if (context.mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Produk berhasil dihapus.'),
        ),
      );
    }
  } catch (e) {
    if (context.mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Gagal menghapus: $e'),
        ),
      );
    }
  }
}

Future<void> _toggleProduct(
  BuildContext context,
  FlowerProduct product,
) async {
  try {
    await ProductService.instance.updateProduct(
      FlowerProduct(
        id: product.id,
        documentId: product.documentId,
        name: product.name,
        category: product.category,
        image: product.image,
        price: product.price,
        rating: product.rating,
        description: product.description,
        stock: product.stock,
        isActive: !product.isActive,
      ),
    );
  } catch (e) {
    if (context.mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Gagal memperbarui status: $e'),
        ),
      );
    }
  }
}

class _ImagePlaceholder extends StatelessWidget {
  const _ImagePlaceholder();

  @override
  Widget build(BuildContext context) {
    return const Column(
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        Icon(
          Icons.add_photo_alternate_outlined,
          size: 34,
          color: AppColors.pinkDark,
        ),
        SizedBox(height: 8),
        Text(
          'Pilih foto produk',
          style: TextStyle(
            color: AppColors.pinkDark,
            fontSize: 11,
            fontWeight: FontWeight.w700,
          ),
        ),
      ],
    );
  }
}

class _EditorField extends StatelessWidget {
  final TextEditingController controller;
  final String label;
  final String hint;
  final int maxLines;
  final TextInputType? keyboardType;
  final String? Function(String?)? validator;

  const _EditorField({
    required this.controller,
    required this.label,
    required this.hint,
    this.maxLines = 1,
    this.keyboardType,
    this.validator,
  });

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            label,
            style: const TextStyle(
              color: AppColors.text,
              fontSize: 10,
              fontWeight: FontWeight.w800,
            ),
          ),
          const SizedBox(height: 6),
          TextFormField(
            controller: controller,
            maxLines: maxLines,
            keyboardType: keyboardType,
            validator: validator,
            decoration: InputDecoration(
              hintText: hint,
              filled: true,
              fillColor: Colors.white,
              contentPadding: const EdgeInsets.symmetric(
                horizontal: 13,
                vertical: 12,
              ),
              border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(12),
                borderSide: const BorderSide(
                  color: AppColors.divider,
                ),
              ),
              enabledBorder: OutlineInputBorder(
                borderRadius: BorderRadius.circular(12),
                borderSide: const BorderSide(
                  color: AppColors.divider,
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
class _OrdersPage extends StatelessWidget {
  const _OrdersPage();

  @override
  Widget build(BuildContext context) {
    return _AdminPage(
      eyebrow: 'Transaction center',
      title: 'Manajemen Pesanan',
      subtitle:
          'Lihat transaksi pelanggan dan perbarui status pesanan.',
      child: StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
        stream: FirebaseFirestore.instance
            .collection('orders')
            .orderBy('createdAt', descending: true)
            .snapshots(),
        builder: (context, snapshot) {
          if (snapshot.hasError) {
            return const _InfoPanel(
              text: 'Pesanan belum dapat dimuat. Periksa koleksi orders dan Firestore Rules.',
            );
          }

          if (!snapshot.hasData) {
            return const _LoadingPanel();
          }

          if (snapshot.data!.docs.isEmpty) {
            return const _InfoPanel(
              text: 'Belum ada pesanan dari pelanggan.',
            );
          }

          return _Panel(
            child: Column(
              children: [
                for (final doc in snapshot.data!.docs)
                  _OrderRow(
                    data: doc.data(),
                    id: doc.id,
                    showDivider:
                        doc.id != snapshot.data!.docs.last.id,
                  ),
              ],
            ),
          );
        },
      ),
    );
  }
}

class _OrderRow extends StatelessWidget {
  final Map<String, dynamic> data;
  final String id;
  final bool showDivider;

  const _OrderRow({
    required this.data,
    required this.id,
    this.showDivider = true,
  });

  @override
  Widget build(BuildContext context) {
    final customer =
        (data['customerName'] ??
                data['name'] ??
                data['userName'] ??
                'Pelanggan')
            .toString();

    final status = (data['status'] ?? 'pending').toString();

    final total =
        (data['total'] ??
                data['totalPrice'] ??
                data['grandTotal'] ??
                0)
            as num;

    return Column(
      children: [
        Padding(
          padding: const EdgeInsets.symmetric(vertical: 13),
          child: Row(
            children: [
              Container(
                width: 38,
                height: 38,
                decoration: BoxDecoration(
                  color: AppColors.pinkLight,
                  borderRadius: BorderRadius.circular(12),
                ),
                child: const Icon(
                  Icons.receipt_long_rounded,
                  color: AppColors.pinkDark,
                  size: 19,
                ),
              ),
              const SizedBox(width: 11),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      customer,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        color: AppColors.text,
                        fontWeight: FontWeight.w800,
                        fontSize: 11,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      'ID ${id.length > 10 ? id.substring(0, 10) : id}',
                      style: const TextStyle(
                        color: AppColors.muted,
                        fontSize: 9,
                      ),
                    ),
                  ],
                ),
              ),
              Column(
                crossAxisAlignment: CrossAxisAlignment.end,
                children: [
                  Text(
                    formatRupiah(total.toInt()),
                    style: const TextStyle(
                      color: AppColors.text,
                      fontWeight: FontWeight.w900,
                      fontSize: 11,
                    ),
                  ),
                  const SizedBox(height: 5),
                  _StatusPill(
                    label: status,
                    active: status.toLowerCase() == 'completed' ||
                        status.toLowerCase() == 'selesai',
                  ),
                ],
              ),
              const SizedBox(width: 8),
              PopupMenuButton<String>(
                tooltip: 'Ubah status',
                onSelected: (value) async {
                  try {
                    await FirebaseFirestore.instance
                        .collection('orders')
                        .doc(id)
                        .update({
                      'status': value,
                      'updatedAt': FieldValue.serverTimestamp(),
                    });
                  } catch (e) {
                    if (context.mounted) {
                      ScaffoldMessenger.of(context).showSnackBar(
                        SnackBar(
                          content: Text('Status gagal diubah: $e'),
                        ),
                      );
                    }
                  }
                },
                itemBuilder: (_) => const [
                  PopupMenuItem(
                    value: 'pending',
                    child: Text('Menunggu'),
                  ),
                  PopupMenuItem(
                    value: 'processing',
                    child: Text('Diproses'),
                  ),
                  PopupMenuItem(
                    value: 'shipped',
                    child: Text('Dikirim'),
                  ),
                  PopupMenuItem(
                    value: 'completed',
                    child: Text('Selesai'),
                  ),
                  PopupMenuItem(
                    value: 'cancelled',
                    child: Text('Dibatalkan'),
                  ),
                ],
                child: const Icon(
                  Icons.more_vert_rounded,
                  color: AppColors.muted,
                  size: 19,
                ),
              ),
            ],
          ),
        ),
        if (showDivider)
          const Divider(
            height: 1,
            color: AppColors.divider,
          ),
      ],
    );
  }
}

class _CustomersPage extends StatelessWidget {
  const _CustomersPage();

  @override
  Widget build(BuildContext context) {
    return _AdminPage(
      eyebrow: 'Customer directory',
      title: 'Data Pelanggan',
      subtitle:
          'Daftar akun pelanggan yang terdaftar di Flo Bucket.',
      child: StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
        stream: FirebaseFirestore.instance
            .collection('users')
            .where('role', isEqualTo: 'customer')
            .snapshots(),
        builder: (context, snapshot) {
          if (snapshot.hasError) {
            return const _InfoPanel(
              text: 'Data pelanggan tidak dapat dimuat. Periksa koleksi users dan Firestore Rules.',
            );
          }

          if (!snapshot.hasData) {
            return const _LoadingPanel();
          }

          if (snapshot.data!.docs.isEmpty) {
            return const _InfoPanel(
              text: 'Belum ada akun pelanggan.',
            );
          }

          return _Panel(
            child: Column(
              children: [
                for (final doc in snapshot.data!.docs) ...[
                  ListTile(
                    contentPadding: const EdgeInsets.symmetric(
                      vertical: 4,
                    ),
                    leading: CircleAvatar(
                      backgroundColor: AppColors.pinkLight,
                      child: Text(
                        ((doc.data()['name'] ?? 'P')
                                    .toString()
                                    .isNotEmpty
                                ? (doc.data()['name'] ?? 'P')
                                    .toString()[0]
                                : 'P')
                            .toUpperCase(),
                        style: const TextStyle(
                          color: AppColors.pinkDark,
                          fontWeight: FontWeight.w900,
                        ),
                      ),
                    ),
                    title: Text(
                      (doc.data()['name'] ?? 'Pelanggan').toString(),
                      style: const TextStyle(
                        color: AppColors.text,
                        fontWeight: FontWeight.w800,
                        fontSize: 12,
                      ),
                    ),
                    subtitle: Text(
                      (doc.data()['email'] ?? '-').toString(),
                      style: const TextStyle(
                        color: AppColors.muted,
                        fontSize: 10,
                      ),
                    ),
                  ),
                  if (doc.id != snapshot.data!.docs.last.id)
                    const Divider(
                      height: 1,
                      color: AppColors.divider,
                    ),
                ],
              ],
            ),
          );
        },
      ),
    );
  }
}

class _CategoriesPage extends StatelessWidget {
  const _CategoriesPage();

  @override
  Widget build(BuildContext context) {
    return _AdminPage(
      eyebrow: 'Catalog structure',
      title: 'Kategori Produk',
      subtitle:
          'Kelola pengelompokan bunga untuk memudahkan pelanggan menemukan produk.',
      action: FilledButton.icon(
        onPressed: () => _addCategory(context),
        style: FilledButton.styleFrom(
          backgroundColor: AppColors.pinkDark,
          foregroundColor: Colors.white,
        ),
        icon: const Icon(Icons.add, size: 18),
        label: const Text('Tambah'),
      ),
      child: StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
        stream: FirebaseFirestore.instance
            .collection('categories')
            .orderBy('name')
            .snapshots(),
        builder: (context, snapshot) {
          if (snapshot.hasError) {
            return const _InfoPanel(
              text: 'Kategori belum dapat dimuat.',
            );
          }

          if (!snapshot.hasData) {
            return const _LoadingPanel();
          }

          if (snapshot.data!.docs.isEmpty) {
            return const _InfoPanel(
              text: 'Belum ada kategori tersimpan. Tambahkan kategori baru untuk digunakan pada produk.',
            );
          }

          return _Panel(
            child: Column(
              children: [
                for (final doc in snapshot.data!.docs)
                  ListTile(
                    leading: const Icon(
                      Icons.category_outlined,
                      color: AppColors.pinkDark,
                    ),
                    title: Text(
                      (doc.data()['name'] ?? '').toString(),
                      style: const TextStyle(
                        fontWeight: FontWeight.w800,
                        color: AppColors.text,
                        fontSize: 12,
                      ),
                    ),
                    trailing: IconButton(
                      icon: const Icon(
                        Icons.delete_outline_rounded,
                        color: AppColors.error,
                      ),
                      onPressed: () async {
                        await doc.reference.delete();
                      },
                    ),
                  ),
              ],
            ),
          );
        },
      ),
    );
  }
}

Future<void> _addCategory(BuildContext context) async {
  final controller = TextEditingController();

  final name = await showDialog<String>(
    context: context,
    builder: (context) => AlertDialog(
      title: const Text('Kategori baru'),
      content: TextField(
        controller: controller,
        autofocus: true,
        decoration: const InputDecoration(
          hintText: 'Contoh: Bouquets',
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: const Text('Batal'),
        ),
        FilledButton(
          onPressed: () {
            Navigator.pop(context, controller.text.trim());
          },
          child: const Text('Simpan'),
        ),
      ],
    ),
  );

  controller.dispose();

  if (name == null || name.isEmpty) return;

  final id = name
      .toLowerCase()
      .replaceAll(RegExp(r'[^a-z0-9]+'), '_');

  await FirebaseFirestore.instance
      .collection('categories')
      .doc(id)
      .set({
    'name': name,
    'createdAt': FieldValue.serverTimestamp(),
  });
}

class _ReportsPage extends StatelessWidget {
  const _ReportsPage();

  @override
  Widget build(BuildContext context) {
    return _AdminPage(
      eyebrow: 'Business insights',
      title: 'Laporan Toko',
      subtitle:
          'Ringkasan transaksi yang tersimpan di database.',
      child: StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
        stream: FirebaseFirestore.instance
            .collection('orders')
            .snapshots(),
        builder: (context, snapshot) {
          if (snapshot.hasError) {
            return const _InfoPanel(
              text: 'Laporan tidak dapat dimuat.',
            );
          }

          if (!snapshot.hasData) {
            return const _LoadingPanel();
          }

          var revenue = 0;
var completed = 0;

for (final doc in snapshot.data!.docs) {
  final data = doc.data();

  final status =
      (data['status'] ?? '').toString().toLowerCase();

  if (status == 'completed' || status == 'selesai') {
    completed++;

    final amount = data['total'] ??
        data['totalPrice'] ??
        data['grandTotal'] ??
        0;

    revenue += (amount as num).toInt();
  }
}

          return Column(
            children: [
              LayoutBuilder(
                builder: (context, constraints) {
                  final count =
                      constraints.maxWidth > 650 ? 2 : 1;

                  return GridView.count(
                    shrinkWrap: true,
                    physics:
                        const NeverScrollableScrollPhysics(),
                    crossAxisCount: count,
                    crossAxisSpacing: 14,
                    mainAxisSpacing: 14,
                    childAspectRatio:
                        count == 1 ? 3.5 : 2.5,
                    children: [
                      _ReportMetric(
                        label: 'Pendapatan pesanan selesai',
                        value: formatRupiah(revenue),
                        icon: Icons.payments_outlined,
                      ),
                      _ReportMetric(
                        label: 'Pesanan selesai',
                        value: '$completed',
                        icon: Icons.task_alt_rounded,
                      ),
                    ],
                  );
                },
              ),
              const SizedBox(height: 14),
              const _InfoPanel(
                text: 'Laporan ini menghitung pesanan dengan status completed/selesai. Pastikan proses checkout menyimpan total transaksi pada field total, totalPrice, atau grandTotal.',
              ),
            ],
          );
        },
      ),
    );
  }
}

class _ReportMetric extends StatelessWidget {
  final String label;
  final String value;
  final IconData icon;

  const _ReportMetric({
    required this.label,
    required this.value,
    required this.icon,
  });

  @override
  Widget build(BuildContext context) {
    return _Panel(
      child: Row(
        children: [
          Container(
            width: 44,
            height: 44,
            decoration: BoxDecoration(
              color: AppColors.pinkLight,
              borderRadius: BorderRadius.circular(14),
            ),
            child: Icon(
              icon,
              color: AppColors.pinkDark,
            ),
          ),
          const SizedBox(width: 13),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  label,
                  style: const TextStyle(
                    color: AppColors.muted,
                    fontSize: 10,
                  ),
                ),
                const SizedBox(height: 5),
                Text(
                  value,
                  style: const TextStyle(
                    color: AppColors.text,
                    fontWeight: FontWeight.w900,
                    fontSize: 17,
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

class _StatusPill extends StatelessWidget {
  final String label;
  final bool active;

  const _StatusPill({
    required this.label,
    required this.active,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(
        horizontal: 9,
        vertical: 5,
      ),
      decoration: BoxDecoration(
        color: active
            ? const Color(0xFFE8F3EC)
            : const Color(0xFFFFF1E8),
        borderRadius: BorderRadius.circular(30),
      ),
      child: Text(
        label,
        style: TextStyle(
          color: active
              ? AppColors.green
              : const Color(0xFFAD7846),
          fontSize: 8,
          fontWeight: FontWeight.w900,
        ),
      ),
    );
  }
}

class _Panel extends StatelessWidget {
  final Widget child;

  const _Panel({required this.child});

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(
        horizontal: 15,
        vertical: 5,
      ),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(19),
        border: Border.all(color: AppColors.divider),
      ),
      child: child,
    );
  }
}

class _InfoPanel extends StatelessWidget {
  final String text;

  const _InfoPanel({required this.text});

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(22),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: AppColors.divider),
      ),
      child: Row(
        children: [
          const Icon(
            Icons.info_outline_rounded,
            color: AppColors.roseGold,
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Text(
              text,
              style: const TextStyle(
                color: AppColors.muted,
                fontSize: 11,
                height: 1.6,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _LoadingPanel extends StatelessWidget {
  const _LoadingPanel();

  @override
  Widget build(BuildContext context) {
    return const Padding(
      padding: EdgeInsets.all(35),
      child: Center(
        child: CircularProgressIndicator(
          color: AppColors.pinkDark,
          strokeWidth: 2,
        ),
      ),
    );
  }
}