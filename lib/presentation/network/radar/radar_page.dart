import 'package:flutter/material.dart';
import 'package:geolocator/geolocator.dart';
import 'package:go_router/go_router.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:nyika_social/features/auth/presentation/providers/auth_controller.dart';

class RadarPage extends ConsumerStatefulWidget {
  const RadarPage({super.key});
  @override
  ConsumerState<RadarPage> createState() => _RadarPageState();
}

class _RadarPageState extends ConsumerState<RadarPage> {
  final _db = Supabase.instance.client;
  List<Map<String, dynamic>> _people = [];
  bool _busy = false, _visible = false;
  String? _error;

  Future<void> _scan() async {
    final ok = _visible ||
        await showDialog<bool>(
              context: context,
              builder: (c) => AlertDialog(
                title: const Text('Activer le Radar ?'),
                content: const Text(
                    'Les autres utilisateurs du Radar verront votre nom, votre photo et une distance approximative pendant 30 minutes. Réservé aux 18 ans et plus.'),
                actions: [
                  TextButton(
                      onPressed: () => Navigator.pop(c, false),
                      child: const Text('Annuler')),
                  FilledButton(
                      onPressed: () => Navigator.pop(c, true),
                      child: const Text('J’ai 18 ans, activer')),
                ],
              ),
            ) ==
            true;
    if (!ok || !mounted) return;
    setState(() {
      _busy = true;
      _error = null;
    });
    try {
      if (!await Geolocator.isLocationServiceEnabled()) {
        throw 'Activez la localisation de votre téléphone.';
      }
      var permission = await Geolocator.checkPermission();
      if (permission == LocationPermission.denied) {
        permission = await Geolocator.requestPermission();
      }
      if (permission == LocationPermission.denied ||
          permission == LocationPermission.deniedForever) {
        throw 'Autorisation de localisation refusée.';
      }
      final pos = await Geolocator.getCurrentPosition(
          locationSettings: const LocationSettings(accuracy: LocationAccuracy.low));
      final user = ref.read(authControllerProvider).value;
      await _db.rpc('radar_update', params: {
        'p_lat': pos.latitude,
        'p_lng': pos.longitude,
        'p_name': user?.displayName ?? 'Membre Nyika',
        'p_avatar': user?.photoUrl,
      });
      final rows = await _db.rpc('radar_nearby');
      _visible = true;
      _people = List<Map<String, dynamic>>.from(rows as List);
    } catch (e) {
      debugPrint('[Radar] $e');
      _error = e is String ? e : 'Radar indisponible. Réessayez.';
    }
    if (mounted) setState(() => _busy = false);
  }

  Future<void> _stop() async {
    try {
      await _db.rpc('radar_stop');
      if (mounted) {
        setState(() {
          _visible = false;
          _people = [];
        });
      }
    } catch (e) {
      debugPrint('[Radar] $e');
      if (mounted) setState(() => _error = 'Impossible de vous masquer. Réessayez.');
    }
  }

  @override
  Widget build(BuildContext context) => Scaffold(
        appBar: AppBar(title: const Text('Radar'), actions: [
          if (_visible)
            TextButton(onPressed: _stop, child: const Text('Me masquer')),
        ]),
        body: ListView(padding: const EdgeInsets.all(16), children: [
          Icon(Icons.radar_rounded,
              size: 120,
              color: _visible ? const Color(0xFF10B873) : Colors.grey),
          FilledButton(
            onPressed: _busy ? null : _scan,
            style: FilledButton.styleFrom(backgroundColor: const Color(0xFF0B1410)),
            child: Text(_busy ? 'Recherche…' : 'Chercher autour de moi'),
          ),
          if (_error != null) Text(_error!, textAlign: TextAlign.center),
          if (_visible && _people.isEmpty)
            const Padding(
                padding: EdgeInsets.all(24),
                child: Text('Personne à proximité pour le moment.',
                    textAlign: TextAlign.center)),
          for (final p in _people)
            ListTile(
              leading: CircleAvatar(
                  backgroundImage: p['avatar'] != null
                      ? NetworkImage(p['avatar'] as String)
                      : null),
              title: Text('${p['name']}'),
              subtitle: Text('${p['band']}'),
              onTap: () => context.push('/network/profile/${p['user_id']}'),
            ),
        ]),
      );
}
