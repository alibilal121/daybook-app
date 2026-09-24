/// Public entry point for the offline (school + adventure) local DB.
/// Real sqflite implementation on native; no-op on web.
library;
export 'offline_local_db_stub.dart'
    if (dart.library.io) 'offline_local_db_native.dart';
