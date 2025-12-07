import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:latlong2/latlong.dart';
import 'package:geolocator/geolocator.dart';
import 'package:geocoding/geocoding.dart';
import 'package:http/http.dart' as http;

class LocationPickerWidget extends StatefulWidget {
  final LatLng? initialLocation;
  final String? initialAddress;
  final Function(LatLng location, String address)? onLocationSelected;
  final bool enableSearch; // Enable search/autocomplete feature

  const LocationPickerWidget({
    super.key,
    this.initialLocation,
    this.initialAddress,
    this.onLocationSelected,
    this.enableSearch = true,
  });

  @override
  State<LocationPickerWidget> createState() => _LocationPickerWidgetState();
}

class _LocationPickerWidgetState extends State<LocationPickerWidget> {
  final MapController _mapController = MapController();
  final TextEditingController _searchController = TextEditingController();
  LatLng? _selectedLocation;
  String? _selectedAddress;
  bool _loading = false;
  List<Map<String, dynamic>> _searchResults = [];
  bool _showSearchResults = false;

  @override
  void initState() {
    super.initState();
    _selectedLocation = widget.initialLocation;
    _selectedAddress = widget.initialAddress;
    _searchController.text = widget.initialAddress ?? '';
    if (_selectedLocation != null) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        _mapController.move(_selectedLocation!, 15);
      });
    }
    _searchController.addListener(_onSearchChanged);
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  void _onSearchChanged() {
    if (_searchController.text.length > 2) {
      _searchLocation(_searchController.text);
    } else {
      setState(() {
        _searchResults = [];
        _showSearchResults = false;
      });
    }
  }

  Future<void> _searchLocation(String query) async {
    try {
      print('🔄 [LocationPicker] Searching for location: $query');
      // Use Nominatim API (OpenStreetMap) for free geocoding
      final url = Uri.parse(
        'https://nominatim.openstreetmap.org/search?q=${Uri.encodeComponent(query)}&format=json&limit=5',
      );
      final response = await http.get(
        url,
        headers: {'User-Agent': 'DriveEase App'}, // Required by Nominatim
      );

      if (response.statusCode == 200) {
        final List<dynamic> data = json.decode(response.body);
        setState(() {
          _searchResults = data
              .map(
                (item) => {
                  'display_name': item['display_name'] ?? '',
                  'lat': double.tryParse(item['lat'] ?? '0') ?? 0.0,
                  'lon': double.tryParse(item['lon'] ?? '0') ?? 0.0,
                },
              )
              .toList();
          _showSearchResults = _searchResults.isNotEmpty;
        });
        print('✅ [LocationPicker] Found ${_searchResults.length} results');
      } else {
        print(
          '⚠️ [LocationPicker] Search failed with status: ${response.statusCode}',
        );
      }
    } catch (e, stackTrace) {
      print('❌ [LocationPicker] Error searching location: $e');
      print('📍 Stack trace: $stackTrace');
    }
  }

  void _selectSearchResult(Map<String, dynamic> result) {
    final location = LatLng(result['lat'], result['lon']);
    final address = result['display_name'] as String;
    setState(() {
      _selectedLocation = location;
      _selectedAddress = address;
      _searchController.text = address;
      _searchResults = [];
      _showSearchResults = false;
    });
    _mapController.move(location, 15);
    if (widget.onLocationSelected != null) {
      widget.onLocationSelected!(location, address);
    }
  }

  Future<void> _getCurrentLocation() async {
    setState(() => _loading = true);
    try {
      print('🔄 [LocationPicker] Getting current location');

      // Check permissions
      bool serviceEnabled = await Geolocator.isLocationServiceEnabled();
      if (!serviceEnabled) {
        throw Exception('Location services are disabled');
      }

      LocationPermission permission = await Geolocator.checkPermission();
      if (permission == LocationPermission.denied) {
        permission = await Geolocator.requestPermission();
        if (permission == LocationPermission.denied) {
          throw Exception('Location permissions are denied');
        }
      }

      if (permission == LocationPermission.deniedForever) {
        throw Exception('Location permissions are permanently denied');
      }

      // Get current position
      Position position = await Geolocator.getCurrentPosition(
        desiredAccuracy: LocationAccuracy.high,
      );

      final location = LatLng(position.latitude, position.longitude);
      setState(() => _selectedLocation = location);

      // Get address from coordinates
      await _getAddressFromLocation(location);

      // Move camera to location
      _mapController.move(location, 15);

      print(
        '✅ [LocationPicker] Current location obtained: ${location.latitude}, ${location.longitude}',
      );
    } catch (e, stackTrace) {
      print('❌ [LocationPicker] Error getting current location: $e');
      print('📍 Stack trace: $stackTrace');
      if (mounted) {
        String message = 'Error getting location: $e';
        if (e.toString().contains('disabled')) {
          message = 'Please enable location services in your device settings';
        } else if (e.toString().contains('denied')) {
          message = 'Please grant location permission to use this feature';
        }
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(message),
            duration: const Duration(seconds: 4),
          ),
        );
      }
    } finally {
      if (mounted) {
        setState(() => _loading = false);
      }
    }
  }

  Future<void> _getAddressFromLocation(LatLng location) async {
    try {
      print('🔄 [LocationPicker] Getting address for location');
      List<Placemark> placemarks = await placemarkFromCoordinates(
        location.latitude,
        location.longitude,
      );

      if (placemarks.isNotEmpty) {
        final place = placemarks[0];
        final address =
            '${place.street ?? ''} ${place.locality ?? ''} ${place.country ?? ''}'
                .trim();
        setState(
          () => _selectedAddress = address.isNotEmpty
              ? address
              : 'Selected Location',
        );
        print('✅ [LocationPicker] Address obtained: $address');
        if (widget.onLocationSelected != null && _selectedLocation != null) {
          widget.onLocationSelected!(_selectedLocation!, _selectedAddress!);
        }
      }
    } catch (e, stackTrace) {
      print('❌ [LocationPicker] Error getting address: $e');
      print('📍 Stack trace: $stackTrace');
      setState(() => _selectedAddress = 'Selected Location');
    }
  }

  void _onMapTap(TapPosition tapPosition, LatLng location) {
    setState(() => _selectedLocation = location);
    _getAddressFromLocation(location);
  }

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        if (widget.enableSearch) ...[
          Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                TextField(
                  controller: _searchController,
                  decoration: InputDecoration(
                    labelText: 'Search location',
                    hintText: 'Type address or place name',
                    prefixIcon: const Icon(Icons.search),
                    suffixIcon: _searchController.text.isNotEmpty
                        ? IconButton(
                            icon: const Icon(Icons.clear),
                            onPressed: () {
                              _searchController.clear();
                              setState(() {
                                _searchResults = [];
                                _showSearchResults = false;
                              });
                            },
                          )
                        : null,
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(12),
                    ),
                  ),
                ),
                if (_showSearchResults && _searchResults.isNotEmpty)
                  Container(
                    constraints: const BoxConstraints(maxHeight: 200),
                    decoration: BoxDecoration(
                      color: Colors.white,
                      borderRadius: BorderRadius.circular(12),
                      boxShadow: [
                        BoxShadow(
                          color: Colors.black.withOpacity(0.1),
                          blurRadius: 4,
                          offset: const Offset(0, 2),
                        ),
                      ],
                    ),
                    child: ListView.builder(
                      shrinkWrap: true,
                      itemCount: _searchResults.length,
                      itemBuilder: (context, index) {
                        final result = _searchResults[index];
                        return ListTile(
                          leading: const Icon(
                            Icons.location_on,
                            color: Colors.red,
                          ),
                          title: Text(
                            result['display_name'] ?? '',
                            maxLines: 2,
                            overflow: TextOverflow.ellipsis,
                          ),
                          onTap: () => _selectSearchResult(result),
                        );
                      },
                    ),
                  ),
              ],
            ),
          ),
        ],
        SizedBox(
          height: 300,
          child: FlutterMap(
            mapController: _mapController,
            options: MapOptions(
              initialCenter: _selectedLocation ?? const LatLng(0, 0),
              initialZoom: _selectedLocation != null ? 15.0 : 2.0,
              onTap: _onMapTap,
            ),
            children: [
              TileLayer(
                urlTemplate: 'https://tile.openstreetmap.org/{z}/{x}/{y}.png',
                userAgentPackageName: 'com.example.driveease',
              ),
              if (_selectedLocation != null)
                MarkerLayer(
                  markers: [
                    Marker(
                      point: _selectedLocation!,
                      width: 40,
                      height: 40,
                      child: const Icon(
                        Icons.location_on,
                        color: Colors.red,
                        size: 40,
                      ),
                    ),
                  ],
                ),
            ],
          ),
        ),
        Padding(
          padding: const EdgeInsets.all(16),
          child: Column(
            children: [
              if (_selectedLocation != null)
                Card(
                  child: Padding(
                    padding: const EdgeInsets.all(12),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            const Icon(Icons.location_on, color: Colors.red),
                            const SizedBox(width: 8),
                            Expanded(
                              child: Text(
                                _selectedAddress ?? 'Selected Location',
                                style: const TextStyle(
                                  fontWeight: FontWeight.bold,
                                ),
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 4),
                        Text(
                          'Lat: ${_selectedLocation!.latitude.toStringAsFixed(6)}, '
                          'Lng: ${_selectedLocation!.longitude.toStringAsFixed(6)}',
                          style: TextStyle(
                            fontSize: 12,
                            color: Colors.grey[600],
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              const SizedBox(height: 8),
              Row(
                children: [
                  Expanded(
                    child: ElevatedButton.icon(
                      onPressed: _loading ? null : _getCurrentLocation,
                      icon: _loading
                          ? const SizedBox(
                              width: 16,
                              height: 16,
                              child: CircularProgressIndicator(strokeWidth: 2),
                            )
                          : const Icon(Icons.my_location),
                      label: const Text('Use Current Location'),
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ],
    );
  }

  LatLng? get selectedLocation => _selectedLocation;
  String? get selectedAddress => _selectedAddress;
}
