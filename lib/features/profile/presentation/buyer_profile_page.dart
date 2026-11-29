import 'package:flutter/material.dart';

import '../../../core/app_scope.dart';
import '../../../core/network/api_config.dart';
import '../../../core/format.dart';

class BuyerProfilePage extends StatefulWidget {
  const BuyerProfilePage({super.key});
  static const route = '/buyer-profile';

  @override
  State<BuyerProfilePage> createState() => _BuyerProfilePageState();
}

class _BuyerProfilePageState extends State<BuyerProfilePage> {
  Map<String, dynamic>? _data;
  bool _loading = true;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_data == null && _loading) _load();
  }

  Future<void> _load() async {
    final id = ModalRoute.of(context)!.settings.arguments as int;
    try {
      final res = await AppScope.of(context).api.get('/auth/users/$id/profile');
      if (mounted) setState(() { _data = res as Map<String, dynamic>; _loading = false; });
    } catch (_) {
      if (mounted) setState(() => _loading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Scaffold(
      appBar: AppBar(title: Text(_data?['name'] as String? ?? 'Perfil')),
      body: _loading
          ? const Center(child: CircularProgressIndicator())
          : _data == null
              ? const Center(child: Text('No se pudo cargar el perfil'))
              : ListView(
                  padding: const EdgeInsets.all(24),
                  children: [
                    Center(
                      child: CircleAvatar(
                        radius: 48,
                        backgroundImage: _data!['avatar_url'] != null
                            ? NetworkImage(ApiConfig.imageUrl(_data!['avatar_url'] as String) ?? '')
                            : null,
                        child: _data!['avatar_url'] == null
                            ? const Icon(Icons.person, size: 48)
                            : null,
                      ),
                    ),
                    const SizedBox(height: 16),
                    Text(
                      _data!['name'] as String? ?? '',
                      textAlign: TextAlign.center,
                      style: theme.textTheme.headlineSmall,
                    ),
                    const SizedBox(height: 8),
                    if (_data!['buyer_type'] != null)
                      Text(
                        _data!['buyer_type'] == 'taller' ? 'Taller' : 'Personal',
                        textAlign: TextAlign.center,
                        style: theme.textTheme.bodyMedium?.copyWith(
                          color: theme.colorScheme.primary,
                        ),
                      ),
                    const SizedBox(height: 16),
                    _InfoTile(
                      icon: Icons.star,
                      label: 'Calificación',
                      value: (_data!['buyer_rating_count'] as int? ?? 0) == 0
                          ? 'Sin calificaciones'
                          : '${(_data!['buyer_rating_avg'] as num).toStringAsFixed(1)} ★ '
                            '(${_data!['buyer_rating_count']})',
                    ),
                    if (_data!['phone'] != null)
                      _InfoTile(
                        icon: Icons.phone,
                        label: 'Teléfono',
                        value: _data!['phone'] as String,
                      ),
                    if (_data!['created_at'] != null)
                      _InfoTile(
                        icon: Icons.calendar_today,
                        label: 'Miembro desde',
                        value: shortDate(parseServerDate(_data!['created_at'] as String)),
                      ),
                  ],
                ),
    );
  }
}

class _InfoTile extends StatelessWidget {
  const _InfoTile({required this.icon, required this.label, required this.value});
  final IconData icon;
  final String label;
  final String value;

  @override
  Widget build(BuildContext context) => ListTile(
        leading: Icon(icon),
        title: Text(label),
        subtitle: Text(value),
      );
}
