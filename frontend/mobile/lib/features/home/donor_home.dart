import 'package:flutter/material.dart';
import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:geolocator/geolocator.dart';
import 'package:beas_mobile/l10n/app_localizations.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:latlong2/latlong.dart';

import '../../core/api_client.dart';
import '../../core/app_theme.dart';
import '../../core/auth_service.dart';
import '../../core/notification_service.dart';
import '../../core/language_controller.dart';

class DonorHome extends StatefulWidget {
  const DonorHome({
    super.key,
    required this.auth,
    required this.api,
    required this.onSignOut,
  });

  final AuthService auth;
  final ApiClient api;
  final VoidCallback onSignOut;

  @override
  State<DonorHome> createState() => _DonorHomeState();
}

class _DonorHomeState extends State<DonorHome> {
  int _selectedTab = 0;
  bool _loading = true;
  String? _error;
  Map? _me;
  Map? _profile;
  Map? _eligibility;
  List _donations = [];
  List _alerts = [];
  List _places = [];
  String _placeFilter = 'all';
  LatLng _mapCenter = const LatLng(6.9271, 79.8612);

  @override
  void initState() {
    super.initState();
    _loadDashboard();
    _registerPushNotifications();
    _listenForPushEvents();
  }

  void _listenForPushEvents() {
    try {
      FirebaseMessaging.onMessage.listen((message) {
        if (mounted) {
          final title = message.notification?.title ?? 'New BEAS alert';
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(content: Text(title)),
          );
          _loadDashboard();
        }
      });
      FirebaseMessaging.onMessageOpenedApp.listen((_) {
        if (mounted) setState(() => _selectedTab = 1);
        _loadDashboard();
      });
      FirebaseMessaging.instance.getInitialMessage().then((message) {
        if (message != null && mounted) setState(() => _selectedTab = 1);
      }).catchError((_) {});
    } catch (_) {
      // Firebase is optional until the native Android project is configured.
    }
  }

  Future<void> _registerPushNotifications() async {
    try {
      await NotificationService(widget.api).initialize();
    } catch (_) {
      // Firebase setup is optional for local development and UI testing.
    }
  }

  Future<void> _loadDashboard() async {
    setState(() {
      _loading = true;
      _error = null;
    });

    try {
      final results = await Future.wait([
        widget.api.get('/me'),
        widget.api.get('/donor/profile'),
        widget.api.get('/donor/eligibility'),
        widget.api.get('/donations'),
        widget.api.get('/donor/alerts'),
      ]);
      _me = Map.from(results[0]);
      _profile = Map.from(results[1]);
      _eligibility = Map.from(results[2]);
      _donations = List.from(results[3]);
      _alerts = List.from(results[4]);

      try {
        await _updateMapLocation();
        _places = List.from(
          await widget.api.get(
            '/places?lat=${_mapCenter.latitude}&lng=${_mapCenter.longitude}&radius_km=30',
          ),
        );
      } catch (_) {
        _places = [];
      }
    } catch (error) {
      _error = error.toString();
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  String get _firstName {
    final full = (_me?['name'] ?? '').toString().trim();
    if (full.isEmpty) return 'Donor';
    return full.split(' ').first;
  }

  int _daysUntilEligible() {
    final raw = _eligibility?['next_eligible_date'];
    if (raw == null) return 0;
    final parsed = DateTime.tryParse(raw.toString());
    if (parsed == null) return 0;
    final today = DateTime.now();
    final startToday = DateTime(today.year, today.month, today.day);
    final diff = parsed.difference(startToday).inDays;
    return diff > 0 ? diff : 0;
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final titles = [
      l10n?.homeTab ?? 'Home',
      l10n?.alertsTab ?? 'Alerts',
      l10n?.mapTab ?? 'Nearby',
      l10n?.profileTab ?? 'Profile',
    ];

    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: _selectedTab == 0
          ? null
          : AppBar(
              title: Text(titles[_selectedTab]),
              actions: [
                IconButton(
                  onPressed: _loadDashboard,
                  icon: const Icon(Icons.refresh),
                  tooltip: 'Refresh',
                ),
              ],
            ),
      body: SafeArea(
        child: _loading
            ? const Center(
                child: CircularProgressIndicator(color: AppColors.crimson),
              )
            : _error != null
                ? Center(
                    child: Padding(
                      padding: const EdgeInsets.all(24),
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Text(
                            _error!,
                            style: const TextStyle(color: AppColors.crimson),
                            textAlign: TextAlign.center,
                          ),
                          const SizedBox(height: 12),
                          OutlinedButton(
                            onPressed: _loadDashboard,
                            child: const Text('Try again'),
                          ),
                        ],
                      ),
                    ),
                  )
                : IndexedStack(
                    index: _selectedTab,
                    children: [
                      _homeTab(),
                      _alertsTab(),
                      _placesTab(),
                      _profileTab(),
                    ],
                  ),
      ),
      bottomNavigationBar: Container(
        decoration: const BoxDecoration(
          border: Border(top: BorderSide(color: AppColors.border)),
        ),
        child: NavigationBar(
          selectedIndex: _selectedTab,
          onDestinationSelected: (index) => setState(() => _selectedTab = index),
          destinations: [
            NavigationDestination(
              icon: const Icon(Icons.home_outlined),
              selectedIcon: const Icon(Icons.home),
              label: titles[0],
            ),
            NavigationDestination(
              icon: const Icon(Icons.notifications_outlined),
              selectedIcon: const Icon(Icons.notifications),
              label: titles[1],
            ),
            NavigationDestination(
              icon: const Icon(Icons.location_on_outlined),
              selectedIcon: const Icon(Icons.location_on),
              label: titles[2],
            ),
            NavigationDestination(
              icon: const Icon(Icons.person_outline),
              selectedIcon: const Icon(Icons.person),
              label: titles[3],
            ),
          ],
        ),
      ),
    );
  }

  Widget _homeTab() {
    final bloodGroup = (_profile?['blood_group'] ?? '-').toString();
    final nextDate =
        (_eligibility?['next_eligible_date'] ?? 'Not established').toString();
    final daysLeft = _daysUntilEligible();
    final isEligibleToday =
        _eligibility?['eligible_today'] == true || daysLeft == 0;
    final progress = isEligibleToday
        ? 1.0
        : (1.0 - (daysLeft / 120.0)).clamp(0.08, 0.96);
    final openAlerts = _alerts.where((a) => Map.from(a)['status'] == 'open').toList();
    final lastDonationDate = _donations.isNotEmpty
        ? Map.from(_donations.first)['donation_date'].toString()
        : 'None yet';

    return RefreshIndicator(
      color: AppColors.crimson,
      onRefresh: _loadDashboard,
      child: ListView(
        padding: const EdgeInsets.fromLTRB(20, 16, 20, 24),
        children: [
          Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text(
                      'DONOR DASHBOARD',
                      style: TextStyle(
                        color: AppColors.mutedText,
                        fontSize: 11,
                        fontWeight: FontWeight.w800,
                        letterSpacing: 1.2,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      'Hi, $_firstName.',
                      style: const TextStyle(
                        color: AppColors.navy,
                        fontSize: 30,
                        fontWeight: FontWeight.w900,
                        letterSpacing: -0.6,
                      ),
                    ),
                  ],
                ),
              ),
              _iconSquareButton(
                icon: Icons.refresh,
                onTap: _loadDashboard,
              ),
              const SizedBox(width: 8),
              _iconSquareButton(
                icon: Icons.notifications_outlined,
                showDot: openAlerts.isNotEmpty,
                onTap: () => setState(() => _selectedTab = 1),
              ),
              const SizedBox(width: 8),
              _iconSquareButton(
                icon: Icons.person_outline,
                onTap: () => setState(() => _selectedTab = 3),
              ),
            ],
          ),
          const SizedBox(height: 18),
          Container(
            padding: const EdgeInsets.all(20),
            decoration: BoxDecoration(
              color: AppColors.navy,
              borderRadius: BorderRadius.circular(22),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    const Text(
                      'DONATION ELIGIBILITY',
                      style: TextStyle(
                        color: Color(0xFFB7C4D8),
                        fontSize: 11,
                        fontWeight: FontWeight.w800,
                        letterSpacing: 1.2,
                      ),
                    ),
                    const Spacer(),
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 14,
                        vertical: 6,
                      ),
                      decoration: BoxDecoration(
                        color: AppColors.navySoft,
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: Text(
                        bloodGroup,
                        style: const TextStyle(
                          color: Colors.white,
                          fontSize: 15,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 10),
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 12,
                    vertical: 6,
                  ),
                  decoration: BoxDecoration(
                    color: isEligibleToday
                        ? const Color(0xFF1F4E3D)
                        : const Color(0xFF4A3D28),
                    borderRadius: BorderRadius.circular(20),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(
                        isEligibleToday
                            ? Icons.check_circle_outline
                            : Icons.schedule,
                        size: 15,
                        color: isEligibleToday
                            ? const Color(0xFF8BE2B0)
                            : const Color(0xFFF6C667),
                      ),
                      const SizedBox(width: 6),
                      Text(
                        isEligibleToday ? 'Eligible today' : 'Not yet eligible',
                        style: TextStyle(
                          color: isEligibleToday
                              ? const Color(0xFF8BE2B0)
                              : const Color(0xFFF6C667),
                          fontSize: 12,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 14),
                Text(
                  isEligibleToday ? 'Ready to donate' : '$daysLeft days',
                  style: const TextStyle(
                    color: Colors.white,
                    fontSize: 34,
                    fontWeight: FontWeight.w900,
                    letterSpacing: -0.5,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  'Estimated next date: $nextDate',
                  style: const TextStyle(
                    color: Color(0xFFD5DFEE),
                    fontSize: 14,
                  ),
                ),
                const SizedBox(height: 14),
                ClipRRect(
                  borderRadius: BorderRadius.circular(6),
                  child: LinearProgressIndicator(
                    value: progress,
                    minHeight: 7,
                    backgroundColor: AppColors.navySoft,
                    valueColor: const AlwaysStoppedAnimation<Color>(
                      Color(0xFFE05259),
                    ),
                  ),
                ),
                const SizedBox(height: 12),
                Text(
                  AppLocalizations.of(context)?.eligibilityDisclaimer ??
                      'Final eligibility is confirmed at the donation site.',
                  style: const TextStyle(
                    color: Color(0xFF9FB0C9),
                    fontSize: 12,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 22),
          const Text(
            'Quick actions',
            style: TextStyle(
              color: AppColors.navy,
              fontSize: 18,
              fontWeight: FontWeight.w800,
            ),
          ),
          const SizedBox(height: 12),
          Row(
            children: [
              Expanded(
                child: _quickActionTile(
                  icon: Icons.add,
                  iconColor: AppColors.crimson,
                  bgColor: AppColors.crimsonSoft,
                  label: 'Log\nDonation',
                  onTap: _createDonation,
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: _quickActionTile(
                  icon: Icons.location_on_outlined,
                  iconColor: AppColors.success,
                  bgColor: AppColors.successSoft,
                  label: 'Nearby\nPlaces',
                  onTap: () => setState(() => _selectedTab = 2),
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: _quickActionTile(
                  icon: Icons.notifications_outlined,
                  iconColor: AppColors.warning,
                  bgColor: AppColors.warningSoft,
                  label: 'Emergency\nAlerts',
                  onTap: () => setState(() => _selectedTab = 1),
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: _quickActionTile(
                  icon: Icons.tune,
                  iconColor: AppColors.navy,
                  bgColor: AppColors.infoSoft,
                  label: 'Profile &\nSettings',
                  onTap: () => setState(() => _selectedTab = 3),
                ),
              ),
            ],
          ),
          const SizedBox(height: 22),
          Row(
            children: [
              const Text(
                'Recent alerts',
                style: TextStyle(
                  color: AppColors.navy,
                  fontSize: 18,
                  fontWeight: FontWeight.w800,
                ),
              ),
              const Spacer(),
              TextButton(
                onPressed: () => setState(() => _selectedTab = 1),
                child: const Text('View all'),
              ),
            ],
          ),
          if (openAlerts.isEmpty)
            _whiteCard(
              child: const Row(
                children: [
                  Icon(Icons.check_circle_outline, color: AppColors.success),
                  SizedBox(width: 12),
                  Expanded(
                    child: Text(
                      'No urgent matching requests right now.',
                      style: TextStyle(color: AppColors.mutedText),
                    ),
                  ),
                ],
              ),
            )
          else
            _recentAlertPreview(Map.from(openAlerts.first)),
          const SizedBox(height: 22),
          const Text(
            'Donation statistics',
            style: TextStyle(
              color: AppColors.navy,
              fontSize: 18,
              fontWeight: FontWeight.w800,
            ),
          ),
          const SizedBox(height: 12),
          Row(
            children: [
              Expanded(
                child: _statBox(
                  title: 'Total donations',
                  value: '${_donations.length}',
                  icon: Icons.water_drop_outlined,
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: _statBox(
                  title: 'Last donation',
                  value: lastDonationDate,
                  icon: Icons.calendar_today_outlined,
                ),
              ),
            ],
          ),
          if (_donations.isNotEmpty) ...[
            const SizedBox(height: 22),
            Row(
              children: [
                const Text(
                  'Donation history',
                  style: TextStyle(
                    color: AppColors.navy,
                    fontSize: 18,
                    fontWeight: FontWeight.w800,
                  ),
                ),
                const Spacer(),
                TextButton.icon(
                  onPressed: _createDonation,
                  icon: const Icon(Icons.add, size: 18),
                  label: const Text('Add'),
                ),
              ],
            ),
            const SizedBox(height: 8),
            ..._donations.take(5).map(_donationCard),
          ],
        ],
      ),
    );
  }

  Widget _iconSquareButton({
    required IconData icon,
    required VoidCallback onTap,
    bool showDot = false,
  }) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(14),
      child: Container(
        width: 44,
        height: 44,
        decoration: BoxDecoration(
          color: AppColors.surface,
          borderRadius: BorderRadius.circular(14),
          border: Border.all(color: AppColors.border),
        ),
        child: Stack(
          alignment: Alignment.center,
          children: [
            Icon(icon, color: AppColors.navy, size: 22),
            if (showDot)
              Positioned(
                top: 9,
                right: 9,
                child: Container(
                  width: 8,
                  height: 8,
                  decoration: const BoxDecoration(
                    color: AppColors.crimson,
                    shape: BoxShape.circle,
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }

  Widget _quickActionTile({
    required IconData icon,
    required Color iconColor,
    required Color bgColor,
    required String label,
    required VoidCallback onTap,
  }) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(16),
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: 14, horizontal: 6),
        decoration: BoxDecoration(
          color: AppColors.surface,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: AppColors.border),
        ),
        child: Column(
          children: [
            Container(
              width: 40,
              height: 40,
              decoration: BoxDecoration(
                color: bgColor,
                borderRadius: BorderRadius.circular(12),
              ),
              child: Icon(icon, color: iconColor, size: 20),
            ),
            const SizedBox(height: 8),
            Text(
              label,
              textAlign: TextAlign.center,
              style: const TextStyle(
                color: AppColors.navy,
                fontSize: 11.5,
                fontWeight: FontWeight.w700,
                height: 1.25,
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _recentAlertPreview(Map alert) {
    return InkWell(
      onTap: () => setState(() => _selectedTab = 1),
      borderRadius: BorderRadius.circular(16),
      child: _whiteCard(
        child: Row(
          children: [
            Container(
              width: 44,
              height: 44,
              decoration: BoxDecoration(
                color: AppColors.crimsonSoft,
                borderRadius: BorderRadius.circular(12),
              ),
              child: const Icon(
                Icons.warning_amber_rounded,
                color: AppColors.crimson,
              ),
            ),
            const SizedBox(width: 14),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    '${(alert['urgency'] ?? 'URGENT').toString().toUpperCase()} · ${alert['blood_group']} NEEDED',
                    style: const TextStyle(
                      color: AppColors.crimson,
                      fontSize: 11,
                      fontWeight: FontWeight.w800,
                      letterSpacing: 0.6,
                    ),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    (alert['hospital_name'] ?? 'Hospital').toString(),
                    style: const TextStyle(
                      color: AppColors.navy,
                      fontSize: 15,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                  Text(
                    '${alert['units_needed'] ?? 1} unit(s) needed',
                    style: const TextStyle(
                      color: AppColors.mutedText,
                      fontSize: 12.5,
                    ),
                  ),
                ],
              ),
            ),
            const Icon(Icons.chevron_right, color: AppColors.mutedText),
          ],
        ),
      ),
    );
  }

  Widget _statBox({
    required String title,
    required String value,
    required IconData icon,
  }) {
    return _whiteCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  title,
                  style: const TextStyle(
                    color: AppColors.mutedText,
                    fontSize: 12.5,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
              Icon(icon, color: AppColors.crimson, size: 18),
            ],
          ),
          const SizedBox(height: 10),
          Text(
            value,
            style: const TextStyle(
              color: AppColors.navy,
              fontSize: 20,
              fontWeight: FontWeight.w900,
            ),
          ),
        ],
      ),
    );
  }

  Widget _donationCard(dynamic rawDonation) {
    final donation = Map.from(rawDonation);
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: _whiteCard(
        child: Column(
          children: [
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Container(
                  width: 44,
                  height: 44,
                  decoration: BoxDecoration(
                    color: AppColors.crimsonSoft,
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: const Icon(
                    Icons.calendar_today_outlined,
                    color: AppColors.crimson,
                    size: 20,
                  ),
                ),
                const SizedBox(width: 14),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        donation['donation_date'].toString(),
                        style: const TextStyle(
                          color: AppColors.navy,
                          fontSize: 16,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        (donation['place_text'] ?? 'Blood donation recorded')
                            .toString(),
                        style: const TextStyle(
                          color: AppColors.mutedText,
                          fontSize: 13.5,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                      if ((donation['notes'] ?? '').toString().isNotEmpty) ...[
                        const SizedBox(height: 2),
                        Text(
                          donation['notes'].toString(),
                          style: const TextStyle(
                            color: AppColors.mutedText,
                            fontSize: 12.5,
                          ),
                        ),
                      ],
                    ],
                  ),
                ),
              ],
            ),
            const Padding(
              padding: EdgeInsets.symmetric(vertical: 10),
              child: Divider(height: 1, color: AppColors.border),
            ),
            Row(
              mainAxisAlignment: MainAxisAlignment.end,
              children: [
                TextButton.icon(
                  onPressed: () => _editDonation(donation),
                  icon: const Icon(
                    Icons.edit_outlined,
                    size: 16,
                    color: AppColors.navy,
                  ),
                  label: const Text(
                    'Edit',
                    style: TextStyle(color: AppColors.navy),
                  ),
                ),
                const SizedBox(width: 8),
                TextButton.icon(
                  onPressed: () => _deleteDonation(donation['id'].toString()),
                  icon: const Icon(
                    Icons.delete_outline,
                    size: 16,
                    color: AppColors.crimson,
                  ),
                  label: const Text('Delete'),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Widget _alertsTab() {
    if (_alerts.isEmpty) {
      return Center(
        child: Padding(
          padding: const EdgeInsets.all(28),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                width: 64,
                height: 64,
                decoration: BoxDecoration(
                  color: AppColors.infoSoft,
                  borderRadius: BorderRadius.circular(18),
                ),
                child: const Icon(
                  Icons.notifications_none,
                  color: AppColors.mutedText,
                  size: 32,
                ),
              ),
              const SizedBox(height: 14),
              const Text(
                'No emergency alerts right now',
                style: TextStyle(
                  color: AppColors.navy,
                  fontSize: 17,
                  fontWeight: FontWeight.w800,
                ),
              ),
              const SizedBox(height: 6),
              const Text(
                'When a nearby hospital needs your blood group, it will appear here.',
                textAlign: TextAlign.center,
                style: TextStyle(color: AppColors.mutedText, fontSize: 13.5),
              ),
            ],
          ),
        ),
      );
    }

    final active = _alerts.where((a) => Map.from(a)['status'] == 'open').toList();
    final resolved = _alerts.where((a) => Map.from(a)['status'] != 'open').toList();

    return RefreshIndicator(
      color: AppColors.crimson,
      onRefresh: _loadDashboard,
      child: ListView(
        padding: const EdgeInsets.fromLTRB(20, 8, 20, 24),
        children: [
          const Text(
            'See urgent blood requests from nearby hospitals.',
            style: TextStyle(color: AppColors.mutedText, fontSize: 14),
          ),
          const SizedBox(height: 18),
          if (active.isNotEmpty) ...[
            Row(
              children: [
                const Text(
                  'Active requests',
                  style: TextStyle(
                    color: AppColors.navy,
                    fontSize: 18,
                    fontWeight: FontWeight.w800,
                  ),
                ),
                const Spacer(),
                Text(
                  '${active.length} active',
                  style: const TextStyle(
                    color: AppColors.mutedText,
                    fontSize: 13,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 10),
            ...active.map((raw) => _activeAlertCard(Map.from(raw))),
          ],
          if (resolved.isNotEmpty) ...[
            const SizedBox(height: 18),
            Row(
              children: [
                const Text(
                  'Resolved requests',
                  style: TextStyle(
                    color: AppColors.navy,
                    fontSize: 18,
                    fontWeight: FontWeight.w800,
                  ),
                ),
                const Spacer(),
                Text(
                  '${resolved.length} resolved',
                  style: const TextStyle(
                    color: AppColors.mutedText,
                    fontSize: 13,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 10),
            ...resolved.map((raw) => _resolvedAlertCard(Map.from(raw))),
            const SizedBox(height: 10),
            Container(
              padding: const EdgeInsets.all(14),
              decoration: BoxDecoration(
                color: AppColors.infoSoft,
                borderRadius: BorderRadius.circular(14),
              ),
              child: const Row(
                children: [
                  Icon(Icons.info_outline, color: AppColors.navy, size: 18),
                  SizedBox(width: 10),
                  Expanded(
                    child: Text(
                      'Resolved requests no longer need donors.',
                      style: TextStyle(
                        color: AppColors.mutedText,
                        fontSize: 13,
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

  Widget _activeAlertCard(Map alert) {
    final myResponse = alert['response']?.toString();
    return Padding(
      padding: const EdgeInsets.only(bottom: 14),
      child: Container(
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: AppColors.surface,
          borderRadius: BorderRadius.circular(18),
          border: Border.all(color: const Color(0xFFF3C6C9)),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 10,
                    vertical: 5,
                  ),
                  decoration: BoxDecoration(
                    color: AppColors.crimsonSoft,
                    borderRadius: BorderRadius.circular(20),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      const Icon(
                        Icons.warning_amber_rounded,
                        size: 14,
                        color: AppColors.crimson,
                      ),
                      const SizedBox(width: 4),
                      Text(
                        (alert['urgency'] ?? 'URGENT').toString().toUpperCase(),
                        style: const TextStyle(
                          color: AppColors.crimson,
                          fontSize: 11,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                    ],
                  ),
                ),
                const Spacer(),
                if (myResponse != null)
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 10,
                      vertical: 5,
                    ),
                    decoration: BoxDecoration(
                      color: AppColors.successSoft,
                      borderRadius: BorderRadius.circular(20),
                    ),
                    child: Text(
                      'Responded: ${myResponse.replaceAll('_', ' ')}',
                      style: const TextStyle(
                        color: AppColors.success,
                        fontSize: 11.5,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
              ],
            ),
            const SizedBox(height: 14),
            Row(
              children: [
                Container(
                  width: 58,
                  height: 58,
                  decoration: BoxDecoration(
                    color: AppColors.crimsonSoft,
                    borderRadius: BorderRadius.circular(16),
                  ),
                  alignment: Alignment.center,
                  child: Text(
                    (alert['blood_group'] ?? '-').toString(),
                    style: const TextStyle(
                      color: AppColors.crimson,
                      fontSize: 22,
                      fontWeight: FontWeight.w900,
                    ),
                  ),
                ),
                const SizedBox(width: 14),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        '${alert['blood_group']} blood needed',
                        style: const TextStyle(
                          color: AppColors.navy,
                          fontSize: 18,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        (alert['hospital_name'] ?? 'Hospital').toString(),
                        style: const TextStyle(
                          color: AppColors.navy,
                          fontSize: 14,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                      Text(
                        '${alert['hospital_address'] ?? ''} · ${alert['units_needed']} unit(s)',
                        style: const TextStyle(
                          color: AppColors.mutedText,
                          fontSize: 12.5,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
            const SizedBox(height: 14),
            Row(
              children: [
                Expanded(
                  child: FilledButton(
                    onPressed: () => _respondToAlert(alert, 'accepted'),
                    style: FilledButton.styleFrom(
                      minimumSize: const Size(0, 42),
                      padding: const EdgeInsets.symmetric(horizontal: 10),
                    ),
                    child: const Text('Accept', style: TextStyle(fontSize: 13)),
                  ),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: OutlinedButton(
                    onPressed: () => _respondToAlert(alert, 'on_the_way'),
                    style: OutlinedButton.styleFrom(
                      minimumSize: const Size(0, 42),
                      padding: const EdgeInsets.symmetric(horizontal: 8),
                    ),
                    child: const Text(
                      'On the way',
                      style: TextStyle(fontSize: 13),
                    ),
                  ),
                ),
                const SizedBox(width: 8),
                OutlinedButton(
                  onPressed: () => _respondToAlert(alert, 'declined'),
                  style: OutlinedButton.styleFrom(
                    minimumSize: const Size(0, 42),
                    padding: const EdgeInsets.symmetric(horizontal: 12),
                    foregroundColor: AppColors.mutedText,
                  ),
                  child: const Text('Decline', style: TextStyle(fontSize: 13)),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Widget _resolvedAlertCard(Map alert) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: _whiteCard(
        child: Row(
          children: [
            Container(
              width: 44,
              height: 44,
              decoration: BoxDecoration(
                color: AppColors.infoSoft,
                borderRadius: BorderRadius.circular(12),
              ),
              alignment: Alignment.center,
              child: Text(
                (alert['blood_group'] ?? '-').toString(),
                style: const TextStyle(
                  color: AppColors.navy,
                  fontWeight: FontWeight.w800,
                ),
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    (alert['hospital_name'] ?? 'Hospital').toString(),
                    style: const TextStyle(
                      color: AppColors.navy,
                      fontWeight: FontWeight.w700,
                      fontSize: 14.5,
                    ),
                  ),
                  Text(
                    '${alert['units_needed'] ?? 1} unit(s)',
                    style: const TextStyle(
                      color: AppColors.mutedText,
                      fontSize: 12.5,
                    ),
                  ),
                ],
              ),
            ),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
              decoration: BoxDecoration(
                color: AppColors.successSoft,
                borderRadius: BorderRadius.circular(20),
              ),
              child: const Text(
                'Resolved',
                style: TextStyle(
                  color: AppColors.success,
                  fontSize: 12,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Future<void> _updateMapLocation() async {
    try {
      var permission = await Geolocator.checkPermission();
      if (permission == LocationPermission.denied) {
        permission = await Geolocator.requestPermission();
      }
      if (permission != LocationPermission.denied &&
          permission != LocationPermission.deniedForever) {
        final position = await Geolocator.getCurrentPosition();
        _mapCenter = LatLng(position.latitude, position.longitude);
      }
    } catch (_) {
      // Keep Colombo fallback when GPS is unavailable.
    }

    try {
      await widget.api.patch('/donor/profile', {
        'lat': _mapCenter.latitude,
        'lng': _mapCenter.longitude,
      });
    } catch (_) {
      // Location sync is best-effort.
    }
  }

  Widget _placesTab() {
    final filtered = _places.where((raw) {
      if (_placeFilter == 'all') return true;
      final type = (Map.from(raw)['type'] ?? '').toString().toLowerCase();
      return type == _placeFilter;
    }).toList();

    final markers = [
      Marker(
        point: _mapCenter,
        width: 40,
        height: 40,
        child: const Tooltip(
          message: 'Your location',
          child: Icon(Icons.my_location, color: Colors.blue, size: 30),
        ),
      ),
      ...filtered.map((rawPlace) {
        final place = Map.from(rawPlace);
        final type = (place['type'] ?? '').toString().toLowerCase();
        final pinColor = type == 'camp'
            ? AppColors.success
            : type == 'blood_bank'
                ? AppColors.navy
                : AppColors.crimson;
        return Marker(
          point: LatLng(
            (place['lat'] as num).toDouble(),
            (place['lng'] as num).toDouble(),
          ),
          width: 40,
          height: 40,
          child: Tooltip(
            message: "${place['name'] ?? 'Place'}\n${place['address'] ?? ''}",
            child: Icon(
              Icons.location_on,
              color: pinColor,
              size: 36,
            ),
          ),
        );
      }),
    ];

    return Column(
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 4, 16, 12),
          child: SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            child: Row(
              children: [
                _filterPill('All', 'all'),
                const SizedBox(width: 8),
                _filterPill('Hospitals', 'hospital'),
                const SizedBox(width: 8),
                _filterPill('Blood banks', 'blood_bank'),
                const SizedBox(width: 8),
                _filterPill('Camps', 'camp'),
              ],
            ),
          ),
        ),
        Expanded(
          flex: 5,
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16),
            child: ClipRRect(
              borderRadius: BorderRadius.circular(20),
              child: FlutterMap(
                options: MapOptions(
                  initialCenter: _mapCenter,
                  initialZoom: 11.5,
                ),
                children: [
                  TileLayer(
                    urlTemplate:
                        'https://tile.openstreetmap.org/{z}/{x}/{y}.png',
                    userAgentPackageName: 'com.example.beas_mobile',
                  ),
                  MarkerLayer(markers: markers),
                ],
              ),
            ),
          ),
        ),
        Padding(
          padding: const EdgeInsets.fromLTRB(20, 14, 20, 8),
          child: Row(
            children: [
              const Text(
                'Places near you',
                style: TextStyle(
                  color: AppColors.navy,
                  fontSize: 17,
                  fontWeight: FontWeight.w800,
                ),
              ),
              const Spacer(),
              Text(
                '${filtered.length} results',
                style: const TextStyle(
                  color: AppColors.mutedText,
                  fontSize: 13,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ],
          ),
        ),
        Expanded(
          flex: 4,
          child: ListView(
            padding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
            children: filtered.map((rawPlace) {
              final place = Map.from(rawPlace);
              final dist = place['distance_km'];
              final distText = dist is num ? dist.toStringAsFixed(1) : '-';
              final type = (place['type'] ?? '').toString().toLowerCase();
              final isCamp = type == 'camp';
              return Padding(
                padding: const EdgeInsets.only(bottom: 10),
                child: _whiteCard(
                  child: Row(
                    children: [
                      Container(
                        width: 44,
                        height: 44,
                        decoration: BoxDecoration(
                          color: isCamp
                              ? AppColors.successSoft
                              : AppColors.crimsonSoft,
                          borderRadius: BorderRadius.circular(12),
                        ),
                        child: Icon(
                          isCamp
                              ? Icons.campaign_outlined
                              : Icons.local_hospital_outlined,
                          color: isCamp ? AppColors.success : AppColors.crimson,
                          size: 22,
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              (place['name'] ?? 'Place').toString(),
                              style: const TextStyle(
                                color: AppColors.navy,
                                fontSize: 14.5,
                                fontWeight: FontWeight.w800,
                              ),
                            ),
                            const SizedBox(height: 2),
                            Text(
                              "${place['address'] ?? ''} · $distText km",
                              style: const TextStyle(
                                color: AppColors.mutedText,
                                fontSize: 12.5,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
              );
            }).toList(),
          ),
        ),
      ],
    );
  }

  Widget _filterPill(String label, String value) {
    final active = _placeFilter == value;
    return InkWell(
      onTap: () => setState(() => _placeFilter = value),
      borderRadius: BorderRadius.circular(20),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 9),
        decoration: BoxDecoration(
          color: active ? AppColors.navy : AppColors.surface,
          borderRadius: BorderRadius.circular(20),
          border: Border.all(
            color: active ? AppColors.navy : AppColors.border,
          ),
        ),
        child: Text(
          label,
          style: TextStyle(
            color: active ? Colors.white : AppColors.navy,
            fontSize: 13,
            fontWeight: FontWeight.w700,
          ),
        ),
      ),
    );
  }

  Widget _profileTab() {
    final paused = _profile?['alerts_paused'] == true;
    final bloodGroup = (_profile?['blood_group'] ?? '-').toString();
    return ListView(
      padding: const EdgeInsets.fromLTRB(20, 8, 20, 24),
      children: [
        Container(
          padding: const EdgeInsets.all(20),
          decoration: BoxDecoration(
            color: AppColors.navy,
            borderRadius: BorderRadius.circular(20),
          ),
          child: Row(
            children: [
              Container(
                width: 56,
                height: 56,
                decoration: BoxDecoration(
                  color: AppColors.crimson,
                  borderRadius: BorderRadius.circular(16),
                ),
                alignment: Alignment.center,
                child: Text(
                  bloodGroup,
                  style: const TextStyle(
                    color: Colors.white,
                    fontSize: 20,
                    fontWeight: FontWeight.w900,
                  ),
                ),
              ),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      (_me?['name'] ?? 'BEAS Donor').toString(),
                      style: const TextStyle(
                        color: Colors.white,
                        fontSize: 18,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      (_me?['email'] ?? '').toString(),
                      style: const TextStyle(
                        color: Color(0xFFB7C4D8),
                        fontSize: 13,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 16),
        _whiteCard(
          child: Column(
            children: [
              ListTile(
                contentPadding: EdgeInsets.zero,
                title: const Text(
                  'Emergency alerts',
                  style: TextStyle(
                    color: AppColors.navy,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                subtitle: Text(
                  paused ? 'Paused — you will not receive alerts' : 'Active',
                  style: const TextStyle(color: AppColors.mutedText),
                ),
                trailing: Switch(
                  activeColor: AppColors.crimson,
                  value: !paused,
                  onChanged: (_) async {
                    try {
                      await widget.api.patch('/donor/profile', {
                        'alerts_paused': !paused,
                      });
                      await _loadDashboard();
                    } catch (error) {
                      _showMessage(error.toString());
                    }
                  },
                ),
              ),
              const Divider(height: 1, color: AppColors.border),
              ListTile(
                contentPadding: EdgeInsets.zero,
                title: const Text(
                  'Next eligible date',
                  style: TextStyle(
                    color: AppColors.navy,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                trailing: Text(
                  (_profile?['next_eligible_date'] ?? 'Not established')
                      .toString(),
                  style: const TextStyle(
                    color: AppColors.navy,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
              const Divider(height: 1, color: AppColors.border),
              ListTile(
                contentPadding: EdgeInsets.zero,
                title: const Text(
                  'Language / භාෂාව',
                  style: TextStyle(
                    color: AppColors.navy,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                trailing: DropdownButton<String>(
                  underline: const SizedBox.shrink(),
                  value: Localizations.localeOf(context).languageCode,
                  items: const [
                    DropdownMenuItem(value: 'en', child: Text('English')),
                    DropdownMenuItem(value: 'si', child: Text('සිංහල')),
                  ],
                  onChanged: (value) {
                    if (value != null) LanguageController.setLanguage(value);
                  },
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 18),
        OutlinedButton.icon(
          onPressed: () async {
            await widget.auth.signOut();
            widget.onSignOut();
          },
          icon: const Icon(Icons.logout, color: AppColors.crimson),
          label: const Text(
            'Sign out',
            style: TextStyle(color: AppColors.crimson),
          ),
        ),
      ],
    );
  }

  Widget _whiteCard({required Widget child}) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: AppColors.border),
      ),
      child: child,
    );
  }

  Future<void> _respondToAlert(Map alert, String response) async {
    try {
      await widget.api.put(
        '/requests/${alert['request_id']}/response',
        {'response': response},
      );
      await _loadDashboard();
    } catch (error) {
      _showMessage(error.toString());
    }
  }

  Future<void> _createDonation() async {
    final date = TextEditingController(
      text: DateTime.now().toIso8601String().substring(0, 10),
    );
    final place = TextEditingController();
    final notes = TextEditingController();
    final save = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        backgroundColor: AppColors.surface,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        title: const Text(
          'Add donation',
          style: TextStyle(
            color: AppColors.navy,
            fontWeight: FontWeight.w800,
          ),
        ),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            TextField(
              controller: date,
              decoration: const InputDecoration(
                labelText: 'Donation date (YYYY-MM-DD)',
              ),
            ),
            const SizedBox(height: 12),
            TextField(
              controller: place,
              decoration: const InputDecoration(
                labelText: 'Donation place (optional)',
              ),
            ),
            const SizedBox(height: 12),
            TextField(
              controller: notes,
              decoration: const InputDecoration(
                labelText: 'Notes (optional)',
              ),
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext, false),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(dialogContext, true),
            style: FilledButton.styleFrom(minimumSize: const Size(110, 44)),
            child: const Text('Save'),
          ),
        ],
      ),
    );
    if (save != true) return;

    try {
      await widget.api.post('/donations', {
        'donation_date': date.text,
        'place_text': place.text,
        'notes': notes.text,
      });
      await _loadDashboard();
    } catch (error) {
      _showMessage(error.toString());
    }
  }

  Future<void> _editDonation(Map donation) async {
    final date = TextEditingController(text: donation['donation_date'].toString());
    final place = TextEditingController(text: donation['place_text'] ?? '');
    final notes = TextEditingController(text: donation['notes'] ?? '');
    final save = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        backgroundColor: AppColors.surface,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        title: const Text(
          'Edit donation',
          style: TextStyle(
            color: AppColors.navy,
            fontWeight: FontWeight.w800,
          ),
        ),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            TextField(
              controller: date,
              decoration: const InputDecoration(
                labelText: 'Donation date (YYYY-MM-DD)',
              ),
            ),
            const SizedBox(height: 12),
            TextField(
              controller: place,
              decoration: const InputDecoration(labelText: 'Donation place'),
            ),
            const SizedBox(height: 12),
            TextField(
              controller: notes,
              decoration: const InputDecoration(labelText: 'Notes'),
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext, false),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(dialogContext, true),
            style: FilledButton.styleFrom(minimumSize: const Size(110, 44)),
            child: const Text('Save'),
          ),
        ],
      ),
    );
    if (save != true) return;

    try {
      await widget.api.patch('/donations/${donation['id']}', {
        'donation_date': date.text,
        'place_text': place.text,
        'notes': notes.text,
        'place_id': donation['place_id'],
      });
      await _loadDashboard();
    } catch (error) {
      _showMessage(error.toString());
    }
  }

  Future<void> _deleteDonation(String id) async {
    try {
      await widget.api.delete('/donations/$id');
      await _loadDashboard();
    } catch (error) {
      _showMessage(error.toString());
    }
  }

  void _showMessage(String message) {
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(message)));
  }
}