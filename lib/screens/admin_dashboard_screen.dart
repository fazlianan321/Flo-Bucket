import 'dart:typed_data';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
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
                  _MetricCard(
                    title: 'Perlu Pemeriksaan',
                    icon: Icons.warning_amber_rounded,
                    color: const Color(0xFFAD772D),
                    stream: FirebaseFirestore.instance
                        .collection('orders')
                        .where(
                          'paymentStatus',
                          whereIn: ['paid_after_cancellation', 'payment_review'],
                        )
                        .snapshots(),
                    value: (s) => '${s.docs.length}',
                    foot: 'Konfirmasi pembayaran khusus',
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
class _OrdersPage extends StatefulWidget {
  const _OrdersPage();

  @override
  State<_OrdersPage> createState() => _OrdersPageState();
}

class _OrdersPageState extends State<_OrdersPage> {
  final TextEditingController _searchController = TextEditingController();
  String _filter = 'Semua';
  String _search = '';

  static const List<String> _filters = [
    'Semua',
    'Belum Dibayar',
    'Perlu Diproses',
    'Diproses',
    'Dikirim',
    'Selesai',
    'Perlu Pemeriksaan',
    'Dibatalkan',
  ];

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  String _status(Map<String, dynamic> data) =>
      (data['orderStatus'] ?? data['status'] ?? 'pending')
          .toString()
          .toLowerCase();

  String _payment(Map<String, dynamic> data) =>
      (data['paymentStatus'] ?? 'pending').toString().toLowerCase();

  bool _matches(Map<String, dynamic> data) {
    final status = _status(data);
    final payment = _payment(data);
    final cancelled = status == 'cancelled' || payment == 'cancelled';
    final review = status == 'payment_review' ||
        payment == 'payment_review' ||
        payment == 'paid_after_cancellation' ||
        data['adminAttentionRequired'] == true;
    final paid = ['paid', 'success', 'settlement'].contains(payment);

    final filterMatch = switch (_filter) {
      'Belum Dibayar' => !paid && !cancelled && !review,
      'Perlu Diproses' => paid && status == 'pending',
      'Diproses' => status == 'processing',
      'Dikirim' => status == 'shipped',
      'Selesai' => status == 'completed' || status == 'delivered',
      'Perlu Pemeriksaan' => review,
      'Dibatalkan' => cancelled,
      _ => true,
    };

    if (!filterMatch) return false;
    if (_search.trim().isEmpty) return true;

    final query = _search.trim().toLowerCase();
    final searchable = [
      data['customerName'],
      data['name'],
      data['userName'],
      data['customerEmail'],
      data['phone'],
    ].whereType<Object>().join(' ').toLowerCase();
    return searchable.contains(query) || query.isEmpty;
  }

  Map<String, int> _counts(List<QueryDocumentSnapshot<Map<String, dynamic>>> docs) {
    final counts = <String, int>{for (final item in _filters) item: 0};
    for (final doc in docs) {
      final data = doc.data();
      final status = _status(data);
      final payment = _payment(data);
      final cancelled = status == 'cancelled' || payment == 'cancelled';
      final review = status == 'payment_review' ||
          payment == 'payment_review' ||
          payment == 'paid_after_cancellation' ||
          data['adminAttentionRequired'] == true;
      final paid = ['paid', 'success', 'settlement'].contains(payment);
      counts['Semua'] = counts['Semua']! + 1;
      if (cancelled) {
        counts['Dibatalkan'] = counts['Dibatalkan']! + 1;
      } else if (review) {
        counts['Perlu Pemeriksaan'] = counts['Perlu Pemeriksaan']! + 1;
      } else if (!paid) {
        counts['Belum Dibayar'] = counts['Belum Dibayar']! + 1;
      } else if (status == 'shipped') {
        counts['Dikirim'] = counts['Dikirim']! + 1;
      } else if (status == 'completed' || status == 'delivered') {
        counts['Selesai'] = counts['Selesai']! + 1;
      } else if (status == 'processing') {
        counts['Diproses'] = counts['Diproses']! + 1;
      } else {
        counts['Perlu Diproses'] = counts['Perlu Diproses']! + 1;
      }
    }
    return counts;
  }

  @override
  Widget build(BuildContext context) {
    return _AdminPage(
      eyebrow: 'Transaction center',
      title: 'Manajemen Pesanan',
      subtitle: 'Pilih pesanan untuk melihat rincian, mengobrol dengan pelanggan, dan memperbarui status.',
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
          if (!snapshot.hasData) return const _LoadingPanel();

          final docs = snapshot.data!.docs;
          if (docs.isEmpty) {
            return const _InfoPanel(text: 'Belum ada pesanan dari pelanggan.');
          }

          final counts = _counts(docs);
          final filtered = docs.where((doc) => _matches(doc.data())).toList();

          return Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Container(
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  gradient: const LinearGradient(
                    colors: [Color(0xFFFFF8F5), Color(0xFFF9E9ED)],
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                  ),
                  borderRadius: BorderRadius.circular(20),
                  border: Border.all(color: AppColors.divider),
                ),
                child: LayoutBuilder(
                  builder: (context, constraints) {
                    final compact = constraints.maxWidth < 520;
                    final items = [
                      _OrderOverviewMetric(label: 'Total Pesanan', value: '${counts['Semua']}', icon: Icons.receipt_long_rounded),
                      _OrderOverviewMetric(label: 'Belum Dibayar', value: '${counts['Belum Dibayar']}', icon: Icons.schedule_rounded),
                      _OrderOverviewMetric(label: 'Perlu Diproses', value: '${counts['Perlu Diproses']}', icon: Icons.inventory_2_rounded),
                      _OrderOverviewMetric(label: 'Dalam Pengiriman', value: '${counts['Dikirim']}', icon: Icons.local_shipping_rounded),
                    ];
                    return Wrap(
                      spacing: 12,
                      runSpacing: 14,
                      children: items.map((item) => SizedBox(
                        width: compact ? (constraints.maxWidth - 12) / 2 : (constraints.maxWidth - 36) / 4,
                        child: item,
                      )).toList(),
                    );
                  },
                ),
              ),
              const SizedBox(height: 16),
              TextField(
                controller: _searchController,
                onChanged: (value) => setState(() => _search = value),
                decoration: InputDecoration(
                  hintText: 'Cari nama, email, atau nomor telepon pelanggan...',
                  prefixIcon: const Icon(Icons.search_rounded),
                  suffixIcon: _search.isEmpty
                      ? null
                      : IconButton(
                          onPressed: () {
                            _searchController.clear();
                            setState(() => _search = '');
                          },
                          icon: const Icon(Icons.close_rounded),
                        ),
                  filled: true,
                  fillColor: Colors.white,
                  contentPadding: const EdgeInsets.symmetric(vertical: 14),
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(15),
                    borderSide: const BorderSide(color: AppColors.divider),
                  ),
                  enabledBorder: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(15),
                    borderSide: const BorderSide(color: AppColors.divider),
                  ),
                ),
              ),
              const SizedBox(height: 13),
              SingleChildScrollView(
                scrollDirection: Axis.horizontal,
                child: Row(
                  children: _filters.map((filter) {
                    final selected = _filter == filter;
                    return Padding(
                      padding: const EdgeInsets.only(right: 8),
                      child: ChoiceChip(
                        label: Text('${filter}  ${counts[filter] ?? 0}'),
                        selected: selected,
                        onSelected: (_) => setState(() => _filter = filter),
                        selectedColor: AppColors.pinkLight,
                        backgroundColor: Colors.white,
                        labelStyle: TextStyle(
                          color: selected ? AppColors.pinkDark : AppColors.muted,
                          fontSize: 10,
                          fontWeight: FontWeight.w800,
                        ),
                        side: BorderSide(color: selected ? AppColors.pinkDark.withValues(alpha: .25) : AppColors.divider),
                        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                      ),
                    );
                  }).toList(),
                ),
              ),
              const SizedBox(height: 12),
              Row(
                children: [
                  const Expanded(
                    child: Text('Daftar Pesanan', style: TextStyle(color: AppColors.text, fontSize: 14, fontWeight: FontWeight.w900)),
                  ),
                  Text('${filtered.length} pesanan', style: const TextStyle(color: AppColors.muted, fontSize: 10, fontWeight: FontWeight.w700)),
                ],
              ),
              const SizedBox(height: 10),
              if (filtered.isEmpty)
                const _InfoPanel(text: 'Tidak ada pesanan yang sesuai dengan pencarian atau filter ini.')
              else
                ...filtered.asMap().entries.map((entry) => Padding(
                  padding: const EdgeInsets.only(bottom: 10),
                  child: _OrderRow(data: entry.value.data(), id: entry.value.id),
                )),
            ],
          );
        },
      ),
    );
  }
}

class _OrderOverviewMetric extends StatelessWidget {
  final String label;
  final String value;
  final IconData icon;
  const _OrderOverviewMetric({required this.label, required this.value, required this.icon});

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Container(
          width: 36,
          height: 36,
          decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(12)),
          child: Icon(icon, color: AppColors.pinkDark, size: 18),
        ),
        const SizedBox(width: 9),
        Expanded(
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text(value, style: const TextStyle(color: AppColors.text, fontSize: 18, fontWeight: FontWeight.w900)),
            Text(label, maxLines: 1, overflow: TextOverflow.ellipsis, style: const TextStyle(color: AppColors.muted, fontSize: 9, fontWeight: FontWeight.w700)),
          ]),
        ),
      ],
    );
  }
}

class _OrderRow extends StatelessWidget {
  final Map<String, dynamic> data;
  final String id;
  final bool showDivider;

  const _OrderRow({required this.data, required this.id, this.showDivider = true});

  String _text(dynamic value, [String fallback = '—']) {
    if (value == null) return fallback;
    final result = value.toString().trim();
    return result.isEmpty ? fallback : result;
  }

  String _dateText(dynamic value) {
    DateTime? date;
    if (value is Timestamp) date = value.toDate();
    if (value is DateTime) date = value;
    if (value is num) date = DateTime.fromMillisecondsSinceEpoch(value.toInt());
    if (value is String) date = DateTime.tryParse(value);
    if (date == null) return 'Tanggal tidak tersedia';
    final local = date.toLocal();
    String two(int n) => n.toString().padLeft(2, '0');
    return '${two(local.day)}/${two(local.month)}/${local.year} • ${two(local.hour)}:${two(local.minute)}';
  }

  @override
  Widget build(BuildContext context) {
    final customer = _text(data['customerName'] ?? data['name'] ?? data['userName'], 'Pelanggan');
    final status = _text(data['orderStatus'] ?? data['status'], 'pending').toLowerCase();
    final paymentStatus = _text(data['paymentStatus'], 'pending').toLowerCase();
    final totalValue = data['total'] ?? data['totalPrice'] ?? data['grandTotal'] ?? 0;
    final total = totalValue is num ? totalValue : num.tryParse(totalValue.toString()) ?? 0;
    final method = _text(data['paymentMethodName'] ?? data['paymentMethod'], 'Belum dipilih');
    final isPaid = ['paid', 'success', 'settlement'].contains(paymentStatus);
    final cancelled = status == 'cancelled' || paymentStatus == 'cancelled';
    final review = status == 'payment_review' || paymentStatus == 'payment_review' || paymentStatus == 'paid_after_cancellation' || data['adminAttentionRequired'] == true;

    return TweenAnimationBuilder<double>(
      tween: Tween(begin: .985, end: 1),
      duration: const Duration(milliseconds: 260),
      curve: Curves.easeOutCubic,
      builder: (context, scale, child) => Transform.scale(scale: scale, child: child),
      child: Material(
        color: Colors.white,
        borderRadius: BorderRadius.circular(18),
        child: InkWell(
          borderRadius: BorderRadius.circular(18),
          onTap: () => Navigator.of(context).push(MaterialPageRoute(builder: (_) => _OrderDetailPage(orderId: id))),
          child: Container(
            padding: const EdgeInsets.all(15),
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(18),
              border: Border.all(color: AppColors.divider),
              boxShadow: [BoxShadow(color: AppColors.text.withValues(alpha: .025), blurRadius: 14, offset: const Offset(0, 4))],
            ),
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Row(children: [
                Container(width: 42, height: 42, decoration: BoxDecoration(color: AppColors.pinkLight, borderRadius: BorderRadius.circular(14)), child: const Icon(Icons.receipt_long_rounded, color: AppColors.pinkDark, size: 20)),
                const SizedBox(width: 11),
                Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  Text(customer, maxLines: 1, overflow: TextOverflow.ellipsis, style: const TextStyle(color: AppColors.text, fontSize: 12, fontWeight: FontWeight.w900)),
                  const SizedBox(height: 4),
                  Text('Pesanan #${id.length > 13 ? id.substring(0, 13) : id}  •  ${_dateText(data['createdAt'])}', maxLines: 1, overflow: TextOverflow.ellipsis, style: const TextStyle(color: AppColors.muted, fontSize: 9)),
                ])),
                const Icon(Icons.chevron_right_rounded, color: AppColors.muted),
              ]),
              const SizedBox(height: 12),
              Wrap(spacing: 7, runSpacing: 7, children: [
                _StatusPill(label: _adminOrderStatusLabel(status), active: status == 'completed' || status == 'delivered'),
                _StatusPill(label: 'Pembayaran: ${_adminPaymentStatusLabel(paymentStatus)}', active: isPaid),
                if (review) const _StatusPill(label: 'Perlu pemeriksaan', active: false),
              ]),
              const SizedBox(height: 12),
              Row(children: [
                Expanded(child: Text('Pembayaran: $method', maxLines: 1, overflow: TextOverflow.ellipsis, style: const TextStyle(color: AppColors.muted, fontSize: 10, fontWeight: FontWeight.w600))),
                const SizedBox(width: 8),
                Text(formatRupiah(total.toInt()), style: const TextStyle(color: AppColors.pinkDark, fontSize: 14, fontWeight: FontWeight.w900)),
              ]),
              if (cancelled) ...[
                const SizedBox(height: 9),
                Text('Alasan pembatalan: ${_text(data['cancellationReason'], 'Tidak dicantumkan')}', style: const TextStyle(color: AppColors.error, fontSize: 9, fontWeight: FontWeight.w700)),
              ],
              const SizedBox(height: 8),
              const Align(alignment: Alignment.centerRight, child: Text('Ketuk untuk mengelola pesanan  →', style: TextStyle(color: AppColors.pinkDark, fontSize: 9, fontWeight: FontWeight.w800))),
            ]),
          ),
        ),
      ),
    );
  }
}

class _OrderDetailPage extends StatefulWidget {
  final String orderId;
  const _OrderDetailPage({required this.orderId});

  @override
  State<_OrderDetailPage> createState() => _OrderDetailPageState();
}

class _OrderDetailPageState extends State<_OrderDetailPage> {
  bool _isUpdating = false;

  String _text(dynamic value, [String fallback = '—']) {
    if (value == null) return fallback;
    final text = value.toString().trim();
    return text.isEmpty ? fallback : text;
  }

  int _int(dynamic value) {
    if (value is num) return value.toInt();
    return int.tryParse(value?.toString() ?? '') ?? 0;
  }

  Future<Map<String, dynamic>> _adminActor() async {
    final user = FirebaseAuth.instance.currentUser;
    String name = user?.displayName ?? '';
    if (user != null && name.isEmpty) {
      try {
        final profile = await FirebaseFirestore.instance.collection('users').doc(user.uid).get();
        name = (profile.data()?['name'] ?? '').toString();
      } catch (_) {}
    }
    return {
      'uid': user?.uid ?? '',
      'email': user?.email ?? '',
      'name': name.isEmpty ? (user?.email ?? 'Admin') : name,
    };
  }

  Future<void> _showEditOrderDialog({required String currentStatus}) async {
    late String nextStatus;
    String title = '';
    String subtitle = '';
    IconData icon = Icons.inventory_2_rounded;

    switch (currentStatus) {
      case 'pending':
        nextStatus = 'processing';
        title = 'Diproses';
        subtitle = 'Mulai siapkan dan rangkai pesanan pelanggan.';
        icon = Icons.inventory_2_rounded;
        break;
      case 'processing':
        nextStatus = 'shipped';
        title = 'Dikirim';
        subtitle = 'Pesanan sudah diserahkan untuk pengiriman.';
        icon = Icons.local_shipping_rounded;
        break;
      case 'shipped':
        nextStatus = 'completed';
        title = 'Selesai';
        subtitle = 'Tandai pesanan telah diterima pelanggan.';
        icon = Icons.check_circle_rounded;
        break;
      default:
        return;
    }

    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(22)),
        title: const Text('Ubah Status Pesanan', style: TextStyle(fontWeight: FontWeight.w900)),
        content: Column(mainAxisSize: MainAxisSize.min, children: [
          Container(
            width: 58,
            height: 58,
            decoration: BoxDecoration(color: AppColors.pinkLight, borderRadius: BorderRadius.circular(18)),
            child: Icon(icon, color: AppColors.pinkDark, size: 28),
          ),
          const SizedBox(height: 14),
          Text(title, style: const TextStyle(fontSize: 17, fontWeight: FontWeight.w900, color: AppColors.text)),
          const SizedBox(height: 6),
          Text(subtitle, textAlign: TextAlign.center, style: const TextStyle(color: AppColors.muted, fontSize: 11, height: 1.5)),
          const SizedBox(height: 12),
          Container(
            width: double.infinity,
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(color: AppColors.background, borderRadius: BorderRadius.circular(13)),
            child: const Text('Perubahan akan langsung terlihat pada halaman pesanan pelanggan.', textAlign: TextAlign.center, style: TextStyle(color: AppColors.muted, fontSize: 10, height: 1.45)),
          ),
        ]),
        actions: [
          TextButton(onPressed: () => Navigator.pop(dialogContext, false), child: const Text('Batal')),
          FilledButton(
            onPressed: () => Navigator.pop(dialogContext, true),
            style: FilledButton.styleFrom(backgroundColor: AppColors.pinkDark, foregroundColor: Colors.white, shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12))),
            child: const Text('Konfirmasi'),
          ),
        ],
      ),
    );
    if (confirmed == true && mounted) await _updateOrderStatus(nextStatus, title);
  }

  Future<void> _updateOrderStatus(String targetStatus, String title) async {
    if (_isUpdating) return;
    setState(() => _isUpdating = true);
    try {
      final actor = await _adminActor();
      final now = Timestamp.now();
      final updates = <String, dynamic>{
        'status': targetStatus,
        'orderStatus': targetStatus,
        'updatedAt': FieldValue.serverTimestamp(),
        'statusHistory': FieldValue.arrayUnion([{
          'status': targetStatus,
          'title': 'Pesanan $title',
          'updatedAt': now,
          'updatedBy': actor,
        }]),
      };
      if (targetStatus == 'processing') {
        updates['processingAt'] = FieldValue.serverTimestamp();
        updates['processingBy'] = actor;
      } else if (targetStatus == 'shipped') {
        updates['shippedAt'] = FieldValue.serverTimestamp();
        updates['shippedBy'] = actor;
      } else if (targetStatus == 'completed') {
        updates['completedAt'] = FieldValue.serverTimestamp();
        updates['completedBy'] = actor;
      }

      await FirebaseFirestore.instance.collection('orders').doc(widget.orderId).update(updates);
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(
          behavior: SnackBarBehavior.floating,
          content: Text('Status pesanan berhasil diubah menjadi $title.'),
        ));
      }
    } catch (e) {
      if (mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('Status gagal diperbarui: $e')));
    } finally {
      if (mounted) setState(() => _isUpdating = false);
    }
  }

  Widget _section(String title, Widget child, {IconData icon = Icons.info_outline_rounded}) {
    return Container(
      width: double.infinity,
      margin: const EdgeInsets.only(bottom: 14),
      padding: const EdgeInsets.all(17),
      decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(19), border: Border.all(color: AppColors.divider), boxShadow: [BoxShadow(color: AppColors.text.withValues(alpha: .025), blurRadius: 14, offset: const Offset(0, 4))]),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Row(children: [Icon(icon, color: AppColors.pinkDark, size: 18), const SizedBox(width: 8), Text(title, style: const TextStyle(color: AppColors.text, fontSize: 13, fontWeight: FontWeight.w900))]),
        const SizedBox(height: 13),
        child,
      ]),
    );
  }

  Widget _infoLine(String label, String value) {
    return Padding(padding: const EdgeInsets.only(bottom: 9), child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
      SizedBox(width: 125, child: Text(label, style: const TextStyle(color: AppColors.muted, fontSize: 10, fontWeight: FontWeight.w700))),
      const SizedBox(width: 8),
      Expanded(child: SelectableText(value, style: const TextStyle(color: AppColors.text, fontSize: 10, fontWeight: FontWeight.w700, height: 1.45))),
    ]));
  }

  Widget _productItems(dynamic rawItems) {
    if (rawItems is! List || rawItems.isEmpty) return const Text('Detail produk tidak tersedia.', style: TextStyle(color: AppColors.muted, fontSize: 10));
    return Column(children: rawItems.whereType<Map>().map((raw) {
      final item = Map<String, dynamic>.from(raw);
      final name = _text(item['name'] ?? item['productName'] ?? item['title'], 'Produk');
      final quantity = item['quantity'] ?? item['qty'] ?? 1;
      final price = item['price'] ?? item['subtotal'] ?? 0;
      final image = (item['imageUrl'] ?? item['image'] ?? item['photoUrl'] ?? '').toString();
      return Padding(padding: const EdgeInsets.only(bottom: 10), child: Row(children: [
        ClipRRect(borderRadius: BorderRadius.circular(10), child: Container(width: 54, height: 54, color: AppColors.pinkLight, child: image.isEmpty ? const Icon(Icons.local_florist_rounded, color: AppColors.pinkDark) : Image.network(image, fit: BoxFit.cover, errorBuilder: (_, __, ___) => const Icon(Icons.local_florist_rounded, color: AppColors.pinkDark)))),
        const SizedBox(width: 11),
        Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [Text(name, maxLines: 2, overflow: TextOverflow.ellipsis, style: const TextStyle(color: AppColors.text, fontSize: 10, fontWeight: FontWeight.w800)), const SizedBox(height: 4), Text('Jumlah: $quantity', style: const TextStyle(color: AppColors.muted, fontSize: 9))])),
        Text(formatRupiah(price is num ? price.toInt() : int.tryParse(price.toString()) ?? 0), style: const TextStyle(color: AppColors.pinkDark, fontSize: 10, fontWeight: FontWeight.w900)),
      ]));
    }).toList());
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(backgroundColor: Colors.white, surfaceTintColor: Colors.transparent, elevation: 0, leading: IconButton(onPressed: () => Navigator.pop(context), icon: const Icon(Icons.arrow_back_rounded, color: AppColors.text)), title: const Text('Rincian Pesanan', style: TextStyle(color: AppColors.text, fontWeight: FontWeight.w900, fontSize: 16))),
      body: StreamBuilder<DocumentSnapshot<Map<String, dynamic>>>(
        stream: FirebaseFirestore.instance.collection('orders').doc(widget.orderId).snapshots(),
        builder: (context, snapshot) {
          if (snapshot.hasError) return const Center(child: Text('Rincian pesanan gagal dimuat.'));
          if (!snapshot.hasData) return const Center(child: CircularProgressIndicator(color: AppColors.pinkDark));
          if (!snapshot.data!.exists) return const Center(child: Text('Pesanan tidak ditemukan.'));
          final data = snapshot.data!.data()!;
          final status = (data['orderStatus'] ?? data['status'] ?? 'pending').toString().toLowerCase();
          final payment = (data['paymentStatus'] ?? 'pending').toString().toLowerCase();
          final paid = ['paid', 'success', 'settlement'].contains(payment);
          final cancelled = status == 'cancelled' || payment == 'cancelled';
          final review = status == 'payment_review' || payment == 'payment_review' || payment == 'paid_after_cancellation' || data['adminAttentionRequired'] == true;
          final canManage = paid && !cancelled && !review;
          final canChangeStatus = ['pending', 'processing', 'shipped'].contains(status);
          final width = MediaQuery.sizeOf(context).width;

          return Center(child: ConstrainedBox(constraints: const BoxConstraints(maxWidth: 1100), child: ListView(padding: EdgeInsets.all(width < 600 ? 15 : 26), children: [
            Container(padding: const EdgeInsets.all(20), decoration: BoxDecoration(gradient: const LinearGradient(colors: [Color(0xFFAD496F), Color(0xFFD96C91), Color(0xFFE9A6BB)], begin: Alignment.topLeft, end: Alignment.bottomRight), borderRadius: BorderRadius.circular(22)), child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              const Text('FLO BUCKET  •  ORDER DETAIL', style: TextStyle(color: Colors.white70, fontSize: 9, letterSpacing: 1.6, fontWeight: FontWeight.w900)),
              const SizedBox(height: 9),
              Text('Pesanan #${widget.orderId}', style: const TextStyle(color: Colors.white, fontSize: 18, fontWeight: FontWeight.w900)),
              const SizedBox(height: 12),
              Wrap(spacing: 8, runSpacing: 8, children: [
                AnimatedSwitcher(
                  duration: const Duration(milliseconds: 320),
                  switchInCurve: Curves.easeOutBack,
                  switchOutCurve: Curves.easeIn,
                  child: _StatusPill(key: ValueKey(status), label: _adminOrderStatusLabel(status), active: status == 'completed' || status == 'delivered'),
                ),
                _StatusPill(label: 'Pembayaran: ${_adminPaymentStatusLabel(payment)}', active: paid),
              ]),
              const SizedBox(height: 10),
              Text(formatRupiah(_int(data['total'] ?? data['totalPrice'] ?? data['grandTotal'])), style: const TextStyle(color: Colors.white, fontSize: 22, fontWeight: FontWeight.w900)),
            ])),
            const SizedBox(height: 14),
            _OrderProgressStrip(status: status),
            const SizedBox(height: 16),
            if (review) Container(margin: const EdgeInsets.only(bottom: 14), padding: const EdgeInsets.all(14), decoration: BoxDecoration(color: const Color(0xFFFFF4E5), borderRadius: BorderRadius.circular(15), border: Border.all(color: const Color(0xFFE9C98E))), child: const Text('Pesanan ini memerlukan pemeriksaan pembayaran. Jangan ubah status operasional sebelum transaksi diverifikasi.', style: TextStyle(color: Color(0xFF875A20), fontSize: 10, height: 1.5, fontWeight: FontWeight.w700))),
            if (cancelled) Container(margin: const EdgeInsets.only(bottom: 14), padding: const EdgeInsets.all(14), decoration: BoxDecoration(color: AppColors.error.withValues(alpha: .06), borderRadius: BorderRadius.circular(15)), child: Text('Pesanan dibatalkan. Alasan: ${_text(data['cancellationReason'], 'Tidak dicantumkan')}', style: const TextStyle(color: AppColors.error, fontSize: 10, fontWeight: FontWeight.w700))),
            _section('Informasi Pelanggan', Column(children: [
              _infoLine('Nama pelanggan', _text(data['customerName'] ?? data['name'] ?? data['userName'])),
              _infoLine('Email', _text(data['customerEmail'] ?? data['email'])),
              _infoLine('Nomor telepon', _text(data['phone'] ?? data['phoneNumber'])),
              _infoLine('Alamat pengiriman', _text(data['address'] ?? data['shippingAddress'])),
              _infoLine('Catatan', _text(data['note'], 'Tidak ada catatan')),
            ]), icon: Icons.person_outline_rounded),
            _section('Rincian Produk', _productItems(data['items']), icon: Icons.local_florist_outlined),
            _section('Informasi Pembayaran', Column(children: [
              _infoLine('Status pembayaran', _adminPaymentStatusLabel(payment)),
              _infoLine('Metode pembayaran', _text(data['paymentMethodName'] ?? data['paymentMethod'], 'Belum dipilih')),
              _infoLine('Referensi Duitku', _text(data['duitkuReference'] ?? data['paymentReference'])),
              _infoLine('Gateway', _text(data['paymentGateway'], 'Duitku')),
              _infoLine('Subtotal', formatRupiah(_int(data['subtotal']))),
              _infoLine('Ongkos kirim', formatRupiah(_int(data['shippingCost']))),
              _infoLine('Total', formatRupiah(_int(data['total'] ?? data['totalPrice'] ?? data['grandTotal']))),
            ]), icon: Icons.account_balance_wallet_outlined),
            _section('Percakapan dengan Pelanggan', _OrderChatPanel(
              orderId: widget.orderId,
              senderRole: 'admin',
              senderName: FirebaseAuth.instance.currentUser?.displayName ?? FirebaseAuth.instance.currentUser?.email ?? 'Admin Flo Bucket',
            ), icon: Icons.chat_bubble_outline_rounded),
            _section('Kelola Status Pesanan', Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              if (!paid) const Text('Status operasional hanya dapat diubah setelah pembayaran berhasil dikonfirmasi.', style: TextStyle(color: AppColors.muted, fontSize: 10, height: 1.5)),
              if (canManage && canChangeStatus) ...[
                const Text('Perbarui tahapan pesanan. Perubahan akan tersinkron otomatis ke halaman pelanggan.', style: TextStyle(color: AppColors.muted, fontSize: 10, height: 1.5)),
                const SizedBox(height: 12),
                SizedBox(width: double.infinity, height: 52, child: FilledButton.icon(
                  onPressed: _isUpdating ? null : () => _showEditOrderDialog(currentStatus: status),
                  icon: _isUpdating ? const SizedBox(width: 17, height: 17, child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white)) : const Icon(Icons.auto_awesome_rounded),
                  label: Text(_isUpdating ? 'Memperbarui status...' : 'Ubah Pesanan'),
                  style: FilledButton.styleFrom(backgroundColor: AppColors.pinkDark, foregroundColor: Colors.white, shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(15))),
                )),
              ] else if (status == 'completed' || status == 'delivered')
                const Text('Pesanan telah selesai.', style: TextStyle(color: AppColors.green, fontSize: 10, fontWeight: FontWeight.w800))
              else if (!cancelled && !review)
                const Text('Belum ada tindakan status yang tersedia untuk pesanan ini.', style: TextStyle(color: AppColors.muted, fontSize: 10)),
            ]), icon: Icons.tune_rounded),
            const SizedBox(height: 20),
          ])));
        },
      ),
    );
  }
}



class _OrderProgressStrip extends StatelessWidget {
  final String status;
  const _OrderProgressStrip({required this.status});

  @override
  Widget build(BuildContext context) {
    final stages = [
      ('Pesanan', Icons.receipt_long_rounded),
      ('Diproses', Icons.inventory_2_rounded),
      ('Dikirim', Icons.local_shipping_rounded),
      ('Selesai', Icons.check_circle_rounded),
    ];
    final activeIndex = switch (status) {
      'processing' => 1,
      'shipped' => 2,
      'completed' => 3,
      'delivered' => 3,
      _ => 0,
    };
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 15),
      decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(18), border: Border.all(color: AppColors.divider)),
      child: Row(
        children: List.generate(stages.length, (index) {
          final active = index <= activeIndex;
          return Expanded(
            child: Column(children: [
              AnimatedContainer(
                duration: const Duration(milliseconds: 420),
                curve: Curves.easeOutCubic,
                width: active ? 36 : 32,
                height: active ? 36 : 32,
                decoration: BoxDecoration(color: active ? AppColors.pinkDark : AppColors.background, shape: BoxShape.circle, border: Border.all(color: active ? AppColors.pinkDark : AppColors.divider)),
                child: Icon(stages[index].$2, size: 16, color: active ? Colors.white : AppColors.muted),
              ),
              const SizedBox(height: 7),
              AnimatedDefaultTextStyle(
                duration: const Duration(milliseconds: 300),
                style: TextStyle(color: active ? AppColors.pinkDark : AppColors.muted, fontSize: 8, fontWeight: active ? FontWeight.w900 : FontWeight.w600),
                child: Text(stages[index].$1, textAlign: TextAlign.center, maxLines: 1, overflow: TextOverflow.ellipsis),
              ),
            ]),
          );
        }),
      ),
    );
  }
}

class _OrderChatPanel extends StatefulWidget {
  final String orderId;
  final String senderRole;
  final String senderName;

  const _OrderChatPanel({required this.orderId, required this.senderRole, required this.senderName});

  @override
  State<_OrderChatPanel> createState() => _OrderChatPanelState();
}

class _OrderChatPanelState extends State<_OrderChatPanel> {
  final TextEditingController _controller = TextEditingController();
  bool _sending = false;

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  Future<void> _send() async {
    final message = _controller.text.trim();
    final user = FirebaseAuth.instance.currentUser;
    if (message.isEmpty || user == null || _sending) return;
    setState(() => _sending = true);
    try {
      await FirebaseFirestore.instance.collection('orders').doc(widget.orderId).collection('messages').add({
        'text': message,
        'senderUid': user.uid,
        'senderName': widget.senderName,
        'senderRole': widget.senderRole,
        'createdAt': FieldValue.serverTimestamp(),
      });
      _controller.clear();
    } catch (e) {
      if (mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('Pesan gagal dikirim: $e')));
    } finally {
      if (mounted) setState(() => _sending = false);
    }
  }

  String _time(dynamic value) {
    if (value is! Timestamp) return 'Baru saja';
    final date = value.toDate().toLocal();
    return '${date.hour.toString().padLeft(2, '0')}:${date.minute.toString().padLeft(2, '0')}';
  }

  @override
  Widget build(BuildContext context) {
    final user = FirebaseAuth.instance.currentUser;
    return Container(
      decoration: BoxDecoration(color: AppColors.background, borderRadius: BorderRadius.circular(17), border: Border.all(color: AppColors.divider)),
      padding: const EdgeInsets.all(11),
      child: Column(children: [
        Row(children: [
          Container(width: 36, height: 36, decoration: BoxDecoration(color: AppColors.pinkLight, borderRadius: BorderRadius.circular(12)), child: const Icon(Icons.forum_rounded, color: AppColors.pinkDark, size: 18)),
          const SizedBox(width: 9),
          const Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [Text('Chat Pesanan', style: TextStyle(color: AppColors.text, fontSize: 11, fontWeight: FontWeight.w900)), Text('Admin dan pelanggan terhubung realtime', style: TextStyle(color: AppColors.muted, fontSize: 9))])),
          const Icon(Icons.circle, color: AppColors.green, size: 8),
          const SizedBox(width: 4),
          const Text('Online', style: TextStyle(color: AppColors.green, fontSize: 9, fontWeight: FontWeight.w800)),
        ]),
        const SizedBox(height: 10),
        SizedBox(
          height: 245,
          child: StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
            stream: FirebaseFirestore.instance.collection('orders').doc(widget.orderId).collection('messages').orderBy('createdAt', descending: true).limit(100).snapshots(),
            builder: (context, snapshot) {
              if (snapshot.hasError) return const Center(child: Text('Chat tidak dapat dimuat. Periksa izin Firestore.', style: TextStyle(color: AppColors.muted, fontSize: 10)));
              if (!snapshot.hasData) return const Center(child: CircularProgressIndicator(strokeWidth: 2, color: AppColors.pinkDark));
              final messages = snapshot.data!.docs;
              if (messages.isEmpty) return const Center(child: Column(mainAxisSize: MainAxisSize.min, children: [Icon(Icons.mark_chat_unread_outlined, color: AppColors.roseGold, size: 28), SizedBox(height: 7), Text('Belum ada percakapan.', style: TextStyle(color: AppColors.muted, fontSize: 10)), Text('Mulai sapa pelanggan di sini.', style: TextStyle(color: AppColors.muted, fontSize: 9))]));
              return ListView.builder(
                reverse: true,
                itemCount: messages.length,
                itemBuilder: (context, index) {
                  final item = messages[index].data();
                  final mine = item['senderUid'] == user?.uid;
                  return Align(
                    alignment: mine ? Alignment.centerRight : Alignment.centerLeft,
                    child: Container(
                      constraints: const BoxConstraints(maxWidth: 270),
                      margin: const EdgeInsets.only(bottom: 8),
                      padding: const EdgeInsets.symmetric(horizontal: 11, vertical: 8),
                      decoration: BoxDecoration(color: mine ? AppColors.pinkDark : Colors.white, borderRadius: BorderRadius.only(topLeft: const Radius.circular(13), topRight: const Radius.circular(13), bottomLeft: Radius.circular(mine ? 13 : 4), bottomRight: Radius.circular(mine ? 4 : 13)), border: mine ? null : Border.all(color: AppColors.divider)),
                      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                        if (!mine) Text((item['senderName'] ?? 'Pelanggan').toString(), style: const TextStyle(color: AppColors.pinkDark, fontSize: 8, fontWeight: FontWeight.w900)),
                        Text((item['text'] ?? '').toString(), style: TextStyle(color: mine ? Colors.white : AppColors.text, fontSize: 10, height: 1.4)),
                        const SizedBox(height: 3),
                        Align(alignment: Alignment.centerRight, child: Text(_time(item['createdAt']), style: TextStyle(color: mine ? Colors.white70 : AppColors.muted, fontSize: 8))),
                      ]),
                    ),
                  );
                },
              );
            },
          ),
        ),
        const SizedBox(height: 9),
        Row(crossAxisAlignment: CrossAxisAlignment.end, children: [
          Expanded(child: TextField(controller: _controller, minLines: 1, maxLines: 3, textCapitalization: TextCapitalization.sentences, onSubmitted: (_) => _send(), decoration: InputDecoration(hintText: 'Tulis pesan...', hintStyle: const TextStyle(fontSize: 10, color: AppColors.muted), filled: true, fillColor: Colors.white, contentPadding: const EdgeInsets.symmetric(horizontal: 13, vertical: 10), border: OutlineInputBorder(borderRadius: BorderRadius.circular(13), borderSide: const BorderSide(color: AppColors.divider)), enabledBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(13), borderSide: const BorderSide(color: AppColors.divider)), focusedBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(13), borderSide: const BorderSide(color: AppColors.pinkDark)))),),
          const SizedBox(width: 7),
          SizedBox(width: 43, height: 43, child: FilledButton(onPressed: _sending ? null : _send, style: FilledButton.styleFrom(backgroundColor: AppColors.pinkDark, padding: EdgeInsets.zero, shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(13))), child: _sending ? const SizedBox(width: 15, height: 15, child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white)) : const Icon(Icons.send_rounded, size: 17))),
        ]),
      ]),
    );
  }
}

String _adminOrderStatusLabel(String status) {
  switch (status) {
    case 'pending': return 'Menunggu diproses';
    case 'processing': return 'Sedang diproses';
    case 'shipped': return 'Dalam pengiriman';
    case 'completed':
    case 'delivered':
    case 'selesai': return 'Selesai';
    case 'cancelled': return 'Dibatalkan';
    case 'payment_review': return 'Perlu pemeriksaan';
    default: return status;
  }
}

String _adminPaymentStatusLabel(String status) {
  switch (status) {
    case 'pending': return 'Belum dibayar';
    case 'paid':
    case 'success':
    case 'settlement': return 'Berhasil';
    case 'failed': return 'Gagal';
    case 'expired': return 'Kedaluwarsa';
    case 'cancelled': return 'Dibatalkan';
    case 'paid_after_cancellation': return 'Dibayar setelah pembatalan';
    case 'payment_review': return 'Perlu pemeriksaan';
    default: return status;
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
    super.key,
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