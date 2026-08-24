// ============================================================================
// FILE: map_tab.dart
// PURPOSE: Shows a map with marker pins for real health posts loaded from
//          Firestore (created by Admins). A dropdown lets the parent filter
//          to "which nearby post currently has BCG in stock" (or any other
//          dose-visit) - a post only shows on the map/list if its live
//          inventory count for that vaccine is greater than zero.
//
//          MAP ENGINE: This screen uses `flutter_map` with free OpenStreetMap
//          tiles (Leaflet-style) instead of Google Maps. This means:
//            - NO API key needed
//            - NO Google Cloud billing account needed
//            - Works immediately, out of the box
//
//          NAVIGATION: Tapping "Get Directions" on any health post opens the
//          device's actual Google Maps app (or browser fallback) with a real
//          turn-by-turn route from the user's current GPS location to that
//          health post. This uses `url_launcher` to hand off to Google Maps
//          externally - so navigation is still 100% real and fully featured,
//          it just doesn't render inside this app's own map widget.
// ============================================================================

import 'package:flutter/material.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:latlong2/latlong.dart' as latlong;
import 'package:geolocator/geolocator.dart';
import 'package:url_launcher/url_launcher.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_text_styles.dart';
import '../../../core/constants/app_strings.dart';
import '../../../core/constants/vaccine_schedule_data.dart';
import '../../../core/utils/responsive.dart';
import '../../../core/widgets/responsive_gap.dart';
import '../../../core/services/health_post_service.dart';
import '../../../models/health_post_model.dart';
import '../../../core/constants/nepal_geography.dart';

class MapTab extends StatefulWidget {
  const MapTab({super.key});

  @override
  State<MapTab> createState() => _MapTabState();
}

class _MapTabState extends State<MapTab> {
  final MapController _mapController = MapController();

  // Default camera center (Sanepa, Lalitpur) used until posts load / a
  // real device location is wired up via the geolocator package.
  static const latlong.LatLng _defaultCenter = latlong.LatLng(27.6831, 85.3094);

  bool _locationPermissionGranted = false;
  bool _locationCheckDone = false;
  latlong.LatLng? _userLocation;

  @override
  void initState() {
    super.initState();
    _requestLocationPermission();
  }

  Future<void> _requestLocationPermission() async {
    // FIX (Chrome/web-only crash: "TypeError: Cannot read properties of
    // undefined (reading 'maps')"): on native (Android/iOS) these Geolocator
    // calls either succeed or return a normal denied/disabled result, so the
    // old code worked fine on a real phone. On Flutter Web, geolocator_web's
    // underlying browser permission calls can throw a raw JS-interop error
    // instead of returning a clean Dart value - and since none of these
    // calls were wrapped in try/catch, that raw error had nowhere to go
    // except straight up into the widget tree as an ugly red error box.
    // Wrapping the whole flow means a web-only glitch here just falls back
    // to "location unavailable" (same UI you already have for a denied
    // permission) instead of crashing.
    try {
      bool serviceEnabled = await Geolocator.isLocationServiceEnabled();
      if (!serviceEnabled) {
        setState(() {
          _locationCheckDone = true;
          _locationPermissionGranted = false;
        });
        return;
      }

      LocationPermission permission = await Geolocator.checkPermission();
      if (permission == LocationPermission.denied) {
        permission = await Geolocator.requestPermission();
      }

      final granted = permission == LocationPermission.always || permission == LocationPermission.whileInUse;
      setState(() {
        _locationCheckDone = true;
        _locationPermissionGranted = granted;
      });

      if (granted) {
        try {
          final position = await Geolocator.getCurrentPosition(
            desiredAccuracy: LocationAccuracy.medium,
          );
          setState(() => _userLocation = latlong.LatLng(position.latitude, position.longitude));
          _mapController.move(_userLocation!, 14);
        } catch (_) {
          // GPS fix failed (e.g. indoors) - map still works, just stays
          // centered on the default location instead of the user's exact spot.
        }
      }
    } catch (_) {
      // Permission/service check itself failed (typically a browser-only
      // JS-interop hiccup on Chrome) - treat exactly like "permission not
      // granted" so the map still renders with the default center and the
      // existing "location not available" banner, instead of crashing.
      setState(() {
        _locationCheckDone = true;
        _locationPermissionGranted = false;
      });
    }
  }

  // Opens the device's real Google Maps app (or browser fallback) with
  // driving/walking directions from the user's current location to the
  // given health post. No API key needed - this is just a deep link.
  Future<void> _openDirections(double destLat, double destLng, String label) async {
    final String originParam = _userLocation != null
        ? '&origin=${_userLocation!.latitude},${_userLocation!.longitude}'
        : '';
    final Uri url = Uri.parse(
      'https://www.google.com/maps/dir/?api=1$originParam&destination=$destLat,$destLng&travelmode=driving',
    );

    final launched = await launchUrl(url, mode: LaunchMode.externalApplication);
    if (!launched && mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('$label: नक्सा एप खोल्न सकिएन')),
      );
    }
  }

  // null = "show all posts" ; otherwise a VaccineScheduleData.doseNumber
  String? _selectedDoseNumber;

  // Bug fix: parent's Map screen had no way to narrow to a specific area -
  // every health post nationwide rendered as one giant pile of pins. Now
  // filterable by province -> district (municipality/VDC name uses the
  // free-text field saved on each post, matched loosely).
  String? _selectedProvince;
  String? _selectedDistrict;
  String? _selectedMunicipality;

  List<HealthPostModel> _filterByLocation(List<HealthPostModel> posts) {
    return posts.where((p) {
      if (_selectedProvince != null && p.province.isNotEmpty && p.province != _selectedProvince) return false;
      if (_selectedDistrict != null && p.district.isNotEmpty && p.district != _selectedDistrict) return false;
      if (_selectedMunicipality != null && p.municipality.isNotEmpty && p.municipality != _selectedMunicipality) return false;
      return true;
    }).toList();
  }

  List<Marker> _buildMarkers(List<HealthPostModel> posts) {
    return posts.map((post) {
      return Marker(
        point: latlong.LatLng(post.latitude, post.longitude),
        width: 40,
        height: 40,
        child: GestureDetector(
          onTap: () => _showPostSheet(post),
          child: const Icon(Icons.location_on_rounded, color: AppColors.nepaliRed, size: 38),
        ),
      );
    }).toList();
  }

  void _showPostSheet(HealthPostModel post) {
    showModalBottomSheet(
      context: context,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (_) => Padding(
        padding: EdgeInsets.all(Responsive.w(20)),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(post.name, style: AppTextStyles.h3),
            VGap(4),
            Text(post.fullLocationLabel, style: AppTextStyles.caption),
            VGap(16),
            SizedBox(
              width: double.infinity,
              child: ElevatedButton.icon(
                onPressed: () {
                  Navigator.pop(context);
                  _openDirections(post.latitude, post.longitude, post.name);
                },
                icon: const Icon(Icons.directions_rounded),
                label: const Text('यहाँ जाने बाटो देखाउनुहोस्'),
              ),
            ),
          ],
        ),
      ),
    );
  }

  // Cache: postId -> {doseNumber -> stock}. A post's inventory doesn't
  // change every second, so once we've read it in this session we reuse it
  // instead of re-hitting Firestore every time the dropdown filter changes.
  final Map<String, Map<String, int>> _stockCache = {};

  Future<List<HealthPostModel>> _filterByStock(List<HealthPostModel> posts) async {
    if (_selectedDoseNumber == null) return posts;

    final uncached = posts.where((p) => !_stockCache.containsKey(p.id)).toList();
    if (uncached.isNotEmpty) {
      final fetched = await Future.wait(
        uncached.map((p) => HealthPostService.getInventorySnapshot(p.id)),
      );
      for (int i = 0; i < uncached.length; i++) {
        _stockCache[uncached[i].id] = fetched[i];
      }
    }

    return posts.where((post) => (_stockCache[post.id]?[_selectedDoseNumber!] ?? 0) > 0).toList();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: Text(AppStrings.mapTitle)),
      backgroundColor: AppColors.offWhite,
      body: SafeArea(
        child: StreamBuilder<List<HealthPostModel>>(
          stream: HealthPostService.watchAllHealthPosts(),
          builder: (context, postSnap) {
            final rawPosts = postSnap.data ?? [];
            final allPosts = _filterByLocation(rawPosts);

            // Real municipality options for the selected district, built
            // from actual saved posts (not hardcoded - see add_child_screen
            // for why: Nepal's 753 municipalities/VDCs aren't something to
            // fabricate a full list of).
            final postsInDistrict = _selectedDistrict == null
                ? rawPosts
                : rawPosts.where((p) => p.district.isEmpty || p.district == _selectedDistrict).toList();
            final municipalities = postsInDistrict.map((p) => p.municipality).where((m) => m.isNotEmpty).toSet().toList()..sort();

            return Column(
              children: [
                // ---------------- Province / District / Municipality filter (Bug fix) ----------------
                Padding(
                  padding: EdgeInsets.fromLTRB(Responsive.w(16), Responsive.w(16), Responsive.w(16), 0),
                  child: Row(
                    children: [
                      Expanded(
                        child: DropdownButtonFormField<String?>(
                          value: _selectedProvince,
                          isExpanded: true,
                          decoration: const InputDecoration(labelText: 'प्रदेश', filled: true, fillColor: AppColors.white),
                          items: [
                            const DropdownMenuItem<String?>(value: null, child: Text('सबै प्रदेश')),
                            ...NepalGeography.provinces.map((p) => DropdownMenuItem<String?>(value: p, child: Text(p, overflow: TextOverflow.ellipsis))),
                          ],
                          onChanged: (v) => setState(() {
                            _selectedProvince = v;
                            _selectedDistrict = null; // district list depends on province
                            _selectedMunicipality = null;
                          }),
                        ),
                      ),
                      HGap(10),
                      Expanded(
                        child: DropdownButtonFormField<String?>(
                          value: _selectedDistrict,
                          isExpanded: true,
                          decoration: const InputDecoration(labelText: 'जिल्ला', filled: true, fillColor: AppColors.white),
                          items: [
                            const DropdownMenuItem<String?>(value: null, child: Text('सबै जिल्ला')),
                            ...NepalGeography.districtsFor(_selectedProvince).map((d) => DropdownMenuItem<String?>(value: d, child: Text(d, overflow: TextOverflow.ellipsis))),
                          ],
                          onChanged: _selectedProvince == null
                              ? null
                              : (v) => setState(() {
                                    _selectedDistrict = v;
                                    _selectedMunicipality = null;
                                  }),
                        ),
                      ),
                    ],
                  ),
                ),
                if (municipalities.isNotEmpty) ...[
                  VGap(8),
                  Padding(
                    padding: EdgeInsets.symmetric(horizontal: Responsive.w(16)),
                    child: DropdownButtonFormField<String?>(
                      value: municipalities.contains(_selectedMunicipality) ? _selectedMunicipality : null,
                      isExpanded: true,
                      decoration: const InputDecoration(labelText: 'नगरपालिका / गाउँपालिका', filled: true, fillColor: AppColors.white),
                      items: [
                        const DropdownMenuItem<String?>(value: null, child: Text('सबै नगरपालिका/गाउँपालिका')),
                        ...municipalities.map((m) => DropdownMenuItem<String?>(value: m, child: Text(m, overflow: TextOverflow.ellipsis))),
                      ],
                      onChanged: (v) => setState(() => _selectedMunicipality = v),
                    ),
                  ),
                ],
                VGap(8),

                // ---------------- Vaccine filter dropdown ----------------
                Padding(
                  padding: EdgeInsets.all(Responsive.w(16)).copyWith(bottom: 0),
                  child: DropdownButtonFormField<String?>(
                    value: _selectedDoseNumber,
                    isExpanded: true,
                    decoration: InputDecoration(
                      labelText: 'खोप छान्नुहोस् (उपलब्ध केन्द्र मात्र देखाउनुहोस्)',
                      filled: true,
                      fillColor: AppColors.white,
                    ),
                    items: [
                      const DropdownMenuItem<String?>(value: null, child: Text('सबै केन्द्रहरू देखाउनुहोस्', overflow: TextOverflow.ellipsis)),
                      ...VaccineScheduleData.schedule.map(
                        (dose) => DropdownMenuItem<String?>(
                          value: dose.doseNumber,
                          child: Text('खोप नं. ${dose.doseNumber}: ${dose.vaccineName}', overflow: TextOverflow.ellipsis, maxLines: 1),
                        ),
                      ),
                    ],
                    onChanged: (v) => setState(() => _selectedDoseNumber = v),
                  ),
                ),
                VGap(12),

                // ---------------- Location permission banner (only shown if denied) ----------------
                if (_locationCheckDone && !_locationPermissionGranted)
                  Padding(
                    padding: EdgeInsets.symmetric(horizontal: Responsive.w(16)),
                    child: Container(
                      padding: EdgeInsets.all(Responsive.w(12)),
                      margin: EdgeInsets.only(bottom: Responsive.w(8)),
                      decoration: BoxDecoration(
                        color: AppColors.yellowTint,
                        borderRadius: BorderRadius.circular(Responsive.w(10)),
                      ),
                      child: Row(
                        children: [
                          Icon(Icons.location_off_rounded, color: AppColors.warmYellow, size: Responsive.w(20)),
                          HGap(8),
                          Expanded(
                            child: Text(
                              'लोकेसन अनुमति दिइएको छैन - "मेरो लोकेसन" बटन काम गर्दैन। फोनको Settings > Apps > अनुमति बाट लोकेसन अन गर्नुहोस्।',
                              style: AppTextStyles.caption,
                            ),
                          ),
                          TextButton(
                            onPressed: _requestLocationPermission,
                            child: const Text('पुन: प्रयास'),
                          ),
                        ],
                      ),
                    ),
                  ),

                // ---------------- Map + Nearby list (share ONE filtered future) ----------------
                Expanded(
                  child: FutureBuilder<List<HealthPostModel>>(
                    future: _filterByStock(allPosts),
                    builder: (context, filteredSnap) {
                      if (postSnap.connectionState == ConnectionState.waiting) {
                        return const Center(child: CircularProgressIndicator());
                      }
                      final posts = filteredSnap.data ?? [];
                      final markers = _buildMarkers(posts);

                      return Column(
                        children: [
                          SizedBox(
                            height: (Responsive.screenHeight * 0.48).clamp(320.0, 560.0),
                            width: double.infinity,
                            child: Stack(
                              children: [
                                FlutterMap(
                                  mapController: _mapController,
                                  options: MapOptions(
                                    initialCenter: _userLocation ?? _defaultCenter,
                                    initialZoom: 13,
                                  ),
                                  children: [
                                    // Free OpenStreetMap tile layer - no API key or billing needed.
                                    TileLayer(
                                      urlTemplate: 'https://tile.openstreetmap.org/{z}/{x}/{y}.png',
                                      userAgentPackageName: 'com.example.childvaccine_project',
                                    ),
                                    MarkerLayer(
                                      markers: [
                                        ...markers,
                                        if (_userLocation != null)
                                          Marker(
                                            point: _userLocation!,
                                            width: 26,
                                            height: 26,
                                            child: Container(
                                              decoration: BoxDecoration(
                                                color: AppColors.primaryBlue,
                                                shape: BoxShape.circle,
                                                border: Border.all(color: AppColors.white, width: 3),
                                              ),
                                            ),
                                          ),
                                      ],
                                    ),
                                  ],
                                ),
                                // "My Location" recenter button - since flutter_map has no
                                // built-in one like Google Maps did.
                                if (_locationPermissionGranted && _userLocation != null)
                                  Positioned(
                                    right: Responsive.w(12),
                                    bottom: Responsive.w(12),
                                    child: FloatingActionButton.small(
                                      heroTag: 'recenter',
                                      backgroundColor: AppColors.white,
                                      onPressed: () => _mapController.move(_userLocation!, 15),
                                      child: const Icon(Icons.my_location_rounded, color: AppColors.primaryBlue),
                                    ),
                                  ),
                              ],
                            ),
                          ),
                          Expanded(
                            child: posts.isEmpty
                                ? Center(
                                    child: Text(
                                      _selectedDoseNumber == null ? 'कुनै केन्द्र फेला परेन' : 'यो खोप स्टकमा भएको केन्द्र फेला परेन',
                                      style: AppTextStyles.body.copyWith(color: AppColors.textGrey),
                                    ),
                                  )
                                : ListView.builder(
                                    padding: EdgeInsets.all(Responsive.w(16)),
                                    itemCount: posts.length,
                                    itemBuilder: (context, index) {
                                      final post = posts[index];
                                      return Container(
                                        margin: EdgeInsets.only(bottom: Responsive.w(12)),
                                        padding: EdgeInsets.all(Responsive.w(14)),
                                        decoration: BoxDecoration(
                                          color: AppColors.white,
                                          borderRadius: BorderRadius.circular(Responsive.w(14)),
                                          border: Border.all(color: AppColors.divider),
                                        ),
                                        child: Row(
                                          children: [
                                            Container(
                                              padding: EdgeInsets.all(Responsive.w(10)),
                                              decoration: BoxDecoration(color: AppColors.blueTint, shape: BoxShape.circle),
                                              child: const Icon(Icons.local_hospital_rounded, color: AppColors.primaryBlue),
                                            ),
                                            HGap(12),
                                            Expanded(
                                              child: Column(
                                                crossAxisAlignment: CrossAxisAlignment.start,
                                                children: [
                                                  Text(post.name, style: AppTextStyles.bodyBold),
                                                  VGap(2),
                                                  Text(post.fullLocationLabel, style: AppTextStyles.caption),
                                                ],
                                              ),
                                            ),
                                            // Tap to jump the map view to this post.
                                            IconButton(
                                              onPressed: () => _mapController.move(
                                                latlong.LatLng(post.latitude, post.longitude),
                                                16,
                                              ),
                                              icon: const Icon(Icons.map_rounded, color: AppColors.textGrey),
                                              tooltip: 'नक्सामा देखाउनुहोस्',
                                            ),
                                            // Opens real Google Maps app with turn-by-turn directions.
                                            IconButton(
                                              onPressed: () => _openDirections(post.latitude, post.longitude, post.name),
                                              icon: const Icon(Icons.directions_rounded, color: AppColors.primaryBlue),
                                              tooltip: 'बाटो देखाउनुहोस्',
                                            ),
                                          ],
                                        ),
                                      );
                                    },
                                  ),
                          ),
                        ],
                      );
                    },
                  ),
                ),
              ],
            );
          },
        ),
      ),
    );
  }
}
