
import 'dart:convert';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;

import '../theme/app_theme.dart';
import '../utils/currency_formatter.dart';
import 'payment_screen.dart';

class OrdersScreen extends StatefulWidget {
  const OrdersScreen({super.key});

  @override
  State<OrdersScreen> createState() => _OrdersScreenState();
}


class _OrdersScreenState extends State<OrdersScreen> {
  String _selectedFilter = 'Semua';
  int _refreshKey = 0;

  static const List<String> _filters = [
    'Semua',
    'Belum Dibayar',
    'Diproses',
    'Dikirim',
    'Siap Diambil',
    'Selesai',
    'Dibatalkan',
  ];

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        backgroundColor: AppColors.background,
        surfaceTintColor: Colors.transparent,
        elevation: 0,
        titleSpacing: 22,
        title: const Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'My Orders',
              style: TextStyle(
                color: AppColors.text,
                fontSize: 23,
                fontWeight: FontWeight.w900,
                letterSpacing: -0.7,
              ),
            ),
            SizedBox(height: 3),
            Text(
              'Pantau perjalanan pesanan spesialmu',
              style: TextStyle(
                color: AppColors.muted,
                fontSize: 10,
              ),
            ),
          ],
        ),
        // Tombol refresh manual sudah dihapus.
      ),
      body: SafeArea(
        top: false,
        child: StreamBuilder<User?>(
          // Mendengarkan perubahan login/logout Firebase secara realtime.
          stream: FirebaseAuth.instance.userChanges(),
          initialData: FirebaseAuth.instance.currentUser,
          builder: (context, authSnapshot) {
            if (authSnapshot.hasError) {
              return const _OrderError();
            }

            final user = authSnapshot.data;

            if (user == null) {
              return const _NotLoggedIn();
            }

            // User sudah login: langsung dengarkan pesanan miliknya.
            return StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
              key: ValueKey('${user.uid}_$_refreshKey'),
              stream: FirebaseFirestore.instance
                  .collection('orders')
                  .where('userId', isEqualTo: user.uid)
                  .snapshots(),
              builder: (context, snapshot) {
                if (snapshot.hasError) {
                  return _OrderError(
                    onRetry: () {
                      setState(() => _refreshKey++);
                    },
                  );
                }

                if (!snapshot.hasData) {
                  return const _LoadingOrders();
                }

                final orders = snapshot.data!.docs.toList();

                orders.sort((a, b) {
                  return _dateFrom(b.data()['createdAt'])
                      .compareTo(_dateFrom(a.data()['createdAt']));
                });

                return LayoutBuilder(
                  builder: (context, constraints) {
                    final maxWidth =
                        constraints.maxWidth >= 1100 ? 1000.0 : 850.0;

                    return Center(
                      child: ConstrainedBox(
                        constraints: BoxConstraints(
                          maxWidth: maxWidth,
                        ),
                        child: orders.isEmpty
                            ? const _EmptyOrders()
                            : _OrdersContent(
                                orders: orders,
                                selectedFilter: _selectedFilter,
                                filters: _filters,
                                onFilterChanged: (value) {
                                  setState(() {
                                    _selectedFilter = value;
                                  });
                                },
                              ),
                      ),
                    );
                  },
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

class _OrdersContent extends StatelessWidget {
  final List<QueryDocumentSnapshot<Map<String, dynamic>>> orders;
  final String selectedFilter;
  final List<String> filters;
  final ValueChanged<String> onFilterChanged;

  const _OrdersContent({
    required this.orders,
    required this.selectedFilter,
    required this.filters,
    required this.onFilterChanged,
  });

  @override
  Widget build(BuildContext context) {
    // Total pesanan hanya menghitung transaksi yang pembayarannya berhasil.
    // Pesanan belum dibayar dan pesanan yang dibatalkan tidak masuk hitungan.
    final paidOrdersCount = orders.where((doc) {
      final data = doc.data();
      final payment = _paymentStatus(data);
      final status = _orderStatus(data);
      final cancelled = status == 'cancelled' ||
          status == 'canceled' ||
          payment == 'cancelled' ||
          payment == 'canceled';
      final paid = ['paid', 'success', 'settlement', 'completed']
              .contains(payment) ||
          ['paid', 'success', 'settlement'].contains(status);
      return paid && !cancelled;
    }).length;

    final unpaid = orders.where((doc) {
      final payment = _paymentStatus(doc.data());
      return payment == 'pending' ||
          payment == 'failed' ||
          payment == 'expired';
    }).length;

    final completed = orders.where((doc) {
      return _orderStatus(doc.data()) == 'completed' ||
          _orderStatus(doc.data()) == 'delivered';
    }).length;

    final filteredOrders = orders.where((doc) {
      final data = doc.data();
      final payment = _paymentStatus(data);
      final status = _orderStatus(data);

      switch (selectedFilter) {
        case 'Belum Dibayar':
          return payment == 'pending' ||
              payment == 'failed' ||
              payment == 'expired';
        case 'Diproses':
          return status == 'processing';
        case 'Dikirim':
          return status == 'shipped';
        case 'Siap Diambil':
          return status == 'ready_for_pickup';
        case 'Selesai':
          return status == 'completed' || status == 'delivered';
        case 'Dibatalkan':
          return status == 'cancelled';
        default:
          return true;
      }
    }).toList();

    return ListView(
      physics: const BouncingScrollPhysics(),
      padding: const EdgeInsets.fromLTRB(20, 14, 20, 35),
      children: [
        _OrdersHero(
          total: paidOrdersCount,
          unpaid: unpaid,
          completed: completed,
        ),
        const SizedBox(height: 25),

        Row(
          children: [
            const Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Pesanan Saya',
                    style: TextStyle(
                      color: AppColors.text,
                      fontSize: 19,
                      fontWeight: FontWeight.w900,
                    ),
                  ),
                  SizedBox(height: 4),
                  Text(
                    'Semua transaksi dan perjalanan pesananmu.',
                    style: TextStyle(
                      color: AppColors.muted,
                      fontSize: 10,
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
                '$paidOrdersCount Pesanan',
                style: const TextStyle(
                  color: AppColors.pinkDark,
                  fontSize: 10,
                  fontWeight: FontWeight.w900,
                ),
              ),
            ),
          ],
        ),
        const SizedBox(height: 17),

        // FILTER
        SizedBox(
          height: 42,
          child: ListView.separated(
            scrollDirection: Axis.horizontal,
            physics: const BouncingScrollPhysics(),
            itemCount: filters.length,
            separatorBuilder: (_, __) => const SizedBox(width: 8),
            itemBuilder: (context, index) {
              final filter = filters[index];
              final selected = selectedFilter == filter;

              return AnimatedContainer(
                duration: const Duration(milliseconds: 220),
                curve: Curves.easeOutCubic,
                child: Material(
                  color: selected ? AppColors.pinkDark : Colors.white,
                  borderRadius: BorderRadius.circular(13),
                  child: InkWell(
                    borderRadius: BorderRadius.circular(13),
                    onTap: () => onFilterChanged(filter),
                    child: Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 15,
                        vertical: 10,
                      ),
                      decoration: BoxDecoration(
                        borderRadius: BorderRadius.circular(13),
                        border: Border.all(
                          color: selected
                              ? AppColors.pinkDark
                              : AppColors.divider,
                        ),
                      ),
                      child: Center(
                        child: Text(
                          filter,
                          style: TextStyle(
                            color: selected
                                ? Colors.white
                                : AppColors.muted,
                            fontSize: 10,
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
              );
            },
          ),
        ),
        const SizedBox(height: 18),

        AnimatedSwitcher(
          duration: const Duration(milliseconds: 300),
          switchInCurve: Curves.easeOutCubic,
          switchOutCurve: Curves.easeInCubic,
          child: filteredOrders.isEmpty
              ? _FilteredEmpty(
                  key: ValueKey(selectedFilter),
                  filter: selectedFilter,
                )
              : Column(
                  key: ValueKey(selectedFilter),
                  children: filteredOrders.asMap().entries.map((entry) {
                    return TweenAnimationBuilder<double>(
                      key: ValueKey(entry.value.id),
                      tween: Tween(begin: 0, end: 1),
                      duration: Duration(
                        milliseconds: 350 + (entry.key * 65),
                      ),
                      curve: Curves.easeOutCubic,
                      builder: (context, value, child) {
                        return Opacity(
                          opacity: value,
                          child: Transform.translate(
                            offset: Offset(0, 15 * (1 - value)),
                            child: child,
                          ),
                        );
                      },
                      child: Padding(
                        padding: const EdgeInsets.only(bottom: 15),
                        child: _OrderCard(
                          orderId: entry.value.id,
                          data: entry.value.data(),
                        ),
                      ),
                    );
                  }).toList(),
                ),
        ),
      ],
    );
  }
}

// ============================================================
// HERO
// ============================================================

class _OrdersHero extends StatelessWidget {
  final int total;
  final int unpaid;
  final int completed;

  const _OrdersHero({
    required this.total,
    required this.unpaid,
    required this.completed,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(21),
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [
            Color(0xFFF8E3EA),
            Color(0xFFFFF6F0),
            Color(0xFFF7EAE5),
          ],
        ),
        borderRadius: BorderRadius.circular(25),
        border: Border.all(
          color: Colors.white.withValues(alpha: 0.8),
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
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
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    const SizedBox(height: 5),
                    const Text(
                      'Every order tells\na beautiful story.',
                      style: TextStyle(
                        color: AppColors.text,
                        fontSize: 21,
                        height: 1.25,
                        fontWeight: FontWeight.w900,
                        letterSpacing: -0.6,
                      ),
                    ),
                    const SizedBox(height: 9),
                    Text(
                      'Pantau setiap pesanan bunga favoritmu '
                      'dalam satu tempat.',
                      style: TextStyle(
                        color: AppColors.text.withValues(alpha: 0.7),
                        fontSize: 10,
                        height: 1.6,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 10),
              TweenAnimationBuilder<double>(
                tween: Tween(begin: 0.85, end: 1),
                duration: const Duration(milliseconds: 800),
                curve: Curves.elasticOut,
                builder: (context, value, child) {
                  return Transform.scale(
                    scale: value,
                    child: child,
                  );
                },
                child: Container(
                  width: 78,
                  height: 90,
                  decoration: BoxDecoration(
                    color: Colors.white.withValues(alpha: 0.8),
                    borderRadius: BorderRadius.circular(23),
                  ),
                  child: const Icon(
                    Icons.local_florist_rounded,
                    color: AppColors.pinkDark,
                    size: 45,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 21),
          Row(
            children: [
              Expanded(
                child: _HeroStat(
                  label: 'Total Pesanan',
                  value: '$total',
                  icon: Icons.receipt_long_rounded,
                ),
              ),
              const SizedBox(width: 9),
              Expanded(
                child: _HeroStat(
                  label: 'Belum Dibayar',
                  value: '$unpaid',
                  icon: Icons.schedule_rounded,
                ),
              ),
              const SizedBox(width: 9),
              Expanded(
                child: _HeroStat(
                  label: 'Selesai',
                  value: '$completed',
                  icon: Icons.check_circle_outline_rounded,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _HeroStat extends StatelessWidget {
  final String label;
  final String value;
  final IconData icon;

  const _HeroStat({
    required this.label,
    required this.value,
    required this.icon,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(
        horizontal: 9,
        vertical: 12,
      ),
      decoration: BoxDecoration(
        color: Colors.white.withValues(alpha: 0.75),
        borderRadius: BorderRadius.circular(14),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(icon, color: AppColors.pinkDark, size: 17),
          const SizedBox(height: 8),
          Text(
            value,
            style: const TextStyle(
              color: AppColors.text,
              fontSize: 18,
              fontWeight: FontWeight.w900,
            ),
          ),
          const SizedBox(height: 2),
          Text(
            label,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: const TextStyle(
              color: AppColors.muted,
              fontSize: 8,
              fontWeight: FontWeight.w600,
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
    final payment = _paymentStatus(data);
    final status = _orderStatus(data);
    final createdAt = _dateFrom(data['createdAt']);

    final canPay = ![
          'paid',
          'cancelled',
          'paid_after_cancellation',
        ].contains(payment) &&
        ![
          'cancelled',
          'completed',
          'delivered',
          'payment_review',
        ].contains(status);

    final canCancel = [
          'pending',
          'failed',
          'expired',
        ].contains(payment) &&
        ![
          'cancelled',
          'processing',
          'shipped',
          'ready_for_pickup',
          'delivered',
          'completed',
          'payment_review',
        ].contains(status);

    return Container(
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(22),
        border: Border.all(color: AppColors.divider),
        boxShadow: [
          BoxShadow(
            color: AppColors.text.withValues(alpha: 0.035),
            blurRadius: 20,
            offset: const Offset(0, 6),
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
          tilePadding: const EdgeInsets.fromLTRB(16, 13, 16, 13),
          childrenPadding: const EdgeInsets.fromLTRB(16, 0, 16, 17),
          iconColor: AppColors.pinkDark,
          collapsedIconColor: AppColors.muted,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(22),
          ),
          collapsedShape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(22),
          ),
          title: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  const Icon(
                    Icons.receipt_long_rounded,
                    color: AppColors.roseGold,
                    size: 16,
                  ),
                  const SizedBox(width: 7),
                  const Text(
                    'ORDER ID',
                    style: TextStyle(
                      color: AppColors.muted,
                      fontSize: 9,
                      fontWeight: FontWeight.w900,
                      letterSpacing: 1,
                    ),
                  ),
                  const Spacer(),
                  Flexible(
                    child: Text(
                      _formatDate(createdAt),
                      textAlign: TextAlign.end,
                      style: const TextStyle(
                        color: AppColors.muted,
                        fontSize: 9,
                      ),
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
                  fontWeight: FontWeight.w900,
                  letterSpacing: 0.2,
                ),
              ),
              const SizedBox(height: 12),
              Wrap(
                spacing: 7,
                runSpacing: 7,
                children: [
                  _StatusBadge(
                    label: _orderStatusLabel(status, payment),
                    color: _orderStatusColor(status, payment),
                  ),
                  _StatusBadge(
                    label: _paymentStatusLabel(payment),
                    color: _paymentStatusColor(payment),
                  ),
                ],
              ),
              const SizedBox(height: 13),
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
                      fontWeight: FontWeight.w900,
                    ),
                  ),
                ],
              ),
            ],
          ),
          children: [
            const Divider(color: AppColors.divider, height: 1),
            const SizedBox(height: 16),

            // PAYMENT ACTION
            if (canPay) ...[
              _PaymentNotice(
                status: payment,
                orderId: orderId,
              ),
              const SizedBox(height: 10),
            ],

            if (canCancel) ...[
              _CancelOrderButton(
                orderId: orderId,
                paymentStatus: payment,
              ),
              const SizedBox(height: 17),
            ],

            if (payment == 'paid_after_cancellation' ||
                status == 'payment_review') ...[
              _PaymentReviewNotice(data: data),
              const SizedBox(height: 17),
            ],

            if (payment == 'cancelled' || status == 'cancelled') ...[
              _CancellationDetails(data: data),
              const SizedBox(height: 17),
            ],

            // PAYMENT INFORMATION
            if ((data['paymentMethod']?.toString() ?? '').isNotEmpty ||
                (data['duitkuReference']?.toString() ?? '').isNotEmpty) ...[
              _SavedPaymentDetails(data: data),
              const SizedBox(height: 17),
            ],

            // TRACKING
            _TrackingTimeline(
              paymentStatus: payment,
              orderStatus: status,
              createdAt: createdAt,
              data: data,
            ),
            const SizedBox(height: 18),

            const Align(
              alignment: Alignment.centerLeft,
              child: Text(
                'Detail Produk',
                style: TextStyle(
                  color: AppColors.text,
                  fontSize: 13,
                  fontWeight: FontWeight.w900,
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

            ...items.map((item) => _OrderProductItem(item: item)),

            const SizedBox(height: 12),
            const Divider(color: AppColors.divider, height: 1),
            const SizedBox(height: 14),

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
              padding: const EdgeInsets.all(14),
              decoration: BoxDecoration(
                color: AppColors.pinkLight.withValues(alpha: 0.42),
                borderRadius: BorderRadius.circular(15),
              ),
              child: Column(
                children: [
                  _DetailRow(
                    label: 'Subtotal',
                    value: formatRupiah(_toInt(data['subtotal'])),
                  ),
                  const SizedBox(height: 9),
                  _DetailRow(
                    label: 'Ongkos kirim',
                    value: formatRupiah(_toInt(data['shippingCost'])),
                  ),
                  const Divider(
                    color: AppColors.divider,
                    height: 22,
                  ),
                  _DetailRow(
                    label: 'Total pembayaran',
                    value: formatRupiah(total),
                    isTotal: true,
                  ),
                ],
              ),
            ),

            const SizedBox(height: 20),
            const Align(
              alignment: Alignment.centerLeft,
              child: Text('Chat dengan Flo Bucket', style: TextStyle(color: AppColors.text, fontSize: 13, fontWeight: FontWeight.w900)),
            ),
            const SizedBox(height: 10),
            _OrderChatPanel(
              orderId: orderId,
              senderRole: 'customer',
              senderName: FirebaseAuth.instance.currentUser?.displayName ?? FirebaseAuth.instance.currentUser?.email ?? 'Pelanggan',
            ),
          ],
        ),
      ),
    );
  }
}

// ============================================================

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

// PAYMENT NOTICE AND RETRY
// ============================================================

class _PaymentNotice extends StatelessWidget {
  final String status;
  final String orderId;

  const _PaymentNotice({
    required this.status,
    required this.orderId,
  });

  @override
  Widget build(BuildContext context) {
    final failed = status == 'failed' || status == 'expired';

    final title = failed
        ? status == 'expired'
            ? 'Pembayaran Kedaluwarsa'
            : 'Pembayaran Belum Berhasil'
        : 'Pesanan Belum Dibayar';

    final description = failed
        ? 'Transaksi sebelumnya belum berhasil. Kamu dapat mencoba '
            'melakukan pembayaran kembali.'
        : 'Selesaikan pembayaran agar pesanan dapat segera diproses.';

    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: failed
            ? AppColors.error.withValues(alpha: 0.07)
            : const Color(0xFFFFF5E7),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(
          color: failed
              ? AppColors.error.withValues(alpha: 0.18)
              : const Color(0xFFEEDCB9),
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(
                failed
                    ? Icons.error_outline_rounded
                    : Icons.schedule_rounded,
                color: failed
                    ? AppColors.error
                    : const Color(0xFFB88742),
                size: 20,
              ),
              const SizedBox(width: 9),
              Expanded(
                child: Text(
                  title,
                  style: TextStyle(
                    color: failed
                        ? AppColors.error
                        : const Color(0xFF9C7130),
                    fontSize: 12,
                    fontWeight: FontWeight.w900,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          Text(
            description,
            style: const TextStyle(
              color: AppColors.muted,
              fontSize: 10,
              height: 1.6,
            ),
          ),
          const SizedBox(height: 13),
          SizedBox(
            width: double.infinity,
            height: 45,
            child: FilledButton.icon(
              onPressed: () {
                Navigator.of(context).push(
                  MaterialPageRoute(
                    builder: (_) => PaymentScreen(orderId: orderId),
                  ),
                );
              },
              icon: const Icon(
                Icons.payment_rounded,
                size: 17,
              ),
              label: Text(
                failed ? 'Coba Bayar Lagi' : 'Bayar Sekarang',
                style: const TextStyle(
                  fontSize: 11,
                  fontWeight: FontWeight.w900,
                ),
              ),
              style: FilledButton.styleFrom(
                backgroundColor: AppColors.pinkDark,
                foregroundColor: Colors.white,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(13),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

// ============================================================
// CANCEL ORDER AND CANCELLATION DETAILS
// ============================================================

class _CancelOrderButton extends StatelessWidget {
  final String orderId;
  final String paymentStatus;

  const _CancelOrderButton({
    required this.orderId,
    required this.paymentStatus,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(13),
      decoration: BoxDecoration(
        color: AppColors.error.withValues(alpha: 0.045),
        borderRadius: BorderRadius.circular(15),
        border: Border.all(
          color: AppColors.error.withValues(alpha: 0.16),
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Row(
            children: [
              Icon(
                Icons.info_outline_rounded,
                color: AppColors.error,
                size: 18,
              ),
              SizedBox(width: 8),
              Expanded(
                child: Text(
                  'Perlu membatalkan pesanan?',
                  style: TextStyle(
                    color: AppColors.text,
                    fontSize: 11,
                    fontWeight: FontWeight.w900,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 6),
          const Text(
            'Pembatalan hanya tersedia selama pesanan belum dibayar. '
            'Jika instruksi pembayaran sudah diterbitkan, instruksi tersebut '
            'mungkin masih dapat digunakan sampai kedaluwarsa.',
            style: TextStyle(
              color: AppColors.muted,
              fontSize: 9,
              height: 1.55,
            ),
          ),
          const SizedBox(height: 10),
          SizedBox(
            width: double.infinity,
            height: 41,
            child: OutlinedButton.icon(
              onPressed: () => _showCancellationDialog(context, orderId),
              icon: const Icon(Icons.cancel_outlined, size: 16),
              label: const Text(
                'Batalkan Pesanan',
                style: TextStyle(
                  fontSize: 10,
                  fontWeight: FontWeight.w900,
                ),
              ),
              style: OutlinedButton.styleFrom(
                foregroundColor: AppColors.error,
                side: BorderSide(
                  color: AppColors.error.withValues(alpha: 0.45),
                ),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(12),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

Future<void> _showCancellationDialog(
  BuildContext context,
  String orderId,
) async {
  const reasons = [
    'Ingin mengubah pesanan',
    'Salah memilih produk',
    'Salah memilih alamat pengiriman',
    'Berubah pikiran',
    'Menemukan produk di tempat lain',
    'Waktu pengiriman terlalu lama',
    'Metode pembayaran bermasalah',
    'Lainnya',
  ];

  String selectedReason = reasons.first;
  final noteController = TextEditingController();
  bool submitting = false;
  String? validationMessage;

  await showDialog<void>(
    context: context,
    barrierDismissible: !submitting,
    builder: (dialogContext) {
      return StatefulBuilder(
        builder: (dialogContext, setDialogState) {
          Future<void> submitCancellation() async {
            if (submitting) return;

            final note = noteController.text.trim();

            if (selectedReason == 'Lainnya' && note.length < 5) {
              setDialogState(() {
                validationMessage =
                    'Jelaskan alasan pembatalan minimal 5 karakter.';
              });
              return;
            }

            setDialogState(() {
              submitting = true;
              validationMessage = null;
            });

            try {
              final user = FirebaseAuth.instance.currentUser;

              if (user == null) {
                throw Exception('Sesi login tidak ditemukan.');
              }

              await user.reload();
              final refreshedUser = FirebaseAuth.instance.currentUser;

              if (refreshedUser == null || !refreshedUser.emailVerified) {
                throw Exception(
                  'Email akun belum diverifikasi. Silakan verifikasi terlebih dahulu.',
                );
              }

              final token = await refreshedUser.getIdToken(true);

              if (token == null || token.isEmpty) {
                throw Exception('Token autentikasi tidak tersedia.');
              }

              final response = await http.post(
                Uri.parse(
                  'https://flo-bucket-payment.m-fazli-anan.workers.dev/cancel-order',
                ),
                headers: {
                  'Authorization': 'Bearer $token',
                  'Content-Type': 'application/json',
                  'Accept': 'application/json',
                },
                body: jsonEncode({
                  'orderId': orderId,
                  'reason': selectedReason,
                  'note': selectedReason == 'Lainnya' ? note : '',
                }),
              ).timeout(const Duration(seconds: 35));

              Map<String, dynamic> result;
              try {
                result = Map<String, dynamic>.from(
                  jsonDecode(response.body) as Map,
                );
              } catch (_) {
                throw Exception('Respons server tidak dapat dibaca.');
              }

              if (response.statusCode != 200 ||
                  result['success'] != true) {
                throw Exception(
                  result['message'] ?? 'Pesanan gagal dibatalkan.',
                );
              }

              if (dialogContext.mounted) {
                Navigator.of(dialogContext).pop();
              }

              if (context.mounted) {
                ScaffoldMessenger.of(context)
                  ..hideCurrentSnackBar()
                  ..showSnackBar(
                    const SnackBar(
                      content: Text('Pesanan berhasil dibatalkan.'),
                      behavior: SnackBarBehavior.floating,
                    ),
                  );
              }
            } catch (error) {
              setDialogState(() {
                submitting = false;
                validationMessage = error
                    .toString()
                    .replaceFirst('Exception: ', '');
              });
            }
          }

          return AlertDialog(
            backgroundColor: Colors.white,
            surfaceTintColor: Colors.transparent,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(22),
            ),
            title: const Text(
              'Batalkan Pesanan',
              style: TextStyle(
                color: AppColors.text,
                fontSize: 17,
                fontWeight: FontWeight.w900,
              ),
            ),
            content: SizedBox(
              width: 420,
              child: SingleChildScrollView(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text(
                      'Pilih alasan pembatalan pesananmu.',
                      style: TextStyle(
                        color: AppColors.muted,
                        fontSize: 11,
                        height: 1.5,
                      ),
                    ),
                    const SizedBox(height: 15),
                    DropdownButtonFormField<String>(
                      value: selectedReason,
                      isExpanded: true,
                      decoration: InputDecoration(
                        labelText: 'Alasan pembatalan',
                        filled: true,
                        fillColor: AppColors.background,
                        border: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(13),
                          borderSide: const BorderSide(
                            color: AppColors.divider,
                          ),
                        ),
                        enabledBorder: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(13),
                          borderSide: const BorderSide(
                            color: AppColors.divider,
                          ),
                        ),
                      ),
                      items: reasons.map((reason) {
                        return DropdownMenuItem<String>(
                          value: reason,
                          child: Text(
                            reason,
                            style: const TextStyle(fontSize: 11),
                          ),
                        );
                      }).toList(),
                      onChanged: submitting
                          ? null
                          : (value) {
                              if (value == null) return;
                              setDialogState(() {
                                selectedReason = value;
                                validationMessage = null;
                              });
                            },
                    ),
                    if (selectedReason == 'Lainnya') ...[
                      const SizedBox(height: 13),
                      TextField(
                        controller: noteController,
                        enabled: !submitting,
                        maxLength: 500,
                        maxLines: 3,
                        decoration: InputDecoration(
                          labelText: 'Jelaskan alasanmu',
                          hintText: 'Tuliskan alasan pembatalan...',
                          filled: true,
                          fillColor: AppColors.background,
                          border: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(13),
                          ),
                        ),
                      ),
                    ],
                    if (validationMessage != null) ...[
                      const SizedBox(height: 9),
                      Text(
                        validationMessage!,
                        style: const TextStyle(
                          color: AppColors.error,
                          fontSize: 10,
                          height: 1.5,
                        ),
                      ),
                    ],
                    const SizedBox(height: 10),
                    const Text(
                      'Pembatalan hanya dapat dilakukan untuk pesanan yang belum dibayar. '
                      'Jika pembayaran sudah berhasil, silakan hubungi admin.',
                      style: TextStyle(
                        color: AppColors.muted,
                        fontSize: 10,
                        height: 1.5,
                      ),
                    ),
                  ],
                ),
              ),
            ),
            actions: [
              TextButton(
                onPressed: submitting
                    ? null
                    : () => Navigator.of(dialogContext).pop(),
                child: const Text('Kembali'),
              ),
              FilledButton(
                onPressed: submitting ? null : submitCancellation,
                style: FilledButton.styleFrom(
                  backgroundColor: AppColors.error,
                  foregroundColor: Colors.white,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(11),
                  ),
                ),
                child: submitting
                    ? const SizedBox(
                        width: 17,
                        height: 17,
                        child: CircularProgressIndicator(
                          strokeWidth: 2,
                          color: Colors.white,
                        ),
                      )
                    : const Text(
                        'Konfirmasi Pembatalan',
                        style: TextStyle(
                          fontSize: 10,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
              ),
            ],
          );
        },
      );
    },
  );

  noteController.dispose();
}

class _CancellationDetails extends StatelessWidget {
  final Map<String, dynamic> data;

  const _CancellationDetails({required this.data});

  @override
  Widget build(BuildContext context) {
    final reason = data['cancellationReason']?.toString() ?? '-';
    final note = data['cancellationNote']?.toString() ?? '';
    final cancelledAt = data['cancelledAt']?.toString() ?? '';
    final cancelledBy = data['cancelledBy'];
    final customer = cancelledBy is Map
        ? (cancelledBy['name']?.toString() ?? 'Pelanggan')
        : 'Pelanggan';

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: AppColors.error.withValues(alpha: 0.055),
        borderRadius: BorderRadius.circular(15),
        border: Border.all(
          color: AppColors.error.withValues(alpha: 0.15),
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Row(
            children: [
              Icon(Icons.cancel_outlined, color: AppColors.error, size: 17),
              SizedBox(width: 8),
              Text(
                'Informasi Pembatalan',
                style: TextStyle(
                  color: AppColors.text,
                  fontSize: 11,
                  fontWeight: FontWeight.w900,
                ),
              ),
            ],
          ),
          const SizedBox(height: 11),
          _DetailRow(label: 'Alasan', value: reason),
          if (note.trim().isNotEmpty) ...[
            const SizedBox(height: 8),
            _DetailRow(label: 'Keterangan', value: note),
          ],
          const SizedBox(height: 8),
          _DetailRow(label: 'Dibatalkan oleh', value: customer),
          if (cancelledAt.isNotEmpty) ...[
            const SizedBox(height: 8),
            _DetailRow(
              label: 'Waktu pembatalan',
              value: _formatDateTimeValue(cancelledAt),
            ),
          ],
        ],
      ),
    );
  }
}

class _PaymentReviewNotice extends StatelessWidget {
  final Map<String, dynamic> data;

  const _PaymentReviewNotice({required this.data});

  @override
  Widget build(BuildContext context) {
    final reference = data['paymentReference']?.toString() ??
        data['duitkuReference']?.toString() ?? '-';

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: const Color(0xFFFFF4E5),
        borderRadius: BorderRadius.circular(15),
        border: Border.all(color: const Color(0xFFE9C98E)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Row(
            children: [
              Icon(Icons.warning_amber_rounded, color: Color(0xFFAD772D)),
              SizedBox(width: 8),
              Expanded(
                child: Text(
                  'Pembayaran Perlu Diperiksa Admin',
                  style: TextStyle(
                    color: Color(0xFF875A20),
                    fontSize: 11,
                    fontWeight: FontWeight.w900,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 7),
          const Text(
            'Sistem menerima konfirmasi pembayaran setelah pesanan dibatalkan. '
            'Jangan lakukan pembayaran ulang. Hubungi admin untuk pemeriksaan transaksi.',
            style: TextStyle(
              color: AppColors.muted,
              fontSize: 10,
              height: 1.55,
            ),
          ),
          const SizedBox(height: 8),
          _DetailRow(label: 'Referensi transaksi', value: reference),
        ],
      ),
    );
  }
}

class _SavedPaymentDetails extends StatelessWidget {
  final Map<String, dynamic> data;

  const _SavedPaymentDetails({required this.data});

  @override
  Widget build(BuildContext context) {
    final method = data['paymentMethodName']?.toString() ??
        data['paymentMethod']?.toString() ?? '';
    final reference = data['duitkuReference']?.toString() ?? '';
    final gateway = data['paymentGateway']?.toString() ?? '';

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: AppColors.background,
        borderRadius: BorderRadius.circular(15),
        border: Border.all(color: AppColors.divider),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            'Informasi Pembayaran',
            style: TextStyle(
              color: AppColors.text,
              fontSize: 12,
              fontWeight: FontWeight.w900,
            ),
          ),
          const SizedBox(height: 11),
          if (method.isNotEmpty)
            _DetailRow(label: 'Metode pembayaran', value: method),
          if (reference.isNotEmpty) ...[
            const SizedBox(height: 8),
            _DetailRow(label: 'Referensi Duitku', value: reference),
          ],
          if (gateway.isNotEmpty) ...[
            const SizedBox(height: 8),
            _DetailRow(label: 'Payment gateway', value: gateway),
          ],
        ],
      ),
    );
  }
}

String _formatDateTimeValue(String value) {
  final parsed = DateTime.tryParse(value);
  if (parsed == null) return value;
  return _formatDate(parsed.toLocal()) +
      ' ${parsed.toLocal().hour.toString().padLeft(2, '0')}:'
      '${parsed.toLocal().minute.toString().padLeft(2, '0')}';
}

// ============================================================
// TRACKING TIMELINE + FOTO BUKTI DARI ADMIN
// ============================================================

class _TrackingTimeline extends StatelessWidget {
  final String paymentStatus;
  final String orderStatus;
  final DateTime createdAt;
  final Map<String, dynamic> data;

  const _TrackingTimeline({
    required this.paymentStatus,
    required this.orderStatus,
    required this.createdAt,
    required this.data,
  });

  String _dateText(dynamic value) {
    DateTime? date;
    if (value is Timestamp) date = value.toDate();
    if (value is DateTime) date = value;
    if (value is String) date = DateTime.tryParse(value);
    if (date == null) return '';
    final local = date.toLocal();
    String two(int n) => n.toString().padLeft(2, '0');
    return '${two(local.day)}/${two(local.month)}/${local.year} • ${two(local.hour)}:${two(local.minute)}';
  }

  @override
  Widget build(BuildContext context) {
    final cancelled = orderStatus == 'cancelled' || paymentStatus == 'cancelled';
    final paid = paymentStatus == 'paid' ||
        paymentStatus == 'success' ||
        paymentStatus == 'settlement';

    final method = (data['deliveryMethod'] ?? data['fulfillmentMethod'] ?? data['shippingMethod'] ?? '')
        .toString().trim().toLowerCase().replaceAll('-', '_').replaceAll(' ', '_');
    final isPickup = method == 'pickup' || method == 'pick_up' || method == 'self_pickup' || method == 'self_pick_up';

    final steps = [
      _TrackingStepData(
        title: 'Pesanan Dibuat',
        description: 'Pesanan berhasil tercatat di Flo Bucket.',
        icon: Icons.receipt_long_rounded,
        active: true,
        date: _formatDate(createdAt),
      ),
      _TrackingStepData(
        title: 'Pembayaran Berhasil',
        description: paid
            ? 'Pembayaran telah dikonfirmasi.'
            : 'Menunggu konfirmasi pembayaran.',
        icon: Icons.verified_rounded,
        active: paid,
        date: _dateText(data['paidAt']),
      ),
      _TrackingStepData(
        title: 'Pesanan Diproses',
        description: 'Pesanan sedang disiapkan oleh toko.',
        icon: Icons.inventory_2_rounded,
        active: paid && [
          'processing',
          'shipped',
          'ready_for_pickup',
          'delivered',
          'completed',
        ].contains(orderStatus),
        date: _dateText(data['processingAt']),
      ),
      _TrackingStepData(
        title: isPickup ? 'Siap Diambil' : 'Dalam Pengiriman',
        description: isPickup
            ? 'Pesanan sudah siap. Silakan ambil langsung di toko Flo Bucket.'
            : 'Pesanan telah diserahkan kepada driver/kurir.',
        icon: isPickup ? Icons.storefront_rounded : Icons.local_shipping_rounded,
        active: (isPickup ? orderStatus == 'ready_for_pickup' : orderStatus == 'shipped') ||
            orderStatus == 'delivered' ||
            orderStatus == 'completed',
        date: _dateText(isPickup ? (data['readyForPickupAt'] ?? data['readyAt']) : data['shippedAt']),
      ),
      _TrackingStepData(
        title: 'Pesanan Selesai',
        description: 'Pesanan telah selesai.',
        icon: Icons.check_circle_rounded,
        active: orderStatus == 'delivered' || orderStatus == 'completed',
        date: _dateText(data['completedAt']),
      ),
    ];

    final activeIndex = steps.lastIndexWhere((step) => step.active);

    return Container(
      padding: const EdgeInsets.all(15),
      decoration: BoxDecoration(
        color: AppColors.background,
        borderRadius: BorderRadius.circular(17),
        border: Border.all(color: AppColors.divider),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const Expanded(
                child: Text(
                  'Lacak Pesanan',
                  style: TextStyle(
                    color: AppColors.text,
                    fontSize: 13,
                    fontWeight: FontWeight.w900,
                  ),
                ),
              ),
              if (cancelled)
                const _StatusBadge(
                  label: 'Dibatalkan',
                  color: AppColors.error,
                )
              else
                const Icon(
                  Icons.location_searching_rounded,
                  color: AppColors.roseGold,
                  size: 18,
                ),
            ],
          ),
          const SizedBox(height: 5),
          Text(
            cancelled
                ? 'Pesanan ini telah dibatalkan.'
                : 'Status pesanan akan diperbarui secara realtime.',
            style: const TextStyle(
              color: AppColors.muted,
              fontSize: 9,
              height: 1.5,
            ),
          ),
          const SizedBox(height: 17),
          if (cancelled)
            const Row(
              children: [
                Icon(Icons.cancel_rounded, color: AppColors.error, size: 20),
                SizedBox(width: 10),
                Expanded(
                  child: Text(
                    'Pesanan dibatalkan. Hubungi toko jika membutuhkan informasi lebih lanjut.',
                    style: TextStyle(
                      color: AppColors.error,
                      fontSize: 10,
                      height: 1.5,
                    ),
                  ),
                ),
              ],
            )
          else
            ...steps.asMap().entries.map((entry) {
              final index = entry.key;
              final step = entry.value;
              return _TimelineItem(
                step: step,
                isLast: index == steps.length - 1,
                isActive: step.active,
                isCurrent: index == activeIndex,
              );
            }),
          if (!paid && !cancelled) ...[
            const SizedBox(height: 9),
            Container(
              padding: const EdgeInsets.all(11),
              decoration: BoxDecoration(
                color: const Color(0xFFFFF5E7),
                borderRadius: BorderRadius.circular(11),
              ),
              child: const Row(
                children: [
                  Icon(Icons.info_outline_rounded, color: Color(0xFFB88742), size: 16),
                  SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      'Tahap pemrosesan dan pengiriman akan berjalan setelah pembayaran berhasil dikonfirmasi.',
                      style: TextStyle(
                        color: Color(0xFF94713D),
                        fontSize: 9,
                        height: 1.5,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ],
      ),
    );
  }
}

class _TrackingStepData {
  final String title;
  final String description;
  final IconData icon;
  final bool active;
  final String date;

  const _TrackingStepData({
    required this.title,
    required this.description,
    required this.icon,
    required this.active,
    this.date = '',
  });
}

class _TimelineItem extends StatelessWidget {
  final _TrackingStepData step;
  final bool isLast;
  final bool isActive;
  final bool isCurrent;

  const _TimelineItem({
    required this.step,
    required this.isLast,
    required this.isActive,
    required this.isCurrent,
  });

  @override
  Widget build(BuildContext context) {
    final color = isActive ? AppColors.green : AppColors.textLight;

    // Hindari IntrinsicHeight + Expanded pada Column. Kombinasi tersebut
    // dapat memicu assertion layout ketika timeline berada di dalam ListView.
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        SizedBox(
          width: 34,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              AnimatedContainer(
                duration: const Duration(milliseconds: 350),
                width: 31,
                height: 31,
                decoration: BoxDecoration(
                  color: isActive
                      ? AppColors.green.withValues(alpha: 0.12)
                      : Colors.white,
                  shape: BoxShape.circle,
                  border: Border.all(
                    color: color.withValues(alpha: 0.45),
                    width: 1.2,
                  ),
                ),
                child: Icon(
                  isActive ? Icons.check_rounded : step.icon,
                  color: color,
                  size: 16,
                ),
              ),
              if (!isLast)
                Container(
                  width: 1.5,
                  height: 58,
                  margin: const EdgeInsets.symmetric(vertical: 4),
                  color: isActive
                      ? AppColors.green.withValues(alpha: 0.4)
                      : AppColors.divider,
                ),
            ],
          ),
        ),
        const SizedBox(width: 11),
        Expanded(
          child: Padding(
            padding: const EdgeInsets.only(bottom: 19, top: 2),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Expanded(
                      child: Text(
                        step.title,
                        style: TextStyle(
                          color: isActive ? AppColors.text : AppColors.muted,
                          fontSize: 10,
                          fontWeight:
                              isCurrent ? FontWeight.w900 : FontWeight.w700,
                        ),
                      ),
                    ),
                    if (isCurrent)
                      const Text(
                        'TERKINI',
                        style: TextStyle(
                          color: AppColors.green,
                          fontSize: 8,
                          fontWeight: FontWeight.w900,
                          letterSpacing: 0.7,
                        ),
                      ),
                  ],
                ),
                const SizedBox(height: 4),
                Text(
                  step.description,
                  style: const TextStyle(
                    color: AppColors.muted,
                    fontSize: 9,
                    height: 1.5,
                  ),
                ),
                if (step.date.isNotEmpty) ...[
                  const SizedBox(height: 3),
                  Text(
                    step.date,
                    style: const TextStyle(
                      color: AppColors.roseGold,
                      fontSize: 8,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ],
              ],
            ),
          ),
        ),
      ],
    );
  }
}

// ============================================================
// PRODUCT ITEM
// ============================================================

class _OrderProductItem extends StatelessWidget {
  final Map<String, dynamic> item;

  const _OrderProductItem({required this.item});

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
            borderRadius: BorderRadius.circular(12),
            child: image.isNotEmpty
                ? Image.network(
                    image,
                    width: 58,
                    height: 66,
                    fit: BoxFit.cover,
                    errorBuilder: (_, __, ___) {
                      return const _ProductPlaceholder();
                    },
                  )
                : const _ProductPlaceholder(),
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
                    fontWeight: FontWeight.w800,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  name,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    color: AppColors.text,
                    fontSize: 11,
                    fontWeight: FontWeight.w800,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  '$quantity x ${formatRupiah(price)}',
                  style: const TextStyle(
                    color: AppColors.muted,
                    fontSize: 9,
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
              fontSize: 10,
              fontWeight: FontWeight.w900,
            ),
          ),
        ],
      ),
    );
  }
}

class _ProductPlaceholder extends StatelessWidget {
  const _ProductPlaceholder();

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 58,
      height: 66,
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
          fontWeight: FontWeight.w900,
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
              fontWeight: isTotal ? FontWeight.w900 : FontWeight.w500,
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
              fontWeight: FontWeight.w900,
              height: 1.5,
            ),
          ),
        ),
      ],
    );
  }
}

// ============================================================
// EMPTY STATES
// ============================================================

class _EmptyOrders extends StatelessWidget {
  const _EmptyOrders();

  @override
  Widget build(BuildContext context) {
    return SingleChildScrollView(
      physics: const BouncingScrollPhysics(),
      padding: const EdgeInsets.fromLTRB(22, 20, 22, 30),
      child: Column(
        children: [
          const SizedBox(height: 35),
          TweenAnimationBuilder<double>(
            tween: Tween(begin: 0.8, end: 1),
            duration: const Duration(milliseconds: 800),
            curve: Curves.elasticOut,
            builder: (context, value, child) {
              return Transform.scale(
                scale: value,
                child: child,
              );
            },
            child: Container(
              width: 145,
              height: 145,
              decoration: BoxDecoration(
                color: AppColors.pinkLight,
                shape: BoxShape.circle,
                border: Border.all(
                  color: Colors.white,
                  width: 8,
                ),
              ),
              child: const Icon(
                Icons.shopping_bag_outlined,
                size: 58,
                color: AppColors.pinkDark,
              ),
            ),
          ),
          const SizedBox(height: 25),
          const Text(
            'Belum Ada Pesanan',
            style: TextStyle(
              color: AppColors.text,
              fontSize: 21,
              fontWeight: FontWeight.w900,
            ),
          ),
          const SizedBox(height: 9),
          const Text(
            'Belum ada bunga yang kamu pesan. '
            'Temukan buket cantik untuk orang tersayang '
            'dan momen spesialmu.',
            textAlign: TextAlign.center,
            style: TextStyle(
              color: AppColors.muted,
              fontSize: 11,
              height: 1.8,
            ),
          ),
          const SizedBox(height: 23),
          SizedBox(
            width: 220,
            height: 47,
            child: FilledButton.icon(
              onPressed: () => Navigator.maybePop(context),
              icon: const Icon(Icons.local_florist_rounded, size: 17),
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
    );
  }
}

class _FilteredEmpty extends StatelessWidget {
  final String filter;

  const _FilteredEmpty({super.key, required this.filter});

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(
        horizontal: 20,
        vertical: 35,
      ),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: AppColors.divider),
      ),
      child: Column(
        children: [
          const Icon(
            Icons.filter_list_rounded,
            size: 35,
            color: AppColors.roseGold,
          ),
          const SizedBox(height: 12),
          Text(
            'Tidak Ada Pesanan $filter',
            textAlign: TextAlign.center,
            style: const TextStyle(
              color: AppColors.text,
              fontSize: 13,
              fontWeight: FontWeight.w900,
            ),
          ),
          const SizedBox(height: 6),
          const Text(
            'Pesanan dengan kategori ini belum tersedia.',
            textAlign: TextAlign.center,
            style: TextStyle(
              color: AppColors.muted,
              fontSize: 10,
            ),
          ),
        ],
      ),
    );
  }
}

// ============================================================
// LOGIN / LOADING / ERROR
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
                fontWeight: FontWeight.w900,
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

class _LoadingOrders extends StatelessWidget {
  const _LoadingOrders();

  @override
  Widget build(BuildContext context) {
    return const Center(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          CircularProgressIndicator(color: AppColors.pinkDark),
          SizedBox(height: 14),
          Text(
            'Memuat pesananmu...',
            style: TextStyle(
              color: AppColors.muted,
              fontSize: 11,
            ),
          ),
        ],
      ),
    );
  }
}


class _OrderError extends StatelessWidget {
  final VoidCallback? onRetry;

  const _OrderError({
    this.onRetry,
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
                fontWeight: FontWeight.w900,
              ),
            ),
            const SizedBox(height: 8),
            const Text(
              'Periksa koneksi internet dan akses Firestore, '
              'kemudian coba kembali.',
              textAlign: TextAlign.center,
              style: TextStyle(
                color: AppColors.muted,
                fontSize: 11,
                height: 1.6,
              ),
            ),
            if (onRetry != null) ...[
              const SizedBox(height: 18),
              FilledButton(
                onPressed: onRetry,
                style: FilledButton.styleFrom(
                  backgroundColor: AppColors.pinkDark,
                ),
                child: const Text('Coba Lagi'),
              ),
            ],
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
  if (value is Timestamp) return value.toDate();
  if (value is DateTime) return value;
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

// ============================================================
// STATUS NORMALIZATION
// ============================================================

String _paymentStatus(Map<String, dynamic> data) {
  return (data['paymentStatus'] ?? 'pending')
      .toString()
      .toLowerCase();
}

String _orderStatus(Map<String, dynamic> data) {
  // Worker memperbarui orderStatus dan status secara bersamaan.
  // Prioritaskan orderStatus sebagai field status pesanan utama.
  return (data['orderStatus'] ?? data['status'] ?? 'pending')
      .toString()
      .toLowerCase();
}

String _orderStatusLabel(String status, String payment) {
  if (status == 'payment_review' ||
      payment == 'paid_after_cancellation') {
    return 'Perlu Pemeriksaan';
  }
  if (status == 'cancelled') return 'Dibatalkan';

  if (payment == 'pending' ||
      payment == 'failed' ||
      payment == 'expired') {
    return 'Menunggu Pembayaran';
  }

  switch (status) {
    case 'pending':
      return 'Menunggu Diproses';
    case 'processing':
      return 'Sedang Diproses';
    case 'shipped':
      return 'Dalam Pengiriman';
    case 'ready_for_pickup':
      return 'Siap Diambil';
    case 'delivered':
    case 'completed':
      return 'Selesai';
    default:
      return 'Pesanan Diterima';
  }
}

Color _orderStatusColor(String status, String payment) {
  if (status == 'payment_review' ||
      payment == 'paid_after_cancellation') {
    return const Color(0xFFB88742);
  }
  if (status == 'cancelled') return AppColors.error;

  if (payment == 'pending' ||
      payment == 'failed' ||
      payment == 'expired') {
    return const Color(0xFFB88742);
  }

  switch (status) {
    case 'processing':
    case 'shipped':
    case 'ready_for_pickup':
      return const Color(0xFF6485B5);
    case 'delivered':
    case 'completed':
      return AppColors.green;
    default:
      return AppColors.muted;
  }
}

String _paymentStatusLabel(String status) {
  switch (status) {
    case 'paid_after_cancellation':
      return 'Perlu Pemeriksaan';
    case 'cancelled':
      return 'Dibatalkan';
    case 'pending':
      return 'Belum Dibayar';
    case 'paid':
      return 'Sudah Dibayar';
    case 'failed':
      return 'Pembayaran Gagal';
    case 'expired':
      return 'Kedaluwarsa';
    case 'refunded':
      return 'Dana Dikembalikan';
    default:
      return status;
  }
}

Color _paymentStatusColor(String status) {
  switch (status) {
    case 'paid':
      return AppColors.green;
    case 'paid_after_cancellation':
      return const Color(0xFFB88742);
    case 'cancelled':
      return AppColors.error;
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
