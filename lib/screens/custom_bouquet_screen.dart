
import 'dart:convert';
import 'dart:math' as math;
import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import 'package:http/http.dart' as http;

import 'checkout_screen.dart';
import '../theme/app_theme.dart';
import '../utils/currency_formatter.dart';

// =============================================================
// FLO BUCKET — AI CUSTOM BOUQUET STUDIO
// =============================================================

class _ChatMessage {
  final String text;
  final bool isAI;
  final Uint8List? image;
  final bool isGeneratedImage;
  final DateTime time;

  _ChatMessage({
    required this.text,
    required this.isAI,
    this.image,
    this.isGeneratedImage = false,
  }) : time = DateTime.now();
}

class CustomBouquetScreen extends StatefulWidget {
  const CustomBouquetScreen({super.key});

  @override
  State<CustomBouquetScreen> createState() =>
      _CustomBouquetScreenState();
}

class _CustomBouquetScreenState extends State<CustomBouquetScreen>
    with TickerProviderStateMixin {
  static const String _aiBaseUrl =
      'https://flo-bucket-ai.m-fazli-anan.workers.dev';

  final ImagePicker _picker = ImagePicker();
  final TextEditingController _messageController =
      TextEditingController();
  final ScrollController _chatScrollController =
      ScrollController();

  final List<_ChatMessage> _messages = [];

  // =========================================================
  // ANIMATION
  // =========================================================

  late final AnimationController _entranceController;
  late final AnimationController _pulseController;
  late final AnimationController _typingController;
  late final AnimationController _sendController;

  // =========================================================
  // AI STATE
  // =========================================================

  Uint8List? _pendingImage;
  Uint8List? _referenceImage;
  Uint8List? _generatedImage;

  String _analysisText = '';
  String _aiStatus = '';

  bool _isAnalyzing = false;
  bool _isGenerating = false;
  bool _isTyping = false;
  bool _designApproved = false;

  bool get _isBusy => _isAnalyzing || _isGenerating;

  // =========================================================
  // KATALOG DAN HARGA
  // =========================================================

  String? wrapper;
  String? ribbon;
  String? accessory;

  final Map<String, int> flowerQuantities = {
    'Mawar': 0,
    'Tulip': 0,
    'Lily': 0,
    'Daisy': 0,
    'Baby Breath': 0,
  };

  final Map<String, int> flowerPrices = {
    'Mawar': 12000,
    'Tulip': 18000,
    'Lily': 20000,
    'Daisy': 8000,
    'Baby Breath': 10000,
  };

  final Map<String, int> wrapperPrices = {
    'Pink Pastel': 15000,
    'Putih': 12000,
    'Cream': 12000,
    'Hitam Premium': 18000,
  };

  final Map<String, int> ribbonPrices = {
    'Satin': 8000,
    'Organza': 12000,
    'Velvet': 15000,
    'Tanpa Pita': 0,
  };

  final Map<String, int> accessoryPrices = {
    'Tanpa Aksesori': 0,
    'Kartu Ucapan': 5000,
    'Boneka Mini': 20000,
    'Lampu LED': 15000,
  };

  int get totalQuantity =>
      flowerQuantities.values.fold(0, (sum, value) => sum + value);

  int get flowerTotal => flowerPrices.entries.fold(
        0,
        (sum, entry) =>
            sum + entry.value * (flowerQuantities[entry.key] ?? 0),
      );

  int get totalPrice =>
      flowerTotal +
      (wrapper == null ? 0 : wrapperPrices[wrapper!] ?? 0) +
      (ribbon == null ? 0 : ribbonPrices[ribbon!] ?? 0) +
      (accessory == null ? 0 : accessoryPrices[accessory!] ?? 0);

  List<String> get selectedFlowers => flowerQuantities.entries
      .where((entry) => entry.value > 0)
      .map((entry) => entry.key)
      .toList();

  // =========================================================
  // INITIALIZATION
  // =========================================================

  @override
  void initState() {
    super.initState();

    _entranceController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1100),
    )..forward();

    _pulseController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 2200),
    )..repeat(reverse: true);

    _typingController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 900),
    )..repeat();

    _sendController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 350),
    );

    _messages.add(
      _ChatMessage(
        isAI: true,
        text: 'Halo! Selamat datang di Flo Bucket AI Studio 🌸\n\n'
            'Aku bisa menjadi teman konsultasi bungamu. 🌷\n\n'
            'Tanyakan arti bunga, cara merawatnya, rekomendasi hadiah, '
            'atau diskusikan desain buket yang kamu inginkan. '
            'Visualisasi buket akan dibuat saat kamu memintanya.',
      ),
    );
  }

  @override
  void dispose() {
    _entranceController.dispose();
    _pulseController.dispose();
    _typingController.dispose();
    _sendController.dispose();
    _messageController.dispose();
    _chatScrollController.dispose();
    super.dispose();
  }

  // =========================================================
  // RESPONSIVE BUILD
  // =========================================================

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: _buildAppBar(),
      body: LayoutBuilder(
        builder: (context, constraints) {
          final isDesktop = constraints.maxWidth >= 850;

          return Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 1050),
              child: Column(
                children: [
                  Expanded(
                    child: FadeTransition(
                      opacity: CurvedAnimation(
                        parent: _entranceController,
                        curve: Curves.easeOut,
                      ),
                      child: _buildChatArea(isDesktop: isDesktop),
                    ),
                  ),
                  _buildBottomOrderBar(isDesktop: isDesktop),
                ],
              ),
            ),
          );
        },
      ),
    );
  }

  PreferredSizeWidget _buildAppBar() {
    return AppBar(
      backgroundColor: AppColors.background,
      surfaceTintColor: Colors.transparent,
      elevation: 0,
      toolbarHeight: 76,
      titleSpacing: 16,
      title: Row(
        children: [
          AnimatedBuilder(
            animation: _pulseController,
            builder: (context, child) {
              final scale = 1 + (_pulseController.value * 0.045);

              return Transform.scale(
                scale: scale,
                child: Container(
                  width: 43,
                  height: 43,
                  decoration: BoxDecoration(
                    gradient: const LinearGradient(
                      begin: Alignment.topLeft,
                      end: Alignment.bottomRight,
                      colors: [
                        Color(0xFFC87996),
                        Color(0xFFEABBCB),
                      ],
                    ),
                    borderRadius: BorderRadius.circular(15),
                    boxShadow: [
                      BoxShadow(
                        color: AppColors.pinkDark.withValues(alpha: 0.2),
                        blurRadius: 13,
                        offset: const Offset(0, 5),
                      ),
                    ],
                  ),
                  child: const Icon(
                    Icons.auto_awesome_rounded,
                    color: Colors.white,
                    size: 23,
                  ),
                ),
              );
            },
          ),
          const SizedBox(width: 11),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  'Flo Bucket AI',
                  style: TextStyle(
                    color: AppColors.text,
                    fontSize: 17,
                    fontWeight: FontWeight.w900,
                    letterSpacing: -0.3,
                  ),
                ),
                const SizedBox(height: 3),
                Row(
                  children: [
                    Container(
                      width: 7,
                      height: 7,
                      decoration: const BoxDecoration(
                        color: Color(0xFF72A985),
                        shape: BoxShape.circle,
                      ),
                    ),
                    const SizedBox(width: 6),
                    Text(
                      _isBusy ? 'Sedang bekerja...' : 'AI Bouquet Designer',
                      style: const TextStyle(
                        color: AppColors.muted,
                        fontSize: 10,
                        fontWeight: FontWeight.w500,
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
          IconButton(
            tooltip: 'Mulai percakapan baru',
            onPressed: _isBusy ? null : _startNewChat,
            icon: const Icon(
              Icons.add_comment_outlined,
              color: AppColors.pinkDark,
              size: 21,
            ),
          ),
        ],
      ),
      bottom: PreferredSize(
        preferredSize: const Size.fromHeight(1),
        child: Container(
          height: 1,
          color: AppColors.divider.withValues(alpha: 0.7),
        ),
      ),
    );
  }

  Widget _buildChatArea({required bool isDesktop}) {
    return Container(
      width: double.infinity,
      margin: EdgeInsets.symmetric(
        horizontal: isDesktop ? 18 : 0,
        vertical: 8,
      ),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(isDesktop ? 25 : 0),
        border: isDesktop
            ? Border.all(color: AppColors.divider)
            : null,
        boxShadow: isDesktop
            ? [
                BoxShadow(
                  color: AppColors.pinkDark.withValues(alpha: 0.035),
                  blurRadius: 25,
                  offset: const Offset(0, 7),
                ),
              ]
            : null,
      ),
      child: Column(
        children: [
          _buildChatWelcomeStrip(),
          Expanded(
            child: ListView.builder(
              controller: _chatScrollController,
              padding: EdgeInsets.fromLTRB(
                isDesktop ? 25 : 16,
                20,
                isDesktop ? 25 : 16,
                20,
              ),
              itemCount: _messages.length + (_isTyping ? 1 : 0),
              itemBuilder: (context, index) {
                if (_isTyping && index == _messages.length) {
                  return _buildTypingIndicator();
                }

                return _buildMessageBubble(_messages[index]);
              },
            ),
          ),
          _buildComposer(),
        ],
      ),
    );
  }

  Widget _buildChatWelcomeStrip() {
    return Container(
      padding: const EdgeInsets.symmetric(
        horizontal: 16,
        vertical: 11,
      ),
      decoration: BoxDecoration(
        color: const Color(0xFFFFF8FA),
        border: Border(
          bottom: BorderSide(
            color: AppColors.pinkLight.withValues(alpha: 0.8),
          ),
        ),
      ),
      child: Row(
        children: [
          const Icon(
            Icons.auto_awesome_rounded,
            color: AppColors.pinkDark,
            size: 15,
          ),
          const SizedBox(width: 8),
          const Expanded(
            child: Text(
              'Tanya seputar bunga atau rancang buket bersama Flo AI.',
              style: TextStyle(
                color: AppColors.muted,
                fontSize: 10,
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
          if (_designApproved)
            Container(
              padding: const EdgeInsets.symmetric(
                horizontal: 9,
                vertical: 5,
              ),
              decoration: BoxDecoration(
                color: const Color(0xFFEAF5EC),
                borderRadius: BorderRadius.circular(20),
              ),
              child: const Text(
                'DESAIN DISETUJUI',
                style: TextStyle(
                  color: Color(0xFF548464),
                  fontSize: 8,
                  fontWeight: FontWeight.w900,
                ),
              ),
            ),
        ],
      ),
    );
  }

  // =========================================================
  // MESSAGE BUBBLES
  // =========================================================

  Widget _buildMessageBubble(_ChatMessage message) {
    final isAI = message.isAI;

    return Padding(
      padding: const EdgeInsets.only(bottom: 20),
      child: Row(
        mainAxisAlignment:
            isAI ? MainAxisAlignment.start : MainAxisAlignment.end,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          if (isAI) ...[
            _buildAIAvatar(),
            const SizedBox(width: 9),
          ],
          Flexible(
            child: Column(
              crossAxisAlignment:
                  isAI ? CrossAxisAlignment.start : CrossAxisAlignment.end,
              children: [
                Padding(
                  padding: const EdgeInsets.only(
                    left: 3,
                    right: 3,
                    bottom: 6,
                  ),
                  child: Text(
                    isAI ? 'Flo AI' : 'Kamu',
                    style: const TextStyle(
                      color: AppColors.muted,
                      fontSize: 9,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
                Container(
                  constraints: const BoxConstraints(maxWidth: 550),
                  padding: const EdgeInsets.all(13),
                  decoration: BoxDecoration(
                    color: isAI
                        ? const Color(0xFFFFF8FA)
                        : const Color(0xFFF0E2E8),
                    borderRadius: BorderRadius.only(
                      topLeft: const Radius.circular(17),
                      topRight: const Radius.circular(17),
                      bottomLeft: Radius.circular(isAI ? 5 : 17),
                      bottomRight: Radius.circular(isAI ? 17 : 5),
                    ),
                    border: Border.all(
                      color: isAI
                          ? AppColors.pinkLight.withValues(alpha: 0.8)
                          : const Color(0xFFEBD6E0),
                    ),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      if (message.image != null &&
                          !message.isGeneratedImage) ...[
                        ClipRRect(
                          borderRadius: BorderRadius.circular(12),
                          child: Image.memory(
                            message.image!,
                            width: 260,
                            height: 210,
                            fit: BoxFit.cover,
                          ),
                        ),
                        if (message.text.isNotEmpty)
                          const SizedBox(height: 10),
                      ],
                      if (message.text.isNotEmpty)
                        Text(
                          message.text,
                          style: const TextStyle(
                            color: AppColors.text,
                            fontSize: 12,
                            height: 1.65,
                          ),
                        ),
                      if (message.isGeneratedImage) ...[
                        const SizedBox(height: 12),
                        ClipRRect(
                          borderRadius: BorderRadius.circular(13),
                          child: Image.memory(
                            message.image!,
                            width: 330,
                            fit: BoxFit.contain,
                          ),
                        ),
                        const SizedBox(height: 12),
                        _buildGeneratedImageActions(),
                      ],
                    ],
                  ),
                ),
                const SizedBox(height: 5),
                Text(
                  _formatTime(message.time),
                  style: const TextStyle(
                    color: AppColors.textLight,
                    fontSize: 9,
                  ),
                ),
              ],
            ),
          ),
          if (!isAI) const SizedBox(width: 9),
          if (!isAI) _buildUserAvatar(),
        ],
      ),
    );
  }

  Widget _buildAIAvatar() {
    return Container(
      width: 31,
      height: 31,
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          colors: [
            Color(0xFFC87996),
            Color(0xFFE9B9C9),
          ],
        ),
        borderRadius: BorderRadius.circular(11),
      ),
      child: const Icon(
        Icons.auto_awesome_rounded,
        color: Colors.white,
        size: 17,
      ),
    );
  }

  Widget _buildUserAvatar() {
    return Container(
      width: 31,
      height: 31,
      decoration: BoxDecoration(
        color: AppColors.pinkLight,
        borderRadius: BorderRadius.circular(11),
      ),
      child: const Icon(
        Icons.person_rounded,
        color: AppColors.pinkDark,
        size: 18,
      ),
    );
  }

  String _formatTime(DateTime time) {
    final hour = time.hour.toString().padLeft(2, '0');
    final minute = time.minute.toString().padLeft(2, '0');
    return '$hour:$minute';
  }

  // =========================================================
  // GENERATED IMAGE ACTIONS
  // =========================================================

  Widget _buildGeneratedImageActions() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            const Icon(
              Icons.verified_rounded,
              color: Color(0xFF72A985),
              size: 15,
            ),
            const SizedBox(width: 6),
            const Expanded(
              child: Text(
                'Visualisasi buket berhasil dibuat',
                style: TextStyle(
                  color: AppColors.text,
                  fontSize: 10,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ),
          ],
        ),
        const SizedBox(height: 11),
        Row(
          children: [
            Expanded(
              child: OutlinedButton.icon(
                onPressed: _isBusy ? null : _requestRevision,
                icon: const Icon(Icons.edit_outlined, size: 15),
                label: const Text(
                  'Revisi desain',
                  style: TextStyle(fontSize: 10),
                ),
                style: OutlinedButton.styleFrom(
                  foregroundColor: AppColors.pinkDark,
                  side: BorderSide(
                    color: AppColors.pinkDark.withValues(alpha: 0.3),
                  ),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(11),
                  ),
                  padding: const EdgeInsets.symmetric(vertical: 11),
                ),
              ),
            ),
            const SizedBox(width: 8),
            Expanded(
              child: FilledButton.icon(
                onPressed: _isBusy ? null : _approveDesign,
                icon: const Icon(Icons.check_rounded, size: 16),
                label: const Text(
                  'Setujui desain',
                  style: TextStyle(fontSize: 10),
                ),
                style: FilledButton.styleFrom(
                  backgroundColor: AppColors.pinkDark,
                  foregroundColor: Colors.white,
                  elevation: 0,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(11),
                  ),
                  padding: const EdgeInsets.symmetric(vertical: 11),
                ),
              ),
            ),
          ],
        ),
      ],
    );
  }

  // =========================================================
  // TYPING INDICATOR
  // =========================================================

  Widget _buildTypingIndicator() {
    return Padding(
      padding: const EdgeInsets.only(bottom: 18),
      child: Row(
        children: [
          _buildAIAvatar(),
          const SizedBox(width: 9),
          Container(
            padding: const EdgeInsets.symmetric(
              horizontal: 15,
              vertical: 13,
            ),
            decoration: BoxDecoration(
              color: const Color(0xFFFFF8FA),
              borderRadius: BorderRadius.circular(15),
              border: Border.all(color: AppColors.pinkLight),
            ),
            child: AnimatedBuilder(
              animation: _typingController,
              builder: (context, child) {
                return Row(
                  mainAxisSize: MainAxisSize.min,
                  children: List.generate(3, (index) {
                    final phase =
                        (_typingController.value + index * 0.22) % 1;
                    final offset = math.sin(phase * math.pi * 2) * 3;

                    return Transform.translate(
                      offset: Offset(0, offset),
                      child: Container(
                        width: 6,
                        height: 6,
                        margin: const EdgeInsets.symmetric(horizontal: 3),
                        decoration: const BoxDecoration(
                          color: AppColors.pinkDark,
                          shape: BoxShape.circle,
                        ),
                      ),
                    );
                  }),
                );
              },
            ),
          ),
        ],
      ),
    );
  }

  // =========================================================
  // CHAT COMPOSER
  // =========================================================

  Widget _buildComposer() {
    return Container(
      padding: const EdgeInsets.fromLTRB(12, 11, 12, 13),
      decoration: BoxDecoration(
        color: Colors.white,
        border: Border(
          top: BorderSide(
            color: AppColors.divider.withValues(alpha: 0.8),
          ),
        ),
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (_pendingImage != null) _buildPendingImagePreview(),
          Row(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              _buildAttachmentButton(),
              const SizedBox(width: 8),
              Expanded(
                child: ConstrainedBox(
                  constraints: const BoxConstraints(
                    minHeight: 45,
                    maxHeight: 115,
                  ),
                  child: TextField(
                    controller: _messageController,
                    minLines: 1,
                    maxLines: 4,
                    textCapitalization: TextCapitalization.sentences,
                    enabled: !_isBusy,
                    onSubmitted: (_) => _sendMessage(),
                    decoration: InputDecoration(
                      hintText: 'Tanyakan sesuatu atau ceritakan ide buketmu...',
                      hintStyle: const TextStyle(
                        color: AppColors.textLight,
                        fontSize: 11,
                      ),
                      filled: true,
                      fillColor: const Color(0xFFFAF6F8),
                      contentPadding: const EdgeInsets.symmetric(
                        horizontal: 15,
                        vertical: 13,
                      ),
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(24),
                        borderSide: BorderSide.none,
                      ),
                      enabledBorder: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(24),
                        borderSide: BorderSide(
                          color: AppColors.divider.withValues(alpha: 0.8),
                        ),
                      ),
                      focusedBorder: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(24),
                        borderSide: const BorderSide(
                          color: AppColors.pinkDark,
                          width: 1.2,
                        ),
                      ),
                    ),
                    style: const TextStyle(
                      color: AppColors.text,
                      fontSize: 12,
                      height: 1.4,
                    ),
                  ),
                ),
              ),
              const SizedBox(width: 8),
              _buildSendButton(),
            ],
          ),
          const SizedBox(height: 8),
          const Text(
            'AI dapat menghasilkan inspirasi desain. '
            'Harga akhir mengikuti katalog Flo Bucket.',
            textAlign: TextAlign.center,
            style: TextStyle(
              color: AppColors.textLight,
              fontSize: 9,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildAttachmentButton() {
    return Tooltip(
      message: 'Upload foto buket',
      child: Material(
        color: const Color(0xFFFFF1F5),
        borderRadius: BorderRadius.circular(15),
        child: InkWell(
          onTap: _isBusy ? null : _pickImage,
          borderRadius: BorderRadius.circular(15),
          child: SizedBox(
            width: 43,
            height: 45,
            child: Icon(
              Icons.add_photo_alternate_outlined,
              color: _isBusy
                  ? AppColors.textLight
                  : AppColors.pinkDark,
              size: 21,
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildSendButton() {
    return AnimatedBuilder(
      animation: _sendController,
      builder: (context, child) {
        return Transform.scale(
          scale: 1 + (_sendController.value * 0.08),
          child: child,
        );
      },
      child: Material(
        color: _isBusy
            ? AppColors.textLight
            : AppColors.pinkDark,
        borderRadius: BorderRadius.circular(15),
        child: InkWell(
          onTap: _isBusy ? null : _sendMessage,
          borderRadius: BorderRadius.circular(15),
          child: SizedBox(
            width: 45,
            height: 45,
            child: Center(
              child: _isBusy
                  ? const SizedBox(
                      width: 17,
                      height: 17,
                      child: CircularProgressIndicator(
                        strokeWidth: 2,
                        color: Colors.white,
                      ),
                    )
                  : const Icon(
                      Icons.send_rounded,
                      color: Colors.white,
                      size: 19,
                    ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildPendingImagePreview() {
    return Container(
      margin: const EdgeInsets.only(bottom: 10),
      alignment: Alignment.centerLeft,
      child: Stack(
        children: [
          ClipRRect(
            borderRadius: BorderRadius.circular(12),
            child: Image.memory(
              _pendingImage!,
              width: 85,
              height: 85,
              fit: BoxFit.cover,
            ),
          ),
          Positioned(
            right: 4,
            top: 4,
            child: Material(
              color: Colors.black.withValues(alpha: 0.6),
              borderRadius: BorderRadius.circular(20),
              child: InkWell(
                onTap: () => setState(() => _pendingImage = null),
                borderRadius: BorderRadius.circular(20),
                child: const Padding(
                  padding: EdgeInsets.all(4),
                  child: Icon(
                    Icons.close_rounded,
                    color: Colors.white,
                    size: 13,
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  // =========================================================
  // PICK IMAGE
  // =========================================================

  Future<void> _pickImage() async {
    try {
      final file = await _picker.pickImage(
        source: ImageSource.gallery,
        imageQuality: 85,
        maxWidth: 1800,
        maxHeight: 1800,
      );

      if (file == null) return;

      final bytes = await file.readAsBytes();

      if (bytes.length > 5 * 1024 * 1024) {
        _showMessage('Ukuran foto maksimal 5 MB.');
        return;
      }

      if (!mounted) return;

      setState(() {
        _pendingImage = bytes;
      });
    } catch (error) {
      if (!mounted) return;
      _showMessage('Gagal mengambil foto: ${_cleanError(error)}');
    }
  }

  // =========================================================
  // SEND MESSAGE
  // =========================================================

  Future<void> _sendMessage() async {
    if (_isBusy) return;

    final text = _messageController.text.trim();
    final image = _pendingImage;

    if (text.isEmpty && image == null) return;

    _sendController.forward().then((_) {
      if (mounted) _sendController.reverse();
    });

    _messageController.clear();

    setState(() {
      _pendingImage = null;
      _messages.add(
        _ChatMessage(
          isAI: false,
          text: text,
          image: image,
        ),
      );
      _isTyping = true;
      _designApproved = false;
    });

    _scrollToBottom();

    if (image != null) {
      await _processReferenceImage(image, text);
      return;
    }

    // Semua pesan teks tetap melewati Flo AI agar pertanyaan umum,
    // konsultasi, revisi, dan permintaan generate dikenali berdasarkan konteks.
    await _processTextPrompt(text);
  }

  // =========================================================
  // CONVERSATION CONTEXT
  // =========================================================

  List<Map<String, String>> _buildConversationHistory() {
    final previousMessages = _messages.length > 1
        ? _messages.sublist(0, _messages.length - 1)
        : <_ChatMessage>[];

    return previousMessages
        .where((message) => message.text.trim().isNotEmpty)
        .toList()
        .reversed
        .take(12)
        .toList()
        .reversed
        .map(
          (message) => {
            'role': message.isAI ? 'assistant' : 'user',
            'content': message.text.trim().substring(
                  0,
                  math.min(message.text.trim().length, 1200),
                ),
          },
        )
        .toList();
  }

  Map<String, dynamic>? _currentDesignPayload() {
    final hasDesign = totalQuantity > 0 ||
        wrapper != null ||
        ribbon != null ||
        accessory != null ||
        _analysisText.trim().isNotEmpty;

    if (!hasDesign) return null;

    return {
      'description': _analysisText,
      'flowers': Map<String, int>.from(flowerQuantities),
      'wrapper': wrapper,
      'ribbon': ribbon,
      'accessory': accessory,
    };
  }

  // =========================================================
  // NATURAL CONVERSATION + BOUQUET DESIGN
  // =========================================================

  Future<void> _processTextPrompt(String prompt) async {
    if (prompt.trim().isEmpty || _isBusy) return;

    setState(() {
      _isTyping = false;
      _isAnalyzing = true;
      _aiStatus = 'Flo AI sedang memahami pesanmu...';
    });

    try {
      final response = await http
          .post(
            Uri.parse('$_aiBaseUrl/recommend'),
            headers: {
              'Content-Type': 'application/json',
              'Accept': 'application/json',
            },
            body: jsonEncode({
              'message': prompt.trim(),
              'history': _buildConversationHistory(),
              'currentDesign': _currentDesignPayload(),
            }),
          )
          .timeout(const Duration(seconds: 120));

      dynamic decoded;

      try {
        decoded = jsonDecode(response.body);
      } catch (_) {
        throw Exception('Respons server bukan JSON yang valid.');
      }

      if (response.statusCode != 200 ||
          decoded is! Map ||
          decoded['success'] != true) {
        throw Exception(
          decoded is Map
              ? decoded['message']?.toString() ??
                  decoded['error']?.toString() ??
                  'Flo AI gagal merespons.'
              : 'Respons Flo AI tidak valid.',
        );
      }

      final reply = decoded['reply']?.toString().trim() ?? '';
      final rawRecommendation = decoded['recommendation'];
      final shouldGenerate = decoded['shouldGenerate'] == true;

      // Pertanyaan umum tidak boleh dipaksa menjadi rekomendasi buket.
      if (rawRecommendation is! Map) {
        if (!mounted) return;

        setState(() {
          _isAnalyzing = false;
          _isTyping = false;
          _aiStatus = 'Flo AI siap membantu.';
          _messages.add(
            _ChatMessage(
              isAI: true,
              text: reply.isNotEmpty
                  ? reply
                  : 'Tentu, ada hal lain tentang bunga yang ingin kamu tanyakan?',
            ),
          );
        });

        _scrollToBottom();
        return;
      }

      final recommendation =
          Map<String, dynamic>.from(rawRecommendation);

      final analysis =
          decoded['analysis']?.toString().trim().isNotEmpty == true
              ? decoded['analysis'].toString().trim()
              : recommendation['description']?.toString().trim() ?? '';

      if (!mounted) return;

      _applyRecommendationFromAI(recommendation);

      setState(() {
        _analysisText = analysis;
        _isAnalyzing = false;
        _isTyping = false;
        _aiStatus = shouldGenerate
            ? 'Desain siap divisualisasikan.'
            : 'Rancangan buket berhasil diperbarui.';
      });

      await Future.delayed(const Duration(milliseconds: 300));

      if (!mounted) return;

      setState(() {
        _messages.add(
          _ChatMessage(
            isAI: true,
            text: reply.isNotEmpty
                ? reply
                : shouldGenerate
                    ? 'Rancangan buketnya sudah siap. Aku akan membuat visualisasinya.'
                    : 'Rancangan buket sudah diperbarui. Kamu bisa memberi arahan lagi kapan saja.',
          ),
        );
      });

      _scrollToBottom();

      // Gambar hanya dibuat jika pelanggan meminta atau mengonfirmasi.
      if (shouldGenerate) {
        setState(() {
          _isGenerating = true;
          _aiStatus = 'AI sedang membuat visualisasi buketmu...';
        });
        await _generateImage();
      }
    } catch (error) {
      if (!mounted) return;

      setState(() {
        _isAnalyzing = false;
        _isGenerating = false;
        _isTyping = false;
        _aiStatus = 'Flo AI belum berhasil merespons.';
        _messages.add(
          _ChatMessage(
            isAI: true,
            text: 'Maaf, aku mengalami kendala saat memproses pesanmu. '
                'Coba kirim sekali lagi, ya.\n\n'
                'Detail: ${_cleanError(error)}',
          ),
        );
      });

      _scrollToBottom();
    } finally {
      if (mounted) {
        setState(() {
          _isAnalyzing = false;
          _isGenerating = false;
          _isTyping = false;
        });
      }
    }
  }

  // =========================================================
  // APPLY RECOMMENDATION TO REAL CATALOG
  // =========================================================

void _applyRecommendationFromAI(
  Map<String, dynamic> recommendation,
) {
  final newQuantities = <String, int>{
    for (final flower in flowerQuantities.keys) flower: 0,
  };

  final rawFlowers = recommendation['flowers'];

  if (rawFlowers is Map) {
    for (final entry in rawFlowers.entries) {
      final name = entry.key.toString().trim();

      if (!newQuantities.containsKey(name)) continue;

      final rawValue = entry.value;
      final quantity = rawValue is num
          ? rawValue.toInt()
          : int.tryParse(rawValue.toString()) ?? 0;

      newQuantities[name] = quantity.clamp(0, 30).toInt();
    }
  } else if (rawFlowers is List) {
    for (final item in rawFlowers) {
      if (item is! Map) continue;

      final name = item['name']?.toString().trim() ?? '';

      if (!newQuantities.containsKey(name)) continue;

      final rawValue = item['quantity'];
      final quantity = rawValue is num
          ? rawValue.toInt()
          : int.tryParse(rawValue?.toString() ?? '') ?? 0;

      newQuantities[name] = quantity.clamp(0, 30).toInt();
    }
  }

  var quantityTotal = newQuantities.values.fold<int>(
    0,
    (sum, value) => sum + value,
  );

  if (quantityTotal < 3) {
    newQuantities['Mawar'] = 3;
    quantityTotal = 3;
  }

  const validWrappers = [
    'Pink Pastel',
    'Putih',
    'Cream',
    'Hitam Premium',
  ];

  const validRibbons = [
    'Satin',
    'Organza',
    'Velvet',
    'Tanpa Pita',
  ];

  const validAccessories = [
    'Tanpa Aksesori',
    'Kartu Ucapan',
    'Boneka Mini',
    'Lampu LED',
  ];

  final recommendedWrapper =
      recommendation['wrapper']?.toString().trim();

  final recommendedRibbon =
      recommendation['ribbon']?.toString().trim();

  final recommendedAccessory =
      recommendation['accessory']?.toString().trim();

  if (!mounted) return;

  setState(() {
    for (final flower in flowerQuantities.keys) {
      flowerQuantities[flower] = newQuantities[flower] ?? 0;
    }

    wrapper = validWrappers.contains(recommendedWrapper)
        ? recommendedWrapper
        : 'Pink Pastel';

    ribbon = validRibbons.contains(recommendedRibbon)
        ? recommendedRibbon
        : 'Satin';

    accessory = validAccessories.contains(recommendedAccessory)
        ? recommendedAccessory
        : 'Tanpa Aksesori';

    _designApproved = false;
  });
}

  // =========================================================
  // PROCESS REFERENCE PHOTO
  // =========================================================

  Future<void> _processReferenceImage(
    Uint8List image,
    String additionalPrompt,
  ) async {
    setState(() {
      _isTyping = false;
      _isAnalyzing = true;
      _aiStatus = 'AI sedang mempelajari foto referensimu...';
    });

    try {
      final response = await http
          .post(
            Uri.parse('$_aiBaseUrl/analyze'),
            headers: {
              'Content-Type': 'application/json',
              'Accept': 'application/json',
            },
            body: jsonEncode({
              'image': _imageDataUri(image),
            }),
          )
          .timeout(const Duration(seconds: 120));

      final dynamic decoded = jsonDecode(response.body);

      if (response.statusCode != 200 ||
          decoded is! Map ||
          decoded['success'] != true) {
        throw Exception(
          decoded is Map
              ? decoded['message'] ??
                  decoded['error'] ??
                  'Analisis foto gagal.'
              : 'Respons analisis tidak valid.',
        );
      }

      final analysis =
          decoded['analysis']?.toString().trim() ?? '';

      if (analysis.isEmpty) {
        throw Exception('AI tidak menemukan detail buket.');
      }

      if (!mounted) return;

      setState(() {
        _referenceImage = image;
        _analysisText = analysis;
        _isAnalyzing = false;
        _isTyping = true;
        _aiStatus = 'Analisis foto berhasil.';
      });

      _applyAnalysisFromAI(analysis);

      await Future.delayed(const Duration(milliseconds: 500));

      if (!mounted) return;

      setState(() {
        _isTyping = false;
        _messages.add(
          _ChatMessage(
            isAI: true,
            text: 'Foto referensimu sudah aku pelajari! ✨\n\n'
                'Aku sudah mengenali elemen desain yang terlihat dan '
                'menerapkannya sebagai rancangan awal di katalog.\n\n'
                '${additionalPrompt.isNotEmpty ? 'Catatan tambahanmu: $additionalPrompt\n\n' : ''}'
                'Silakan ceritakan bagian yang ingin disesuaikan. '
                'Kalau rancangan ini sudah sesuai, minta aku untuk '
                'membuat visualisasinya.',
          ),
        );
      });

      _scrollToBottom();
    } catch (error) {
      if (!mounted) return;

      setState(() {
        _isAnalyzing = false;
        _isTyping = false;
        _aiStatus = 'Proses foto gagal.';
        _messages.add(
          _ChatMessage(
            isAI: true,
            text: 'Maaf, aku belum berhasil memproses foto tersebut. '
                'Coba kirim ulang foto dengan kualitas yang lebih jelas, ya.\n\n'
                'Detail: ${_cleanError(error)}',
          ),
        );
      });

      _scrollToBottom();
    } finally {
      if (mounted) {
        setState(() {
          _isAnalyzing = false;
          _isGenerating = false;
        });
      }
    }
  }

  // =========================================================
  // APPLY PHOTO ANALYSIS TO CATALOG
  // =========================================================

  void _applyAnalysisFromAI(String analysis) {
    final text = analysis.toLowerCase();

    final detected = <String, int>{
      'Mawar': _containsAny(text, ['rose', 'roses', 'mawar']) ? 1 : 0,
      'Tulip': _containsAny(text, ['tulip']) ? 1 : 0,
      'Lily': _containsAny(
        text,
        ['lily', 'lilies', 'lilium', 'bakung'],
      )
          ? 1
          : 0,
      'Daisy': _containsAny(
        text,
        ['daisy', 'daisies', 'krisan'],
      )
          ? 1
          : 0,
      'Baby Breath': _containsAny(
        text,
        ['baby breath', 'baby\'s breath', 'gypsophila'],
      )
          ? 1
          : 0,
    };

    setState(() {
      for (final key in flowerQuantities.keys) {
        flowerQuantities[key] = detected[key] ?? 0;
      }

      if (totalQuantity > 0 && totalQuantity < 3) {
        final firstDetected = flowerQuantities.entries.firstWhere(
          (entry) => entry.value > 0,
        );

        flowerQuantities[firstDetected.key] = 3;
      }

      if (_containsAny(text, ['brown', 'cokelat', 'kraft'])) {
        wrapper = 'Cream';
      } else if (_containsAny(text, ['black', 'hitam'])) {
        wrapper = 'Hitam Premium';
      } else if (_containsAny(text, ['pink', 'merah muda'])) {
        wrapper = 'Pink Pastel';
      } else if (_containsAny(text, ['white', 'cream', 'off-white'])) {
        wrapper = 'Putih';
      }

      if (_containsAny(text, ['burgundy', 'maroon', 'wine', 'velvet'])) {
        ribbon = 'Velvet';
      } else if (_containsAny(text, ['organza'])) {
        ribbon = 'Organza';
      } else if (_containsAny(text, ['satin'])) {
        ribbon = 'Satin';
      } else if (_containsAny(text, ['no ribbon', 'without ribbon'])) {
        ribbon = 'Tanpa Pita';
      }

      if (_containsAny(text, ['teddy bear', 'mini doll', 'boneka'])) {
        accessory = 'Boneka Mini';
      } else if (_containsAny(text, ['greeting card', 'message card'])) {
        accessory = 'Kartu Ucapan';
      } else if (_containsAny(text, ['led light', 'fairy light'])) {
        accessory = 'Lampu LED';
      }

      wrapper ??= 'Cream';
      ribbon ??= 'Tanpa Pita';
      accessory ??= 'Tanpa Aksesori';
    });
  }

  bool _containsAny(String text, List<String> words) {
    return words.any((word) => text.contains(word));
  }

  
Future<void> _generateImage({
  String extraPrompt = '',
}) async {
  if (_analysisText.trim().isEmpty) {
    throw Exception('Belum ada deskripsi desain buket.');
  }

  final selectedDetails = flowerQuantities.entries
      .where((entry) => entry.value > 0)
      .map((entry) => '${entry.value} ${entry.key}')
      .join(', ');

  final description = '''
Create a premium, photorealistic luxury flower bouquet product photograph.

Main design description:
$_analysisText

Customer revision instructions:
$extraPrompt

Selected flower quantities:
$selectedDetails

Wrapping: ${wrapper ?? 'Pink Pastel'}
Ribbon: ${ribbon ?? 'Satin'}
Accessory: ${accessory ?? 'Tanpa Aksesori'}

Visual requirements:
- Use the main design description as the primary reference.
- Show the entire bouquet clearly.
- Realistic flower petals and natural botanical details.
- Beautifully balanced flower arrangement.
- Elegant wrapping and ribbon details.
- Soft professional studio lighting.
- Clean luxury product photography background.
- No text, watermark, logo, or human hands.
''';

  final response = await http
      .post(
        Uri.parse('$_aiBaseUrl/generate'),
        headers: {
          'Content-Type': 'application/json',
          'Accept': 'image/*',
        },
        body: jsonEncode({
          'description': description,
        }),
      )
      .timeout(const Duration(seconds: 180));

  if (response.statusCode != 200) {
    var message = 'Pembuatan gambar gagal.';

    try {
      final data = jsonDecode(response.body);

      if (data is Map) {
        message = data['message']?.toString() ??
            data['error']?.toString() ??
            message;
      }
    } catch (_) {}

    throw Exception(message);
  }

  final contentType =
      response.headers['content-type']?.toLowerCase() ?? '';

  if (!contentType.startsWith('image/')) {
    throw Exception('Respons AI bukan berupa gambar.');
  }

  final generated = response.bodyBytes;

  if (generated.isEmpty) {
    throw Exception('Gambar yang dihasilkan AI kosong.');
  }

  if (!mounted) return;

  setState(() {
    _generatedImage = generated;
    _designApproved = false;

    _messages.add(
      _ChatMessage(
        isAI: true,
        text: extraPrompt.isEmpty
            ? 'Ini dia hasil desain buket yang sudah aku buat! 🌸\n\n'
                'Perhatikan hasilnya. Kalau ada bagian yang ingin '
                'diubah, cukup tuliskan instruksinya di chat.\n\n'
                'Kalau sudah sesuai dengan keinginanmu, tekan '
                '"Setujui desain".'
            : 'Aku sudah mencoba menyesuaikan desain berdasarkan '
                'instruksi revisimu. ✨\n\n'
                'Silakan periksa hasil terbarunya. Kamu masih bisa '
                'meminta revisi lagi atau menyetujui desain ini.',
        image: generated,
        isGeneratedImage: true,
      ),
    );
  });

  _scrollToBottom();
}

  String _imageDataUri(Uint8List bytes) {
    var mime = 'image/jpeg';

    if (bytes.length >= 8 &&
        bytes[0] == 0x89 &&
        bytes[1] == 0x50 &&
        bytes[2] == 0x4E &&
        bytes[3] == 0x47) {
      mime = 'image/png';
    } else if (bytes.length >= 12 &&
        String.fromCharCodes(bytes.sublist(0, 4)) == 'RIFF' &&
        String.fromCharCodes(bytes.sublist(8, 12)) == 'WEBP') {
      mime = 'image/webp';
    }

    return 'data:$mime;base64,${base64Encode(bytes)}';
  }

  // =========================================================
  // TEXT REVISION
  // =========================================================

  Future<void> _processRevision(String prompt) async {
    // Revisi dipahami oleh model bersama riwayat percakapan dan desain aktif.
    await _processTextPrompt(prompt);
  }

  void _requestRevision() {
    _messageController.text = '';
    FocusScope.of(context).unfocus();
    _showMessage('Tuliskan perubahan desain yang kamu inginkan di chat.');
  }

  // =========================================================
  // APPROVE DESIGN
  // =========================================================

void _approveDesign() {
  if (_generatedImage == null) {
    _showMessage('Buat visualisasi desain terlebih dahulu.');
    return;
  }

  if (totalQuantity < 3) {
    _showMessage(
      'Minimal buket harus terdiri dari 3 tangkai bunga.',
    );
    return;
  }

  if (wrapper == null || ribbon == null || accessory == null) {
    _showMessage('Rincian bahan buket belum lengkap.');
    return;
  }

  setState(() {
    _designApproved = true;
  });

  _addAIMessage(
    'Yeay! Desain buketmu sudah disetujui. 💗\n\n'
    'Aku sudah menyiapkan estimasi kebutuhan bahan berdasarkan '
    'hasil rekomendasi dan katalog Flo Bucket.\n\n'
    'Kamu bisa melihat rincian harga melalui tombol '
    '"Ringkasan Pesanan" di bagian bawah halaman.',
  );

  _scrollToBottom();
}

  void _addAIMessage(String text) {
    setState(() {
      _messages.add(
        _ChatMessage(
          isAI: true,
          text: text,
        ),
      );
    });
  }

  // =========================================================
  // BOTTOM ORDER BAR
  // =========================================================

  Widget _buildBottomOrderBar({
    required bool isDesktop,
  }) {
    return Container(
      width: double.infinity,
      padding: EdgeInsets.fromLTRB(
        isDesktop ? 28 : 17,
        12,
        isDesktop ? 28 : 17,
        12,
      ),
      decoration: BoxDecoration(
        color: Colors.white,
        border: Border(
          top: BorderSide(
            color: AppColors.divider.withValues(alpha: 0.9),
          ),
        ),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.025),
            blurRadius: 15,
            offset: const Offset(0, -4),
          ),
        ],
      ),
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                const Text(
                  'ESTIMASI PESANAN',
                  style: TextStyle(
                    color: AppColors.muted,
                    fontSize: 8,
                    fontWeight: FontWeight.w800,
                    letterSpacing: 1,
                  ),
                ),
                const SizedBox(height: 4),
                AnimatedSwitcher(
                  duration: const Duration(milliseconds: 250),
                  child: Text(
                    formatRupiah(totalPrice),
                    key: ValueKey(totalPrice),
                    style: const TextStyle(
                      color: AppColors.pinkDark,
                      fontSize: 18,
                      fontWeight: FontWeight.w900,
                    ),
                  ),
                ),
                Text(
                  '$totalQuantity tangkai bunga',
                  style: const TextStyle(
                    color: AppColors.textLight,
                    fontSize: 9,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(width: 10),
          SizedBox(
            height: 47,
            child: FilledButton(
              onPressed: _isBusy ? null : _showSummary,
              style: FilledButton.styleFrom(
                backgroundColor: AppColors.pinkDark,
                disabledBackgroundColor:
                    AppColors.pinkDark.withValues(alpha: 0.4),
                foregroundColor: Colors.white,
                elevation: 0,
                padding: const EdgeInsets.symmetric(horizontal: 17),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(14),
                ),
              ),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  const Icon(
                    Icons.receipt_long_rounded,
                    size: 17,
                  ),
                  const SizedBox(width: 8),
                  Text(
                    isDesktop ? 'Ringkasan Pesanan' : 'Ringkasan',
                    style: const TextStyle(
                      fontSize: 11,
                      fontWeight: FontWeight.w800,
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

  // =========================================================
  // SUMMARY POPUP
  // =========================================================

  void _showSummary() {
    if (!_designApproved) {
      _showMessage(
        'Setujui desain AI terlebih dahulu sebelum melanjutkan pesanan.',
      );
      return;
    }

    if (totalQuantity < 3) {
      _showMessage('Minimal buket terdiri dari 3 tangkai bunga.');
      return;
    }

    if (wrapper == null || ribbon == null || accessory == null) {
      _showMessage('Rincian bahan belum lengkap.');
      return;
    }

    showGeneralDialog<void>(
      context: context,
      barrierDismissible: true,
      barrierLabel: 'Tutup ringkasan',
      barrierColor: Colors.black.withValues(alpha: 0.4),
      transitionDuration: const Duration(milliseconds: 380),
      pageBuilder: (dialogContext, animation, secondaryAnimation) {
        return Dialog(
          backgroundColor: AppColors.background,
          insetPadding: const EdgeInsets.symmetric(horizontal: 18),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(25),
          ),
          child: _buildSummaryDialogContent(dialogContext),
        );
      },
      transitionBuilder: (
        context,
        animation,
        secondaryAnimation,
        child,
      ) {
        final curved = CurvedAnimation(
          parent: animation,
          curve: Curves.easeOutBack,
          reverseCurve: Curves.easeInCubic,
        );

        return FadeTransition(
          opacity: animation,
          child: ScaleTransition(
            scale: Tween<double>(
              begin: 0.88,
              end: 1,
            ).animate(curved),
            child: child,
          ),
        );
      },
    );
  }

  Widget _buildSummaryDialogContent(BuildContext dialogContext) {
    return ConstrainedBox(
      constraints: const BoxConstraints(maxWidth: 480),
      child: Padding(
        padding: const EdgeInsets.all(21),
        child: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                width: 61,
                height: 61,
                decoration: BoxDecoration(
                  gradient: const LinearGradient(
                    colors: [
                      Color(0xFFF5DCE5),
                      Color(0xFFFBEDE8),
                    ],
                  ),
                  borderRadius: BorderRadius.circular(19),
                ),
                child: const Icon(
                  Icons.local_florist_rounded,
                  color: AppColors.pinkDark,
                  size: 31,
                ),
              ),
              const SizedBox(height: 14),
              const Text(
                'Your Bouquet Design',
                textAlign: TextAlign.center,
                style: TextStyle(
                  color: AppColors.text,
                  fontSize: 20,
                  fontWeight: FontWeight.w900,
                ),
              ),
              const SizedBox(height: 5),
              const Text(
                'Desain buket pilihanmu sudah siap dipesan.',
                textAlign: TextAlign.center,
                style: TextStyle(
                  color: AppColors.muted,
                  fontSize: 10,
                ),
              ),
              if (_generatedImage != null) ...[
                const SizedBox(height: 16),
                ClipRRect(
                  borderRadius: BorderRadius.circular(15),
                  child: Image.memory(
                    _generatedImage!,
                    width: double.infinity,
                    height: 165,
                    fit: BoxFit.contain,
                  ),
                ),
              ],
              const SizedBox(height: 17),
              Container(
                width: double.infinity,
                padding: const EdgeInsets.all(15),
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(17),
                  border: Border.all(color: AppColors.divider),
                ),
                child: Column(
                  children: [
                    ...flowerQuantities.entries
                        .where((entry) => entry.value > 0)
                        .map(
                          (entry) => _summaryPriceRow(
                            '${entry.key} × ${entry.value} tangkai',
                            formatRupiah(
                              flowerPrices[entry.key]! * entry.value,
                            ),
                          ),
                        ),
                    _summaryPriceRow(
                      'Pembungkus · $wrapper',
                      formatRupiah(wrapperPrices[wrapper!]!),
                    ),
                    _summaryPriceRow(
                      'Pita · $ribbon',
                      formatRupiah(ribbonPrices[ribbon!]!),
                    ),
                    _summaryPriceRow(
                      'Aksesori · $accessory',
                      formatRupiah(accessoryPrices[accessory!]!),
                    ),
                    const Padding(
                      padding: EdgeInsets.symmetric(vertical: 12),
                      child: Divider(
                        height: 1,
                        color: AppColors.divider,
                      ),
                    ),
                    Row(
                      children: [
                        const Expanded(
                          child: Text(
                            'TOTAL ESTIMASI',
                            style: TextStyle(
                              color: AppColors.text,
                              fontSize: 11,
                              fontWeight: FontWeight.w900,
                            ),
                          ),
                        ),
                        Flexible(
                          child: Text(
                            formatRupiah(totalPrice),
                            textAlign: TextAlign.end,
                            style: const TextStyle(
                              color: AppColors.pinkDark,
                              fontSize: 18,
                              fontWeight: FontWeight.w900,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 11),
              const Text(
                'Harga dihitung berdasarkan katalog bahan Flo Bucket. '
                'Jumlah bahan dapat disesuaikan saat konfirmasi pesanan.',
                textAlign: TextAlign.center,
                style: TextStyle(
                  color: AppColors.muted,
                  fontSize: 9,
                  height: 1.5,
                ),
              ),
              const SizedBox(height: 18),
              SizedBox(
                width: double.infinity,
                height: 49,
                child: FilledButton(
                  onPressed: () {
                    Navigator.pop(dialogContext);

                    Navigator.push(
                      context,
                      MaterialPageRoute(
                        builder: (_) => CheckoutScreen(
                          customBouquet: {
                            'name': 'Custom Bouquet',
                            'price': totalPrice,
                            'flowers': selectedFlowers,
                            'flowerQuantities':
                                Map<String, int>.from(flowerQuantities),
                            'wrapper': wrapper!,
                            'ribbon': ribbon!,
                            'accessory': accessory!,
                          },
                        ),
                      ),
                    );
                  },
                  style: FilledButton.styleFrom(
                    backgroundColor: AppColors.pinkDark,
                    foregroundColor: Colors.white,
                    elevation: 0,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(14),
                    ),
                  ),
                  child: const Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Icon(Icons.shopping_bag_outlined, size: 18),
                      SizedBox(width: 9),
                      Text(
                        'Buat Pesanan',
                        style: TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                      SizedBox(width: 8),
                      Icon(Icons.arrow_forward_rounded, size: 16),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 8),
              TextButton(
                onPressed: () => Navigator.pop(dialogContext),
                child: const Text(
                  'Kembali ke percakapan',
                  style: TextStyle(
                    color: AppColors.muted,
                    fontSize: 10,
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _summaryPriceRow(String label, String value) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 6),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Expanded(
            child: Text(
              label,
              style: const TextStyle(
                color: AppColors.muted,
                fontSize: 10,
              ),
            ),
          ),
          const SizedBox(width: 8),
          Flexible(
            child: Text(
              value,
              textAlign: TextAlign.end,
              style: const TextStyle(
                color: AppColors.text,
                fontSize: 10,
                fontWeight: FontWeight.w700,
              ),
            ),
          ),
        ],
      ),
    );
  }

  // =========================================================
  // CHAT UTILITIES
  // =========================================================

  void _scrollToBottom() {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!_chatScrollController.hasClients) return;

      _chatScrollController.animateTo(
        _chatScrollController.position.maxScrollExtent,
        duration: const Duration(milliseconds: 450),
        curve: Curves.easeOutCubic,
      );
    });
  }

  void _startNewChat() {
    if (_isBusy) return;

    setState(() {
      _messages.clear();
      _pendingImage = null;
      _referenceImage = null;
      _generatedImage = null;
      _analysisText = '';
      _aiStatus = '';
      _designApproved = false;

      for (final key in flowerQuantities.keys) {
        flowerQuantities[key] = 0;
      }

      wrapper = null;
      ribbon = null;
      accessory = null;

      _messages.add(
        _ChatMessage(
          isAI: true,
          text: 'Halo, kita mulai percakapan baru! 🌸\n\n'
              'Kamu bisa bertanya tentang bunga, meminta saran hadiah, '
              'atau mulai merancang buket kapan saja.',
        ),
      );
    });

    _scrollToBottom();
  }

  String _cleanError(Object error) {
    return error.toString().replaceFirst('Exception: ', '');
  }

  void _showMessage(String message) {
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(
          content: Text(message),
          behavior: SnackBarBehavior.floating,
          backgroundColor: AppColors.pinkDark,
          duration: const Duration(seconds: 3),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(13),
          ),
        ),
      );
  }
}
