import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:go_router/go_router.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/utils/app_toast.dart';
import '../../../../core/widgets/gradient_button.dart';

class AdminLandingConfigPage extends StatefulWidget {
  const AdminLandingConfigPage({super.key});

  @override
  State<AdminLandingConfigPage> createState() => _AdminLandingConfigPageState();
}

class _AdminLandingConfigPageState extends State<AdminLandingConfigPage> {
  final _formKey = GlobalKey<FormState>();

  bool _isSaving = false;

  // Controllers
  late final TextEditingController _restaurantNameController;
  late final TextEditingController _taglineController;
  late final TextEditingController _logoUrlController;

  late final TextEditingController _displayPhoneController;
  late final TextEditingController _waNumberController;
  late final TextEditingController _waMessageController;
  late final TextEditingController _openingTimeController;
  late final TextEditingController _closingTimeController;

  late final TextEditingController _instagramUrlController;
  late final TextEditingController _mapsUrlController;

  late final TextEditingController _shopeeFoodUrlController;
  late final TextEditingController _grabFoodUrlController;
  late final TextEditingController _goFoodUrlController;

  late final TextEditingController _cateringTitleController;
  late final TextEditingController _cateringSubtitleController;
  late final TextEditingController _cateringWaMessageController;

  @override
  void initState() {
    super.initState();
    _restaurantNameController = TextEditingController(text: 'LEMAKIN');
    _taglineController = TextEditingController(text: 'Jajanan by');
    _logoUrlController = TextEditingController();

    _displayPhoneController = TextEditingController(text: '0838-1930-9651');
    _waNumberController = TextEditingController(text: '6283819309651');
    _waMessageController = TextEditingController(
      text: 'Halo Admin Lemakin, saya ingin bertanya tentang menu dan pemesanan',
    );
    _openingTimeController = TextEditingController(text: '09:00');
    _closingTimeController = TextEditingController(text: '21:00');

    _instagramUrlController =
        TextEditingController(text: 'https://instagram.com/lemakin_');
    _mapsUrlController =
        TextEditingController(text: 'https://maps.google.com/?q=Lemakin');

    _shopeeFoodUrlController = TextEditingController(
      text:
          'https://shopee.co.id/universal-link/now-food/shop/23483840?deep_and_deferred=1&shareChannel=whatsapp',
    );
    _grabFoodUrlController = TextEditingController(
      text:
          'https://r.grab.com/g/6-20260811_155400_8094d016a858438cb4964fb57e401dc8_MEXMPS-6-C8DBATAYC7D2AN',
    );
    _goFoodUrlController =
        TextEditingController(text: 'https://gofood.link/a/UfsYYaJ');

    _cateringTitleController =
        TextEditingController(text: 'Catering & Snack Box');
    _cateringSubtitleController = TextEditingController(
      text: 'Menerima pesanan porsi besar untuk acara keluarga & kantor.',
    );
    _cateringWaMessageController = TextEditingController(
      text:
          'Halo Admin Lemakin, saya ingin bertanya tentang pesanan Catering & Snack Box',
    );

    _fetchSettings();
  }

  @override
  void dispose() {
    _restaurantNameController.dispose();
    _taglineController.dispose();
    _logoUrlController.dispose();

    _displayPhoneController.dispose();
    _waNumberController.dispose();
    _waMessageController.dispose();
    _openingTimeController.dispose();
    _closingTimeController.dispose();

    _instagramUrlController.dispose();
    _mapsUrlController.dispose();

    _shopeeFoodUrlController.dispose();
    _grabFoodUrlController.dispose();
    _goFoodUrlController.dispose();

    _cateringTitleController.dispose();
    _cateringSubtitleController.dispose();
    _cateringWaMessageController.dispose();

    super.dispose();
  }

  Future<void> _fetchSettings() async {
    try {
      final doc = await FirebaseFirestore.instance
          .collection('settings')
          .doc('store')
          .get()
          .timeout(const Duration(seconds: 4));

      if (doc.exists && doc.data() != null) {
        final sData = doc.data()!;

        if (sData['restaurantName'] != null) {
          _restaurantNameController.text = sData['restaurantName'] as String;
        }
        if (sData['tagline'] != null) {
          _taglineController.text = sData['tagline'] as String;
        }
        if (sData['logoUrl'] != null) {
          _logoUrlController.text = sData['logoUrl'] as String;
        }

        if (sData['displayPhone'] != null) {
          _displayPhoneController.text = sData['displayPhone'] as String;
        }
        if (sData['waNumber'] != null) {
          _waNumberController.text = sData['waNumber'] as String;
        }
        if (sData['waMessage'] != null) {
          _waMessageController.text = sData['waMessage'] as String;
        }
        if (sData['openingTime'] != null) {
          _openingTimeController.text = sData['openingTime'] as String;
        }
        if (sData['closingTime'] != null) {
          _closingTimeController.text = sData['closingTime'] as String;
        }

        if (sData['instagramUrl'] != null) {
          _instagramUrlController.text = sData['instagramUrl'] as String;
        }
        if (sData['mapsUrl'] != null) {
          _mapsUrlController.text = sData['mapsUrl'] as String;
        }

        if (sData['shopeeFoodUrl'] != null) {
          _shopeeFoodUrlController.text = sData['shopeeFoodUrl'] as String;
        }
        if (sData['grabFoodUrl'] != null) {
          _grabFoodUrlController.text = sData['grabFoodUrl'] as String;
        }
        if (sData['goFoodUrl'] != null) {
          _goFoodUrlController.text = sData['goFoodUrl'] as String;
        }

        if (sData['cateringTitle'] != null) {
          _cateringTitleController.text = sData['cateringTitle'] as String;
        }
        if (sData['cateringSubtitle'] != null) {
          _cateringSubtitleController.text =
              sData['cateringSubtitle'] as String;
        }
        if (sData['cateringWaMessage'] != null) {
          _cateringWaMessageController.text =
              sData['cateringWaMessage'] as String;
        }

        if (mounted) {
          setState(() {});
        }
      }
    } catch (_) {
      // Defaults already populated in initState
    }
  }

  Future<void> _selectTime(
    BuildContext context,
    TextEditingController controller,
  ) async {
    TimeOfDay initialTime = const TimeOfDay(hour: 9, minute: 0);
    try {
      final parts = controller.text.split(':');
      if (parts.length == 2) {
        initialTime = TimeOfDay(
          hour: int.parse(parts[0]),
          minute: int.parse(parts[1]),
        );
      }
    } catch (_) {}

    final TimeOfDay? picked = await showTimePicker(
      context: context,
      initialTime: initialTime,
      builder: (context, child) {
        return Theme(
          data: Theme.of(context).copyWith(
            colorScheme: const ColorScheme.light(primary: AppColors.primary),
          ),
          child: child!,
        );
      },
    );

    if (picked != null) {
      final formatted =
          '${picked.hour.toString().padLeft(2, '0')}:${picked.minute.toString().padLeft(2, '0')}';
      controller.text = formatted;
      setState(() {});
    }
  }

  Future<void> _saveSettings() async {
    if (!_formKey.currentState!.validate()) return;

    setState(() {
      _isSaving = true;
    });

    try {
      await FirebaseFirestore.instance.collection('settings').doc('store').set({
        'restaurantName': _restaurantNameController.text.trim(),
        'tagline': _taglineController.text.trim(),
        'logoUrl': _logoUrlController.text.trim(),
        'displayPhone': _displayPhoneController.text.trim(),
        'waNumber': _waNumberController.text.trim(),
        'waMessage': _waMessageController.text.trim(),
        'openingTime': _openingTimeController.text.trim(),
        'closingTime': _closingTimeController.text.trim(),
        'instagramUrl': _instagramUrlController.text.trim(),
        'mapsUrl': _mapsUrlController.text.trim(),
        'shopeeFoodUrl': _shopeeFoodUrlController.text.trim(),
        'grabFoodUrl': _grabFoodUrlController.text.trim(),
        'goFoodUrl': _goFoodUrlController.text.trim(),
        'cateringTitle': _cateringTitleController.text.trim(),
        'cateringSubtitle': _cateringSubtitleController.text.trim(),
        'cateringWaMessage': _cateringWaMessageController.text.trim(),
      }, SetOptions(merge: true));

      if (mounted) {
        showAppToast(
          context,
          'Konfigurasi Landing Page berhasil disimpan!',
          type: AppToastType.success,
        );
      }
    } catch (e) {
      if (mounted) {
        showAppToast(
          context,
          'Gagal menyimpan konfigurasi: $e',
          type: AppToastType.error,
        );
      }
    } finally {
      if (mounted) {
        setState(() {
          _isSaving = false;
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.scaffoldBackground,
      appBar: AppBar(
        backgroundColor: Colors.white,
        elevation: 0,
        leading: IconButton(
          icon: const Icon(Icons.arrow_back_ios_new, size: 18),
          color: AppColors.textDark,
          onPressed: () {
            if (context.canPop()) {
              context.pop();
            } else {
              context.go('/admin/dashboard');
            }
          },
        ),
        title: const Text(
          'Landing Page Config',
          style: TextStyle(
            color: AppColors.textDark,
            fontSize: 17,
            fontWeight: FontWeight.bold,
          ),
        ),
        actions: [
          IconButton(
            tooltip: 'Lihat Landing Page',
            onPressed: () => context.push('/landing'),
            icon: const Icon(Icons.open_in_new, size: 20, color: AppColors.primary),
          ),
          const SizedBox(width: 8),
        ],
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(16, 16, 16, 32),
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 860),
            child: Form(
              key: _formKey,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  // Hero Gradient Header Card
                  _buildHeroHeaderCard(),
                  const SizedBox(height: 18),

                  // Section 1: Identitas & Brand
                  _buildSectionCard(
                    title: 'Identitas & Brand Resto',
                    subtitle: 'Atur nama resto, logo, dan tagline utama di header landing page',
                    icon: Icons.storefront_rounded,
                    accentColor: AppColors.primary,
                    children: [
                      Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          // Logo Preview
                          ListenableBuilder(
                            listenable: _logoUrlController,
                            builder: (context, _) {
                              final hasLogo = _logoUrlController.text.trim().isNotEmpty;
                              return Container(
                                width: 80,
                                height: 80,
                                decoration: BoxDecoration(
                                  color: Colors.white,
                                  shape: BoxShape.circle,
                                  border: Border.all(
                                    color: AppColors.border,
                                    width: 2,
                                  ),
                                  boxShadow: [
                                    BoxShadow(
                                      color: Colors.black.withValues(alpha: 0.04),
                                      blurRadius: 8,
                                      offset: const Offset(0, 3),
                                    ),
                                  ],
                                  image: hasLogo
                                      ? DecorationImage(
                                          image: NetworkImage(
                                            _logoUrlController.text.trim(),
                                          ),
                                          fit: BoxFit.contain,
                                        )
                                      : null,
                                ),
                                child: !hasLogo
                                    ? const Center(
                                        child: Icon(
                                          Icons.restaurant_rounded,
                                          color: AppColors.primary,
                                          size: 32,
                                        ),
                                      )
                                    : null,
                              );
                            },
                          ),
                          const SizedBox(width: 14),
                          Expanded(
                            child: Column(
                              children: [
                                _buildModernTextField(
                                  controller: _restaurantNameController,
                                  label: 'Nama Restoran / Brand',
                                  hintText: 'Contoh: LEMAKIN',
                                  prefixIcon: Icons.badge_outlined,
                                ),
                                const SizedBox(height: 10),
                                _buildModernTextField(
                                  controller: _taglineController,
                                  label: 'Tagline Atas',
                                  hintText: 'Contoh: Jajanan by',
                                  prefixIcon: Icons.short_text_rounded,
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 12),
                      _buildModernTextField(
                        controller: _logoUrlController,
                        label: 'URL Logo Kustom (Opsional)',
                        hintText: 'https://domain.com/logo.png (Kosongkan jika pakai logo bawaan)',
                        prefixIcon: Icons.image_outlined,
                        onChanged: (_) => setState(() {}),
                      ),
                    ],
                  ),
                  const SizedBox(height: 16),

                  // Section 2: Kontak & Jam Operasional
                  _buildSectionCard(
                    title: 'Kontak & Jam Operasional',
                    subtitle: 'Informasi kontak WhatsApp dan jam buka resto di landing page',
                    icon: Icons.access_time_filled_rounded,
                    accentColor: const Color(0xFF2563EB),
                    children: [
                      Row(
                        children: [
                          Expanded(
                            child: _buildModernTextField(
                              controller: _displayPhoneController,
                              label: 'Format Tampilan Nomor HP',
                              hintText: '0838-1930-9651',
                              prefixIcon: Icons.phone_android_rounded,
                            ),
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            child: _buildModernTextField(
                              controller: _waNumberController,
                              label: 'Nomor WhatsApp (Tautan)',
                              hintText: '6283819309651',
                              prefixIcon: Icons.chat_rounded,
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 12),
                      _buildModernTextField(
                        controller: _waMessageController,
                        label: 'Template Pesan WhatsApp Pelanggan',
                        hintText: 'Halo Admin Lemakin, saya ingin bertanya...',
                        prefixIcon: Icons.sms_outlined,
                        maxLines: 2,
                      ),
                      const SizedBox(height: 12),
                      Row(
                        children: [
                          Expanded(
                            child: _buildModernTextField(
                              controller: _openingTimeController,
                              label: 'Jam Buka',
                              hintText: '09:00',
                              prefixIcon: Icons.access_time_rounded,
                              readOnly: true,
                              onTap: () => _selectTime(context, _openingTimeController),
                            ),
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            child: _buildModernTextField(
                              controller: _closingTimeController,
                              label: 'Jam Tutup',
                              hintText: '21:00',
                              prefixIcon: Icons.nightlight_round,
                              readOnly: true,
                              onTap: () => _selectTime(context, _closingTimeController),
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                  const SizedBox(height: 16),

                  // Section 3: Media Sosial & Maps
                  _buildSectionCard(
                    title: 'Media Sosial & Peta Lokasi',
                    subtitle: 'Tautan profil Instagram dan Google Maps outlet',
                    icon: Icons.public_rounded,
                    accentColor: const Color(0xFFE1306C),
                    children: [
                      _buildModernTextField(
                        controller: _instagramUrlController,
                        label: 'Tautan Akun Instagram',
                        hintText: 'https://instagram.com/lemakin_',
                        prefixIcon: Icons.camera_alt_outlined,
                      ),
                      const SizedBox(height: 12),
                      _buildModernTextField(
                        controller: _mapsUrlController,
                        label: 'Tautan Lokasi Google Maps',
                        hintText: 'https://maps.google.com/?q=Lemakin',
                        prefixIcon: Icons.location_on_outlined,
                      ),
                    ],
                  ),
                  const SizedBox(height: 16),

                  // Section 4: Delivery Platform Online
                  _buildSectionCard(
                    title: 'Platform Delivery Online',
                    subtitle: 'Tautan resmi resto di aplikasi pesan antar makanan',
                    icon: Icons.delivery_dining_rounded,
                    accentColor: const Color(0xFF10B981),
                    children: [
                      _buildDeliveryField(
                        controller: _shopeeFoodUrlController,
                        title: 'ShopeeFood URL',
                        badgeText: 'ShopeeFood',
                        badgeColor: const Color(0xFFEE4D2D),
                        assetIcon: 'assets/images/ic_shopee.png',
                        hintText: 'https://shopee.co.id/universal-link/now-food/shop/...',
                      ),
                      const SizedBox(height: 12),
                      _buildDeliveryField(
                        controller: _grabFoodUrlController,
                        title: 'GrabFood URL',
                        badgeText: 'GrabFood',
                        badgeColor: const Color(0xFF00B14F),
                        assetIcon: 'assets/images/ic_grab.png',
                        hintText: 'https://r.grab.com/g/...',
                      ),
                      const SizedBox(height: 12),
                      _buildDeliveryField(
                        controller: _goFoodUrlController,
                        title: 'GoFood URL',
                        badgeText: 'GoFood',
                        badgeColor: const Color(0xFFED2736),
                        assetIcon: 'assets/images/ic_gojek.webp',
                        hintText: 'https://gofood.link/a/...',
                      ),
                    ],
                  ),
                  const SizedBox(height: 16),

                  // Section 5: Banner Catering & Snack Box
                  _buildSectionCard(
                    title: 'Banner Catering & Promo Box',
                    subtitle: 'Kustomisasi judul, pesan, dan preview kartu promosi catering',
                    icon: Icons.celebration_rounded,
                    accentColor: const Color(0xFF8B5CF6),
                    children: [
                      _buildModernTextField(
                        controller: _cateringTitleController,
                        label: 'Judul Banner Catering',
                        hintText: 'Catering & Snack Box',
                        prefixIcon: Icons.title_rounded,
                        onChanged: (_) => setState(() {}),
                      ),
                      const SizedBox(height: 12),
                      _buildModernTextField(
                        controller: _cateringSubtitleController,
                        label: 'Deskripsi Banner Catering',
                        hintText: 'Menerima pesanan porsi besar untuk acara keluarga & kantor.',
                        prefixIcon: Icons.subtitles_outlined,
                        maxLines: 2,
                        onChanged: (_) => setState(() {}),
                      ),
                      const SizedBox(height: 12),
                      _buildModernTextField(
                        controller: _cateringWaMessageController,
                        label: 'Template Pesan WhatsApp Khusus Catering',
                        hintText: 'Halo Admin Lemakin, saya ingin bertanya tentang pesanan Catering...',
                        prefixIcon: Icons.chat_bubble_outline_rounded,
                        maxLines: 2,
                      ),
                      const SizedBox(height: 16),

                      // Live Banner Preview
                      const Text(
                        'Live Preview Kartu Banner di Landing Page:',
                        style: TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.bold,
                          color: AppColors.textSecondary,
                        ),
                      ),
                      const SizedBox(height: 8),
                      _buildCateringLivePreview(),
                    ],
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
      bottomNavigationBar: Container(
        decoration: BoxDecoration(
          color: Colors.white,
          border: const Border(
            top: BorderSide(color: AppColors.border, width: 1),
          ),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withValues(alpha: 0.05),
              blurRadius: 10,
              offset: const Offset(0, -3),
            ),
          ],
        ),
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
        child: SafeArea(
          top: false,
          child: Row(
            children: [
              OutlinedButton.icon(
                onPressed: _isSaving
                    ? null
                    : () {
                        if (context.canPop()) {
                          context.pop();
                        } else {
                          context.go('/admin/dashboard');
                        }
                      },
                icon: const Icon(Icons.close, size: 16),
                label: const Text('Kembali'),
                style: OutlinedButton.styleFrom(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 16,
                    vertical: 12,
                  ),
                  side: const BorderSide(color: AppColors.border),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(10),
                  ),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: GradientButton(
                  onPressed: _isSaving ? null : _saveSettings,
                  borderRadius: 10,
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      if (_isSaving)
                        const SizedBox(
                          width: 18,
                          height: 18,
                          child: CircularProgressIndicator(
                            strokeWidth: 2,
                            color: Colors.white,
                          ),
                        )
                      else
                        const Icon(
                          Icons.save_rounded,
                          size: 18,
                          color: Colors.white,
                        ),
                      const SizedBox(width: 8),
                      Flexible(
                        child: Text(
                          _isSaving ? 'Menyimpan...' : 'Simpan Konfigurasi',
                          style: const TextStyle(
                            color: Colors.white,
                            fontSize: 14,
                            fontWeight: FontWeight.bold,
                          ),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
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
  }

  Widget _buildHeroHeaderCard() {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(22),
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          colors: [Color(0xFF0F1A36), Color(0xFF1E3A8A)],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        borderRadius: BorderRadius.circular(18),
        boxShadow: [
          BoxShadow(
            color: const Color(0xFF1E3A8A).withValues(alpha: 0.3),
            blurRadius: 18,
            offset: const Offset(0, 8),
          ),
        ],
      ),
      child: Row(
        children: [
          Container(
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(
              color: Colors.white.withValues(alpha: 0.15),
              borderRadius: BorderRadius.circular(14),
              border: Border.all(color: Colors.white.withValues(alpha: 0.2)),
            ),
            child: const Icon(
              Icons.dashboard_customize_rounded,
              color: Colors.white,
              size: 32,
            ),
          ),
          const SizedBox(width: 16),
          const Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Landing Page Customizer',
                  style: TextStyle(
                    color: Colors.white,
                    fontSize: 18,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                SizedBox(height: 4),
                Text(
                  'Kelola konten profil, jam buka, WhatsApp, link delivery, dan banner promo secara realtime untuk pengunjung.',
                  style: TextStyle(
                    color: Color(0xFFE2E8F0),
                    fontSize: 12,
                    height: 1.4,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildSectionCard({
    required String title,
    required String subtitle,
    required IconData icon,
    required Color accentColor,
    required List<Widget> children,
  }) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: AppColors.border),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.03),
            blurRadius: 10,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                padding: const EdgeInsets.all(8),
                decoration: BoxDecoration(
                  color: accentColor.withValues(alpha: 0.1),
                  borderRadius: BorderRadius.circular(10),
                ),
                child: Icon(icon, color: accentColor, size: 20),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      title,
                      style: const TextStyle(
                        fontSize: 15,
                        fontWeight: FontWeight.bold,
                        color: AppColors.textDark,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      subtitle,
                      style: const TextStyle(
                        fontSize: 11,
                        color: AppColors.textSecondary,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 16),
          const Divider(height: 1, color: AppColors.border),
          const SizedBox(height: 16),
          ...children,
        ],
      ),
    );
  }

  Widget _buildModernTextField({
    required TextEditingController controller,
    required String label,
    required String hintText,
    required IconData prefixIcon,
    int maxLines = 1,
    bool readOnly = false,
    VoidCallback? onTap,
    ValueChanged<String>? onChanged,
  }) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          label,
          style: const TextStyle(
            fontSize: 12,
            fontWeight: FontWeight.w600,
            color: AppColors.textDark,
          ),
        ),
        const SizedBox(height: 6),
        TextFormField(
          controller: controller,
          maxLines: maxLines,
          readOnly: readOnly,
          onTap: onTap,
          onChanged: onChanged,
          style: const TextStyle(fontSize: 13, color: AppColors.textDark),
          decoration: InputDecoration(
            hintText: hintText,
            hintStyle: TextStyle(fontSize: 12, color: Colors.grey[400]),
            prefixIcon: Icon(prefixIcon, size: 18, color: AppColors.textSecondary),
            suffixIcon: onTap != null
                ? const Icon(Icons.arrow_drop_down, color: AppColors.textSecondary)
                : null,
            filled: true,
            fillColor: Colors.grey[50],
            contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
            border: OutlineInputBorder(
              borderRadius: BorderRadius.circular(10),
              borderSide: const BorderSide(color: AppColors.border),
            ),
            enabledBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(10),
              borderSide: const BorderSide(color: AppColors.border),
            ),
            focusedBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(10),
              borderSide: const BorderSide(color: AppColors.primary, width: 1.5),
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildDeliveryField({
    required TextEditingController controller,
    required String title,
    required String badgeText,
    required Color badgeColor,
    required String assetIcon,
    required String hintText,
  }) {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: Colors.grey[50],
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: AppColors.border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                width: 32,
                height: 32,
                padding: const EdgeInsets.all(4),
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(8),
                  border: Border.all(color: AppColors.border),
                ),
                child: Image.asset(
                  assetIcon,
                  fit: BoxFit.contain,
                  errorBuilder: (context, error, stackTrace) => Icon(
                    Icons.delivery_dining,
                    color: badgeColor,
                    size: 18,
                  ),
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Text(
                  title,
                  style: const TextStyle(
                    fontSize: 13,
                    fontWeight: FontWeight.bold,
                    color: AppColors.textDark,
                  ),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
              ),
              const SizedBox(width: 8),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                decoration: BoxDecoration(
                  color: badgeColor.withValues(alpha: 0.1),
                  borderRadius: BorderRadius.circular(6),
                ),
                child: Text(
                  badgeText,
                  style: TextStyle(
                    fontSize: 10,
                    fontWeight: FontWeight.bold,
                    color: badgeColor,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          TextFormField(
            controller: controller,
            style: const TextStyle(fontSize: 12),
            decoration: InputDecoration(
              hintText: hintText,
              hintStyle: TextStyle(fontSize: 11, color: Colors.grey[400]),
              filled: true,
              fillColor: Colors.white,
              contentPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
              border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(8),
                borderSide: const BorderSide(color: AppColors.border),
              ),
              enabledBorder: OutlineInputBorder(
                borderRadius: BorderRadius.circular(8),
                borderSide: const BorderSide(color: AppColors.border),
              ),
              focusedBorder: OutlineInputBorder(
                borderRadius: BorderRadius.circular(8),
                borderSide: BorderSide(color: badgeColor, width: 1.5),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildCateringLivePreview() {
    final title = _cateringTitleController.text.trim().isNotEmpty
        ? _cateringTitleController.text.trim()
        : 'Catering & Snack Box';
    final subtitle = _cateringSubtitleController.text.trim().isNotEmpty
        ? _cateringSubtitleController.text.trim()
        : 'Menerima pesanan porsi besar untuk acara keluarga & kantor.';

    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(16),
        gradient: const LinearGradient(
          colors: [Color(0xFF1E3A8A), Color(0xFF2563EB)],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        boxShadow: [
          BoxShadow(
            color: const Color(0xFF2563EB).withValues(alpha: 0.25),
            blurRadius: 12,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Row(
        children: [
          Container(
            width: 44,
            height: 44,
            decoration: BoxDecoration(
              color: Colors.white.withValues(alpha: 0.2),
              borderRadius: BorderRadius.circular(12),
            ),
            child: const Icon(
              Icons.celebration,
              color: Colors.white,
              size: 22,
            ),
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: const TextStyle(
                    color: Colors.white,
                    fontSize: 14,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  subtitle,
                  style: const TextStyle(
                    color: Color(0xFFE0E7FF),
                    fontSize: 11,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(width: 8),
          const Icon(
            Icons.chevron_right,
            color: Colors.white70,
            size: 22,
          ),
        ],
      ),
    );
  }
}
