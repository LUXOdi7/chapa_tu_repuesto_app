import 'dart:async';

import 'package:flutter/material.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../../core/app_scope.dart';
import '../../../core/format.dart';
import '../../../core/network/api_config.dart';
import '../../../shared/widgets/app_widgets.dart';
import '../../orders/presentation/order_tracking_page.dart';

/// Campana de la barra: badge con no leídas (se refresca cada 30 s y al volver
/// de la bandeja) y acceso a [NotificationsPage].
class NotificationBell extends StatefulWidget {
  const NotificationBell({super.key});

  @override
  State<NotificationBell> createState() => _NotificationBellState();
}

class _NotificationBellState extends State<NotificationBell> {
  int _unread = 0;
  Timer? _timer;

  @override
  void initState() {
    super.initState();
    Future.microtask(_load);
    _timer = Timer.periodic(const Duration(seconds: 30), (_) => _load());
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  Future<void> _load() async {
    try {
      final n = await AppScope.of(context).auth.unreadNotifications();
      if (mounted) setState(() => _unread = n);
    } catch (_) {
      /* sin red: se queda el ultimo valor */
    }
  }

  @override
  Widget build(BuildContext context) => IconButton(
    tooltip: 'Notificaciones',
    icon: Badge.count(
      count: _unread,
      isLabelVisible: _unread > 0,
      child: const Icon(Icons.notifications_outlined),
    ),
    onPressed: () async {
      await Navigator.push(
        context,
        MaterialPageRoute<void>(builder: (_) => const NotificationsPage()),
      );
      if (mounted) _load();
    },
  );
}

/// Bandeja con tabs No leídas / Leídas y filtro por tipo.
class NotificationsPage extends StatefulWidget {
  const NotificationsPage({super.key});

  @override
  State<NotificationsPage> createState() => _NotificationsPageState();
}

class _NotificationsPageState extends State<NotificationsPage> {
  int _reload = 0;
  bool _showRead = false;
  String? _kindFilter;

  static const _kinds = <String?, String>{
    null: 'Todos',
    'order': 'Pedidos',
    'message': 'Mensajes',
    'alert': 'Alertas',
    'product': 'Productos',
    'review': 'Reseñas',
  };

  static IconData _icon(String kind) => switch (kind) {
    'order' => Icons.local_shipping_outlined,
    'message' => Icons.chat_bubble_outline,
    'alert' => Icons.notifications_active_outlined,
    'product' => Icons.edit_note,
    'review' => Icons.star_outline,
    _ => Icons.info_outline,
  };

  @override
  Widget build(BuildContext context) {
    final auth = AppScope.of(context).auth;
    return Scaffold(
      appBar: AppBar(
        title: const Text('Notificaciones'),
        actions: [
          if (!_showRead)
            IconButton(
              tooltip: 'Marcar todas como leídas',
              icon: const Icon(Icons.done_all),
              onPressed: () async {
                try {
                  await auth.markAllNotificationsRead();
                  if (mounted) setState(() => _reload++);
                } catch (e) {
                  if (mounted) showError(this.context, e);
                }
              },
            ),
          IconButton(
            tooltip: 'Exportar PDF',
            icon: const Icon(Icons.picture_as_pdf_outlined),
            onPressed: () {
              final token = AppScope.of(context).api.token;
              if (token == null) return;
              final uri = Uri.parse(
                '${ApiConfig.baseUrl}/notifications/export.pdf',
              ).replace(queryParameters: {'token': token});
              launchUrl(uri, mode: LaunchMode.externalApplication);
            },
          ),
          IconButton(
            tooltip: 'Recargar',
            icon: const Icon(Icons.refresh),
            onPressed: () => setState(() => _reload++),
          ),
        ],
      ),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
            child: Row(
              children: [
                ChoiceChip(
                  label: const Text('No leídas'),
                  selected: !_showRead,
                  onSelected: (_) =>
                      setState(() { _showRead = false; _reload++; }),
                ),
                const SizedBox(width: 8),
                ChoiceChip(
                  label: const Text('Leídas'),
                  selected: _showRead,
                  onSelected: (_) =>
                      setState(() { _showRead = true; _reload++; }),
                ),
                const Spacer(),
                DropdownButton<String?>(
                  value: _kindFilter,
                  underline: const SizedBox.shrink(),
                  icon: const Icon(Icons.filter_list),
                  items: [
                    for (final e in _kinds.entries)
                      DropdownMenuItem(value: e.key, child: Text(e.value)),
                  ],
                  onChanged: (v) =>
                      setState(() { _kindFilter = v; _reload++; }),
                ),
              ],
            ),
          ),
          Expanded(
            child: AsyncView<List<Map<String, dynamic>>>(
              refreshKey: '$_showRead|$_kindFilter|$_reload',
              load: () => auth.notifications(
                unreadOnly: !_showRead ? true : null,
                kind: _kindFilter,
              ),
              isEmpty: (n) => n.isEmpty,
              emptyIcon: Icons.notifications_none,
              emptyMessage: _showRead
                  ? 'No hay notificaciones leídas.'
                  : 'Sin notificaciones pendientes.',
              builder: (context, items) {
                final filtered = _showRead
                    ? items.where((n) => n['read_at'] != null).toList()
                    : items;
                if (filtered.isEmpty) {
                  return Center(
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(Icons.notifications_none, size: 64,
                            color: Theme.of(context).colorScheme.outline),
                        const SizedBox(height: 8),
                        Text(_showRead
                            ? 'No hay notificaciones leídas.'
                            : 'Sin notificaciones pendientes.'),
                      ],
                    ),
                  );
                }
                return RefreshIndicator(
                  onRefresh: () async => setState(() => _reload++),
                  child: ListView.separated(
                    itemCount: filtered.length,
                    separatorBuilder: (_, _) => const Divider(height: 1),
                    itemBuilder: (context, i) {
                      final n = filtered[i];
                      final unread = n['read_at'] == null;
                      final orderId = n['order_id'] as int?;
                      return ListTile(
                        tileColor: unread
                            ? Theme.of(context).colorScheme.primary
                                  .withValues(alpha: 0.06)
                            : null,
                        leading: Icon(
                          _icon(n['kind'] as String? ?? ''),
                          color: unread
                              ? Theme.of(context).colorScheme.primary
                              : null,
                        ),
                        title: Text(
                          n['title'] as String? ?? '',
                          style: TextStyle(
                            fontWeight:
                                unread ? FontWeight.bold : FontWeight.normal,
                          ),
                        ),
                        subtitle: Text(
                          '${n['body']}\n${dateTimeLabel(parseServerDate(n['created_at'] as String))}',
                        ),
                        isThreeLine: true,
                        trailing: orderId != null
                            ? const Icon(Icons.chevron_right)
                            : null,
                        onTap: () async {
                          try {
                            if (unread) {
                              await auth.markNotificationRead(n['id'] as int);
                            }
                          } catch (_) {}
                          if (!context.mounted) return;
                          if (orderId != null) {
                            await Navigator.pushNamed(
                              context,
                              OrderTrackingPage.route,
                              arguments: orderId,
                            );
                          }
                          if (context.mounted) setState(() => _reload++);
                        },
                      );
                    },
                  ),
                );
              },
            ),
          ),
        ],
      ),
    );
  }
}
