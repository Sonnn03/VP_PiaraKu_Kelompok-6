import 'package:flutter/material.dart';

import '../../../core/models/item.dart';
import 'shop_view_model.dart';

class ShopScreen extends StatefulWidget {
  const ShopScreen({super.key, required this.viewModel});

  final ShopViewModel viewModel;

  @override
  State<ShopScreen> createState() => _ShopScreenState();
}

class _ShopScreenState extends State<ShopScreen> {
  ShopViewModel get _vm => widget.viewModel;

  @override
  void initState() {
    super.initState();
    _vm.addListener(_showPendingMessage);
    WidgetsBinding.instance.addPostFrameCallback(
      (_) => _vm.loadCatalogIfNeeded(),
    );
  }

  @override
  void dispose() {
    _vm.removeListener(_showPendingMessage);
    super.dispose();
  }

  void _showPendingMessage() {
    if (!mounted) return;
    final message = _vm.takeMessage();
    if (message == null) return;
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(content: Text(message)));
  }

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: _vm,
      builder: (context, _) {
        final textTheme = Theme.of(context).textTheme;
        return ListView(
          padding: const EdgeInsets.all(16),
          children: [
            if (_vm.isBuying) const LinearProgressIndicator(),
            const SizedBox(height: 8),
            Text('Toko', style: textTheme.titleLarge),
            const SizedBox(height: 8),
            ..._buildCatalogSection(context),
            const SizedBox(height: 24),
            Text(
              'Inventori ${_vm.totalCount}/${_vm.capacity}',
              style: textTheme.titleLarge,
            ),
            const SizedBox(height: 8),
            ..._buildInventorySection(),
          ],
        );
      },
    );
  }

  List<Widget> _buildCatalogSection(BuildContext context) {
    if (_vm.isLoadingCatalog) {
      return const [
        Center(
          child: Padding(
            padding: EdgeInsets.all(24),
            child: CircularProgressIndicator(),
          ),
        ),
      ];
    }
    final error = _vm.catalogError;
    if (error != null) {
      return [
        Text(error),
        const SizedBox(height: 8),
        Align(
          alignment: Alignment.centerLeft,
          child: FilledButton(
            onPressed: _vm.loadCatalog,
            child: const Text('Coba lagi'),
          ),
        ),
      ];
    }
    return _vm.catalog
        .map((item) => _buildCatalogCard(context, item))
        .toList();
  }

  Widget _buildCatalogCard(BuildContext context, Item item) {
    final quantity = _vm.quantityOf(item);
    final textTheme = Theme.of(context).textTheme;
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(12),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(item.name, style: textTheme.titleMedium),
            const SizedBox(height: 4),
            Text('${item.price} koin · ${_vm.effectLabel(item)}'),
            const SizedBox(height: 8),
            Row(
              children: [
                IconButton(
                  icon: const Icon(Icons.remove),
                  onPressed: quantity > _vm.minQuantity
                      ? () => _vm.setQuantity(item, quantity - 1)
                      : null,
                ),
                Text('$quantity', style: textTheme.titleMedium),
                IconButton(
                  icon: const Icon(Icons.add),
                  onPressed: quantity < _vm.maxQuantity
                      ? () => _vm.setQuantity(item, quantity + 1)
                      : null,
                ),
                const Spacer(),
                FilledButton(
                  onPressed: _vm.isBuying ? null : () => _vm.buy(item),
                  child: const Text('Beli'),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  List<Widget> _buildInventorySection() {
    final lines = _vm.inventoryLines;
    if (lines.isEmpty) {
      return const [Text('Tas kosong')];
    }
    return lines
        .map(
          (line) => Card(
            child: ListTile(
              title: Text('${line.item.name} ×${line.quantity}'),
              trailing: OutlinedButton(
                onPressed: () => _vm.sell(line.item.id),
                child: Text('Jual +${_vm.sellPrice(line.item)}'),
              ),
            ),
          ),
        )
        .toList();
  }
}