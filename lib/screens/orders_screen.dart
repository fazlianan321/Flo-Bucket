
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';

import '../theme/app_theme.dart';
import '../utils/currency_formatter.dart';

class OrdersScreen extends StatelessWidget {
  const OrdersScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final user = FirebaseAuth.instance.currentUser;

    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        backgroundColor: AppColors.background,
        surfaceTintColor: Colors.transparent,
        titleSpacing: 22,
        title: const Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'My Orders',
              style: TextStyle(
                color: AppColors.text,
                fontSize: 23,
                fontWeight: FontWeight.w800,
                letterSpacing: -0.5,
              ),
            ),
            SizedBox(height: 3),
            Text(
              'Setiap pesanan, cerita yang istimewa',
              style: TextStyle(
                color: AppColors.muted,
                fontSize: 10,
                fontWeight: FontWeight.normal,
              ),
            ),
          ],
        ),
      ),
      body: SafeArea(
        top: false,
        child: user == null
            ? const _NotLoggedIn()
            : StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
                stream: FirebaseFirestore.instance
                    .collection('orders')
                    .where('userId', isEqualTo: user.uid)
                    .snapshots(),
                builder: (context, snapshot) {
                  if (snapshot.hasError) {
                    return _OrderError(
                      onRetry: () {},
                    );
                  }

                  if (snapshot.connectionState ==
                          ConnectionState.waiting &&
                      !snapshot.hasData) {
                    return const Center(
                      child: CircularProgressIndicator(
                        color: AppColors.pinkDark,
                      ),
                    );
                  }

                  final documents =
                      snapshot.data?.docs.toList() ?? [];

                  documents.sort((a, b) {
                    final dateA = _dateFrom(a.data()['createdAt']);
                    final dateB = _dateFrom(b.data()['createdAt']);

                    return dateB.compareTo(dateA);
                  });

                  return LayoutBuilder(
                    builder: (context, constraints) {
                      final maxWidth =
                          constraints.maxWidth >= 900 ? 850.0 : 650.0;

                      return Center(
                        child: ConstrainedBox(
                          constraints: BoxConstraints(
                            maxWidth: maxWidth,
                          ),
                          child: documents.isEmpty
                              ? const _EmptyOrders()
                              : _OrdersList(
                                  orders: documents,
                                ),
                        ),
                      );
                    },
                  );
                },
              ),
      ),
    );
  }
}

// ============================================================
// ORDERS LIST
// ============================================================

class _OrdersList extends StatelessWidget {
  final List<QueryDocumentSnapshot<Map<String, dynamic>>> orders;

  const _OrdersList({
    required this.orders,
  });

  @override
  Widget build(BuildContext context) {
    final totalOrders = orders.length;

    return ListView(
      physics: const BouncingScrollPhysics(),
      padding: const EdgeInsets.fromLTRB(20, 16, 20, 30),
      children: [
        _OrdersBanner(
          totalOrders: totalOrders,
        ),
        const SizedBox(height: 25),
        Row(
          children: [
            const Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Riwayat Pesanan',
                    style: TextStyle(
                      color: AppColors.text,
                      fontSize: 18,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                  SizedBox(height: 5),
                  Text(
                    'Pantau semua pesanan bunga favoritmu.',
                    style: TextStyle(
                      color: AppColors.muted,
                      fontSize: 11,
                    ),
                  ),
                ],
              ),
            ),
            Container(
              padding: const EdgeInsets.symmetric(
                horizontal: 12,
                vertical: 8,
              ),
              decoration: BoxDecoration(
                color: AppColors.pinkLight,
                borderRadius: BorderRadius.circular(12),
              ),
              child: Text(
                '$totalOrders Pesanan',
                style: const TextStyle(
                  color: AppColors.pinkDark,
                  fontSize: 11,
                  fontWeight: FontWeight.w800,
                ),
              ),
            ),
          ],
        ),
        const SizedBox(height: 18),

        ...orders.asMap().entries.map((entry) {
          final index = entry.key;
          final order = entry.value;

          return TweenAnimationBuilder<double>(
            key: ValueKey(order.id),
            tween: Tween(begin: 0, end: 1),
            duration: Duration(
              milliseconds: 400 + (index * 100),
            ),
            curve: Curves.easeOutCubic,
            builder: (context, value, child) {
              return Opacity(
                opacity: value,
                child: Transform.translate(
                  offset: Offset(0, 18 * (1 - value)),
                  child: child,
                ),
              );
            },
            child: Padding(
              padding: const EdgeInsets.only(bottom: 15),
              child: _OrderCard(
                orderId: order.id,
                data: order.data(),
              ),
            ),
          );
        }),
      ],
    );
  }
}

// ============================================================
// PREMIUM BANNER
// ============================================================

class _OrdersBanner extends StatelessWidget {
  final int totalOrders;

  const _OrdersBanner({
    required this.totalOrders,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [
            Color(0xFFF8E3EA),
            Color(0xFFFFF5EE),
          ],
        ),
        borderRadius: BorderRadius.circular(23),
      ),
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  'A little love,',
                  style: TextStyle(
                    color: AppColors.roseGold,
                    fontSize: 12,
                    fontStyle: FontStyle.italic,
                  ),
                ),
                const SizedBox(height: 5),
                const Text(
                  'on its way to you.',
                  style: TextStyle(
                    color: AppColors.text,
                    fontSize: 19,
                    fontWeight: FontWeight.w800,
                    height: 1.25,
                  ),
                ),
                const SizedBox(height: 9),
                Text(
                  '$totalOrders pesanan tersimpan dalam '
                  'perjalanan bunga spesialmu.',
                  style: TextStyle(
                    color: AppColors.text.withValues(alpha: 0.72),
                    fontSize: 11,
                    height: 1.6,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(width: 10),
          Container(
            width: 74,
            height: 88,
            decoration: BoxDecoration(
              color: Colors.white.withValues(alpha: 0.7),
              borderRadius: BorderRadius.circular(20),
            ),
            child: const Icon(
              Icons.local_florist_rounded,
              size: 43,
              color: AppColors.pinkDark,
            ),
          ),
        ],
      ),
    );
  }
}

// ============================================================
// ORDER CARD
// ============================================================

class _OrderCard extends StatelessWidget {
  final String orderId;
  final Map<String, dynamic> data;

  const _OrderCard({
    required this.orderId,
    required this.data,
  });

  @override
  Widget build(BuildContext context) {
    final items = _getOrderItems(data['items']);
    final total = _toInt(data['total']);
    final orderStatus = data['orderStatus']?.toString() ?? 'pending';
    final paymentStatus =
        data['paymentStatus']?.toString() ?? 'pending';

    final createdAt = _dateFrom(data['createdAt']);

    return Container(
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(21),
        border: Border.all(
          color: AppColors.divider,
        ),
        boxShadow: [
          BoxShadow(
            color: AppColors.text.withValues(alpha: 0.025),
            blurRadius: 16,
            offset: const Offset(0, 5),
          ),
        ],
      ),
      child: Theme(
        data: Theme.of(context).copyWith(
          dividerColor: Colors.transparent,
          splashColor: AppColors.pinkLight.withValues(alpha: 0.3),
          highlightColor: Colors.transparent,
        ),
        child: ExpansionTile(
          tilePadding: const EdgeInsets.fromLTRB(16, 12, 16, 12),
          childrenPadding: const EdgeInsets.fromLTRB(16, 0, 16, 17),
          iconColor: AppColors.pinkDark,
          collapsedIconColor: AppColors.muted,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(21),
          ),
          collapsedShape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(21),
          ),
          title: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  const Icon(
                    Icons.receipt_long_rounded,
                    color: AppColors.roseGold,
                    size: 17,
                  ),
                  const SizedBox(width: 7),
                  const Text(
                    'ORDER ID',
                    style: TextStyle(
                      color: AppColors.muted,
                      fontSize: 9,
                      fontWeight: FontWeight.w800,
                      letterSpacing: 1,
                    ),
                  ),
                  const Spacer(),
                  Text(
                    _formatDate(createdAt),
                    style: const TextStyle(
                      color: AppColors.muted,
                      fontSize: 10,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 9),
              Text(
                _shortOrderId(orderId),
                style: const TextStyle(
                  color: AppColors.text,
                  fontSize: 13,
                  fontWeight: FontWeight.w800,
                  letterSpacing: 0.2,
                ),
              ),
              const SizedBox(height: 13),
              Wrap(
                spacing: 7,
                runSpacing: 7,
                children: [
                  _StatusBadge(
                    label: _orderStatusLabel(orderStatus),
                    color: _orderStatusColor(orderStatus),
                  ),
                  _StatusBadge(
                    label: _paymentStatusLabel(paymentStatus),
                    color: _paymentStatusColor(paymentStatus),
                  ),
                ],
              ),
              const SizedBox(height: 14),
              Row(
                children: [
                  Expanded(
                    child: Text(
                      '${items.length} jenis produk',
                      style: const TextStyle(
                        color: AppColors.muted,
                        fontSize: 10,
                      ),
                    ),
                  ),
                  Text(
                    formatRupiah(total),
                    style: const TextStyle(
                      color: AppColors.pinkDark,
                      fontSize: 16,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                ],
              ),
            ],
          ),
          children: [
            const Divider(
              color: AppColors.divider,
              height: 1,
            ),
            const SizedBox(height: 15),
            const Align(
              alignment: Alignment.centerLeft,
              child: Text(
                'Detail Produk',
                style: TextStyle(
                  color: AppColors.text,
                  fontSize: 13,
                  fontWeight: FontWeight.w800,
                ),
              ),
            ),
            const SizedBox(height: 12),

            if (items.isEmpty)
              const Text(
                'Detail produk tidak tersedia.',
                style: TextStyle(
                  color: AppColors.muted,
                  fontSize: 11,
                ),
              ),

            ...items.map((item) {
              return _OrderProductItem(
                item: item,
              );
            }),

            const SizedBox(height: 14),
            const Divider(
              color: AppColors.divider,
              height: 1,
            ),
            const SizedBox(height: 13),

            _DetailRow(
              label: 'Nama penerima',
              value: data['customerName']?.toString() ?? '-',
            ),
            const SizedBox(height: 9),
            _DetailRow(
              label: 'Nomor telepon',
              value: data['phone']?.toString() ?? '-',
            ),
            const SizedBox(height: 9),
            _DetailRow(
              label: 'Alamat pengiriman',
              value: data['address']?.toString() ?? '-',
            ),
            if ((data['note']?.toString() ?? '').trim().isNotEmpty) ...[
              const SizedBox(height: 9),
              _DetailRow(
                label: 'Catatan',
                value: data['note'].toString(),
              ),
            ],
            const SizedBox(height: 16),
            Container(
              padding: const EdgeInsets.all(13),
              decoration: BoxDecoration(
                color: AppColors.pinkLight.withValues(alpha: 0.45),
                borderRadius: BorderRadius.circular(13),
              ),
              child: Column(
                children: [
                  _DetailRow(
                    label: 'Subtotal',
                    value: formatRupiah(_toInt(data['subtotal'])),
                  ),
                  const SizedBox(height: 8),
                  _DetailRow(
                    label: 'Ongkos kirim',
                    value: formatRupiah(
                      _toInt(data['shippingCost']),
                    ),
                  ),
                  const Divider(
                    color: AppColors.divider,
                    height: 20,
                  ),
                  _DetailRow(
                    label: 'Total pembayaran',
                    value: formatRupiah(total),
                    isTotal: true,
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

// ============================================================
// ORDER PRODUCT ITEM
// ============================================================

class _OrderProductItem extends StatelessWidget {
  final Map<String, dynamic> item;

  const _OrderProductItem({
    required this.item,
  });

  @override
  Widget build(BuildContext context) {
    final name = item['name']?.toString() ?? 'Produk';
    final category = item['category']?.toString() ?? 'Bunga';
    final image = item['image']?.toString() ?? '';
    final price = _toInt(item['price']);
    final quantity = _toInt(item['quantity']);

    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: Row(
        children: [
          ClipRRect(
            borderRadius: BorderRadius.circular(11),
            child: image.isNotEmpty
                ? Image.network(
                    image,
                    width: 57,
                    height: 65,
                    fit: BoxFit.cover,
                    errorBuilder: (context, error, stackTrace) {
                      return _ProductImagePlaceholder();
                    },
                  )
                : _ProductImagePlaceholder(),
          ),
          const SizedBox(width: 11),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  category,
                  style: const TextStyle(
                    color: AppColors.roseGold,
                    fontSize: 9,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  name,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    color: AppColors.text,
                    fontSize: 12,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  '$quantity x ${formatRupiah(price)}',
                  style: const TextStyle(
                    color: AppColors.muted,
                    fontSize: 10,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(width: 8),
          Text(
            formatRupiah(price * quantity),
            style: const TextStyle(
              color: AppColors.pinkDark,
              fontSize: 11,
              fontWeight: FontWeight.w800,
            ),
          ),
        ],
      ),
    );
  }
}

class _ProductImagePlaceholder extends StatelessWidget {
  const _ProductImagePlaceholder();

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 57,
      height: 65,
      color: AppColors.ivory,
      alignment: Alignment.center,
      child: const Icon(
        Icons.local_florist_rounded,
        color: AppColors.pinkDark,
        size: 25,
      ),
    );
  }
}

// ============================================================
// STATUS BADGE
// ============================================================

class _StatusBadge extends StatelessWidget {
  final String label;
  final Color color;

  const _StatusBadge({
    required this.label,
    required this.color,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(
        horizontal: 10,
        vertical: 6,
      ),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.10),
        borderRadius: BorderRadius.circular(9),
      ),
      child: Text(
        label,
        style: TextStyle(
          color: color,
          fontSize: 9,
          fontWeight: FontWeight.w800,
        ),
      ),
    );
  }
}

// ============================================================
// DETAIL ROW
// ============================================================

class _DetailRow extends StatelessWidget {
  final String label;
  final String value;
  final bool isTotal;

  const _DetailRow({
    required this.label,
    required this.value,
    this.isTotal = false,
  });

  @override
  Widget build(BuildContext context) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Expanded(
          child: Text(
            label,
            style: TextStyle(
              color: isTotal ? AppColors.text : AppColors.muted,
              fontSize: isTotal ? 11 : 10,
              fontWeight: isTotal ? FontWeight.w800 : FontWeight.w500,
            ),
          ),
        ),
        const SizedBox(width: 12),
        Flexible(
          child: Text(
            value,
            textAlign: TextAlign.end,
            style: TextStyle(
              color: isTotal ? AppColors.pinkDark : AppColors.text,
              fontSize: isTotal ? 13 : 10,
              fontWeight: FontWeight.w800,
              height: 1.5,
            ),
          ),
        ),
      ],
    );
  }
}

// ============================================================
// EMPTY STATE
// ============================================================

class _EmptyOrders extends StatelessWidget {
  const _EmptyOrders();

  @override
  Widget build(BuildContext context) {
    return SingleChildScrollView(
      physics: const BouncingScrollPhysics(),
      padding: const EdgeInsets.fromLTRB(22, 16, 22, 28),
      child: Column(
        children: [
          const _OrdersBanner(
            totalOrders: 0,
          ),
          const SizedBox(height: 28),
          Container(
            width: double.infinity,
            padding: const EdgeInsets.fromLTRB(22, 30, 22, 28),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(24),
              border: Border.all(
                color: AppColors.divider,
              ),
              boxShadow: [
                BoxShadow(
                  color: AppColors.text.withValues(alpha: 0.025),
                  blurRadius: 20,
                  offset: const Offset(0, 7),
                ),
              ],
            ),
            child: Column(
              children: [
                TweenAnimationBuilder<double>(
                  tween: Tween(begin: 0.8, end: 1),
                  duration: const Duration(milliseconds: 700),
                  curve: Curves.elasticOut,
                  builder: (context, value, child) {
                    return Transform.scale(
                      scale: value,
                      child: child,
                    );
                  },
                  child: Stack(
                    alignment: Alignment.center,
                    children: [
                      Container(
                        width: 144,
                        height: 144,
                        decoration: BoxDecoration(
                          color: AppColors.pinkLight.withValues(
                            alpha: 0.65,
                          ),
                          shape: BoxShape.circle,
                        ),
                      ),
                      Container(
                        width: 108,
                        height: 108,
                        decoration: const BoxDecoration(
                          color: Colors.white,
                          shape: BoxShape.circle,
                        ),
                      ),
                      const Icon(
                        Icons.receipt_long_rounded,
                        size: 52,
                        color: AppColors.pinkDark,
                      ),
                      Positioned(
                        top: 17,
                        right: 10,
                        child: Container(
                          width: 31,
                          height: 31,
                          decoration: const BoxDecoration(
                            color: AppColors.green,
                            shape: BoxShape.circle,
                          ),
                          child: const Icon(
                            Icons.favorite_rounded,
                            color: Colors.white,
                            size: 16,
                          ),
                        ),
                      ),
                      Positioned(
                        bottom: 15,
                        left: 8,
                        child: Container(
                          width: 27,
                          height: 27,
                          decoration: const BoxDecoration(
                            color: AppColors.roseGold,
                            shape: BoxShape.circle,
                          ),
                          child: const Icon(
                            Icons.spa_rounded,
                            color: Colors.white,
                            size: 14,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 24),
                const Text(
                  'Belum Ada Pesanan',
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    color: AppColors.text,
                    fontSize: 20,
                    fontWeight: FontWeight.w800,
                    letterSpacing: -0.3,
                  ),
                ),
                const SizedBox(height: 10),
                const Text(
                  'Belum ada bunga yang kamu pesan. '
                  'Temukan buket cantik untuk orang tersayang '
                  'dan momen yang ingin kamu rayakan.',
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    color: AppColors.muted,
                    fontSize: 12,
                    height: 1.8,
                  ),
                ),
                const SizedBox(height: 24),
                SizedBox(
                  width: double.infinity,
                  height: 49,
                  child: FilledButton.icon(
                    onPressed: () {
                      Navigator.maybePop(context);
                    },
                    icon: const Icon(
                      Icons.local_florist_rounded,
                      size: 18,
                    ),
                    label: const Text('Mulai Berbelanja'),
                    style: FilledButton.styleFrom(
                      backgroundColor: AppColors.pinkDark,
                      foregroundColor: Colors.white,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(14),
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 26),
          const Align(
            alignment: Alignment.centerLeft,
            child: Text(
              'Bagaimana Pesanan Diproses?',
              style: TextStyle(
                color: AppColors.text,
                fontSize: 15,
                fontWeight: FontWeight.w800,
              ),
            ),
          ),
          const SizedBox(height: 15),
          const _OrderStep(
            number: '01',
            icon: Icons.shopping_bag_outlined,
            title: 'Pilih bunga favorit',
            description:
                'Temukan bunga atau buket yang sesuai dengan momenmu.',
          ),
          const _OrderStep(
            number: '02',
            icon: Icons.receipt_long_outlined,
            title: 'Konfirmasi pesanan',
            description:
                'Periksa produk dan detail pesanan sebelum melanjutkan.',
          ),
          const _OrderStep(
            number: '03',
            icon: Icons.local_shipping_outlined,
            title: 'Bunga siap dikirim',
            description:
                'Pantau informasi pesanan dan pengiriman melalui '
                'halaman ini.',
            isLast: true,
          ),
        ],
      ),
    );
  }
}

// ============================================================
// ORDER STEPS
// ============================================================

class _OrderStep extends StatelessWidget {
  final String number;
  final IconData icon;
  final String title;
  final String description;
  final bool isLast;

  const _OrderStep({
    required this.number,
    required this.icon,
    required this.title,
    required this.description,
    this.isLast = false,
  });

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 13),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Column(
            children: [
              Container(
                width: 43,
                height: 43,
                decoration: BoxDecoration(
                  color: AppColors.pinkLight,
                  borderRadius: BorderRadius.circular(14),
                ),
                child: Icon(
                  icon,
                  color: AppColors.pinkDark,
                  size: 21,
                ),
              ),
              if (!isLast)
                Container(
                  width: 1,
                  height: 30,
                  margin: const EdgeInsets.symmetric(vertical: 5),
                  color: AppColors.divider,
                ),
            ],
          ),
          const SizedBox(width: 13),
          Expanded(
            child: Padding(
              padding: const EdgeInsets.only(top: 3),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'LANGKAH $number',
                    style: const TextStyle(
                      color: AppColors.roseGold,
                      fontSize: 9,
                      fontWeight: FontWeight.w700,
                      letterSpacing: 1,
                    ),
                  ),
                  const SizedBox(height: 5),
                  Text(
                    title,
                    style: const TextStyle(
                      color: AppColors.text,
                      fontSize: 13,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    description,
                    style: const TextStyle(
                      color: AppColors.muted,
                      fontSize: 11,
                      height: 1.6,
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

// ============================================================
// EMPTY / ERROR / LOGIN
// ============================================================

class _NotLoggedIn extends StatelessWidget {
  const _NotLoggedIn();

  @override
  Widget build(BuildContext context) {
    return const Center(
      child: Padding(
        padding: EdgeInsets.all(28),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(
              Icons.lock_outline_rounded,
              size: 55,
              color: AppColors.pinkDark,
            ),
            SizedBox(height: 16),
            Text(
              'Login Diperlukan',
              style: TextStyle(
                color: AppColors.text,
                fontSize: 19,
                fontWeight: FontWeight.w800,
              ),
            ),
            SizedBox(height: 8),
            Text(
              'Silakan login untuk melihat riwayat pesananmu.',
              textAlign: TextAlign.center,
              style: TextStyle(
                color: AppColors.muted,
                fontSize: 12,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _OrderError extends StatelessWidget {
  final VoidCallback onRetry;

  const _OrderError({
    required this.onRetry,
  });

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(28),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Icon(
              Icons.cloud_off_rounded,
              size: 48,
              color: AppColors.pinkDark,
            ),
            const SizedBox(height: 15),
            const Text(
              'Pesanan Belum Bisa Dimuat',
              textAlign: TextAlign.center,
              style: TextStyle(
                color: AppColors.text,
                fontSize: 17,
                fontWeight: FontWeight.w800,
              ),
            ),
            const SizedBox(height: 8),
            const Text(
              'Periksa koneksi internet dan Firestore Rules '
              'kemudian coba kembali.',
              textAlign: TextAlign.center,
              style: TextStyle(
                color: AppColors.muted,
                fontSize: 12,
                height: 1.6,
              ),
            ),
            const SizedBox(height: 18),
            FilledButton(
              onPressed: onRetry,
              style: FilledButton.styleFrom(
                backgroundColor: AppColors.pinkDark,
              ),
              child: const Text('Coba lagi'),
            ),
          ],
        ),
      ),
    );
  }
}

// ============================================================
// DATA HELPERS
// ============================================================

List<Map<String, dynamic>> _getOrderItems(dynamic value) {
  if (value is! List) return [];

  return value
      .whereType<Map>()
      .map((item) => Map<String, dynamic>.from(item))
      .toList();
}

int _toInt(dynamic value) {
  if (value is num) return value.toInt();
  return int.tryParse(value?.toString() ?? '') ?? 0;
}

DateTime _dateFrom(dynamic value) {
  if (value is Timestamp) {
    return value.toDate();
  }

  if (value is DateTime) {
    return value;
  }

  return DateTime.fromMillisecondsSinceEpoch(0);
}

String _formatDate(DateTime date) {
  if (date.millisecondsSinceEpoch == 0) {
    return 'Tanggal tidak tersedia';
  }

  const months = [
    'Jan', 'Feb', 'Mar', 'Apr',
    'Mei', 'Jun', 'Jul', 'Agu',
    'Sep', 'Okt', 'Nov', 'Des',
  ];

  return '${date.day} ${months[date.month - 1]} ${date.year}';
}

String _shortOrderId(String id) {
  if (id.length <= 14) return id;
  return '${id.substring(0, 8)}...${id.substring(id.length - 4)}';
}

String _orderStatusLabel(String status) {
  switch (status.toLowerCase()) {
    case 'pending':
      return 'Menunggu';
    case 'processing':
      return 'Diproses';
    case 'shipped':
      return 'Dikirim';
    case 'delivered':
      return 'Selesai';
    case 'cancelled':
      return 'Dibatalkan';
    default:
      return status;
  }
}

Color _orderStatusColor(String status) {
  switch (status.toLowerCase()) {
    case 'pending':
      return const Color(0xFFB88742);
    case 'processing':
      return const Color(0xFF6485B5);
    case 'shipped':
      return const Color(0xFF6485B5);
    case 'delivered':
      return AppColors.green;
    case 'cancelled':
      return AppColors.error;
    default:
      return AppColors.muted;
  }
}

String _paymentStatusLabel(String status) {
  switch (status.toLowerCase()) {
    case 'pending':
      return 'Belum Dibayar';
    case 'paid':
      return 'Sudah Dibayar';
    case 'failed':
      return 'Gagal';
    case 'expired':
      return 'Kedaluwarsa';
    case 'refunded':
      return 'Dikembalikan';
    default:
      return status;
  }
}

Color _paymentStatusColor(String status) {
  switch (status.toLowerCase()) {
    case 'paid':
      return AppColors.green;
    case 'pending':
      return const Color(0xFFB88742);
    case 'failed':
    case 'expired':
      return AppColors.error;
    case 'refunded':
      return const Color(0xFF6485B5);
    default:
      return AppColors.muted;
  }
}
