import 'package:flutter/material.dart';

import '../../../core/app_scope.dart';
import '../../../core/format.dart';
import '../../../shared/widgets/app_widgets.dart';
import '../domain/order.dart';
import 'order_tracking_page.dart';

/// Historial de pedidos. El backend decide que devuelve: al comprador sus
/// compras, al proveedor los pedidos de SU tienda. La pantalla es la misma.
class OrdersView extends StatefulWidget {
  const OrdersView({super.key, this.asBuyer = false});

  /// Un proveedor en "modo comprador" ve sus compras, no la bandeja de su tienda.
  final bool asBuyer;

  @override
  State<OrdersView> createState() => _OrdersViewState();
}

class _OrdersViewState extends State<OrdersView> {
  String? _filter;
  String _search = '';
  int _reload = 0;

  static const _filters = {
    null: 'Todos',
    'created': 'Por pagar',
    'payment_rejected': 'Rechazados',
    'payment_verified': 'Pagados',
    'preparing': 'En preparación',
    'shipped': 'Despachados',
    'delivered': 'Entregados',
    'closed': 'Cerrados',
    'cancelled': 'Cancelados',
  };

  @override
  Widget build(BuildContext context) {
    final scope = AppScope.of(context);

    return Column(
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(12, 8, 12, 0),
          child: TextField(
            decoration: const InputDecoration(
              hintText: 'Buscar por código o tienda',
              prefixIcon: Icon(Icons.search),
              border: OutlineInputBorder(),
              isDense: true,
              contentPadding:
                  EdgeInsets.symmetric(horizontal: 12, vertical: 10),
            ),
            onChanged: (v) => setState(() => _search = v.toLowerCase()),
          ),
        ),
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
          child: DropdownButtonFormField<String?>(
            initialValue: _filter,
            decoration: const InputDecoration(
              labelText: 'Estado',
              border: OutlineInputBorder(),
              isDense: true,
              contentPadding:
                  EdgeInsets.symmetric(horizontal: 12, vertical: 10),
            ),
            items: [
              for (final e in _filters.entries)
                DropdownMenuItem(value: e.key, child: Text(e.value)),
            ],
            onChanged: (v) => setState(() => _filter = v),
          ),
        ),
        Expanded(
          child: AsyncView<List<Order>>(
            refreshKey: '$_filter|$_reload|${widget.asBuyer}',
            load: () => scope.orders.list(
              statusFilter: _filter,
              asBuyer: widget.asBuyer,
            ),
            isEmpty: (orders) => orders.isEmpty,
            emptyIcon: Icons.receipt_long,
            emptyMessage: _filter == null
                ? 'Todavía no hay pedidos'
                : 'No hay pedidos en ese estado',
            builder: (context, orders) {
              final visible = _search.isEmpty
                  ? orders
                  : orders.where((o) =>
                      o.code.toLowerCase().contains(_search) ||
                      o.store.businessName.toLowerCase().contains(_search),
                    ).toList();
              return RefreshIndicator(
                onRefresh: () async => setState(() => _reload++),
                child: visible.isEmpty
                    ? Center(child: Text('Sin resultados para "$_search"'))
                    : ListView.separated(
                        itemCount: visible.length,
                        separatorBuilder: (_, _) => const Divider(height: 1),
                        itemBuilder: (context, i) {
                          final order = visible[i];
                          final color = orderStatusColor(order.status);
                          return ListTile(
                            leading: CircleAvatar(
                              backgroundColor: color.withValues(alpha: 0.2),
                              child: Icon(
                                orderStatusIcon(order.status),
                                size: 20,
                                color: color,
                              ),
                            ),
                            title: Text(
                              order.code,
                              style: const TextStyle(
                                  fontWeight: FontWeight.bold),
                            ),
                            subtitle: Text(
                              '${order.store.businessName}  ·  ${order.statusLabel}\n'
                              '${shortDate(order.createdAt)}',
                            ),
                            isThreeLine: true,
                            trailing: Text(
                              soles(order.total),
                              style: const TextStyle(
                                  fontWeight: FontWeight.bold),
                            ),
                            onTap: () async {
                              await Navigator.pushNamed(
                                context,
                                OrderTrackingPage.route,
                                arguments: order.id,
                              );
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
    );
  }
}
