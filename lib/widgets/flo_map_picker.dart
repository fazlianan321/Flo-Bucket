
import 'dart:async';
import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:http/http.dart' as http;
import 'package:latlong2/latlong.dart';

import '../theme/app_theme.dart';

typedef FloMapLocationChanged = void Function(
  String address,
  double latitude,
  double longitude,
);

class FloMapPicker extends StatefulWidget {
  final String initialAddress;
  final bool fixedLocation;
  final FloMapLocationChanged? onLocationChanged;
  final double? initialLatitude;
  final VoidCallback? onLocationCleared;
  final double? initialLongitude;

  const FloMapPicker({
    super.key,
    this.initialAddress = '',
    this.onLocationCleared,
    this.fixedLocation = false,
    this.onLocationChanged,
    this.initialLatitude,
    this.initialLongitude,
  });

  @override
  State<FloMapPicker> createState() => _FloMapPickerState();
}

class _FloMapPickerState extends State<FloMapPicker> {
  static const LatLng _lampungCenter = LatLng(-5.357096727039932, 105.2775650812426);

static const LatLng _storeLocation = LatLng(
  -5.357096727039932,
  105.2775650812426,
);

  final MapController _mapController = MapController();
  final TextEditingController _searchController =
      TextEditingController();

  Timer? _searchTimer;
  Timer? _reverseTimer;

  LatLng _center = _lampungCenter;

  List<_PhotonPlace> _suggestions = [];

  bool _isSearching = false;
  bool _isResolving = false;
  bool _showSuggestions = false;
  bool _hasResolvedLocation = false;
  bool _mapReady = false;

  String _selectedAddress = '';
  String? _errorMessage;

  int _searchRequestId = 0;
  int _reverseRequestId = 0;

  @override
void initState() {
  super.initState();

  _selectedAddress = widget.initialAddress.trim();
  _searchController.text = _selectedAddress;

  // Lokasi pickup toko Flo Bucket dikunci.
  if (widget.fixedLocation) {
    _center = _storeLocation;
    _hasResolvedLocation = true;

    _selectedAddress = widget.initialAddress.trim().isNotEmpty
        ? widget.initialAddress.trim()
        : 'Lokasi Toko Flo Bucket';

    _searchController.text = _selectedAddress;
  } else if (widget.initialLatitude != null &&
      widget.initialLongitude != null) {
    _center = LatLng(
      widget.initialLatitude!,
      widget.initialLongitude!,
    );

    _hasResolvedLocation = true;
  } else if (_selectedAddress.isNotEmpty) {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _resolveInitialAddress();
    });
  }
}

  // =========================================================
  // INITIAL ADDRESS
  // =========================================================

  Future<void> _resolveInitialAddress() async {
    if (!mounted || _selectedAddress.isEmpty) return;

    final requestId = ++_searchRequestId;

    setState(() {
      _isResolving = true;
      _errorMessage = null;
    });

    try {
      List<_PhotonPlace> places = [];

      try {
        places = await _searchPhoton(_selectedAddress);
      } catch (_) {
        places = [];
      }

      if (!mounted || requestId != _searchRequestId) return;

      if (places.isEmpty) {
        try {
          places = await _searchNominatim(_selectedAddress);
        } catch (_) {
          places = [];
        }
      }

      if (!mounted || requestId != _searchRequestId) return;

      if (places.isEmpty) {
        setState(() {
          _errorMessage =
              'Lokasi belum ditemukan. Silakan pilih lokasi melalui peta.';
        });
        return;
      }

      final place = places.first;

      setState(() {
        _center = place.location;
        _selectedAddress = place.address;
        _searchController.text = place.address;
        _hasResolvedLocation = true;
      });

      _moveMap(place.location, 16);

      widget.onLocationChanged?.call(
        place.address,
        place.location.latitude,
        place.location.longitude,
      );
    } catch (_) {
      if (!mounted || requestId != _searchRequestId) return;

      setState(() {
        _errorMessage =
            'Tidak dapat mencari lokasi. Silakan pilih lokasi melalui peta.';
      });
    } finally {
      if (mounted && requestId == _searchRequestId) {
        setState(() => _isResolving = false);
      }
    }
  }

  void _moveMap(LatLng location, double zoom) {
    if (!_mapReady) return;

    try {
      _mapController.move(location, zoom);
    } catch (_) {
      // Map controller belum siap.
    }
  }

  // =========================================================
  // ADDRESS AUTOCOMPLETE
  // =========================================================

  void _onSearchChanged(String value) {
    if (widget.fixedLocation) return;

    _searchTimer?.cancel();

    _searchRequestId++;
    _reverseRequestId++;

    widget.onLocationCleared?.call();

    setState(() {
      _selectedAddress = '';
      _hasResolvedLocation = false;
      _errorMessage = null;
      _suggestions = [];
      _showSuggestions = false;
      _isResolving = false;
      _isSearching = false;
    });

    if (value.trim().length < 3) return;

    setState(() {
      _showSuggestions = true;
    });

    _searchTimer = Timer(
      const Duration(milliseconds: 700),
      () => _performSearch(value.trim()),
    );
  }

  Future<void> _performSearch(String query) async {
    if (!mounted || query.length < 3) return;

    final requestId = _searchRequestId;

    setState(() {
      _isSearching = true;
      _showSuggestions = true;
      _errorMessage = null;
      _suggestions = [];
    });

    List<_PhotonPlace> results = [];

    // Primary search: Photon.
    try {
      results = await _searchPhoton(query);
    } catch (_) {
      results = [];
    }

    if (!mounted || requestId != _searchRequestId) return;

    // Fallback search: Nominatim.
    if (results.isEmpty) {
      try {
        results = await _searchNominatim(query);
      } catch (_) {
        results = [];
      }
    }

    if (!mounted || requestId != _searchRequestId) return;

    setState(() {
      _suggestions = results;
      _showSuggestions = true;
      _isSearching = false;
    });
  }

  // =========================================================
  // PHOTON SEARCH
  // =========================================================

  Future<List<_PhotonPlace>> _searchPhoton(String query) async {
    final uri = Uri.https(
      'photon.komoot.io',
      '/api/',
      {
        'q': query,
        'limit': '7',
        'lang': 'id',
        'lat': _center.latitude.toString(),
        'lon': _center.longitude.toString(),
        'zoom': '12',
      },
    );

    final response = await http
        .get(
          uri,
          headers: const {
            'Accept': 'application/json',
          },
        )
        .timeout(const Duration(seconds: 15));

    if (response.statusCode != 200) {
      throw Exception('Photon search failed');
    }

    final data = jsonDecode(response.body) as Map<String, dynamic>;
    final features = data['features'] as List? ?? [];

    final places = <_PhotonPlace>[];

    for (final feature in features) {
      if (feature is! Map) continue;

      final properties =
          feature['properties'] as Map<String, dynamic>? ?? {};

      final geometry =
          feature['geometry'] as Map<String, dynamic>? ?? {};

      final coordinates = geometry['coordinates'] as List? ?? [];

      if (coordinates.length < 2) continue;

      final longitude = (coordinates[0] as num).toDouble();
      final latitude = (coordinates[1] as num).toDouble();

      if (latitude < -90 ||
          latitude > 90 ||
          longitude < -180 ||
          longitude > 180) {
        continue;
      }

      final address = _formatPhotonAddress(properties);

      if (address.isEmpty) continue;

      places.add(
        _PhotonPlace(
          address: address,
          location: LatLng(latitude, longitude),
        ),
      );
    }

    return places;
  }

  // =========================================================
  // NOMINATIM SEARCH FALLBACK
  // =========================================================

  Future<List<_PhotonPlace>> _searchNominatim(String query) async {
    final uri = Uri.https(
      'nominatim.openstreetmap.org',
      '/search',
      {
        'q': query,
        'format': 'jsonv2',
        'addressdetails': '1',
        'limit': '7',
        'countrycodes': 'id',
        'accept-language': 'id',
      },
    );

    final response = await http
        .get(
          uri,
          headers: const {
            'Accept': 'application/json',
            'User-Agent': 'FloBucket-Flutter-App/1.0',
          },
        )
        .timeout(const Duration(seconds: 12));

    if (response.statusCode != 200) {
      throw Exception('Nominatim search failed');
    }

    final data = jsonDecode(response.body) as List;

    final places = <_PhotonPlace>[];

    for (final item in data) {
      if (item is! Map) continue;

      final latitude = double.tryParse(
        item['lat']?.toString() ?? '',
      );

      final longitude = double.tryParse(
        item['lon']?.toString() ?? '',
      );

      if (latitude == null || longitude == null) continue;

      if (latitude < -90 ||
          latitude > 90 ||
          longitude < -180 ||
          longitude > 180) {
        continue;
      }

      final address = item['display_name']?.toString().trim() ?? '';

      if (address.isEmpty) continue;

      places.add(
        _PhotonPlace(
          address: address,
          location: LatLng(latitude, longitude),
        ),
      );
    }

    return places;
  }

  // =========================================================
  // FORMAT PHOTON ADDRESS
  // =========================================================

  String _formatPhotonAddress(Map<String, dynamic> properties) {
    final parts = <String>[];

    void add(dynamic value) {
      final text = value?.toString().trim() ?? '';

      if (text.isNotEmpty && !parts.contains(text)) {
        parts.add(text);
      }
    }

    final name = properties['name']?.toString().trim() ?? '';
    final street = properties['street']?.toString().trim() ?? '';
    final houseNumber =
        properties['housenumber']?.toString().trim() ?? '';

    if (name.isNotEmpty) {
      add(name);
    } else if (street.isNotEmpty) {
      add(
        houseNumber.isNotEmpty
            ? '$street $houseNumber'
            : street,
      );
    }

    add(properties['suburb']);
    add(properties['district']);
    add(properties['city']);
    add(properties['county']);
    add(properties['state']);
    add(properties['postcode']);
    add(properties['country']);

    return parts.join(', ');
  }

  // =========================================================
  // SELECT SEARCH RESULT
  // =========================================================

  Future<void> _selectPlace(_PhotonPlace place) async {
    if (widget.fixedLocation) return;

    _searchTimer?.cancel();
    _reverseTimer?.cancel();

    _searchRequestId++;
    _reverseRequestId++;

    FocusScope.of(context).unfocus();

    setState(() {
      _center = place.location;
      _selectedAddress = place.address;
      _searchController.text = place.address;
      _suggestions = [];
      _showSuggestions = false;
      _hasResolvedLocation = true;
      _errorMessage = null;
      _isSearching = false;
      _isResolving = false;
    });

    _moveMap(place.location, 17);

    widget.onLocationChanged?.call(
      place.address,
      place.location.latitude,
      place.location.longitude,
    );
  }

  // =========================================================
  // MAP REVERSE GEOCODING
  // =========================================================

  void _onMapPositionChanged(
    MapCamera camera,
    bool hasGesture,
  ) {
    if (widget.fixedLocation || !hasGesture) return;

    _center = camera.center;

    _reverseRequestId++;
    _reverseTimer?.cancel();

    widget.onLocationCleared?.call();

    if (mounted) {
      setState(() {
        _hasResolvedLocation = false;
        _selectedAddress = '';
        _errorMessage = null;
        _isResolving = true;
      });
    }

    _reverseTimer = Timer(
      const Duration(milliseconds: 1000),
      () => _reverseGeocode(camera.center),
    );
  }

  Future<void> _reverseGeocode(LatLng point) async {
    if (!mounted || widget.fixedLocation) return;

    final requestId = ++_reverseRequestId;

    setState(() {
      _isResolving = true;
      _errorMessage = null;
    });

    try {
      String? address;

      // First: Photon reverse.
      try {
        address = await _reverseWithPhoton(point);
      } catch (_) {
        address = null;
      }

      if (!mounted || requestId != _reverseRequestId) return;

      // Fallback: Nominatim reverse.
      if (address == null || address.isEmpty) {
        try {
          address = await _reverseWithNominatim(point);
        } catch (_) {
          address = null;
        }
      }

      if (!mounted || requestId != _reverseRequestId) return;

      if (address == null || address.trim().isEmpty) {
        setState(() {
          _errorMessage =
              'Alamat belum ditemukan. Coba geser peta ke area jalan atau bangunan.';
        });
        return;
      }

      final cleanedAddress = address.trim();

      setState(() {
        _center = point;
        _selectedAddress = cleanedAddress;

        _searchController.value = TextEditingValue(
          text: cleanedAddress,
          selection: TextSelection.collapsed(
            offset: cleanedAddress.length,
          ),
        );

        _hasResolvedLocation = true;
        _suggestions = [];
        _showSuggestions = false;
      });

      widget.onLocationChanged?.call(
        cleanedAddress,
        point.latitude,
        point.longitude,
      );
    } catch (_) {
      if (!mounted || requestId != _reverseRequestId) return;

      setState(() {
        _errorMessage =
            'Alamat belum berhasil ditemukan. Periksa koneksi internet atau pilih lokasi lain.';
      });
    } finally {
      if (mounted && requestId == _reverseRequestId) {
        setState(() => _isResolving = false);
      }
    }
  }

  // =========================================================
  // PHOTON REVERSE
  // =========================================================

  Future<String?> _reverseWithPhoton(LatLng point) async {
    final uri = Uri.https(
      'photon.komoot.io',
      '/reverse',
      {
        'lat': point.latitude.toString(),
        'lon': point.longitude.toString(),
        'lang': 'id',
      },
    );

    final response = await http
        .get(
          uri,
          headers: const {
            'Accept': 'application/json',
          },
        )
        .timeout(const Duration(seconds: 12));

    if (response.statusCode != 200) return null;

    final data = jsonDecode(response.body) as Map<String, dynamic>;
    final features = data['features'] as List? ?? [];

    if (features.isEmpty) return null;

    final properties =
        features.first['properties'] as Map<String, dynamic>? ?? {};

    return _formatPhotonAddress(properties);
  }

  // =========================================================
  // NOMINATIM REVERSE
  // =========================================================

  Future<String?> _reverseWithNominatim(LatLng point) async {
    final uri = Uri.https(
      'nominatim.openstreetmap.org',
      '/reverse',
      {
        'format': 'jsonv2',
        'lat': point.latitude.toString(),
        'lon': point.longitude.toString(),
        'zoom': '18',
        'addressdetails': '1',
        'accept-language': 'id',
      },
    );

    final response = await http
        .get(
          uri,
          headers: const {
            'Accept': 'application/json',
            'User-Agent': 'FloBucket-Flutter-App/1.0',
          },
        )
        .timeout(const Duration(seconds: 12));

    if (response.statusCode != 200) return null;

    final data = jsonDecode(response.body) as Map<String, dynamic>;

    final displayName = data['display_name']?.toString().trim() ?? '';

    if (displayName.isNotEmpty) return displayName;

    final address = data['address'] as Map<String, dynamic>? ?? {};

    final parts = <String>[];

    void add(dynamic value) {
      final text = value?.toString().trim() ?? '';

      if (text.isNotEmpty && !parts.contains(text)) {
        parts.add(text);
      }
    }

    add(address['house_number']);
    add(address['road']);
    add(address['neighbourhood']);
    add(address['suburb']);
    add(address['village']);
    add(address['town']);
    add(address['city']);
    add(address['county']);
    add(address['state']);
    add(address['postcode']);
    add(address['country']);

    return parts.isEmpty ? null : parts.join(', ');
  }

  // =========================================================
  // SEARCH FIELD
  // =========================================================

  Widget _buildSearchField() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        TextField(
          controller: _searchController,
          readOnly: widget.fixedLocation,
          onChanged: _onSearchChanged,
          onTap: () {
            if (!widget.fixedLocation &&
                _searchController.text.trim().length >= 3) {
              setState(() => _showSuggestions = true);
            }
          },
          style: const TextStyle(
            color: AppColors.text,
            fontSize: 13,
          ),
          decoration: InputDecoration(
            hintText: widget.fixedLocation
                ? 'Lokasi toko Flo Bucket'
                : 'Masukkan alamat lengkap atau cari lokasi...',
            hintStyle: const TextStyle(
              color: AppColors.textLight,
              fontSize: 12,
            ),
            prefixIcon: const Icon(
              Icons.search_rounded,
              color: AppColors.roseGold,
            ),
            suffixIcon: _isSearching || _isResolving
                ? const Padding(
                    padding: EdgeInsets.all(14),
                    child: SizedBox(
                      width: 16,
                      height: 16,
                      child: CircularProgressIndicator(
                        strokeWidth: 2,
                        color: AppColors.pinkDark,
                      ),
                    ),
                  )
                : _searchController.text.isNotEmpty &&
                        !widget.fixedLocation
                    ? IconButton(
                        icon: const Icon(
                          Icons.close_rounded,
                          size: 18,
                          color: AppColors.muted,
                        ),
                        onPressed: () {
                          _searchTimer?.cancel();

                          _searchRequestId++;
                          _reverseRequestId++;

                          _searchController.clear();

                          widget.onLocationCleared?.call();

                          setState(() {
                            _suggestions = [];
                            _showSuggestions = false;
                            _selectedAddress = '';
                            _hasResolvedLocation = false;
                            _errorMessage = null;
                            _isSearching = false;
                            _isResolving = false;
                          });
                        },
                      )
                    : null,
            filled: true,
            fillColor: Colors.white,
            contentPadding: const EdgeInsets.symmetric(
              horizontal: 15,
              vertical: 15,
            ),
            border: OutlineInputBorder(
              borderRadius: BorderRadius.circular(15),
              borderSide: const BorderSide(
                color: AppColors.divider,
              ),
            ),
            enabledBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(15),
              borderSide: const BorderSide(
                color: AppColors.divider,
              ),
            ),
            focusedBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(15),
              borderSide: const BorderSide(
                color: AppColors.pinkDark,
                width: 1.3,
              ),
            ),
          ),
        ),
        if (_showSuggestions && !widget.fixedLocation)
          _buildSuggestions(),
      ],
    );
  }

  // =========================================================
  // SUGGESTIONS
  // =========================================================

  Widget _buildSuggestions() {
    return Container(
      margin: const EdgeInsets.only(top: 7),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(15),
        border: Border.all(color: AppColors.divider),
        boxShadow: [
          BoxShadow(
            color: AppColors.text.withValues(alpha: 0.05),
            blurRadius: 12,
            offset: const Offset(0, 5),
          ),
        ],
      ),
      child: _isSearching
          ? const Padding(
              padding: EdgeInsets.all(18),
              child: Center(
                child: CircularProgressIndicator(
                  color: AppColors.pinkDark,
                  strokeWidth: 2,
                ),
              ),
            )
          : _suggestions.isEmpty
              ? const Padding(
                  padding: EdgeInsets.all(15),
                  child: Row(
                    children: [
                      Icon(
                        Icons.search_off_rounded,
                        color: AppColors.muted,
                        size: 19,
                      ),
                      SizedBox(width: 9),
                      Expanded(
                        child: Text(
                          'Belum ada rekomendasi alamat. Coba kata kunci yang lebih lengkap.',
                          style: TextStyle(
                            color: AppColors.muted,
                            fontSize: 12,
                            height: 1.5,
                          ),
                        ),
                      ),
                    ],
                  ),
                )
              : Column(
                  children: _suggestions.map((place) {
                    return ListTile(
                      dense: true,
                      leading: Container(
                        width: 35,
                        height: 35,
                        decoration: BoxDecoration(
                          color: AppColors.pinkLight,
                          borderRadius: BorderRadius.circular(11),
                        ),
                        child: const Icon(
                          Icons.location_on_outlined,
                          color: AppColors.pinkDark,
                          size: 19,
                        ),
                      ),
                      title: Text(
                        place.address,
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          color: AppColors.text,
                          fontSize: 12,
                          fontWeight: FontWeight.w600,
                          height: 1.4,
                        ),
                      ),
                      trailing: const Icon(
                        Icons.arrow_outward_rounded,
                        color: AppColors.textLight,
                        size: 16,
                      ),
                      onTap: () => _selectPlace(place),
                    );
                  }).toList(),
                ),
    );
  }

  // =========================================================
  // MAP
  // =========================================================

  Widget _buildMap() {
    return ClipRRect(
      borderRadius: BorderRadius.circular(18),
      child: SizedBox(
        height: 270,
        child: Stack(
          alignment: Alignment.center,
          children: [
            FlutterMap(
              mapController: _mapController,
              options: MapOptions(
                initialCenter: _center,
                initialZoom: _hasResolvedLocation ? 16 : 13,
                minZoom: 5,
                maxZoom: 19,
                interactionOptions: InteractionOptions(
                  flags: widget.fixedLocation
                      ? InteractiveFlag.none
                      : InteractiveFlag.all,
                ),
                onMapReady: () {
  _mapReady = true;

  _moveMap(
    widget.fixedLocation ? _storeLocation : _center,
    _hasResolvedLocation ? 16 : 13,
  );
},
                onPositionChanged: _onMapPositionChanged,
              ),
              children: [
                TileLayer(
                  urlTemplate:
                      'https://tile.openstreetmap.org/{z}/{x}/{y}.png',
                  userAgentPackageName: 'com.flobucket.app',
                  maxZoom: 19,
                ),
                RichAttributionWidget(
                  attributions: [
                    TextSourceAttribution(
                      'OpenStreetMap contributors',
                    ),
                  ],
                ),
              ],
            ),
            IgnorePointer(
              child: Padding(
                padding: const EdgeInsets.only(bottom: 35),
                child: Icon(
                  Icons.location_on_rounded,
                  size: 48,
                  color: AppColors.pinkDark,
                  shadows: [
                    Shadow(
                      color: Colors.black.withValues(alpha: 0.25),
                      blurRadius: 8,
                      offset: const Offset(0, 3),
                    ),
                  ],
                ),
              ),
            ),
            if (widget.fixedLocation)
              Positioned(
                top: 12,
                left: 12,
                child: _mapLabel(
                  Icons.lock_outline_rounded,
                  'Lokasi toko',
                ),
              )
            else
              Positioned(
                top: 12,
                left: 12,
                child: _mapLabel(
                  Icons.touch_app_rounded,
                  'Geser peta untuk memilih lokasi',
                ),
              ),
            if (!widget.fixedLocation)
              Positioned(
                right: 12,
                bottom: 12,
                child: Material(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(12),
                  elevation: 3,
                  child: InkWell(
                    borderRadius: BorderRadius.circular(12),
                    onTap: () => _reverseGeocode(_center),
                    child: const Padding(
                      padding: EdgeInsets.all(11),
                      child: Icon(
                        Icons.my_location_rounded,
                        color: AppColors.pinkDark,
                        size: 21,
                      ),
                    ),
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }

  Widget _mapLabel(IconData icon, String text) {
    return Container(
      padding: const EdgeInsets.symmetric(
        horizontal: 11,
        vertical: 8,
      ),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(10),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.08),
            blurRadius: 8,
          ),
        ],
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(
            icon,
            size: 14,
            color: AppColors.pinkDark,
          ),
          const SizedBox(width: 6),
          Text(
            text,
            style: const TextStyle(
              color: AppColors.text,
              fontSize: 10,
              fontWeight: FontWeight.w700,
            ),
          ),
        ],
      ),
    );
  }

  // =========================================================
  // SELECTED ADDRESS
  // =========================================================

  Widget _buildSelectedAddress() {
    return Container(
      padding: const EdgeInsets.all(13),
      decoration: BoxDecoration(
        color: AppColors.pinkLight.withValues(alpha: 0.55),
        borderRadius: BorderRadius.circular(14),
        border: Border.all(
          color: AppColors.pinkLight,
        ),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Icon(
            Icons.location_on_rounded,
            color: AppColors.pinkDark,
            size: 20,
          ),
          const SizedBox(width: 9),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  'Alamat terpilih',
                  style: TextStyle(
                    color: AppColors.pinkDark,
                    fontWeight: FontWeight.w800,
                    fontSize: 11,
                  ),
                ),
                const SizedBox(height: 5),
                Text(
                  _selectedAddress.isEmpty
                      ? 'Pilih alamat atau geser peta untuk menentukan lokasi.'
                      : _selectedAddress,
                  style: const TextStyle(
                    color: AppColors.text,
                    fontSize: 12,
                    height: 1.5,
                  ),
                ),
                if (_hasResolvedLocation) ...[
                  const SizedBox(height: 5),
                  Text(
                    '${_center.latitude.toStringAsFixed(6)}, '
                    '${_center.longitude.toStringAsFixed(6)}',
                    style: const TextStyle(
                      color: AppColors.muted,
                      fontSize: 10,
                    ),
                  ),
                ],
              ],
            ),
          ),
        ],
      ),
    );
  }

  // =========================================================
  // BUILD
  // =========================================================

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _buildSearchField(),
        const SizedBox(height: 12),
        _buildMap(),
        const SizedBox(height: 12),
        _buildSelectedAddress(),
        if (_errorMessage != null) ...[
          const SizedBox(height: 9),
          Text(
            _errorMessage!,
            style: const TextStyle(
              color: AppColors.error,
              fontSize: 11,
            ),
          ),
        ],
      ],
    );
  }

  @override
  void dispose() {
    _searchTimer?.cancel();
    _reverseTimer?.cancel();
    _searchController.dispose();
    super.dispose();
  }
}

class _PhotonPlace {
  final String address;
  final LatLng location;

  const _PhotonPlace({
    required this.address,
    required this.location,
  });
}
