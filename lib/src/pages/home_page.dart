import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:latlong2/latlong.dart';

import '../app.dart';
import '../models.dart';
import '../ui.dart';
import 'active_rental_page.dart';
import 'vehicle_detail_page.dart';
import 'wallet_page.dart';

class HomePage extends StatefulWidget {
  const HomePage({super.key});

  @override
  State<HomePage> createState() => _HomePageState();
}

class _HomePageState extends State<HomePage> {
  late Future<_HomeData> _future;
  bool _initialized = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (!_initialized) {
      _future = _load();
      _initialized = true;
    }
  }

  Future<_HomeData> _load() async {
    final scope = AppScope.of(context);
    final token = scope.session.token;
    if (token == null) {
      throw ApiException('Session expired. Please login again.');
    }

    final vehicles = await scope.api.fetchVehicles(token);
    final activeRental = await scope.api.fetchActiveRental(token);
    try {
      final wallet = await scope.api.fetchWallet(token);
      scope.session.updateWalletBalance(wallet.balance);
    } catch (_) {
      // Keep the last known wallet balance if the wallet route is unavailable.
    }
    return _HomeData(vehicles: vehicles, activeRental: activeRental);
  }

  Future<void> _refresh() async {
    setState(() {
      _future = _load();
    });
    await _future;
  }

  Future<void> _openQrDialog() async {
    final scope = AppScope.of(context);
    final controller = TextEditingController();
    final result = await showDialog<Vehicle>(
      context: context,
      builder: (dialogContext) {
        bool busy = false;
        return StatefulBuilder(
          builder: (context, setDialogState) {
            Future<void> submit() async {
              final qr = controller.text.trim();
              if (qr.isEmpty) return;
              setDialogState(() => busy = true);
              try {
                final token = scope.session.token;
                if (token == null) throw ApiException('Login required.');
                final vehicle = await scope.api.fetchVehicleByQr(token, qr);
                if (!dialogContext.mounted) return;
                Navigator.of(dialogContext).pop(vehicle);
              } on ApiException catch (e) {
                if (!dialogContext.mounted) return;
                ScaffoldMessenger.of(
                  dialogContext,
                ).showSnackBar(SnackBar(content: Text(e.message)));
              } finally {
                if (dialogContext.mounted) {
                  setDialogState(() => busy = false);
                }
              }
            }

            return Dialog.fullscreen(
              backgroundColor: const Color(0xFF09272B),
              child: SafeArea(
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(28, 18, 28, 28),
                  child: Column(
                    children: [
                      Align(
                        alignment: Alignment.centerRight,
                        child: IconButton.filled(
                          onPressed: busy
                              ? null
                              : () => Navigator.of(dialogContext).pop(),
                          style: IconButton.styleFrom(
                            backgroundColor: Colors.white.withValues(
                              alpha: 0.12,
                            ),
                          ),
                          icon: const Icon(
                            Icons.close_rounded,
                            color: Colors.white,
                          ),
                        ),
                      ),
                      const SizedBox(height: 54),
                      Container(
                        width: 320,
                        height: 320,
                        decoration: BoxDecoration(
                          color: Colors.white.withValues(alpha: 0.07),
                          borderRadius: BorderRadius.circular(34),
                          border: Border.all(
                            color: Colors.white.withValues(alpha: 0.08),
                          ),
                        ),
                        child: Stack(
                          children: const [
                            _QrCorner(alignment: Alignment.topLeft),
                            _QrCorner(alignment: Alignment.topRight),
                            _QrCorner(alignment: Alignment.bottomLeft),
                            _QrCorner(alignment: Alignment.bottomRight),
                            Center(
                              child: SizedBox(
                                width: 258,
                                child: Divider(
                                  color: Color(0xFF1FC7C0),
                                  thickness: 2,
                                ),
                              ),
                            ),
                            Center(
                              child: Icon(
                                Icons.qr_code_2_rounded,
                                size: 72,
                                color: Color(0x331FC7C0),
                              ),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(height: 32),
                      const Text(
                        'Alignez le QR code du vehicule',
                        style: TextStyle(
                          color: Colors.white,
                          fontSize: 18,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                      const Spacer(),
                      TextField(
                        controller: controller,
                        style: const TextStyle(
                          color: Colors.white,
                          fontWeight: FontWeight.w700,
                        ),
                        decoration: InputDecoration(
                          hintText: 'Saisir le code manuellement (RG-TR-042)',
                          hintStyle: TextStyle(
                            color: Colors.white.withValues(alpha: 0.62),
                          ),
                          filled: true,
                          fillColor: Colors.white.withValues(alpha: 0.12),
                          suffixIcon: IconButton(
                            onPressed: busy ? null : submit,
                            icon: busy
                                ? const SizedBox(
                                    width: 18,
                                    height: 18,
                                    child: CircularProgressIndicator(
                                      strokeWidth: 2,
                                      color: Colors.white,
                                    ),
                                  )
                                : const Icon(
                                    Icons.arrow_forward_rounded,
                                    color: Colors.white,
                                  ),
                          ),
                          border: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(28),
                            borderSide: BorderSide(
                              color: Colors.white.withValues(alpha: 0.18),
                            ),
                          ),
                          enabledBorder: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(28),
                            borderSide: BorderSide(
                              color: Colors.white.withValues(alpha: 0.18),
                            ),
                          ),
                        ),
                        textInputAction: TextInputAction.go,
                        onSubmitted: (_) => submit(),
                      ),
                      const SizedBox(height: 16),
                      SizedBox(
                        width: double.infinity,
                        height: 56,
                        child: ElevatedButton.icon(
                          onPressed: busy ? null : submit,
                          style: ElevatedButton.styleFrom(
                            backgroundColor: const Color(0xFFFF982F),
                            foregroundColor: Colors.white,
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(28),
                            ),
                          ),
                          icon: const Icon(Icons.qr_code_scanner_rounded),
                          label: const Text(
                            'Scanner',
                            style: TextStyle(
                              fontSize: 17,
                              fontWeight: FontWeight.w800,
                            ),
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
      },
    );

    controller.dispose();
    if (result != null && mounted) {
      await Navigator.of(context).push(
        MaterialPageRoute(builder: (_) => VehicleDetailPage(vehicle: result)),
      );
      if (mounted) await _refresh();
    }
  }

  @override
  Widget build(BuildContext context) {
    return FutureBuilder<_HomeData>(
      future: _future,
      builder: (context, snapshot) {
        final user = AppScope.of(context).session.user;
        final data = snapshot.data;

        return RefreshIndicator(
          onRefresh: _refresh,
          child: ListView(
            padding: const EdgeInsets.fromLTRB(20, 12, 20, 24),
            physics: const AlwaysScrollableScrollPhysics(),
            children: [
              Row(
                children: [
                  Container(
                    padding: const EdgeInsets.all(10),
                    decoration: BoxDecoration(
                      color: kRentGoPrimary.withValues(alpha: 0.1),
                      borderRadius: BorderRadius.circular(16),
                    ),
                    child: const Icon(
                      Icons.electric_scooter_rounded,
                      color: kRentGoPrimary,
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'RentGo Tunisia',
                          style: Theme.of(context).textTheme.titleLarge,
                        ),
                        Text(
                          'Hello ${user?.fullName.split(' ').first ?? 'rider'}',
                          style: Theme.of(context).textTheme.bodyMedium
                              ?.copyWith(
                                color: kRentGoText.withValues(alpha: 0.6),
                              ),
                        ),
                      ],
                    ),
                  ),
                  IconButton(
                    onPressed: () async {
                      await Navigator.of(context).push(
                        MaterialPageRoute(builder: (_) => const WalletPage()),
                      );
                      if (mounted) _refresh();
                    },
                    icon: const Icon(Icons.account_balance_wallet_rounded),
                  ),
                  IconButton(
                    onPressed: _refresh,
                    icon: const Icon(Icons.refresh_rounded),
                  ),
                ],
              ),
              const SizedBox(height: 18),
              if ((user?.walletBalance ?? 0) <= 0) ...[
                AppPanel(
                  child: Row(
                    children: [
                      const Icon(Icons.account_balance_wallet_rounded, color: Color(0xFFFF982F)),
                      const SizedBox(width: 12),
                      const Expanded(
                        child: Text(
                          'Wallet a 0 TND. Rechargez pour reserver ou demarrer une location.',
                        ),
                      ),
                      TextButton(
                        onPressed: () {
                          Navigator.of(context).push(
                            MaterialPageRoute(builder: (_) => const WalletPage()),
                          );
                        },
                        child: const Text('Wallet'),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 18),
              ],
              AppHeroFrame(
                child: Padding(
                  padding: const EdgeInsets.all(22),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Your city, your ride.',
                        style: Theme.of(context).textTheme.headlineMedium
                            ?.copyWith(color: Colors.white, height: 1.0),
                      ),
                      const SizedBox(height: 10),
                      Text(
                        'Find a vehicle in seconds and keep the trip under control from the app.',
                        style: Theme.of(context).textTheme.bodyLarge?.copyWith(
                          color: Colors.white.withValues(alpha: 0.84),
                        ),
                      ),
                      const SizedBox(height: 18),
                      Row(
                        children: [
                          MetricTile(
                            value: '${data?.vehicles.length ?? '--'}',
                            label: 'Nearby vehicles',
                            icon: Icons.pedal_bike_rounded,
                            color: Colors.white,
                          ),
                          const SizedBox(width: 12),
                          MetricTile(
                            value: data?.activeRental != null ? '1' : '0',
                            label: 'Active rides',
                            icon: Icons.route_rounded,
                            color: Colors.white,
                          ),
                        ],
                      ),
                      const SizedBox(height: 18),
                      Row(
                        children: [
                          Expanded(
                            child: AppButton(
                              label: 'QR code',
                              icon: Icons.qr_code_scanner_rounded,
                              expanded: true,
                              onPressed: _openQrDialog,
                            ),
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            child: OutlinedButton(
                              onPressed: _refresh,
                              style: OutlinedButton.styleFrom(
                                foregroundColor: Colors.white,
                                side: const BorderSide(color: Colors.white),
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 20,
                                  vertical: 16,
                                ),
                                shape: RoundedRectangleBorder(
                                  borderRadius: BorderRadius.circular(18),
                                ),
                              ),
                              child: const Text('Refresh'),
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 18),
              if (snapshot.hasError)
                AppPanel(
                  child: Text(
                    snapshot.error.toString(),
                    style: TextStyle(color: Colors.red.shade700),
                  ),
                )
              else if (snapshot.connectionState == ConnectionState.waiting)
                const Padding(
                  padding: EdgeInsets.symmetric(vertical: 80),
                  child: Center(child: CircularProgressIndicator()),
                )
              else ...[
                if (data?.activeRental != null) ...[
                  SectionHeader(
                    title: 'Current ride',
                    subtitle: 'Your ongoing rental is still active.',
                    trailing: TextButton(
                      onPressed: () {
                        Navigator.of(context).push(
                          MaterialPageRoute(
                            builder: (_) => ActiveRentalPage(
                              initialRental: data!.activeRental!,
                            ),
                          ),
                        );
                      },
                      child: const Text('Open'),
                    ),
                  ),
                  const SizedBox(height: 10),
                  _ActiveRentalSummary(rental: data!.activeRental!),
                  const SizedBox(height: 20),
                ],
                SectionHeader(
                  title: 'Sousse map',
                  subtitle: 'Velos et trottinettes disponibles autour de vous.',
                  trailing: TextButton.icon(
                    onPressed: _refresh,
                    icon: const Icon(Icons.sync_rounded, size: 18),
                    label: const Text('Sync'),
                  ),
                ),
                const SizedBox(height: 12),
                _SousseFleetMap(
                  vehicles: data?.vehicles ?? const [],
                  userName: user?.fullName.split(' ').first ?? 'rider',
                  onScan: _openQrDialog,
                  onVehicleTap: (vehicle) async {
                    await Navigator.of(context).push(
                      MaterialPageRoute(
                        builder: (_) => VehicleDetailPage(vehicle: vehicle),
                      ),
                    );
                    if (mounted) _refresh();
                  },
                ),
                const SizedBox(height: 20),
                SectionHeader(
                  title: 'Available fleet',
                  subtitle: 'Tap a vehicle to review details and start a ride.',
                ),
                const SizedBox(height: 12),
                GridView.builder(
                  shrinkWrap: true,
                  physics: const NeverScrollableScrollPhysics(),
                  itemCount: data?.vehicles.length ?? 0,
                  gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                    crossAxisCount: 2,
                    mainAxisSpacing: 12,
                    crossAxisSpacing: 12,
                    childAspectRatio: 0.83,
                  ),
                  itemBuilder: (context, index) {
                    final vehicle = data!.vehicles[index];
                    return VehicleMiniCard(
                      vehicle: vehicle,
                      onTap: () async {
                        await Navigator.of(context).push(
                          MaterialPageRoute(
                            builder: (_) => VehicleDetailPage(vehicle: vehicle),
                          ),
                        );
                        if (mounted) _refresh();
                      },
                    );
                  },
                ),
              ],
            ],
          ),
        );
      },
    );
  }
}

class _HomeData {
  const _HomeData({required this.vehicles, required this.activeRental});

  final List<Vehicle> vehicles;
  final Rental? activeRental;
}

class _SousseFleetMap extends StatefulWidget {
  const _SousseFleetMap({
    required this.vehicles,
    required this.userName,
    required this.onScan,
    required this.onVehicleTap,
  });

  static const LatLng _sousseCenter = LatLng(35.8282, 10.6387);

  final List<Vehicle> vehicles;
  final String userName;
  final VoidCallback onScan;
  final ValueChanged<Vehicle> onVehicleTap;

  @override
  State<_SousseFleetMap> createState() => _SousseFleetMapState();
}

class _SousseFleetMapState extends State<_SousseFleetMap> {
  String _filter = 'all';

  @override
  Widget build(BuildContext context) {
    final positionedVehicles = widget.vehicles
        .where((vehicle) => vehicle.latitude != 0 && vehicle.longitude != 0)
        .where((vehicle) {
          if (_filter == 'bike') return vehicle.isBike;
          if (_filter == 'scooter') return !vehicle.isBike;
          if (_filter == 'charged') return vehicle.batteryLevel > 50;
          return true;
        })
        .toList(growable: false);
    final allPositioned = widget.vehicles
        .where((vehicle) => vehicle.latitude != 0 && vehicle.longitude != 0)
        .toList(growable: false);
    final bikeCount = allPositioned.where((vehicle) => vehicle.isBike).length;
    final scooterCount = allPositioned.length - bikeCount;
    final chargedCount = allPositioned
        .where((vehicle) => vehicle.batteryLevel > 50)
        .length;

    return ClipRRect(
      borderRadius: BorderRadius.circular(30),
      child: SizedBox(
        height: 560,
        child: Stack(
          children: [
            Positioned.fill(
              child: FlutterMap(
                options: const MapOptions(
                  initialCenter: _SousseFleetMap._sousseCenter,
                  initialZoom: 14.2,
                  minZoom: 12,
                  maxZoom: 18,
                  interactionOptions: InteractionOptions(
                    flags:
                        InteractiveFlag.drag |
                        InteractiveFlag.pinchZoom |
                        InteractiveFlag.doubleTapZoom,
                  ),
                ),
                children: [
                  TileLayer(
                    urlTemplate:
                        'https://tile.openstreetmap.org/{z}/{x}/{y}.png',
                    userAgentPackageName: 'com.rentgo.tunisia',
                  ),
                  MarkerLayer(
                    markers: [
                      Marker(
                        point: _SousseFleetMap._sousseCenter,
                        width: 64,
                        height: 64,
                        alignment: Alignment.center,
                        child: IgnorePointer(
                          child: DecoratedBox(
                            decoration: BoxDecoration(
                              color: const Color(
                                0xFF2563EB,
                              ).withValues(alpha: 0.12),
                              shape: BoxShape.circle,
                            ),
                            child: Center(
                              child: Container(
                                width: 18,
                                height: 18,
                                decoration: BoxDecoration(
                                  color: const Color(0xFF3B82F6),
                                  shape: BoxShape.circle,
                                  border: Border.all(
                                    color: Colors.white,
                                    width: 3,
                                  ),
                                  boxShadow: [
                                    BoxShadow(
                                      color: Colors.black.withValues(
                                        alpha: 0.16,
                                      ),
                                      blurRadius: 8,
                                      offset: const Offset(0, 3),
                                    ),
                                  ],
                                ),
                              ),
                            ),
                          ),
                        ),
                      ),
                      for (final vehicle in positionedVehicles)
                        Marker(
                          point: LatLng(vehicle.latitude, vehicle.longitude),
                          width: 58,
                          height: 72,
                          alignment: Alignment.topCenter,
                          child: _VehicleMapMarker(
                            vehicle: vehicle,
                            onTap: () => widget.onVehicleTap(vehicle),
                          ),
                        ),
                    ],
                  ),
                ],
              ),
            ),
            Positioned(
              left: 0,
              right: 0,
              top: 0,
              child: IgnorePointer(
                child: Container(
                  height: 160,
                  decoration: BoxDecoration(
                    gradient: LinearGradient(
                      begin: Alignment.topCenter,
                      end: Alignment.bottomCenter,
                      colors: [
                        Colors.white.withValues(alpha: 0.94),
                        Colors.white.withValues(alpha: 0.78),
                        Colors.white.withValues(alpha: 0),
                      ],
                    ),
                  ),
                ),
              ),
            ),
            Positioned(
              left: 20,
              right: 20,
              top: 18,
              child: Text(
                'Bonjour ${widget.userName} 👋',
                style: Theme.of(context).textTheme.titleLarge?.copyWith(
                  fontSize: 21,
                  fontWeight: FontWeight.w800,
                  color: const Color(0xFF0E1F26),
                ),
              ),
            ),
            Positioned(
              left: 20,
              right: 20,
              top: 58,
              child: DecoratedBox(
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(28),
                  boxShadow: [
                    BoxShadow(
                      color: Colors.black.withValues(alpha: 0.12),
                      blurRadius: 22,
                      offset: const Offset(0, 10),
                    ),
                  ],
                ),
                child: Padding(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 18,
                    vertical: 15,
                  ),
                  child: Row(
                    children: [
                      Icon(
                        Icons.search_rounded,
                        color: kRentGoText.withValues(alpha: 0.58),
                        size: 23,
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: Text(
                          'Ou allez-vous ?',
                          style: Theme.of(context).textTheme.bodyLarge
                              ?.copyWith(
                                color: kRentGoText.withValues(alpha: 0.62),
                                fontWeight: FontWeight.w600,
                              ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
            Positioned(
              left: 0,
              right: 0,
              top: 126,
              child: SizedBox(
                height: 44,
                child: ListView(
                  padding: const EdgeInsets.symmetric(horizontal: 20),
                  scrollDirection: Axis.horizontal,
                  children: [
                    _MapFilterChip(
                      label: 'Tous',
                      selected: _filter == 'all',
                      onTap: () => setState(() => _filter = 'all'),
                    ),
                    _MapFilterChip(
                      label: 'Velos',
                      count: bikeCount,
                      selected: _filter == 'bike',
                      onTap: () => setState(() => _filter = 'bike'),
                    ),
                    _MapFilterChip(
                      label: 'Trottinettes',
                      count: scooterCount,
                      selected: _filter == 'scooter',
                      onTap: () => setState(() => _filter = 'scooter'),
                    ),
                    _MapFilterChip(
                      label: 'Batterie > 50%',
                      count: chargedCount,
                      selected: _filter == 'charged',
                      onTap: () => setState(() => _filter = 'charged'),
                    ),
                  ],
                ),
              ),
            ),
            Positioned(
              right: 18,
              top: 260,
              child: Column(
                children: const [
                  _MapFloatingButton(icon: Icons.my_location_rounded),
                  SizedBox(height: 16),
                  _MapFloatingButton(icon: Icons.layers_rounded),
                ],
              ),
            ),
            Positioned(
              left: 24,
              right: 24,
              bottom: 22,
              child: SizedBox(
                height: 58,
                child: ElevatedButton.icon(
                  onPressed: widget.onScan,
                  style: ElevatedButton.styleFrom(
                    backgroundColor: const Color(0xFFFF982F),
                    foregroundColor: Colors.white,
                    elevation: 0,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(30),
                    ),
                  ),
                  icon: const Icon(Icons.qr_code_scanner_rounded, size: 22),
                  label: const Text(
                    'Scanner pour demarrer',
                    style: TextStyle(fontSize: 17, fontWeight: FontWeight.w800),
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _MapFilterChip extends StatelessWidget {
  const _MapFilterChip({
    required this.label,
    required this.onTap,
    this.count,
    this.selected = false,
  });

  final String label;
  final VoidCallback onTap;
  final int? count;
  final bool selected;

  @override
  Widget build(BuildContext context) {
    final background = selected
        ? const Color(0xFF19B8B3)
        : const Color(0xFFE7FAF7).withValues(alpha: 0.96);
    final foreground = selected ? Colors.white : kRentGoPrimary;
    final text = count == null ? label : '$label';

    return Padding(
      padding: const EdgeInsets.only(right: 10),
      child: Material(
        color: background,
        borderRadius: BorderRadius.circular(22),
        elevation: selected ? 5 : 1,
        shadowColor: Colors.black.withValues(alpha: 0.12),
        child: InkWell(
          onTap: onTap,
          borderRadius: BorderRadius.circular(22),
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 11),
            child: Text(
              text,
              style: TextStyle(
                color: foreground,
                fontSize: 14,
                fontWeight: FontWeight.w800,
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _MapFloatingButton extends StatelessWidget {
  const _MapFloatingButton({required this.icon});

  final IconData icon;

  @override
  Widget build(BuildContext context) {
    return DecoratedBox(
      decoration: BoxDecoration(
        color: Colors.white,
        shape: BoxShape.circle,
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.14),
            blurRadius: 18,
            offset: const Offset(0, 8),
          ),
        ],
      ),
      child: SizedBox(
        width: 56,
        height: 56,
        child: Icon(icon, color: const Color(0xFF13B7B3), size: 25),
      ),
    );
  }
}

class _VehicleMapMarker extends StatelessWidget {
  const _VehicleMapMarker({required this.vehicle, required this.onTap});

  final Vehicle vehicle;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final isBike = vehicle.isBike;
    final isBooked = vehicle.isBooked;
    final color = isBooked
        ? const Color(0xFFEA580C)
        : (isBike ? const Color(0xFF19B8B3) : const Color(0xFFFF8A2A));

    return GestureDetector(
      onTap: onTap,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            width: 40,
            height: 40,
            decoration: BoxDecoration(
              color: isBike ? color : Colors.white,
              shape: BoxShape.circle,
              border: Border.all(color: color, width: isBike ? 0 : 2),
              boxShadow: [
                BoxShadow(
                  color: Colors.black.withValues(alpha: 0.16),
                  blurRadius: 12,
                  offset: const Offset(0, 6),
                ),
              ],
            ),
            child: Icon(
              isBike ? Icons.pedal_bike_rounded : Icons.bolt_rounded,
              color: isBike ? Colors.white : color,
              size: 22,
            ),
          ),
          Transform.translate(
            offset: const Offset(0, -4),
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 3),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(10),
                boxShadow: [
                  BoxShadow(
                    color: Colors.black.withValues(alpha: 0.12),
                    blurRadius: 6,
                    offset: const Offset(0, 2),
                  ),
                ],
              ),
              child: Text(
                isBooked ? 'Booked' : '${vehicle.batteryLevel}%',
                style: const TextStyle(
                  color: Color(0xFF20343A),
                  fontSize: 11,
                  fontWeight: FontWeight.w800,
                  height: 1,
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _QrCorner extends StatelessWidget {
  const _QrCorner({required this.alignment});

  final Alignment alignment;

  @override
  Widget build(BuildContext context) {
    final top = alignment.y < 0;
    final left = alignment.x < 0;
    return Align(
      alignment: alignment,
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: SizedBox(
          width: 40,
          height: 40,
          child: DecoratedBox(
            decoration: BoxDecoration(
              border: Border(
                top: top
                    ? const BorderSide(color: Color(0xFF1FC7C0), width: 5)
                    : BorderSide.none,
                bottom: !top
                    ? const BorderSide(color: Color(0xFF1FC7C0), width: 5)
                    : BorderSide.none,
                left: left
                    ? const BorderSide(color: Color(0xFF1FC7C0), width: 5)
                    : BorderSide.none,
                right: !left
                    ? const BorderSide(color: Color(0xFF1FC7C0), width: 5)
                    : BorderSide.none,
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _ActiveRentalSummary extends StatefulWidget {
  const _ActiveRentalSummary({required this.rental});

  final Rental rental;

  @override
  State<_ActiveRentalSummary> createState() => _ActiveRentalSummaryState();
}

class _ActiveRentalSummaryState extends State<_ActiveRentalSummary> {
  Timer? _timer;

  @override
  void initState() {
    super.initState();
    _timer = Timer.periodic(const Duration(milliseconds: 100), (_) {
      if (mounted) setState(() {});
    });
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final rental = widget.rental;
    final color = statusColor(rental.status);
    final elapsed = rental.startTime == null
        ? Duration.zero
        : DateTime.now().difference(rental.startTime!);
    final estimated = calculateRideFare(
      elapsed: elapsed,
      pricePerMinute: rental.pricePerMinute,
    );

    return AppPanel(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: color.withValues(alpha: 0.12),
                  borderRadius: BorderRadius.circular(18),
                ),
                child: Icon(
                  rental.vehicleLabel == 'Bike'
                      ? Icons.pedal_bike_rounded
                      : Icons.electric_scooter_rounded,
                  color: color,
                ),
              ),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      rental.vehicleLabel,
                      style: Theme.of(context).textTheme.titleMedium,
                    ),
                    const SizedBox(height: 4),
                    Text(
                      'Started ${formatDateTime(rental.startTime)}',
                      style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                        color: kRentGoText.withValues(alpha: 0.65),
                      ),
                    ),
                  ],
                ),
              ),
              StatusPill(label: statusLabel(rental.status), color: color),
            ],
          ),
          const SizedBox(height: 18),
          Row(
            children: [
              MetricTile(
                value: formatElapsedRideTime(elapsed),
                label: 'Elapsed',
                icon: Icons.timer_rounded,
                color: color,
              ),
              const SizedBox(width: 12),
              MetricTile(
                value: formatMoney(estimated),
                label: 'Estimate',
                icon: Icons.payments_rounded,
                color: kRentGoAccent,
              ),
            ],
          ),
        ],
      ),
    );
  }
}
