import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/constants/weather_codes.dart';
import '../../core/utils/weather_formatter.dart';
import '../../domain/entities/location_and_settings.dart';
import '../../services/location/location_service.dart';
import '../providers/app_providers.dart';
import '../widgets/app_chrome_widgets.dart';
import '../widgets/weather_art_icon.dart';

class FavoritesScreen extends ConsumerWidget {
  final VoidCallback onOpenDashboard;
  final VoidCallback onOpenMap;

  const FavoritesScreen({
    super.key,
    required this.onOpenDashboard,
    required this.onOpenMap,
  });

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final favoritesAsync = ref.watch(favoritesProvider);
    final settings =
        ref.watch(userSettingsProvider).value ?? const UserSettings();
    final isOfflineMode =
        ref.watch(weatherForecastProvider).value?.isOfflineMode ?? false;

    return favoritesAsync.when(
      loading: () => const Center(
        child: CircularProgressIndicator(color: FigmaColors.neonPink),
      ),
      error: (err, _) => Center(
        child: Text(
          'Gagal memuat daftar lokasi favorit: $err',
          style: const TextStyle(color: FigmaColors.textPrimary),
        ),
      ),
      data: (favorites) {
        return SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(16, 4, 16, 28),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // 1. HEADER: Lokasi Favorit + Counter + "+ Tambah"
              Row(
                crossAxisAlignment: CrossAxisAlignment.center,
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            const Text(
                              'Lokasi Favorit',
                              style: TextStyle(
                                color: FigmaColors.textPrimary,
                                fontSize: 22,
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                            const SizedBox(width: 8),
                            Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 10,
                                vertical: 3,
                              ),
                              decoration: BoxDecoration(
                                color: FigmaColors.neonPink.withValues(
                                  alpha: 0.16,
                                ),
                                borderRadius: BorderRadius.circular(14),
                                border: Border.all(
                                  color: FigmaColors.neonPink.withValues(
                                    alpha: 0.35,
                                  ),
                                ),
                              ),
                              child: Text(
                                '${favorites.length} AKTIF',
                                style: const TextStyle(
                                  color: FigmaColors.neonPink,
                                  fontSize: 10,
                                  fontWeight: FontWeight.w700,
                                  letterSpacing: 0.4,
                                ),
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 3),
                        const Text(
                          'Kelola wilayah pantauan cuaca BMKG tersimpan',
                          style: TextStyle(
                            color: FigmaColors.textSecondary,
                            fontSize: 12,
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(width: 8),
                  GestureDetector(
                    onTap: () => _showAddFavoriteModal(context, ref, favorites),
                    child: Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 16,
                        vertical: 11,
                      ),
                      decoration: BoxDecoration(
                        gradient: FigmaColors.primaryPillGradient,
                        borderRadius: BorderRadius.circular(24),
                        boxShadow: settings.atmosphericGlowEnabled
                            ? [
                                BoxShadow(
                                  color: FigmaColors.neonPink.withValues(
                                    alpha: 0.38,
                                  ),
                                  blurRadius: 14,
                                  offset: const Offset(0, 4),
                                ),
                              ]
                            : null,
                      ),
                      child: const Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Icon(
                            Icons.add_rounded,
                            color: Colors.white,
                            size: 18,
                          ),
                          SizedBox(width: 4),
                          Text(
                            'Tambah',
                            style: TextStyle(
                              color: Colors.white,
                              fontSize: 13,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ],
              ),

              const SizedBox(height: 14),

              // 2. STATUS BAR: DATA ADM4 BMKG AKTIF | ONLINE
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 14,
                  vertical: 12,
                ),
                decoration: BoxDecoration(
                  color: FigmaColors.surfaceDark,
                  borderRadius: BorderRadius.circular(22),
                  border: Border.all(color: FigmaColors.borderSubtle),
                ),
                child: Row(
                  children: [
                    const Icon(
                      Icons.sync_rounded,
                      color: FigmaColors.cyanAccent,
                      size: 20,
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const Text(
                            'DATA ADM4 BMKG AKTIF',
                            style: TextStyle(
                              color: FigmaColors.textPrimary,
                              fontSize: 11,
                              fontWeight: FontWeight.w700,
                              letterSpacing: 0.5,
                            ),
                          ),
                          const SizedBox(height: 2),
                          Text(
                            isOfflineMode
                                ? 'Mode offline aktif • Data tersimpan lokal'
                                : 'Sinkron: Data BMKG terbuka aktif',
                            style: const TextStyle(
                              color: FigmaColors.textSecondary,
                              fontSize: 11,
                            ),
                          ),
                        ],
                      ),
                    ),
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 10,
                        vertical: 4,
                      ),
                      decoration: BoxDecoration(
                        color: (isOfflineMode
                                ? FigmaColors.amberAccent
                                : FigmaColors.cyanAccent)
                            .withValues(alpha: 0.14),
                        borderRadius: BorderRadius.circular(12),
                        border: Border.all(
                          color: (isOfflineMode
                                  ? FigmaColors.amberAccent
                                  : FigmaColors.cyanAccent)
                              .withValues(alpha: 0.35),
                        ),
                      ),
                      child: Text(
                        isOfflineMode ? 'OFFLINE' : 'ONLINE',
                        style: TextStyle(
                          color: isOfflineMode
                              ? FigmaColors.amberAccent
                              : FigmaColors.cyanAccent,
                          fontSize: 10,
                          fontWeight: FontWeight.w700,
                          letterSpacing: 0.5,
                        ),
                      ),
                    ),
                  ],
                ),
              ),

              const SizedBox(height: 16),

              // 3. DAFTAR KARTU FAVORIT
              if (favorites.isEmpty)
                Container(
                  width: double.infinity,
                  padding: const EdgeInsets.all(24),
                  decoration: BoxDecoration(
                    color: FigmaColors.surfaceDark,
                    borderRadius: BorderRadius.circular(28),
                    border: Border.all(color: FigmaColors.borderSubtle),
                  ),
                  child: const Column(
                    children: [
                      Icon(
                        Icons.bookmark_border_rounded,
                        color: FigmaColors.textSecondary,
                        size: 36,
                      ),
                      SizedBox(height: 8),
                      Text(
                        'Belum ada lokasi favorit tersimpan.',
                        style: TextStyle(
                          color: FigmaColors.textSecondary,
                          fontSize: 13,
                        ),
                      ),
                    ],
                  ),
                )
              else
                ListView.separated(
                  shrinkWrap: true,
                  physics: const NeverScrollableScrollPhysics(),
                  itemCount: favorites.length,
                  separatorBuilder: (_, _) => const SizedBox(height: 14),
                  itemBuilder: (context, index) {
                    final loc = favorites[index];
                    return _FavoriteLocationCard(
                      location: loc,
                      settings: settings,
                      onSelectAsActive: () async {
                        await ref
                            .read(activeLocationProvider.notifier)
                            .setLocation(loc);
                        onOpenDashboard();
                      },
                      onSetPrimary: () async {
                        await ref
                            .read(favoritesProvider.notifier)
                            .setPrimary(loc.adm4);
                      },
                      onRefresh: () async {
                        await ref
                            .read(favoritesProvider.notifier)
                            .refreshSingleFavorite(loc);
                      },
                      onDelete: () async {
                        await ref
                            .read(favoritesProvider.notifier)
                            .removeFavorite(loc.adm4);
                      },
                    );
                  },
                ),

              const SizedBox(height: 18),

              // 4. KARTU DISTRIBUSI CUACA TERPANTAU + RADAR LIVE
              Container(
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  color: FigmaColors.surfaceDark,
                  borderRadius: BorderRadius.circular(28),
                  border: Border.all(color: FigmaColors.borderSubtle),
                ),
                child: Column(
                  children: [
                    Row(
                      children: [
                        Container(
                          width: 24,
                          height: 24,
                          decoration: BoxDecoration(
                            color: FigmaColors.neonPink.withValues(alpha: 0.16),
                            shape: BoxShape.circle,
                          ),
                          child: const Icon(
                            Icons.radar_rounded,
                            color: FigmaColors.neonPink,
                            size: 15,
                          ),
                        ),
                        const SizedBox(width: 8),
                        const Expanded(
                          child: Text(
                            'Distribusi Cuaca Terpantau',
                            style: TextStyle(
                              color: FigmaColors.textPrimary,
                              fontSize: 14,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                        ),
                        const Text(
                          'RADAR LIVE',
                          style: TextStyle(
                            color: FigmaColors.cyanAccent,
                            fontSize: 10.5,
                            fontWeight: FontWeight.w700,
                            letterSpacing: 0.5,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 12),
                    Container(
                      height: 128,
                      width: double.infinity,
                      clipBehavior: Clip.antiAlias,
                      decoration: BoxDecoration(
                        color: const Color(0xFF1A2232),
                        borderRadius: BorderRadius.circular(20),
                        border: Border.all(color: FigmaColors.borderSubtle),
                      ),
                      child: Stack(
                        children: [
                          Positioned.fill(
                            child: CustomPaint(painter: _MiniRadarMapPainter()),
                          ),
                          Positioned(
                            left: 12,
                            bottom: 12,
                            right: 12,
                            child: Row(
                              children: [
                                Container(
                                  width: 8,
                                  height: 8,
                                  decoration: const BoxDecoration(
                                    color: FigmaColors.neonPink,
                                    shape: BoxShape.circle,
                                  ),
                                ),
                                const SizedBox(width: 7),
                                Expanded(
                                  child: Text(
                                    '${favorites.length} Desa / Kelurahan Dipantau',
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    style: const TextStyle(
                                      color: Colors.white,
                                      fontSize: 11.5,
                                      fontWeight: FontWeight.w600,
                                    ),
                                  ),
                                ),
                                GestureDetector(
                                  onTap: onOpenMap,
                                  child: Container(
                                    padding: const EdgeInsets.symmetric(
                                      horizontal: 12,
                                      vertical: 6,
                                    ),
                                    decoration: BoxDecoration(
                                      color: Colors.black.withValues(
                                        alpha: 0.65,
                                      ),
                                      borderRadius: BorderRadius.circular(16),
                                      border: Border.all(
                                        color: Colors.white.withValues(
                                          alpha: 0.2,
                                        ),
                                      ),
                                    ),
                                    child: const Text(
                                      'Buka Peta Luas',
                                      style: TextStyle(
                                        color: Colors.white,
                                        fontSize: 11,
                                        fontWeight: FontWeight.w600,
                                      ),
                                    ),
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),

              const SizedBox(height: 16),

              // 5. FOOTER SINKRONISASI LOKAL
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 16,
                  vertical: 16,
                ),
                decoration: BoxDecoration(
                  color: FigmaColors.surfaceDark,
                  borderRadius: BorderRadius.circular(28),
                  border: Border.all(color: FigmaColors.borderSubtle),
                ),
                child: const Row(
                  children: [
                    Icon(
                      Icons.verified_outlined,
                      color: FigmaColors.cyanAccent,
                      size: 22,
                    ),
                    SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        children: [
                          Text(
                            'PENYIMPANAN LOKAL TERSINKRONISASI • BMKG TERBUKA',
                            textAlign: TextAlign.center,
                            style: TextStyle(
                              color: FigmaColors.textPrimary,
                              fontSize: 10.5,
                              fontWeight: FontWeight.w700,
                              letterSpacing: 0.4,
                            ),
                          ),
                          SizedBox(height: 4),
                          Text(
                            'Waktu pembaruan terakhir: Hari ini, 09:30 WIB • ADM4 Palembang',
                            textAlign: TextAlign.center,
                            style: TextStyle(
                              color: FigmaColors.textSecondary,
                              fontSize: 11,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        );
      },
    );
  }

  void _showAddFavoriteModal(
    BuildContext context,
    WidgetRef ref,
    List<RegionLocation> existing,
  ) {
    final existingCodes = existing.map((e) => e.adm4).toSet();
    final available = LocationService.bundledRegions
        .where((r) => !existingCodes.contains(r.adm4))
        .toList();

    showModalBottomSheet<void>(
      context: context,
      backgroundColor: FigmaColors.surfaceDark,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
      ),
      builder: (ctx) {
        return Padding(
          padding: const EdgeInsets.fromLTRB(20, 16, 20, 24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text(
                'Tambah Wilayah Pantauan',
                style: TextStyle(
                  color: FigmaColors.textPrimary,
                  fontSize: 16,
                  fontWeight: FontWeight.w700,
                ),
              ),
              const SizedBox(height: 4),
              const Text(
                'Pilih kelurahan untuk ditambahkan ke daftar favorit (maks. 10)',
                style: TextStyle(
                  color: FigmaColors.textSecondary,
                  fontSize: 12,
                ),
              ),
              const SizedBox(height: 14),
              if (available.isEmpty)
                const Padding(
                  padding: EdgeInsets.symmetric(vertical: 16),
                  child: Text(
                    'Semua wilayah contoh sudah ada di daftar favoritmu.',
                    style: TextStyle(color: FigmaColors.textSecondary),
                  ),
                )
              else
                ConstrainedBox(
                  constraints: const BoxConstraints(maxHeight: 300),
                  child: ListView.separated(
                    shrinkWrap: true,
                    itemCount: available.length,
                    separatorBuilder: (_, _) => const SizedBox(height: 8),
                    itemBuilder: (_, idx) {
                      final item = available[idx];
                      return ListTile(
                        contentPadding: const EdgeInsets.symmetric(
                          horizontal: 14,
                          vertical: 2,
                        ),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(18),
                          side: const BorderSide(
                            color: FigmaColors.borderSubtle,
                          ),
                        ),
                        tileColor: FigmaColors.bgDark.withValues(alpha: 0.45),
                        title: Text(
                          'Kel. ${item.village}',
                          style: const TextStyle(
                            color: FigmaColors.textPrimary,
                            fontSize: 14,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                        subtitle: Text(
                          '${item.district}, ${item.shortCityName} • ${item.adm4}',
                          style: const TextStyle(
                            color: FigmaColors.textSecondary,
                            fontSize: 11.5,
                          ),
                        ),
                        trailing: const Icon(
                          Icons.add_circle_outline_rounded,
                          color: FigmaColors.neonPink,
                        ),
                        onTap: () async {
                          final added = await ref
                              .read(favoritesProvider.notifier)
                              .addFavorite(item);
                          if (ctx.mounted) Navigator.of(ctx).pop();
                          if (!added && context.mounted) {
                            ScaffoldMessenger.of(context).showSnackBar(
                              const SnackBar(
                                content: Text(
                                  'Maksimal 10 lokasi favorit sudah tercapai.',
                                ),
                              ),
                            );
                          }
                        },
                      );
                    },
                  ),
                ),
            ],
          ),
        );
      },
    );
  }
}

class _FavoriteLocationCard extends StatelessWidget {
  final RegionLocation location;
  final UserSettings settings;
  final VoidCallback onSelectAsActive;
  final VoidCallback onSetPrimary;
  final VoidCallback onRefresh;
  final VoidCallback onDelete;

  const _FavoriteLocationCard({
    required this.location,
    required this.settings,
    required this.onSelectAsActive,
    required this.onSetPrimary,
    required this.onRefresh,
    required this.onDelete,
  });

  @override
  Widget build(BuildContext context) {
    final code = location.cachedWeatherCode ?? 1;
    final tempC = location.cachedTempC ?? 29;
    final humidity = location.cachedHumidity ?? 78;
    final wind = location.cachedWindSpeedKmh ?? 18;
    final cloud = location.cachedCloudCoverPct ?? 65;
    final desc = WeatherCodeMapper.getDescription(code);
    final unitSymbol = settings.temperatureUnit == TemperatureUnit.fahrenheit
        ? '°F'
        : '°C';

    final accentColor = code == 60 || code == 61 || code == 63
        ? FigmaColors.cyanAccent
        : (code == 3 || code == 4
              ? FigmaColors.neonPink
              : FigmaColors.amberAccent);

    return GestureDetector(
      onTap: onSelectAsActive,
      child: Container(
        padding: const EdgeInsets.all(18),
        decoration: BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: location.isPrimary
                ? [const Color(0xFF2B1934), FigmaColors.surfaceDark]
                : [FigmaColors.surfaceElevated, FigmaColors.surfaceDark],
          ),
          borderRadius: BorderRadius.circular(30),
          border: Border.all(
            color: location.isPrimary
                ? FigmaColors.neonPink.withValues(alpha: 0.45)
                : FigmaColors.borderSubtle,
          ),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Baris Atas: Badge Utama / ADM4 + Tombol Aksi Kanan
            Row(
              children: [
                if (location.isPrimary) ...[
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 10,
                      vertical: 4,
                    ),
                    decoration: BoxDecoration(
                      gradient: FigmaColors.primaryPillGradient,
                      borderRadius: BorderRadius.circular(14),
                    ),
                    child: const Text(
                      'LOKASI UTAMA',
                      style: TextStyle(
                        color: Colors.white,
                        fontSize: 9.5,
                        fontWeight: FontWeight.w700,
                        letterSpacing: 0.5,
                      ),
                    ),
                  ),
                  const SizedBox(width: 8),
                ],
                Expanded(
                  child: Text(
                    'ADM4: ${location.adm4}',
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      color: FigmaColors.textSecondary,
                      fontSize: 11,
                      fontWeight: FontWeight.w500,
                    ),
                  ),
                ),
                if (location.isPrimary)
                  _SmallCardActionButton(
                    icon: Icons.sync_rounded,
                    onTap: onRefresh,
                  )
                else
                  _SmallCardActionButton(
                    icon: Icons.delete_outline_rounded,
                    onTap: onDelete,
                  ),
                const SizedBox(width: 8),
                GestureDetector(
                  onTap: onSetPrimary,
                  child: Container(
                    width: 32,
                    height: 32,
                    decoration: BoxDecoration(
                      color: FigmaColors.neonPink.withValues(alpha: 0.16),
                      shape: BoxShape.circle,
                    ),
                    child: Icon(
                      location.isPrimary
                          ? Icons.bookmark_rounded
                          : Icons.bookmark_outline_rounded,
                      color: FigmaColors.neonPink,
                      size: 16,
                    ),
                  ),
                ),
              ],
            ),

            const SizedBox(height: 10),

            // Baris Tengah: Nama Kelurahan + Suhu Besar di Kiri | Ikon Cuaca 3D di Kanan
            Row(
              crossAxisAlignment: CrossAxisAlignment.center,
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Kel. ${location.village}',
                        style: const TextStyle(
                          color: FigmaColors.textPrimary,
                          fontSize: 19,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        '${location.district}, ${location.city}',
                        style: const TextStyle(
                          color: FigmaColors.textSecondary,
                          fontSize: 12,
                        ),
                      ),
                      const SizedBox(height: 10),
                      Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            WeatherFormatter.formatTempValue(
                              tempC,
                              settings.temperatureUnit,
                            ),
                            style: const TextStyle(
                              color: FigmaColors.textPrimary,
                              fontSize: 44,
                              fontWeight: FontWeight.w700,
                              height: 1.0,
                            ),
                          ),
                          Padding(
                            padding: const EdgeInsets.only(top: 4, left: 2),
                            child: Text(
                              unitSymbol,
                              style: TextStyle(
                                color: accentColor,
                                fontSize: 18,
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 6),
                      Row(
                        children: [
                          Icon(
                            code == 60 || code == 61 || code == 63
                                ? Icons.grain_rounded
                                : (code == 3 || code == 4
                                      ? Icons.cloud_outlined
                                      : Icons.wb_sunny_outlined),
                            color: accentColor,
                            size: 15,
                          ),
                          const SizedBox(width: 6),
                          Text(
                            desc,
                            style: TextStyle(
                              color: accentColor,
                              fontSize: 12.5,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
                WeatherArtIcon.fromCode(
                  weatherCode: code,
                  size: 86,
                  enableGlow: settings.atmosphericGlowEnabled,
                ),
              ],
            ),

            const SizedBox(height: 14),

            // Baris Bawah: 3 Pill Ringkas (Kelembapan | Angin | Awan)
            Row(
              children: [
                Expanded(
                  child: _MiniStatChip(
                    icon: Icons.water_drop_outlined,
                    iconColor: FigmaColors.cyanAccent,
                    label: location.isPrimary ? 'LEMBAP' : null,
                    value: '$humidity%',
                  ),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: _MiniStatChip(
                    icon: Icons.air_rounded,
                    iconColor: FigmaColors.amberAccent,
                    label: location.isPrimary ? 'ANGIN' : null,
                    value: WeatherFormatter.formatWindSpeed(
                      wind,
                      settings.windSpeedUnit,
                    ),
                  ),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: _MiniStatChip(
                    icon: Icons.cloud_outlined,
                    iconColor: FigmaColors.cyanAccent,
                    label: location.isPrimary ? 'AWAN' : null,
                    value: '$cloud%',
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

class _SmallCardActionButton extends StatelessWidget {
  final IconData icon;
  final VoidCallback onTap;

  const _SmallCardActionButton({required this.icon, required this.onTap});

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        width: 32,
        height: 32,
        decoration: BoxDecoration(
          color: FigmaColors.bgDark.withValues(alpha: 0.45),
          shape: BoxShape.circle,
          border: Border.all(color: FigmaColors.borderSubtle),
        ),
        child: Icon(icon, color: FigmaColors.textSecondary, size: 15),
      ),
    );
  }
}

class _MiniStatChip extends StatelessWidget {
  final IconData icon;
  final Color iconColor;
  final String? label;
  final String value;

  const _MiniStatChip({
    required this.icon,
    required this.iconColor,
    this.label,
    required this.value,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
      decoration: BoxDecoration(
        color: FigmaColors.bgDark.withValues(alpha: 0.48),
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: FigmaColors.borderSubtle),
      ),
      child: Row(
        children: [
          Icon(icon, color: iconColor, size: 15),
          const SizedBox(width: 6),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                if (label != null)
                  Text(
                    label!,
                    style: const TextStyle(
                      color: FigmaColors.textSecondary,
                      fontSize: 8.5,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                Text(
                  value,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    color: FigmaColors.textPrimary,
                    fontSize: 11.5,
                    fontWeight: FontWeight.w700,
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

class _MiniRadarMapPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final bgPaint = Paint()
      ..shader = const LinearGradient(
        begin: Alignment.topLeft,
        end: Alignment.bottomRight,
        colors: [Color(0xFF202A3C), Color(0xFF161D2B)],
      ).createShader(Rect.fromLTWH(0, 0, size.width, size.height));
    canvas.drawRect(Rect.fromLTWH(0, 0, size.width, size.height), bgPaint);

    // Sungai Musi stylized path
    final riverPaint = Paint()
      ..color = FigmaColors.cyanAccent.withValues(alpha: 0.35)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 9
      ..strokeCap = StrokeCap.round;

    final path = Path()
      ..moveTo(0, size.height * 0.55)
      ..quadraticBezierTo(
        size.width * 0.45,
        size.height * 0.65,
        size.width,
        size.height * 0.35,
      );
    canvas.drawPath(path, riverPaint);

    // Radar dots
    final dots = [
      Offset(size.width * 0.25, size.height * 0.38),
      Offset(size.width * 0.48, size.height * 0.48),
      Offset(size.width * 0.68, size.height * 0.32),
      Offset(size.width * 0.78, size.height * 0.52),
    ];
    for (final d in dots) {
      canvas.drawCircle(
        d,
        8,
        Paint()..color = FigmaColors.neonPink.withValues(alpha: 0.28),
      );
      canvas.drawCircle(d, 3.5, Paint()..color = FigmaColors.neonPink);
    }
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}
