
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:url_launcher/url_launcher.dart';

import '../theme/app_theme.dart';

class ProfileScreen extends StatelessWidget {
  final bool isLoggedIn;
  final String customerName;
  final String customerEmail;
  final VoidCallback onLogout;
  final VoidCallback onLoginTap;

  const ProfileScreen({
    super.key,
    this.isLoggedIn = false,
    this.customerName = '',
    this.customerEmail = '',
    this.onLogout = _defaultAction,
    this.onLoginTap = _defaultAction,
  });

  static void _defaultAction() {}

  @override
  Widget build(BuildContext context) {
    final user = FirebaseAuth.instance.currentUser;

    if (user == null) {
      return _GuestProfile(onLoginTap: onLoginTap);
    }

    return StreamBuilder<DocumentSnapshot<Map<String, dynamic>>>(
      stream: FirebaseFirestore.instance
          .collection('users')
          .doc(user.uid)
          .snapshots(),
      builder: (context, snapshot) {
        if (snapshot.hasError) {
          return _ProfileError(
            message: 'Data profil tidak dapat dimuat. Periksa koneksi dan akses database.',
          );
        }

        if (snapshot.connectionState == ConnectionState.waiting &&
            !snapshot.hasData) {
          return const _ProfileLoading();
        }

        final data = snapshot.data?.data() ?? {};

        final name = (data['name'] ?? '').toString().trim();
        final email = (data['email'] ?? user.email ?? customerEmail)
            .toString();

        return _CustomerProfile(
          uid: user.uid,
          name: name.isNotEmpty
              ? name
              : (user.displayName?.trim().isNotEmpty == true
                  ? user.displayName!
                  : 'Flower Lover'),
          email: email,
          phone: (data['phone'] ?? '').toString(),
          address: (data['address'] ?? '').toString(),
          role: (data['role'] ?? 'customer').toString(),
          verified: user.emailVerified,
          onLogout: onLogout,
        );
      },
    );
  }
}

// ============================================================
// PROFILE SCAFFOLD
// ============================================================

class _ProfileScaffold extends StatelessWidget {
  final List<Widget> children;
  final List<Widget> actions;

  const _ProfileScaffold({
    required this.children,
    this.actions = const [],
  });

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        backgroundColor: AppColors.background,
        surfaceTintColor: Colors.transparent,
        elevation: 0,
        titleSpacing: 22,
        title: const Text(
          'My Profile',
          style: TextStyle(
            color: AppColors.text,
            fontSize: 23,
            fontWeight: FontWeight.w800,
            letterSpacing: -.5,
          ),
        ),
        actions: actions,
      ),
      body: LayoutBuilder(
        builder: (context, constraints) {
          final wide = constraints.maxWidth >= 850;

          return Center(
            child: ConstrainedBox(
              constraints: BoxConstraints(
                maxWidth: wide ? 780 : 620,
              ),
              child: ListView(
                physics: const BouncingScrollPhysics(),
                padding: EdgeInsets.fromLTRB(
                  wide ? 28 : 18,
                  10,
                  wide ? 28 : 18,
                  38,
                ),
                children: [
                  for (int i = 0; i < children.length; i++)
                    _Entrance(
                      key: ValueKey('profile-section-$i'),
                      delay: i * 75,
                      child: children[i],
                    ),
                ],
              ),
            ),
          );
        },
      ),
    );
  }
}

// ============================================================
// GUEST PROFILE
// ============================================================

class _GuestProfile extends StatelessWidget {
  final VoidCallback onLoginTap;

  const _GuestProfile({required this.onLoginTap});

  @override
  Widget build(BuildContext context) {
    return _ProfileScaffold(
      children: [
        const _ProfileHero(
          name: 'Flower Lover',
          email: 'Welcome to Flo Bucket',
          loggedIn: false,
        ),
        const SizedBox(height: 27),
        const _SectionTitle(
          title: 'Akun Saya',
          subtitle: 'Kelola informasi dan preferensimu.',
        ),
        const SizedBox(height: 14),
        _MenuCard(
          children: [
            _MenuItem(
              icon: Icons.person_outline_rounded,
              title: 'Informasi Akun',
              subtitle: 'Login untuk melihat informasi akun',
              onTap: onLoginTap,
            ),
            _MenuItem(
              icon: Icons.location_on_outlined,
              title: 'Alamat Saya',
              subtitle: 'Login untuk mengelola alamat pengiriman',
              onTap: onLoginTap,
            ),
            _MenuItem(
              icon: Icons.notifications_none_rounded,
              title: 'Notifikasi',
              subtitle: 'Informasi dan pembaruan',
              showDivider: false,
              onTap: () => _showInfo(
                context,
                'Notifikasi',
                'Informasi pembaruan pesanan akan tersedia di sini.',
                Icons.notifications_none_rounded,
              ),
            ),
          ],
        ),
        const SizedBox(height: 26),
        const _SectionTitle(
          title: 'Bantuan & Informasi',
          subtitle: 'Kami siap membantu pengalaman belanjamu.',
        ),
        const SizedBox(height: 14),
        _InformationMenus(),
        const SizedBox(height: 25),
        _LoginButton(onPressed: onLoginTap),
        const SizedBox(height: 30),
        const _ProfileFooter(),
      ],
    );
  }
}

// ============================================================
// CUSTOMER PROFILE
// ============================================================

class _CustomerProfile extends StatelessWidget {
  final String uid;
  final String name;
  final String email;
  final String phone;
  final String address;
  final String role;
  final bool verified;
  final VoidCallback onLogout;

  const _CustomerProfile({
    required this.uid,
    required this.name,
    required this.email,
    required this.phone,
    required this.address,
    required this.role,
    required this.verified,
    required this.onLogout,
  });

  Future<void> _saveProfile(
    BuildContext context,
    String newName,
    String newPhone,
    String newAddress,
  ) async {
    final user = FirebaseAuth.instance.currentUser;

    if (user == null || user.uid != uid) {
      _showSnack(context, 'Sesi login tidak ditemukan.');
      return;
    }

    try {
      await FirebaseFirestore.instance
          .collection('users')
          .doc(uid)
          .set({
        'uid': uid,
        'name': newName.trim(),
        'email': email,
        'role': role,
        'phone': newPhone.trim(),
        'address': newAddress.trim(),
        'updatedAt': FieldValue.serverTimestamp(),
      }, SetOptions(merge: true));

      if (user.displayName != newName.trim()) {
        await user.updateDisplayName(newName.trim());
      }

      if (!context.mounted) return;

      Navigator.of(context).pop();
      _showSnack(context, 'Profil berhasil diperbarui.');
    } on FirebaseException catch (e) {
      if (context.mounted) {
        _showSnack(
          context,
          e.message ?? 'Gagal menyimpan profil.',
        );
      }
    } catch (e) {
      if (context.mounted) {
        _showSnack(context, 'Terjadi kesalahan: $e');
      }
    }
  }

  void _editProfile(BuildContext context) {
    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (_) => _EditProfileSheet(
        name: name,
        phone: phone,
        address: address,
        onSave: (newName, newPhone, newAddress) {
          return _saveProfile(
            context,
            newName,
            newPhone,
            newAddress,
          );
        },
      ),
    );
  }

  Future<void> _logout(BuildContext context) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        backgroundColor: Colors.white,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(24),
        ),
        title: const Text(
          'Keluar dari akun?',
          style: TextStyle(
            color: AppColors.text,
            fontWeight: FontWeight.w800,
          ),
        ),
        content: const Text(
          'Kamu perlu login kembali untuk menggunakan akun Flo Bucket.',
          style: TextStyle(
            color: AppColors.muted,
            height: 1.5,
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext, false),
            child: const Text('Batal'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(dialogContext, true),
            style: FilledButton.styleFrom(
              backgroundColor: AppColors.pinkDark,
            ),
            child: const Text('Logout'),
          ),
        ],
      ),
    );

    if (confirmed != true) return;

    try {
      await FirebaseAuth.instance.signOut();

      if (!context.mounted) return;

      onLogout();
      _showSnack(context, 'Berhasil keluar dari akun.');
    } catch (e) {
      if (context.mounted) {
        _showSnack(context, 'Gagal logout: $e');
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return _ProfileScaffold(
      actions: [
        IconButton(
          tooltip: 'Edit profil',
          onPressed: () => _editProfile(context),
          style: IconButton.styleFrom(
            backgroundColor: AppColors.pinkLight,
            foregroundColor: AppColors.pinkDark,
          ),
          icon: const Icon(Icons.edit_outlined),
        ),
        const SizedBox(width: 16),
      ],
      children: [
        _ProfileHero(
          name: name,
          email: email,
          loggedIn: true,
          verified: verified,
          onEdit: () => _editProfile(context),
        ),
        const SizedBox(height: 27),
        const _SectionTitle(
          title: 'Akun Saya',
          subtitle: 'Kelola informasi dan preferensimu.',
        ),
        const SizedBox(height: 14),
        _MenuCard(
          children: [
            _MenuItem(
              icon: Icons.person_outline_rounded,
              title: 'Informasi Akun',
              subtitle: 'Lihat detail informasi akunmu',
              onTap: () => _showAccountDetails(
                context,
                name: name,
                email: email,
                phone: phone,
                address: address,
                uid: uid,
                verified: verified,
              ),
            ),
            _MenuItem(
              icon: Icons.location_on_outlined,
              title: 'Alamat Saya',
              subtitle: address.isEmpty
                  ? 'Tambahkan alamat pengiriman'
                  : address,
              onTap: () => _editProfile(context),
            ),
            _MenuItem(
              icon: Icons.phone_outlined,
              title: 'Nomor Telepon',
              subtitle: phone.isEmpty
                  ? 'Belum ditambahkan'
                  : phone,
              onTap: () => _editProfile(context),
              showDivider: false,
            ),
          ],
        ),
        const SizedBox(height: 26),
        const _SectionTitle(
          title: 'Bantuan & Informasi',
          subtitle: 'Ada yang bisa kami bantu?',
        ),
        const SizedBox(height: 14),
        _InformationMenus(),
        const SizedBox(height: 27),
        _LogoutButton(onPressed: () => _logout(context)),
        const SizedBox(height: 30),
        const _ProfileFooter(),
      ],
    );
  }
}

// ============================================================
// PROFILE HERO
// ============================================================

class _ProfileHero extends StatelessWidget {
  final String name;
  final String email;
  final bool loggedIn;
  final bool verified;
  final VoidCallback? onEdit;

  const _ProfileHero({
    required this.name,
    required this.email,
    required this.loggedIn,
    this.verified = false,
    this.onEdit,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.fromLTRB(22, 27, 22, 24),
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [
            Color(0xFFF7DFE8),
            Color(0xFFFFF5EF),
            Color(0xFFFCECE7),
          ],
        ),
        borderRadius: BorderRadius.circular(28),
        border: Border.all(color: Colors.white),
        boxShadow: [
          BoxShadow(
            color: AppColors.pinkDark.withValues(alpha: .08),
            blurRadius: 28,
            offset: const Offset(0, 12),
          ),
        ],
      ),
      child: Column(
        children: [
          TweenAnimationBuilder<double>(
            tween: Tween(begin: .5, end: 1),
            duration: const Duration(milliseconds: 1100),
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
                  width: 126,
                  height: 126,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    border: Border.all(
                      color: Colors.white,
                      width: 3,
                    ),
                    boxShadow: [
                      BoxShadow(
                        color: AppColors.roseGold.withValues(alpha: .2),
                        blurRadius: 22,
                      ),
                    ],
                  ),
                ),
                const CircleAvatar(
                  radius: 54,
                  backgroundColor: Colors.white,
                  child: CircleAvatar(
                    radius: 48,
                    backgroundColor: AppColors.pinkLight,
                    child: Icon(
                      Icons.person_rounded,
                      size: 52,
                      color: AppColors.pinkDark,
                    ),
                  ),
                ),
                Positioned(
                  bottom: 2,
                  right: 5,
                  child: Container(
                    width: 32,
                    height: 32,
                    decoration: BoxDecoration(
                      color: loggedIn
                          ? AppColors.green
                          : AppColors.roseGold,
                      shape: BoxShape.circle,
                      border: Border.all(
                        color: Colors.white,
                        width: 3,
                      ),
                    ),
                    child: Icon(
                      loggedIn
                          ? Icons.check_rounded
                          : Icons.favorite_rounded,
                      color: Colors.white,
                      size: 15,
                    ),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 19),
          Text(
            name.isEmpty ? 'Flower Lover' : name,
            textAlign: TextAlign.center,
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
            style: const TextStyle(
              color: AppColors.text,
              fontSize: 24,
              fontWeight: FontWeight.w800,
              letterSpacing: -.5,
            ),
          ),
          const SizedBox(height: 7),
          Text(
            email,
            textAlign: TextAlign.center,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: const TextStyle(
              color: AppColors.muted,
              fontSize: 12,
            ),
          ),
          const SizedBox(height: 16),
          Wrap(
            alignment: WrapAlignment.center,
            spacing: 8,
            runSpacing: 8,
            children: [
              const _Pill(
                icon: Icons.verified_user_rounded,
                label: 'Akun pelanggan',
              ),
              if (loggedIn)
                _Pill(
                  icon: verified
                      ? Icons.verified_rounded
                      : Icons.info_outline_rounded,
                  label: verified
                      ? 'Email terverifikasi'
                      : 'Email belum terverifikasi',
                ),
            ],
          ),
          if (loggedIn) ...[
            const SizedBox(height: 18),
            OutlinedButton.icon(
              onPressed: onEdit,
              icon: const Icon(Icons.edit_outlined, size: 17),
              label: const Text('Edit Profil'),
              style: OutlinedButton.styleFrom(
                foregroundColor: AppColors.pinkDark,
                side: BorderSide(
                  color: AppColors.pinkDark.withValues(alpha: .25),
                ),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(14),
                ),
              ),
            ),
          ],
        ],
      ),
    );
  }
}

class _Pill extends StatelessWidget {
  final IconData icon;
  final String label;

  const _Pill({
    required this.icon,
    required this.label,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(
        horizontal: 12,
        vertical: 8,
      ),
      decoration: BoxDecoration(
        color: Colors.white.withValues(alpha: .85),
        borderRadius: BorderRadius.circular(30),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, color: AppColors.pinkDark, size: 14),
          const SizedBox(width: 7),
          Text(
            label,
            style: const TextStyle(
              color: AppColors.text,
              fontSize: 10,
              fontWeight: FontWeight.w600,
            ),
          ),
        ],
      ),
    );
  }
}

// ============================================================
// ACCOUNT INFORMATION POPUP
// ============================================================

void _showAccountDetails(
  BuildContext context, {
  required String name,
  required String email,
  required String phone,
  required String address,
  required String uid,
  required bool verified,
}) {
  showGeneralDialog<void>(
    context: context,
    barrierDismissible: true,
    barrierLabel: 'Informasi akun',
    barrierColor: Colors.black.withValues(alpha: .42),
    transitionDuration: const Duration(milliseconds: 380),
    pageBuilder: (dialogContext, animation, secondaryAnimation) {
      return Center(
        child: Material(
          color: Colors.transparent,
          child: _AccountDialog(
            name: name,
            email: email,
            phone: phone,
            address: address,
            uid: uid,
            verified: verified,
          ),
        ),
      );
    },
    transitionBuilder: (context, animation, secondaryAnimation, child) {
      final curved = CurvedAnimation(
        parent: animation,
        curve: Curves.easeOutBack,
      );

      return FadeTransition(
        opacity: animation,
        child: ScaleTransition(
          scale: Tween<double>(
            begin: .86,
            end: 1,
          ).animate(curved),
          child: child,
        ),
      );
    },
  );
}

class _AccountDialog extends StatelessWidget {
  final String name;
  final String email;
  final String phone;
  final String address;
  final String uid;
  final bool verified;

  const _AccountDialog({
    required this.name,
    required this.email,
    required this.phone,
    required this.address,
    required this.uid,
    required this.verified,
  });

  @override
  Widget build(BuildContext context) {
    final width = MediaQuery.of(context).size.width;

    return ConstrainedBox(
      constraints: BoxConstraints(
        maxWidth: 470,
        maxHeight: MediaQuery.of(context).size.height * .86,
      ),
      child: Container(
        width: width > 520 ? 470 : width - 32,
        margin: const EdgeInsets.symmetric(horizontal: 16),
        decoration: BoxDecoration(
          color: AppColors.background,
          borderRadius: BorderRadius.circular(28),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withValues(alpha: .13),
              blurRadius: 35,
              offset: const Offset(0, 15),
            ),
          ],
        ),
        child: ClipRRect(
          borderRadius: BorderRadius.circular(28),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                width: double.infinity,
                padding: const EdgeInsets.fromLTRB(22, 25, 22, 23),
                decoration: const BoxDecoration(
                  gradient: LinearGradient(
                    colors: [
                      Color(0xFFF5DCE5),
                      Color(0xFFFFF2ED),
                    ],
                  ),
                ),
                child: Column(
                  children: [
                    Row(
                      mainAxisAlignment: MainAxisAlignment.end,
                      children: [
                        _CircleAction(
                          icon: Icons.close_rounded,
                          onTap: () => Navigator.pop(context),
                        ),
                      ],
                    ),
                    TweenAnimationBuilder<double>(
                      tween: Tween(begin: .6, end: 1),
                      duration: const Duration(milliseconds: 750),
                      curve: Curves.elasticOut,
                      builder: (context, value, child) {
                        return Transform.scale(
                          scale: value,
                          child: child,
                        );
                      },
                      child: Container(
                        width: 75,
                        height: 75,
                        decoration: BoxDecoration(
                          color: Colors.white,
                          shape: BoxShape.circle,
                          boxShadow: [
                            BoxShadow(
                              color: AppColors.roseGold.withValues(alpha: .18),
                              blurRadius: 18,
                            ),
                          ],
                        ),
                        child: const Icon(
                          Icons.person_rounded,
                          size: 39,
                          color: AppColors.pinkDark,
                        ),
                      ),
                    ),
                    const SizedBox(height: 14),
                    Text(
                      name,
                      textAlign: TextAlign.center,
                      style: const TextStyle(
                        color: AppColors.text,
                        fontSize: 20,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                    const SizedBox(height: 6),
                    Text(
                      email,
                      textAlign: TextAlign.center,
                      style: const TextStyle(
                        color: AppColors.muted,
                        fontSize: 12,
                      ),
                    ),
                    const SizedBox(height: 13),
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 12,
                        vertical: 7,
                      ),
                      decoration: BoxDecoration(
                        color: Colors.white,
                        borderRadius: BorderRadius.circular(30),
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Icon(
                            verified
                                ? Icons.verified_rounded
                                : Icons.info_outline_rounded,
                            color: verified
                                ? AppColors.green
                                : AppColors.roseGold,
                            size: 15,
                          ),
                          const SizedBox(width: 7),
                          Text(
                            verified
                                ? 'Email terverifikasi'
                                : 'Email belum terverifikasi',
                            style: const TextStyle(
                              color: AppColors.text,
                              fontSize: 10,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
              Flexible(
                child: SingleChildScrollView(
                  padding: const EdgeInsets.all(20),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text(
                        'Detail Informasi',
                        style: TextStyle(
                          color: AppColors.text,
                          fontSize: 15,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                      const SizedBox(height: 15),
                      _AccountInfoTile(
                        icon: Icons.person_outline_rounded,
                        title: 'Nama Lengkap',
                        value: name,
                        index: 0,
                      ),
                      _AccountInfoTile(
                        icon: Icons.email_outlined,
                        title: 'Alamat Email',
                        value: email,
                        index: 1,
                      ),
                      _AccountInfoTile(
                        icon: Icons.phone_outlined,
                        title: 'Nomor Telepon',
                        value: phone.isEmpty
                            ? 'Belum ditambahkan'
                            : phone,
                        index: 2,
                      ),
                      _AccountInfoTile(
                        icon: Icons.location_on_outlined,
                        title: 'Alamat Pengiriman',
                        value: address.isEmpty
                            ? 'Belum ditambahkan'
                            : address,
                        index: 3,
                      ),
                      const SizedBox(height: 12),
                      Container(
                        width: double.infinity,
                        padding: const EdgeInsets.all(14),
                        decoration: BoxDecoration(
                          color: Colors.white,
                          borderRadius: BorderRadius.circular(16),
                          border: Border.all(color: AppColors.divider),
                        ),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            const Text(
                              'ID Pengguna',
                              style: TextStyle(
                                color: AppColors.muted,
                                fontSize: 10,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                            const SizedBox(height: 7),
                            Row(
                              children: [
                                Expanded(
                                  child: Text(
                                    uid,
                                    style: const TextStyle(
                                      color: AppColors.text,
                                      fontSize: 10,
                                      fontWeight: FontWeight.w600,
                                    ),
                                  ),
                                ),
                                IconButton(
                                  tooltip: 'Salin UID',
                                  visualDensity: VisualDensity.compact,
                                  onPressed: () async {
                                    await Clipboard.setData(
                                      ClipboardData(text: uid),
                                    );
                                    if (context.mounted) {
                                      _showSnack(
                                        context,
                                        'ID pengguna berhasil disalin.',
                                      );
                                    }
                                  },
                                  icon: const Icon(
                                    Icons.copy_rounded,
                                    size: 17,
                                    color: AppColors.pinkDark,
                                  ),
                                ),
                              ],
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
              ),
              Padding(
                padding: const EdgeInsets.fromLTRB(20, 0, 20, 20),
                child: SizedBox(
                  width: double.infinity,
                  height: 48,
                  child: FilledButton(
                    onPressed: () => Navigator.pop(context),
                    style: FilledButton.styleFrom(
                      backgroundColor: AppColors.pinkDark,
                      foregroundColor: Colors.white,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(15),
                      ),
                    ),
                    child: const Text(
                      'Tutup Informasi',
                      style: TextStyle(fontWeight: FontWeight.w700),
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _AccountInfoTile extends StatelessWidget {
  final IconData icon;
  final String title;
  final String value;
  final int index;

  const _AccountInfoTile({
    required this.icon,
    required this.title,
    required this.value,
    required this.index,
  });

  @override
  Widget build(BuildContext context) {
    return _Entrance(
      delay: index * 85,
      child: Container(
        width: double.infinity,
        margin: const EdgeInsets.only(bottom: 10),
        padding: const EdgeInsets.all(13),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: AppColors.divider),
        ),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Container(
              width: 38,
              height: 38,
              decoration: BoxDecoration(
                color: AppColors.pinkLight.withValues(alpha: .75),
                borderRadius: BorderRadius.circular(12),
              ),
              child: Icon(
                icon,
                color: AppColors.pinkDark,
                size: 19,
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    title,
                    style: const TextStyle(
                      color: AppColors.muted,
                      fontSize: 10,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                  const SizedBox(height: 5),
                  Text(
                    value,
                    style: const TextStyle(
                      color: AppColors.text,
                      fontSize: 12,
                      fontWeight: FontWeight.w700,
                      height: 1.45,
                    ),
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
// WHATSAPP HELP CENTER
// ============================================================

class _InformationMenus extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    return _MenuCard(
      children: [
        _MenuItem(
          icon: Icons.support_agent_rounded,
          title: 'Hubungi Admin',
          subtitle: 'Bantuan langsung melalui WhatsApp',
          onTap: () => _showWhatsAppHelp(context),
        ),
        _MenuItem(
          icon: Icons.info_outline_rounded,
          title: 'Tentang Flo Bucket',
          subtitle: 'Kenali aplikasi dan layanan kami',
          showDivider: false,
          onTap: () => _showInfo(
            context,
            'Tentang Flo Bucket',
            'Flo Bucket adalah aplikasi toko bunga yang dirancang untuk membantu kamu menemukan bunga dan merencanakan buket untuk setiap momen spesial.',
            Icons.local_florist_rounded,
          ),
        ),
      ],
    );
  }
}

void _showWhatsAppHelp(BuildContext context) {
  showGeneralDialog<void>(
    context: context,
    barrierDismissible: true,
    barrierLabel: 'Bantuan WhatsApp',
    barrierColor: Colors.black.withValues(alpha: .42),
    transitionDuration: const Duration(milliseconds: 400),
    pageBuilder: (dialogContext, animation, secondaryAnimation) {
      return Center(
        child: _WhatsAppHelpDialog(
          onWhatsApp: () => _openWhatsApp(context),
          onCopy: () async {
            await Clipboard.setData(
              const ClipboardData(text: '082183454230'),
            );

            if (context.mounted) {
              _showSnack(context, 'Nomor WhatsApp berhasil disalin.');
            }
          },
        ),
      );
    },
    transitionBuilder: (context, animation, secondaryAnimation, child) {
      return FadeTransition(
        opacity: animation,
        child: SlideTransition(
          position: Tween<Offset>(
            begin: const Offset(0, .12),
            end: Offset.zero,
          ).animate(
            CurvedAnimation(
              parent: animation,
              curve: Curves.easeOutCubic,
            ),
          ),
          child: child,
        ),
      );
    },
  );
}

class _WhatsAppHelpDialog extends StatelessWidget {
  final VoidCallback onWhatsApp;
  final VoidCallback onCopy;

  const _WhatsAppHelpDialog({
    required this.onWhatsApp,
    required this.onCopy,
  });

  @override
  Widget build(BuildContext context) {
    final width = MediaQuery.of(context).size.width;

    return Container(
      width: width > 520 ? 440 : width - 32,
      margin: const EdgeInsets.symmetric(horizontal: 16),
      padding: const EdgeInsets.all(22),
      decoration: BoxDecoration(
        color: AppColors.background,
        borderRadius: BorderRadius.circular(27),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: .13),
            blurRadius: 30,
            offset: const Offset(0, 14),
          ),
        ],
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Row(
            children: [
              const Spacer(),
              _CircleAction(
                icon: Icons.close_rounded,
                onTap: () => Navigator.pop(context),
              ),
            ],
          ),
          TweenAnimationBuilder<double>(
            tween: Tween(begin: .5, end: 1),
            duration: const Duration(milliseconds: 850),
            curve: Curves.elasticOut,
            builder: (context, value, child) {
              return Transform.scale(
                scale: value,
                child: child,
              );
            },
            child: Container(
              width: 82,
              height: 82,
              decoration: BoxDecoration(
                color: const Color(0xFFE8F7EC),
                borderRadius: BorderRadius.circular(27),
              ),
              child: const Icon(
                Icons.support_agent_rounded,
                color: Color(0xFF23834A),
                size: 43,
              ),
            ),
          ),
          const SizedBox(height: 19),
          const Text(
            'Kami Siap Membantu!',
            textAlign: TextAlign.center,
            style: TextStyle(
              color: AppColors.text,
              fontSize: 21,
              fontWeight: FontWeight.w800,
            ),
          ),
          const SizedBox(height: 8),
          const Text(
            'Punya pertanyaan tentang pesanan, produk, atau layanan Flo Bucket? Hubungi admin kami melalui WhatsApp.',
            textAlign: TextAlign.center,
            style: TextStyle(
              color: AppColors.muted,
              fontSize: 12,
              height: 1.7,
            ),
          ),
          const SizedBox(height: 22),
          Container(
            width: double.infinity,
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              gradient: const LinearGradient(
                colors: [
                  Color(0xFFF7E4EA),
                  Color(0xFFFFF4EE),
                ],
              ),
              borderRadius: BorderRadius.circular(19),
              border: Border.all(color: Colors.white),
            ),
            child: Row(
              children: [
                Container(
                  width: 48,
                  height: 48,
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(15),
                  ),
                  child: const Icon(
                    Icons.chat_rounded,
                    color: Color(0xFF23834A),
                    size: 25,
                  ),
                ),
                const SizedBox(width: 13),
                const Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'WhatsApp Admin',
                        style: TextStyle(
                          color: AppColors.muted,
                          fontSize: 10,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                      SizedBox(height: 5),
                      Text(
                        '0821 8345 4230',
                        style: TextStyle(
                          color: AppColors.text,
                          fontSize: 16,
                          fontWeight: FontWeight.w800,
                          letterSpacing: .3,
                        ),
                      ),
                    ],
                  ),
                ),
                IconButton(
                  tooltip: 'Salin nomor',
                  onPressed: onCopy,
                  icon: const Icon(
                    Icons.copy_rounded,
                    color: AppColors.pinkDark,
                    size: 20,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 20),
          SizedBox(
            width: double.infinity,
            height: 51,
            child: FilledButton.icon(
              onPressed: onWhatsApp,
              icon: const Icon(Icons.chat_rounded),
              label: const Text(
                'Chat Admin Sekarang',
                style: TextStyle(
                  fontWeight: FontWeight.w800,
                  fontSize: 13,
                ),
              ),
              style: FilledButton.styleFrom(
                backgroundColor: const Color(0xFF23834A),
                foregroundColor: Colors.white,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(15),
                ),
              ),
            ),
          ),
          const SizedBox(height: 11),
          const Text(
            'Terima kasih telah memilih Flo Bucket.',
            textAlign: TextAlign.center,
            style: TextStyle(
              color: AppColors.muted,
              fontSize: 10,
              fontStyle: FontStyle.italic,
            ),
          ),
        ],
      ),
    );
  }
}

Future<void> _openWhatsApp(BuildContext context) async {
  final uri = Uri.parse(
    'https://wa.me/6282183454230?text=${Uri.encodeComponent('Halo Admin Flo Bucket, saya ingin bertanya mengenai layanan Flo Bucket.')}',
  );

  try {
    final opened = await launchUrl(
      uri,
      mode: LaunchMode.externalApplication,
    );

    if (!opened && context.mounted) {
      _showSnack(context, 'WhatsApp tidak dapat dibuka.');
    }
  } catch (e) {
    if (context.mounted) {
      _showSnack(context, 'Tidak dapat membuka WhatsApp: $e');
    }
  }
}

// ============================================================
// EDIT PROFILE
// ============================================================

class _EditProfileSheet extends StatefulWidget {
  final String name;
  final String phone;
  final String address;

  final Future<void> Function(
    String name,
    String phone,
    String address,
  ) onSave;

  const _EditProfileSheet({
    required this.name,
    required this.phone,
    required this.address,
    required this.onSave,
  });

  @override
  State<_EditProfileSheet> createState() => _EditProfileSheetState();
}

class _EditProfileSheetState extends State<_EditProfileSheet> {
  final _formKey = GlobalKey<FormState>();

  late final TextEditingController nameController;
  late final TextEditingController phoneController;
  late final TextEditingController addressController;

  bool saving = false;

  @override
  void initState() {
    super.initState();

    nameController = TextEditingController(text: widget.name);
    phoneController = TextEditingController(text: widget.phone);
    addressController = TextEditingController(text: widget.address);
  }

  @override
  void dispose() {
    nameController.dispose();
    phoneController.dispose();
    addressController.dispose();
    super.dispose();
  }

  InputDecoration _decoration(String label, IconData icon) {
    return InputDecoration(
      labelText: label,
      prefixIcon: Icon(
        icon,
        color: AppColors.pinkDark,
        size: 20,
      ),
      filled: true,
      fillColor: Colors.white,
      contentPadding: const EdgeInsets.symmetric(
        horizontal: 15,
        vertical: 15,
      ),
      border: OutlineInputBorder(
        borderRadius: BorderRadius.circular(15),
        borderSide: const BorderSide(color: AppColors.divider),
      ),
      enabledBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(15),
        borderSide: const BorderSide(color: AppColors.divider),
      ),
      focusedBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(15),
        borderSide: const BorderSide(
          color: AppColors.pinkDark,
          width: 1.4,
        ),
      ),
    );
  }

  Future<void> submit() async {
    if (saving || !_formKey.currentState!.validate()) return;

    setState(() => saving = true);

    try {
      await widget.onSave(
        nameController.text,
        phoneController.text,
        addressController.text,
      );
    } finally {
      if (mounted) setState(() => saving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedPadding(
      duration: const Duration(milliseconds: 250),
      padding: EdgeInsets.only(
        bottom: MediaQuery.of(context).viewInsets.bottom,
      ),
      child: Container(
        constraints: BoxConstraints(
          maxHeight: MediaQuery.of(context).size.height * .88,
        ),
        padding: const EdgeInsets.fromLTRB(22, 14, 22, 24),
        decoration: const BoxDecoration(
          color: AppColors.background,
          borderRadius: BorderRadius.vertical(
            top: Radius.circular(28),
          ),
        ),
        child: SafeArea(
          top: false,
          child: SingleChildScrollView(
            child: Form(
              key: _formKey,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisSize: MainAxisSize.min,
                children: [
                  Center(
                    child: Container(
                      width: 42,
                      height: 4,
                      decoration: BoxDecoration(
                        color: AppColors.textLight,
                        borderRadius: BorderRadius.circular(10),
                      ),
                    ),
                  ),
                  const SizedBox(height: 24),
                  const Text(
                    'Edit Profil',
                    style: TextStyle(
                      color: AppColors.text,
                      fontSize: 22,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                  const SizedBox(height: 7),
                  const Text(
                    'Perbarui informasi akun dan alamat pengirimanmu.',
                    style: TextStyle(
                      color: AppColors.muted,
                      fontSize: 12,
                      height: 1.5,
                    ),
                  ),
                  const SizedBox(height: 22),
                  TextFormField(
                    controller: nameController,
                    textCapitalization: TextCapitalization.words,
                    decoration: _decoration(
                      'Nama lengkap',
                      Icons.person_outline,
                    ),
                    validator: (value) {
                      if (value == null || value.trim().length < 2) {
                        return 'Nama minimal 2 karakter.';
                      }
                      return null;
                    },
                  ),
                  const SizedBox(height: 14),
                  TextFormField(
                    controller: phoneController,
                    keyboardType: TextInputType.phone,
                    decoration: _decoration(
                      'Nomor telepon',
                      Icons.phone_outlined,
                    ),
                    validator: (value) {
                      if (value != null &&
                          value.trim().isNotEmpty &&
                          value.trim().length < 8) {
                        return 'Nomor telepon belum valid.';
                      }
                      return null;
                    },
                  ),
                  const SizedBox(height: 14),
                  TextFormField(
                    controller: addressController,
                    minLines: 2,
                    maxLines: 4,
                    textCapitalization: TextCapitalization.sentences,
                    decoration: _decoration(
                      'Alamat pengiriman',
                      Icons.location_on_outlined,
                    ),
                  ),
                  const SizedBox(height: 22),
                  SizedBox(
                    width: double.infinity,
                    height: 50,
                    child: FilledButton(
                      onPressed: saving ? null : submit,
                      style: FilledButton.styleFrom(
                        backgroundColor: AppColors.pinkDark,
                        foregroundColor: Colors.white,
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(15),
                        ),
                      ),
                      child: saving
                          ? const SizedBox(
                              width: 21,
                              height: 21,
                              child: CircularProgressIndicator(
                                strokeWidth: 2,
                                color: Colors.white,
                              ),
                            )
                          : const Text(
                              'Simpan Perubahan',
                              style: TextStyle(
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

// ============================================================
// MENU COMPONENTS
// ============================================================

class _SectionTitle extends StatelessWidget {
  final String title;
  final String subtitle;

  const _SectionTitle({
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
            fontSize: 17,
            fontWeight: FontWeight.w800,
          ),
        ),
        const SizedBox(height: 5),
        Text(
          subtitle,
          style: const TextStyle(
            color: AppColors.muted,
            fontSize: 11,
          ),
        ),
      ],
    );
  }
}

class _MenuCard extends StatelessWidget {
  final List<Widget> children;

  const _MenuCard({required this.children});

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(21),
        border: Border.all(color: AppColors.divider),
        boxShadow: [
          BoxShadow(
            color: AppColors.text.withValues(alpha: .035),
            blurRadius: 18,
            offset: const Offset(0, 7),
          ),
        ],
      ),
      child: Column(children: children),
    );
  }
}

class _MenuItem extends StatefulWidget {
  final IconData icon;
  final String title;
  final String subtitle;
  final VoidCallback onTap;
  final bool showDivider;

  const _MenuItem({
    required this.icon,
    required this.title,
    required this.subtitle,
    required this.onTap,
    this.showDivider = true,
  });

  @override
  State<_MenuItem> createState() => _MenuItemState();
}

class _MenuItemState extends State<_MenuItem>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller;

  @override
  void initState() {
    super.initState();

    _controller = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 180),
      lowerBound: 0,
      upperBound: .035,
    );
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: widget.onTap,
        onHighlightChanged: (pressed) {
          if (pressed) {
            _controller.forward();
          } else {
            _controller.reverse();
          }
        },
        borderRadius: BorderRadius.circular(18),
        splashColor: AppColors.pinkLight.withValues(alpha: .5),
        child: AnimatedBuilder(
          animation: _controller,
          builder: (context, child) {
            return Transform.translate(
              offset: Offset(_controller.value * 35, 0),
              child: child,
            );
          },
          child: Padding(
            padding: const EdgeInsets.symmetric(
              horizontal: 14,
              vertical: 14,
            ),
            child: Column(
              children: [
                Row(
                  children: [
                    TweenAnimationBuilder<double>(
                      tween: Tween(begin: .85, end: 1),
                      duration: const Duration(milliseconds: 650),
                      curve: Curves.easeOutBack,
                      builder: (context, value, child) {
                        return Transform.scale(
                          scale: value,
                          child: child,
                        );
                      },
                      child: Container(
                        width: 44,
                        height: 44,
                        decoration: BoxDecoration(
                          color: AppColors.pinkLight.withValues(alpha: .75),
                          borderRadius: BorderRadius.circular(15),
                        ),
                        child: Icon(
                          widget.icon,
                          color: AppColors.pinkDark,
                          size: 21,
                        ),
                      ),
                    ),
                    const SizedBox(width: 13),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            widget.title,
                            style: const TextStyle(
                              color: AppColors.text,
                              fontSize: 12,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                          const SizedBox(height: 4),
                          Text(
                            widget.subtitle,
                            maxLines: 2,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(
                              color: AppColors.muted,
                              fontSize: 10,
                              height: 1.4,
                            ),
                          ),
                        ],
                      ),
                    ),
                    const Icon(
                      Icons.chevron_right_rounded,
                      color: AppColors.textLight,
                      size: 22,
                    ),
                  ],
                ),
                if (widget.showDivider)
                  const Padding(
                    padding: EdgeInsets.only(left: 57, top: 13),
                    child: Divider(
                      height: 1,
                      thickness: .7,
                      color: AppColors.divider,
                    ),
                  ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

// ============================================================
// BUTTONS
// ============================================================

class _CircleAction extends StatelessWidget {
  final IconData icon;
  final VoidCallback onTap;

  const _CircleAction({
    required this.icon,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return Material(
      color: Colors.white.withValues(alpha: .85),
      shape: const CircleBorder(),
      child: InkWell(
        customBorder: const CircleBorder(),
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.all(8),
          child: Icon(
            icon,
            size: 18,
            color: AppColors.text,
          ),
        ),
      ),
    );
  }
}

class _LoginButton extends StatelessWidget {
  final VoidCallback onPressed;

  const _LoginButton({required this.onPressed});

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      height: 52,
      width: double.infinity,
      child: FilledButton.icon(
        onPressed: onPressed,
        icon: const Icon(Icons.login_rounded),
        label: const Text(
          'Masuk ke Akun',
          style: TextStyle(fontWeight: FontWeight.w700),
        ),
        style: FilledButton.styleFrom(
          backgroundColor: AppColors.pinkDark,
          foregroundColor: Colors.white,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(15),
          ),
        ),
      ),
    );
  }
}

class _LogoutButton extends StatelessWidget {
  final VoidCallback onPressed;

  const _LogoutButton({required this.onPressed});

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      height: 51,
      width: double.infinity,
      child: OutlinedButton.icon(
        onPressed: onPressed,
        icon: const Icon(Icons.logout_rounded, size: 19),
        label: const Text(
          'Keluar dari Akun',
          style: TextStyle(fontWeight: FontWeight.w700),
        ),
        style: OutlinedButton.styleFrom(
          foregroundColor: AppColors.error,
          side: BorderSide(
            color: AppColors.error.withValues(alpha: .35),
          ),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(15),
          ),
        ),
      ),
    );
  }
}

// ============================================================
// ENTRANCE ANIMATION
// ============================================================

class _Entrance extends StatefulWidget {
  final Widget child;
  final int delay;

  const _Entrance({
    super.key,
    required this.child,
    required this.delay,
  });

  @override
  State<_Entrance> createState() => _EntranceState();
}

class _EntranceState extends State<_Entrance>
    with SingleTickerProviderStateMixin {
  late final AnimationController controller;
  late final Animation<double> fade;
  late final Animation<Offset> slide;
  late final Animation<double> scale;

  @override
  void initState() {
    super.initState();

    controller = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 780),
    );

    fade = CurvedAnimation(
      parent: controller,
      curve: Curves.easeOut,
    );

    slide = Tween<Offset>(
      begin: const Offset(0, .12),
      end: Offset.zero,
    ).animate(
      CurvedAnimation(
        parent: controller,
        curve: Curves.easeOutCubic,
      ),
    );

    scale = Tween<double>(
      begin: .97,
      end: 1,
    ).animate(
      CurvedAnimation(
        parent: controller,
        curve: Curves.easeOutBack,
      ),
    );

    Future<void>.delayed(
      Duration(milliseconds: widget.delay),
      () {
        if (mounted) controller.forward();
      },
    );
  }

  @override
  void dispose() {
    controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return FadeTransition(
      opacity: fade,
      child: SlideTransition(
        position: slide,
        child: ScaleTransition(
          scale: scale,
          child: widget.child,
        ),
      ),
    );
  }
}

// ============================================================
// FOOTER
// ============================================================

class _ProfileFooter extends StatelessWidget {
  const _ProfileFooter();

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        TweenAnimationBuilder<double>(
          tween: Tween(begin: -.15, end: .15),
          duration: const Duration(milliseconds: 1800),
          curve: Curves.easeInOut,
          builder: (context, value, child) {
            return Transform.rotate(
              angle: value,
              child: child,
            );
          },
          child: const Icon(
            Icons.local_florist_rounded,
            color: AppColors.roseGold,
            size: 25,
          ),
        ),
        const SizedBox(height: 8),
        const Text(
          'FLO BUCKET',
          style: TextStyle(
            color: AppColors.text,
            fontSize: 10,
            fontWeight: FontWeight.w800,
            letterSpacing: 3,
          ),
        ),
        const SizedBox(height: 5),
        Text(
          'Made with love, for every moment.',
          style: TextStyle(
            color: AppColors.muted.withValues(alpha: .9),
            fontSize: 10,
            fontStyle: FontStyle.italic,
          ),
        ),
      ],
    );
  }
}

// ============================================================
// LOADING & ERROR
// ============================================================

class _ProfileLoading extends StatelessWidget {
  const _ProfileLoading();

  @override
  Widget build(BuildContext context) {
    return const Scaffold(
      backgroundColor: AppColors.background,
      body: Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            CircularProgressIndicator(
              color: AppColors.pinkDark,
            ),
            SizedBox(height: 16),
            Text(
              'Memuat profil Flo Bucket...',
              style: TextStyle(color: AppColors.muted),
            ),
          ],
        ),
      ),
    );
  }
}

class _ProfileError extends StatelessWidget {
  final String message;

  const _ProfileError({required this.message});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      body: Center(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Icon(
                Icons.cloud_off_rounded,
                color: AppColors.pinkDark,
                size: 42,
              ),
              const SizedBox(height: 14),
              Text(
                message,
                textAlign: TextAlign.center,
                style: const TextStyle(color: AppColors.muted),
              ),
              const SizedBox(height: 12),
              TextButton(
                onPressed: () {
                  FirebaseAuth.instance.currentUser?.reload();
                },
                child: const Text('Coba lagi'),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

// ============================================================
// INFORMATION POPUP
// ============================================================

void _showInfo(
  BuildContext context,
  String title,
  String description,
  IconData icon,
) {
  showGeneralDialog<void>(
    context: context,
    barrierDismissible: true,
    barrierLabel: title,
    barrierColor: Colors.black.withValues(alpha: .4),
    transitionDuration: const Duration(milliseconds: 350),
    pageBuilder: (dialogContext, animation, secondaryAnimation) {
      return Center(
        child: Container(
          width: MediaQuery.of(context).size.width > 520
              ? 430
              : MediaQuery.of(context).size.width - 36,
          margin: const EdgeInsets.all(18),
          padding: const EdgeInsets.all(25),
          decoration: BoxDecoration(
            color: AppColors.background,
            borderRadius: BorderRadius.circular(26),
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                width: 68,
                height: 68,
                decoration: BoxDecoration(
                  color: AppColors.pinkLight,
                  borderRadius: BorderRadius.circular(21),
                ),
                child: Icon(
                  icon,
                  size: 32,
                  color: AppColors.pinkDark,
                ),
              ),
              const SizedBox(height: 18),
              Text(
                title,
                textAlign: TextAlign.center,
                style: const TextStyle(
                  color: AppColors.text,
                  fontSize: 20,
                  fontWeight: FontWeight.w800,
                ),
              ),
              const SizedBox(height: 10),
              Text(
                description,
                textAlign: TextAlign.center,
                style: const TextStyle(
                  color: AppColors.muted,
                  fontSize: 13,
                  height: 1.7,
                ),
              ),
              const SizedBox(height: 23),
              SizedBox(
                width: double.infinity,
                height: 47,
                child: FilledButton(
                  onPressed: () => Navigator.pop(dialogContext),
                  style: FilledButton.styleFrom(
                    backgroundColor: AppColors.pinkDark,
                    foregroundColor: Colors.white,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(14),
                    ),
                  ),
                  child: const Text('Mengerti'),
                ),
              ),
            ],
          ),
        ),
      );
    },
    transitionBuilder: (context, animation, secondaryAnimation, child) {
      return FadeTransition(
        opacity: animation,
        child: ScaleTransition(
          scale: Tween<double>(
            begin: .9,
            end: 1,
          ).animate(
            CurvedAnimation(
              parent: animation,
              curve: Curves.easeOutBack,
            ),
          ),
          child: child,
        ),
      );
    },
  );
}

// ============================================================
// SNACKBAR
// ============================================================

void _showSnack(BuildContext context, String message) {
  ScaffoldMessenger.of(context)
    ..hideCurrentSnackBar()
    ..showSnackBar(
      SnackBar(
        content: Text(message),
        behavior: SnackBarBehavior.floating,
        backgroundColor: AppColors.text,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(14),
        ),
      ),
    );
}
