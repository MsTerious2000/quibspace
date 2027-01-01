import 'package:quibspace/core/constants/storage_keys.dart';
import 'package:shared_preferences/shared_preferences.dart';

const cloudAppStateUpdatedAtKey = StorageKeys.cloudAppStateUpdatedAt;

Future<void> markAppStateChanged(SharedPreferences preferences) async {
  final stored = await preferences.setInt(
    cloudAppStateUpdatedAtKey,
    DateTime.now().toUtc().millisecondsSinceEpoch,
  );
  if (!stored) {
    throw StateError('Unable to record the local data change time.');
  }
}
