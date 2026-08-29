import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:latlong2/latlong.dart';

import '../app.dart';
import '../models.dart';
import '../ui.dart';
import 'rental_checkout_pages.dart';

class ActiveRentalPage extends StatefulWidget {
  const ActiveRentalPage({super.key, this.initialRental});

  final Rental? initialRental;

  @override
  State<ActiveRentalPage> createState() => _ActiveRentalPageState();
}

class _ActiveRentalPageState extends State<ActiveRentalPage> {
  late Future<Rental?> _future;
  Rental? _rental;
  Timer? _timer;
  bool _initialized = false;
  bool _paused = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (!_initialized) {
      _rental = widget.initialRental;
      _future = _load();
      _timer = Timer.periodic(const Duration(milliseconds: 100), (_) {
        if (mounted) setState(() {});
      });
      _initialized = true;
    }
  }

  Future<Rental?> _load() async {
    if (_rental != null) return _rental;
    final scope = AppScope.of(context);
    final token = scope.session.token;
    if (token == null) throw ApiException('Login required.');
    final rental = await scope.api.fetchActiveRental(token);
    _rental = rental;
    return rental;
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  void _togglePause() {
    setState(() => _paused = !_paused);
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          _paused ? 'Location mise en pause.' : 'Location reprise.',
        ),
      ),
    );
    // TODO: remplacer par un vrai appel API une fois l'endpoint dispo, ex:
    // final scope = AppScope.of(context);
    // await scope.api.pauseRental(token: scope.session.token!, rentalId: rental.id);
    // ou scope.api.resumeRental(...) selon _paused.
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: FutureBuilder<Rental?>(
        future: _future,
        builder: (context, snapshot) {
          final rental = snapshot.data ?? _rental;

          if (snapshot.hasError) {
            return Center(child: Text(snapshot.error.toString()));
          }

          if (snapshot.connectionState == ConnectionState.waiting &&
              rental == null) {
            return const Center(child: CircularProgressIndicator());
          }

          if (rental == null) {
            return const Center(child: Text('No active rental found.'));
          }

          final started = rental.startTime;
          final elapsed = started == null
              ? Duration.zero
              : DateTime.now().difference(started);
          final estimated = calculateRideFare(
            elapsed: elapsed,
            pricePerMinute: rental.pricePerMinute,
          );

          final pricePerMinute = rental.pricePerMinute ?? 0.9;
          final routeStart = LatLng(
            rental.startLatitude ?? 35.82539,
            rental.startLongitude ?? 10.63699,
          );
          final routeEnd = LatLng(
            rental.vehicleLatitude ?? (routeStart.latitude + 0.004),
            rental.vehicleLongitude ?? (routeStart.longitude + 0.003),
          );
          final routeMid = LatLng(
            (routeStart.latitude + routeEnd.latitude) / 2 + 0.002,
            (routeStart.longitude + routeEnd.longitude) / 2 - 0.002,
          );

          return ListView(
            padding: EdgeInsets.zero,
            children: [
              Container(
                padding: const EdgeInsets.fromLTRB(24, 44, 24, 28),
                decoration: const BoxDecoration(color: Color(0xFF1CB7B0)),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Location en cours',
                      style: Theme.of(context).textTheme.headlineSmall
                          ?.copyWith(
                            color: Colors.white,
                            fontWeight: FontWeight.w900,
                          ),
                    ),
                    const SizedBox(height: 6),
                    Text(
                      '${rental.vehicleLabel} · Station de depart Station Corniche Sousse',
                      style: Theme.of(
                        context,
                      ).textTheme.bodyMedium?.copyWith(color: Colors.white),
                    ),
                  ],
                ),
              ),
              Transform.translate(
                offset: const Offset(0, -20),
                child: Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 20),
                  child: Row(
                    children: [
                      Expanded(
                        child: _RideMetricCard(
                          icon: Icons.speed_rounded,
                          label: 'Duree',
                          value: formatElapsedRideTime(
                            elapsed,
                          ).split('.').first,
                          subtitle: _paused ? 'En pause' : 'En cours',
                        ),
                      ),
                      const SizedBox(width: 14),
                      Expanded(
                        child: _RideMetricCard(
                          icon: Icons.account_balance_wallet_outlined,
                          label: 'Cout estime',
                          value:
                              '${(1 + (estimated ?? 0)).toStringAsFixed(3).replaceAll('.', ',')} TND',
                          subtitle:
                              '1,000 + ${pricePerMinute.toStringAsFixed(3).replaceAll('.', ',')}/min',
                          accent: const Color(0xFFF28B3C),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
              Padding(
                padding: const EdgeInsets.fromLTRB(20, 0, 20, 20),
                child: ClipRRect(
                  borderRadius: BorderRadius.circular(28),
                  child: SizedBox(
                    height: 280,
                    child: FlutterMap(
                      options: MapOptions(
                        initialCenter: routeMid,
                        initialZoom: 14.3,
                        interactionOptions: const InteractionOptions(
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
                        PolylineLayer(
                          polylines: [
                            Polyline(
                              points: [routeStart, routeMid, routeEnd],
                              color: const Color(0xFFFF982F),
                              strokeWidth: 5,
                            ),
                          ],
                        ),
                        MarkerLayer(
                          markers: [
                            Marker(
                              point: routeStart,
                              width: 42,
                              height: 42,
                              child: const _RideMapDot(
                                icon: Icons.pedal_bike_rounded,
                                filled: true,
                              ),
                            ),
                            Marker(
                              point: routeMid,
                              width: 24,
                              height: 24,
                              child: const DecoratedBox(
                                decoration: BoxDecoration(
                                  color: Color(0xFF3B82F6),
                                  shape: BoxShape.circle,
                                ),
                              ),
                            ),
                            Marker(
                              point: routeEnd,
                              width: 42,
                              height: 42,
                              child: const _RideMapDot(
                                icon: Icons.bolt_rounded,
                              ),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                ),
              ),
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 20),
                child: Row(
                  children: [
                    _RideStatTile(
                      icon: Icons.speed_rounded,
                      label: 'Vitesse moy.',
                      value: '14 km/h',
                    ),
                    const SizedBox(width: 14),
                    _RideStatTile(
                      icon: Icons.route_rounded,
                      label: 'Distance',
                      value: '2,4 km',
                    ),
                    const SizedBox(width: 14),
                    _RideStatTile(
                      icon: Icons.battery_full_rounded,
                      label: 'Batterie',
                      value: '${rental.batteryLevel ?? 68}%',
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 120),
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 20),
                child: OutlinedButton(
                  onPressed: _togglePause,
                  style: OutlinedButton.styleFrom(
                    minimumSize: const Size.fromHeight(56),
                    foregroundColor: const Color(0xFF1CB7B0),
                    side: const BorderSide(
                      color: Color(0xFF1CB7B0),
                      width: 1.5,
                    ),
                  ),
                  child: Text(
                    _paused ? 'Reprendre' : 'Mettre en pause',
                    style: const TextStyle(fontWeight: FontWeight.w800),
                  ),
                ),
              ),
              const SizedBox(height: 14),
              Padding(
                padding: const EdgeInsets.fromLTRB(20, 0, 20, 24),
                child: SizedBox(
                  height: 58,
                  child: ElevatedButton(
                    onPressed: () => Navigator.of(context).push(
                      MaterialPageRoute(
                        builder: (_) => ReturnStationPage(rental: rental),
                      ),
                    ),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: const Color(0xFFFF982F),
                      foregroundColor: Colors.white,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(28),
                      ),
                    ),
                    child: const Text(
                      'Terminer la location',
                      style: TextStyle(
                        fontSize: 17,
                        fontWeight: FontWeight.w900,
                      ),
                    ),
                  ),
                ),
              ),
            ],
          );
        },
      ),
    );
  }
}

class _RideMetricCard extends StatelessWidget {
  const _RideMetricCard({
    required this.icon,
    required this.label,
    required this.value,
    required this.subtitle,
    this.accent = const Color(0xFF1CB7B0),
  });

  final IconData icon;
  final String label;
  final String value;
  final String subtitle;
  final Color accent;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(28),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.08),
            blurRadius: 24,
            offset: const Offset(0, 10),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(icon, color: accent, size: 18),
              const SizedBox(width: 8),
              Text(
                label,
                style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                  color: kRentGoText.withValues(alpha: 0.62),
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          Text(
            value,
            style: Theme.of(context).textTheme.headlineSmall?.copyWith(
              fontWeight: FontWeight.w900,
              color: accent,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            subtitle,
            style: Theme.of(context).textTheme.bodySmall?.copyWith(
              color: kRentGoText.withValues(alpha: 0.62),
            ),
          ),
        ],
      ),
    );
  }
}

class _RideStatTile extends StatelessWidget {
  const _RideStatTile({
    required this.icon,
    required this.label,
    required this.value,
  });

  final IconData icon;
  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    return Expanded(
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 18),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(26),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withValues(alpha: 0.07),
              blurRadius: 18,
              offset: const Offset(0, 8),
            ),
          ],
        ),
        child: Column(
          children: [
            CircleAvatar(
              radius: 17,
              backgroundColor: const Color(0xFFE7FAF7),
              child: Icon(icon, color: const Color(0xFF1CB7B0), size: 18),
            ),
            const SizedBox(height: 10),
            Text(
              label,
              textAlign: TextAlign.center,
              style: Theme.of(context).textTheme.bodySmall?.copyWith(
                color: kRentGoText.withValues(alpha: 0.62),
              ),
            ),
            const SizedBox(height: 4),
            Text(
              value,
              textAlign: TextAlign.center,
              style: Theme.of(
                context,
              ).textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w900),
            ),
          ],
        ),
      ),
    );
  }
}

class _RideMapDot extends StatelessWidget {
  const _RideMapDot({required this.icon, this.filled = false});

  final IconData icon;
  final bool filled;

  @override
  Widget build(BuildContext context) {
    return DecoratedBox(
      decoration: BoxDecoration(
        color: filled ? const Color(0xFF1CB7B0) : Colors.white,
        shape: BoxShape.circle,
        border: Border.all(
          color: const Color(0xFFFF982F),
          width: filled ? 0 : 2,
        ),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.16),
            blurRadius: 8,
            offset: const Offset(0, 3),
          ),
        ],
      ),
      child: Icon(
        icon,
        color: filled ? Colors.white : const Color(0xFFFF982F),
        size: 20,
      ),
    );
  }
}