import 'dart:io';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:path/path.dart' as path;
import 'package:path_provider/path_provider.dart';
import 'package:sqflite/sqflite.dart';

import '../models/place.dart';
import '../services/place_database.dart';

class UserPlacesNotifier extends Notifier<List<Place>> {
  @override
  List<Place> build() {
    return [];
  }

  Future<void> addPlace(
    String title,
    File image,
    PlaceLocation location,
  ) async {
    final newId = uuid.v4();

    final directory = await getApplicationDocumentsDirectory();

    final imagesDir = Directory(path.join(directory.path, 'place_images'));

    await imagesDir.create(recursive: true);

    final extension = path.extension(image.path).toLowerCase();

    final imagePath = path.join(
      imagesDir.path,
      '$newId${extension.isEmpty ? '.jpg' : extension}',
    );

    final copiedImage = await image.copy(imagePath);

    final place = Place(
      id: newId,
      title: title,
      image: copiedImage,
      location: location,
    );

    try {
      final db = await PlaceDatabase.database;

      await db.insert('user_places', {
        'id': place.id,
        'title': place.title,
        'image': copiedImage.path,
        'lat': location.latitude,
        'lng': location.longitude,
        'address': location.address,
      }, conflictAlgorithm: ConflictAlgorithm.replace);
    } catch (error) {
      if (await copiedImage.exists()) {
        await copiedImage.delete();
      }

      rethrow;
    }

    state = [place, ...state];
  }

  Future<void> loadPlaces() async {
    final db = await PlaceDatabase.database;

    final rows = await db.query('user_places', orderBy: 'rowid DESC');

    final loaded = <Place>[];

    for (final row in rows) {
      final image = File(row['image'] as String);

      if (!await image.exists()) {
        continue;
      }

      loaded.add(
        Place(
          id: row['id'] as String,
          title: row['title'] as String,
          image: image,
          location: PlaceLocation(
            latitude: (row['lat'] as num).toDouble(),
            longitude: (row['lng'] as num).toDouble(),
            address: row['address'] as String,
          ),
        ),
      );
    }

    state = loaded;
  }
}

final userPlacesProvider = NotifierProvider<UserPlacesNotifier, List<Place>>(
  UserPlacesNotifier.new,
);
