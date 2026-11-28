import 'package:flutter/material.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:latlong2/latlong.dart';

import '../models/place.dart';

class MapScreen extends StatefulWidget {
  const MapScreen({super.key, this.location, this.isSelecting = false});

  final PlaceLocation? location;
  final bool isSelecting;

  @override
  State<MapScreen> createState() => _MapScreenState();
}

class _MapScreenState extends State<MapScreen> {
  LatLng? _pickedLocation;

  @override
  Widget build(BuildContext context) {
    final initialCenter = widget.location == null
        ? const LatLng(48.3064, 18.0764)
        : LatLng(widget.location!.latitude, widget.location!.longitude);

    final markerPosition =
        _pickedLocation ?? (widget.location == null ? null : initialCenter);

    return Scaffold(
      appBar: AppBar(
        title: Text(widget.isSelecting ? 'Select a Location' : 'Your Location'),
        actions: [
          if (widget.isSelecting)
            IconButton(
              tooltip: 'Confirm location',
              onPressed: _pickedLocation == null
                  ? null
                  : () {
                      Navigator.of(context).pop<LatLng>(_pickedLocation);
                    },
              icon: const Icon(Icons.check),
            ),
        ],
      ),
      body: FlutterMap(
        options: MapOptions(
          initialCenter: initialCenter,
          initialZoom: 14,
          onTap: widget.isSelecting
              ? (tapPosition, position) {
                  setState(() {
                    _pickedLocation = position;
                  });
                }
              : null,
        ),
        children: [
          TileLayer(
            urlTemplate: 'https://tile.openstreetmap.org/{z}/{x}/{y}.png',
            userAgentPackageName: 'sk.ukf.favorite_places',
          ),

          if (markerPosition != null)
            MarkerLayer(
              markers: [
                Marker(
                  point: markerPosition,
                  width: 48,
                  height: 48,
                  child: const Icon(
                    Icons.location_pin,
                    color: Colors.redAccent,
                    size: 44,
                  ),
                ),
              ],
            ),

          const RichAttributionWidget(
            attributions: [TextSourceAttribution('OpenStreetMap contributors')],
          ),
        ],
      ),
    );
  }
}
