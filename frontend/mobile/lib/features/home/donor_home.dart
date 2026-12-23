import 'package:flutter/material.dart';
import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:geolocator/geolocator.dart';
import 'package:beas_mobile/l10n/app_localizations.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:latlong2/latlong.dart';
import '../../core/api_client.dart';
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
  Map<String, dynamic>? _profile;
  Map<String, dynamic>? _eligibility;
  List<dynamic> _donations = [];
  List<dynamic> _alerts = [];
  List<dynamic> _places = [];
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
          ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(title)));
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
        widget.api.get('/donor/profile'),
        widget.api.get('/donor/eligibility'),
        widget.api.get('/donations'),
        widget.api.get('/donor/alerts'),
      ]);
      _profile = Map<String, dynamic>.from(results[0]);
      _eligibility = Map<String, dynamic>.from(results[1]);
      _donations = List<dynamic>.from(results[2]);
      _alerts = List<dynamic>.from(results[3]);

      try {
        await _updateMapLocation();
        _places = List<dynamic>.from(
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

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final titles = [
      l10n?.homeTab ?? 'Home',
      l10n?.alertsTab ?? 'Alerts',
      l10n?.mapTab ?? 'Places',
      l10n?.profileTab ?? 'Profile',
    ];

    return Scaffold(
      appBar: AppBar(
        title: Text('BEAS · ${titles[_selectedTab]}'),
        actions: [
          IconButton(
            onPressed: _loadDashboard,
            icon: const Icon(Icons.refresh),
            tooltip: 'Refresh',
          ),
        ],
      ),
      body: _loading
          ? const Center(child: CircularProgressIndicator())
          : _error != null
              ? Center(
                  child: Padding(
                    padding: const EdgeInsets.all(24),
                    child: Text(_error!),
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
      bottomNavigationBar: NavigationBar(
        selectedIndex: _selectedTab,
        onDestinationSelected: (index) => setState(() => _selectedTab = index),
        destinations: const [
          NavigationDestination(icon: Icon(Icons.home_outlined), label: 'Home'),
          NavigationDestination(
            icon: Icon(Icons.notifications_outlined),
            label: 'Alerts',
          ),
          NavigationDestination(icon: Icon(Icons.place_outlined), label: 'Places'),
          NavigationDestination(icon: Icon(Icons.person_outline), label: 'Profile'),
        ],
      ),
    );
  }

  Widget _homeTab() {
    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        Card(
          child: Padding(
            padding: const EdgeInsets.all(18),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  'Your donor overview',
                  style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold),
                ),
                const SizedBox(height: 8),
                Text('Blood group: ${_profile?['blood_group'] ?? 'Not set'}'),
                Text(
                  'Next estimated eligible date: '
                  '${_eligibility?['next_eligible_date'] ?? 'Not established'}',
                ),
                const SizedBox(height: 8),
                Text(
                  AppLocalizations.of(context)?.eligibilityDisclaimer ??
                      'This date is an estimate only. Qualified donation-site staff decide actual medical eligibility.',
                  style: TextStyle(fontSize: 12, color: Colors.black54),
                ),
              ],
            ),
          ),
        ),
        _metricCard('Donation records', _donations.length, Icons.volunteer_activism),
        FilledButton.tonal(
          onPressed: _createDonation,
          child: const Text('＋ Log a donation'),
        ),
        const SizedBox(height: 8),
        ..._donations.take(5).map(_donationCard),
        _metricCard('Emergency alerts', _alerts.length, Icons.notifications_active),
        FilledButton.tonal(
          onPressed: () => setState(() => _selectedTab = 1),
          child: const Text('View emergency alerts'),
        ),
      ],
    );
  }

  Widget _metricCard(String title, int value, IconData icon) {
    return Card(
      child: ListTile(
        leading: Icon(icon, color: const Color(0xffb51f36)),
        title: Text(title),
        trailing: Text(
          '$value',
          style: const TextStyle(fontSize: 20, fontWeight: FontWeight.bold),
        ),
      ),
    );
  }

  Widget _donationCard(dynamic rawDonation) {
    final donation = Map<String, dynamic>.from(rawDonation);
    return Card(
      child: ListTile(
        leading: const Icon(Icons.bloodtype, color: Color(0xffb51f36)),
        title: Text('Donation · ${donation['donation_date']}'),
        subtitle: Text(donation['place_text'] ?? 'Donation recorded'),
        trailing: PopupMenuButton<String>(
          onSelected: (action) {
            if (action == 'edit') _editDonation(donation);
            if (action == 'delete') _deleteDonation(donation['id'].toString());
          },
          itemBuilder: (_) => const [
            PopupMenuItem(value: 'edit', child: Text('Edit')),
            PopupMenuItem(value: 'delete', child: Text('Delete')),
          ],
        ),
      ),
    );
  }

  Widget _alertsTab() {
    if (_alerts.isEmpty) {
      return const Center(child: Text('No emergency alerts right now.'));
    }
    return ListView(
      padding: const EdgeInsets.all(16),
      children: _alerts.map((rawAlert) {
        final alert = Map<String, dynamic>.from(rawAlert);
        return Card(
          child: ListTile(
            title: Text('${alert['blood_group']} · ${alert['urgency']}'),
            subtitle: Text(
              '${alert['hospital_name'] ?? 'Hospital'} · ${alert['units_needed']} unit(s) · ${alert['status']}',
            ),
            trailing: PopupMenuButton<String>(
              onSelected: (response) => _respondToAlert(alert, response),
              itemBuilder: (_) => const [
                PopupMenuItem(value: 'accepted', child: Text('Accept')),
                PopupMenuItem(value: 'declined', child: Text('Decline')),
                PopupMenuItem(value: 'on_the_way', child: Text('On the way')),
              ],
            ),
          ),
        );
      }).toList(),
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
    // Keep the Colombo fallback centre when GPS is unavailable.
  }
  try {
    await widget.api.patch('/donor/profile', {
      'lat': _mapCenter.latitude,
      'lng': _mapCenter.longitude,
    });
  } catch (_) {}
}

  Widget _placesTab() {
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
      ..._places.map((rawPlace) {
        final place = Map.from(rawPlace);
        return Marker(
          point: LatLng(
            (place['lat'] as num).toDouble(),
            (place['lng'] as num).toDouble(),
          ),
          width: 40,
          height: 40,
          child: Tooltip(
            message: "${place['name'] ?? 'Place'}\n${place['address'] ?? ''}",
            child: const Icon(
              Icons.location_on,
              color: Color(0xffb51f36),
              size: 36,
            ),
          ),
        );
      }),
    ];

    return Column(
      children: [
        Expanded(
          child: FlutterMap(
            options: MapOptions(
              initialCenter: _mapCenter,
              initialZoom: 11.5,
            ),
            children: [
              TileLayer(
                urlTemplate: 'https://tile.openstreetmap.org/{z}/{x}/{y}.png',
                userAgentPackageName: 'com.example.beas_mobile',
              ),
              MarkerLayer(markers: markers),
            ],
          ),
        ),
        SizedBox(
          height: 170,
          child: ListView(
            children: _places.map((rawPlace) {
              final place = Map.from(rawPlace);
              final dist = place['distance_km'];
              final distText = dist is num ? dist.toStringAsFixed(1) : '-';
              return ListTile(
                dense: true,
                leading: const Icon(
                  Icons.local_hospital,
                  color: Color(0xffb51f36),
                ),
                title: Text(place['name'] ?? 'Place'),
                subtitle: Text(
                  "${place['address'] ?? ''} · $distText km",
                ),
              );
            }).toList(),
          ),
        ),
      ],
    );
  }

  Widget _profileTab() {
    final paused = _profile?['alerts_paused'] == true;
    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        Card(
          child: Column(
            children: [
              ListTile(
                title: const Text('Blood group'),
                subtitle: Text(_profile?['blood_group'] ?? '-'),
              ),
              ListTile(
                title: const Text('Alerts'),
                subtitle: Text(paused ? 'Paused' : 'Active'),
              ),
              ListTile(
                title: const Text('Next eligible date'),
                subtitle: Text(_profile?['next_eligible_date'] ?? 'Not established'),
              ),
            ],
          ),
        ),
        FilledButton.tonal(
          onPressed: () async {
            try {
              await widget.api.patch('/donor/profile', {'alerts_paused': !paused});
              await _loadDashboard();
            } catch (error) {
              _showMessage(error.toString());
            }
          },
          child: Text(paused ? 'Resume alerts' : 'Pause alerts'),
        ),
        const SizedBox(height: 14),
        ListTile(
          title: const Text('Language / භාෂාව'),
          trailing: DropdownButton<String>(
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
        const SizedBox(height: 10),
        OutlinedButton(
          onPressed: () async {
            await widget.auth.signOut();
            widget.onSignOut();
          },
          child: const Text('Sign out'),
        ),
      ],
    );
  }

  Future<void> _respondToAlert(Map<String, dynamic> alert, String response) async {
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
        title: const Text('Log a donation'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            TextField(controller: date, decoration: const InputDecoration(labelText: 'Date (YYYY-MM-DD)')),
            TextField(controller: place, decoration: const InputDecoration(labelText: 'Place (optional)')),
            TextField(controller: notes, decoration: const InputDecoration(labelText: 'Notes (optional)')),
          ],
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(dialogContext, false), child: const Text('Cancel')),
          FilledButton(onPressed: () => Navigator.pop(dialogContext, true), child: const Text('Save')),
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

  Future<void> _editDonation(Map<String, dynamic> donation) async {
    final date = TextEditingController(text: donation['donation_date'].toString());
    final place = TextEditingController(text: donation['place_text'] ?? '');
    final notes = TextEditingController(text: donation['notes'] ?? '');
    final save = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Edit donation'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            TextField(controller: date, decoration: const InputDecoration(labelText: 'Date (YYYY-MM-DD)')),
            TextField(controller: place, decoration: const InputDecoration(labelText: 'Place')),
            TextField(controller: notes, decoration: const InputDecoration(labelText: 'Notes')),
          ],
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(dialogContext, false), child: const Text('Cancel')),
          FilledButton(onPressed: () => Navigator.pop(dialogContext, true), child: const Text('Save')),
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
