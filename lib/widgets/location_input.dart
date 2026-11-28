import 'package:flutter/material.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:latlong2/latlong.dart';
import 'package:location/location.dart' as device_location;

import '../models/place.dart';
import '../screens/map.dart';
import '../services/address_service.dart';

class LocationInput extends StatefulWidget {
  const LocationInput({super.key, required this.onSelectLocation});

  final void Function(PlaceLocation location) onSelectLocation;

  @override
  State<LocationInput> createState() => _LocationInputState();
}

class _LocationInputState extends State<LocationInput> {
  PlaceLocation? _pickedLocation;
  bool _isGettingLocation = false;

  Future<void> _saveLocation(double latitude, double longitude) async {
    final address = await resolveAddress(latitude, longitude);

    if (!mounted) return;

    final result = PlaceLocation(
      latitude: latitude,
      longitude: longitude,
      address: address,
    );

    setState(() {
      _pickedLocation = result;
    });

    widget.onSelectLocation(result);
  }

  Future<void> _getCurrentLocation() async {
    if (_isGettingLocation) return;

    setState(() {
      _isGettingLocation = true;
    });

    try {
      final service = device_location.Location();

      var enabled = await service.serviceEnabled();

      if (!enabled) {
        enabled = await service.requestService();
      }

      if (!enabled) {
        throw Exception('Služba polohy je vypnutá.');
      }

      var permission = await service.hasPermission();

      if (permission == device_location.PermissionStatus.denied) {
        permission = await service.requestPermission();
      }

      if (permission != device_location.PermissionStatus.granted &&
          permission != device_location.PermissionStatus.grantedLimited) {
        throw Exception('Prístup k polohe nebol povolený.');
      }

      final coordinates = await service.getLocation();

      if (coordinates.latitude == null || coordinates.longitude == null) {
        throw Exception('Zariadenie nevrátilo GPS súradnice.');
      }

      await _saveLocation(coordinates.latitude!, coordinates.longitude!);
    } catch (error) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Polohu sa nepodarilo získať: $error')),
        );
      }
    } finally {
      if (mounted) {
        setState(() {
          _isGettingLocation = false;
        });
      }
    }
  }

  Future<void> _selectOnMap() async {
    if (_isGettingLocation) return;

    final selected = await Navigator.of(context).push<LatLng>(
      MaterialPageRoute(
        builder: (context) =>
            MapScreen(location: _pickedLocation, isSelecting: true),
      ),
    );

    if (!mounted || selected == null) return;

    setState(() {
      _isGettingLocation = true;
    });

    try {
      await _saveLocation(selected.latitude, selected.longitude);
    } catch (error) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Vybranú polohu sa nepodarilo spracovať: $error'),
          ),
        );
      }
    } finally {
      if (mounted) {
        setState(() {
          _isGettingLocation = false;
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final selected = _pickedLocation;

    return Column(
      children: [
        Container(
          height: 180,
          width: double.infinity,
          alignment: Alignment.center,
          decoration: BoxDecoration(
            border: Border.all(color: Theme.of(context).colorScheme.primary),
          ),
          child: selected == null
              ? const Text('No location chosen.')
              : ClipRect(
                  child: IgnorePointer(
                    child: FlutterMap(
                      options: MapOptions(
                        initialCenter: LatLng(
                          selected.latitude,
                          selected.longitude,
                        ),
                        initialZoom: 14,
                      ),
                      children: [
                        TileLayer(
                          urlTemplate:
                              'https://tile.openstreetmap.org/{z}/{x}/{y}.png',
                          userAgentPackageName: 'sk.ukf.favorite_places',
                        ),

                        MarkerLayer(
                          markers: [
                            Marker(
                              point: LatLng(
                                selected.latitude,
                                selected.longitude,
                              ),
                              width: 44,
                              height: 44,
                              child: const Icon(
                                Icons.location_pin,
                                size: 40,
                                color: Colors.redAccent,
                              ),
                            ),
                          ],
                        ),

                        const RichAttributionWidget(
                          attributions: [
                            TextSourceAttribution('OpenStreetMap contributors'),
                          ],
                        ),
                      ],
                    ),
                  ),
                ),
        ),

        if (selected != null)
          Padding(
            padding: const EdgeInsets.all(8),
            child: Text(selected.address, textAlign: TextAlign.center),
          ),

        Wrap(
          alignment: WrapAlignment.center,
          spacing: 8,
          children: [
            TextButton.icon(
              onPressed: _isGettingLocation ? null : _getCurrentLocation,
              icon: const Icon(Icons.my_location),
              label: const Text('Get Current Location'),
            ),

            TextButton.icon(
              onPressed: _isGettingLocation ? null : _selectOnMap,
              icon: const Icon(Icons.map),
              label: const Text('Select on Map'),
            ),
          ],
        ),

        if (_isGettingLocation) const LinearProgressIndicator(),
      ],
    );
  }
}
