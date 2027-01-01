/// Centralized keys for `SharedPreferences` and `FlutterSecureStorage`.
///
/// Keeping these keys in one place prevents silent drift between local
/// feature code and [CloudSyncService].
abstract final class StorageKeys {
  // App preferences & navigation state (SharedPreferences)
  static const recentItems = 'recent_items';
  static const themeMode = 'theme_mode';

  // Cloud sync metadata (SharedPreferences)
  static const cloudLastSuccessfulSync = 'cloud_sync.last_success_at';
  static const cloudAppStateUpdatedAt = 'cloud_sync.app_state_updated_at';

  // SQripture reader state (SharedPreferences)
  static const sqriptureVersion = 'sqripture.version';
  static const sqriptureBook = 'sqripture.book';
  static const sqriptureChapter = 'sqripture.chapter';
  static const sqriptureFontSize = 'sqripture.fontSize';
  static const sqriptureSerif = 'sqripture.serif';
  static const sqriptureBookmarks = 'sqripture.bookmarks';

  // Auth session (FlutterSecureStorage)
  static const accountSession = 'quibspace.account_session';
}
