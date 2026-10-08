import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../core/api/api_client.dart';

Map<String, dynamic>? _supportCache;

/// Support info from the server (cached). Null when it cannot be loaded.
Future<Map<String, dynamic>?> loadSupportInfo(BuildContext context, {bool refresh = false}) async {
  if (_supportCache != null && !refresh) return _supportCache;
  try {
    final r = await context.read<ApiClient>().get('/support/info');
    if (r.data is Map) _supportCache = Map<String, dynamic>.from(r.data as Map);
  } catch (e) {
    debugPrint('Support info: $e');
  }
  return _supportCache;
}

/// Opens the Support screen (logo, contacts, AI helper, common questions).
/// Used by the "Support" item in the side menu.
Future<void> showSupportSheet(BuildContext context) async {
  await Navigator.of(context).pushNamed('/support');
}

/// Floating support button. Hidden until the owner turns Support on in the admin panel.
class SupportFab extends StatefulWidget {
  const SupportFab({super.key});
  @override
  State<SupportFab> createState() => _SupportFabState();
}

class _SupportFabState extends State<SupportFab> {
  Map<String, dynamic>? _info = _supportCache;

  @override
  void initState() {
    super.initState();
    if (_info == null) {
      loadSupportInfo(context).then((v) {
        if (mounted) setState(() => _info = v);
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    if (_info == null || _info!['enabled'] != true) return const SizedBox.shrink();
    final ar = Localizations.localeOf(context).languageCode == 'ar';
    return FloatingActionButton.small(
      heroTag: 'support-fab',
      tooltip: ar ? 'الدعم' : 'Support',
      onPressed: () => showSupportSheet(context),
      child: const Icon(Icons.support_agent),
    );
  }
}
