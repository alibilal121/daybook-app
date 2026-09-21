/// Public entry point for the local chat DB.
/// Real implementation on native; no-op on web.
library;
export 'chat_local_db_stub.dart'
    if (dart.library.io) 'chat_local_db_native.dart';
