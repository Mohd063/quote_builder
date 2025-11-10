// Full responsive Product Quote Builder (no external responsive package)
// Replace your lib/main.dart with this file

import 'dart:convert';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:quote_builder/priew.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  runApp(const QuoteBuilderApp());
}

class QuoteBuilderApp extends StatelessWidget {
  const QuoteBuilderApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Product Quote Builder',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(
        useMaterial3: true,
        colorScheme: ColorScheme.fromSeed(seedColor: Colors.indigo),
      ),
      home: const QuoteFormPage(),
    );
  }
}

enum TaxMode { exclusive, inclusive }
enum QuoteStatus { draft, sent, accepted }

class LineItem {
  String name;
  double qty;
  double rate;
  double discount;
  double taxPercent;

  LineItem({
    this.name = '',
    this.qty = 1,
    this.rate = 0,
    this.discount = 0,
    this.taxPercent = 0,
  });

  Map<String, dynamic> toJson() => {
        'name': name,
        'qty': qty,
        'rate': rate,
        'discount': discount,
        'taxPercent': taxPercent,
      };

  static LineItem fromJson(Map<String, dynamic> j) => LineItem(
        name: j['name'] ?? '',
        qty: (j['qty'] ?? 1).toDouble(),
        rate: (j['rate'] ?? 0).toDouble(),
        discount: (j['discount'] ?? 0).toDouble(),
        taxPercent: (j['taxPercent'] ?? 0).toDouble(),
      );
}

class QuoteData {
  String clientName;
  String clientAddress;
  String reference;
  TaxMode taxMode;
  String currencyCode;
  QuoteStatus status;
  List<LineItem> items;

  QuoteData({
    this.clientName = '',
    this.clientAddress = '',
    this.reference = '',
    this.taxMode = TaxMode.exclusive,
    this.currencyCode = 'INR',
    this.status = QuoteStatus.draft,
    List<LineItem>? items,
  }) : items = items ?? [LineItem()];

  Map<String, dynamic> toJson() => {
        'clientName': clientName,
        'clientAddress': clientAddress,
        'reference': reference,
        'taxMode': taxMode.index,
        'currencyCode': currencyCode,
        'status': status.index,
        'items': items.map((e) => e.toJson()).toList(),
      };

  static QuoteData fromJson(Map<String, dynamic> j) => QuoteData(
        clientName: j['clientName'] ?? '',
        clientAddress: j['clientAddress'] ?? '',
        reference: j['reference'] ?? '',
        taxMode: TaxMode.values[(j['taxMode'] ?? 0)],
        currencyCode: j['currencyCode'] ?? 'INR',
        status: QuoteStatus.values[(j['status'] ?? 0)],
        items: (j['items'] as List<dynamic>?)
                ?.map((e) => LineItem.fromJson(Map<String, dynamic>.from(e)))
                .toList() ??
            [LineItem()],
      );
}

class QuoteFormPage extends StatefulWidget {
  const QuoteFormPage({super.key});

  @override
  State<QuoteFormPage> createState() => _QuoteFormPageState();
}

class _QuoteFormPageState extends State<QuoteFormPage> {
  final _formKey = GlobalKey<FormState>();
  QuoteData _quote = QuoteData();
  late NumberFormat _currencyFormat;

  @override
  void initState() {
    super.initState();
    _currencyFormat = NumberFormat.simpleCurrency(name: _quote.currencyCode);
    _loadSaved();
  }

  Future<void> _loadSaved() async {
    final sp = await SharedPreferences.getInstance();
    final raw = sp.getString('saved_quote');
    if (raw != null) {
      try {
        final json = jsonDecode(raw);
        setState(() {
          _quote = QuoteData.fromJson(Map<String, dynamic>.from(json));
          _currencyFormat = NumberFormat.simpleCurrency(name: _quote.currencyCode);
        });
      } catch (e) {
        if (kDebugMode) print('failed to load saved quote: $e');
      }
    }
  }

  Future<void> _saveLocal() async {
    final sp = await SharedPreferences.getInstance();
    await sp.setString('saved_quote', jsonEncode(_quote.toJson()));
    if (mounted) {
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(
        content: Text('Quote saved locally'),
        duration: Duration(seconds: 1),
      ));
    }
  }

  void _addItem() {
    setState(() {
      _quote.items.add(LineItem());
    });
  }

  void _removeItem(int idx) {
    if (_quote.items.length <= 1) {
      setState(() {
        _quote.items[0] = LineItem();
      });
      return;
    }
    setState(() {
      _quote.items.removeAt(idx);
    });
  }

  double _itemTotal(LineItem it) {
    final double base = (it.rate - it.discount) * it.qty;
    if (_quote.taxMode == TaxMode.exclusive) {
      final tax = base * (it.taxPercent / 100);
      return base + tax;
    } else {
      return base;
    }
  }

  double _subtotal() {
    return _quote.items.fold(0.0, (p, e) => p + ((e.rate - e.discount) * e.qty));
  }

  double _grandTotal() {
    return _quote.items.fold(0.0, (p, e) => p + _itemTotal(e));
  }

  String _fmt(double v) => _currencyFormat.format(v);

  void _sendQuoteSimulation() {
    setState(() {
      _quote.status = QuoteStatus.sent;
    });
    ScaffoldMessenger.of(context).showSnackBar(const SnackBar(
      content: Text('Quote marked as Sent (simulation)'),
      duration: Duration(seconds: 1),
    ));
  }

  void _acceptQuoteSimulation() {
    setState(() {
      _quote.status = QuoteStatus.accepted;
    });
    ScaffoldMessenger.of(context).showSnackBar(const SnackBar(
      content: Text('Quote marked as Accepted (simulation)'),
      duration: Duration(seconds: 1),
    ));
  }

  void _updateCurrency(String code) {
    setState(() {
      _quote.currencyCode = code;
      _currencyFormat = NumberFormat.simpleCurrency(name: code);
    });
  }

  Widget _nameField(LineItem it, int idx) {
    return TextFormField(
      initialValue: it.name,
      decoration: InputDecoration(labelText: 'Product/Service #${idx + 1}'),
      onChanged: (v) => setState(() => it.name = v),
    );
  }

  Widget _qtyField(LineItem it) {
    return TextFormField(
      initialValue: it.qty.toString(),
      decoration: const InputDecoration(labelText: 'Qty'),
      keyboardType: const TextInputType.numberWithOptions(decimal: true),
      onChanged: (v) => setState(() => it.qty = double.tryParse(v) ?? 0),
    );
  }

  Widget _rateField(LineItem it) {
    return TextFormField(
      initialValue: it.rate.toString(),
      decoration: const InputDecoration(labelText: 'Rate'),
      keyboardType: const TextInputType.numberWithOptions(decimal: true),
      onChanged: (v) => setState(() => it.rate = double.tryParse(v) ?? 0),
    );
  }

  Widget _discountField(LineItem it) {
    return TextFormField(
      initialValue: it.discount.toString(),
      decoration: const InputDecoration(labelText: 'Discount'),
      keyboardType: const TextInputType.numberWithOptions(decimal: true),
      onChanged: (v) => setState(() => it.discount = double.tryParse(v) ?? 0),
    );
  }

  Widget _taxField(LineItem it) {
    return TextFormField(
      initialValue: it.taxPercent.toString(),
      decoration: const InputDecoration(labelText: 'Tax %'),
      keyboardType: const TextInputType.numberWithOptions(decimal: true),
      onChanged: (v) => setState(() => it.taxPercent = double.tryParse(v) ?? 0),
    );
  }

  // Determine breakpoint using MediaQuery
  bool _isMobile(BuildContext context) => MediaQuery.of(context).size.width < 600;
  bool _isTablet(BuildContext context) {
    final w = MediaQuery.of(context).size.width;
    return w >= 600 && w < 1024;
  }
  bool _isDesktop(BuildContext context) => MediaQuery.of(context).size.width >= 1024;

  @override
  Widget build(BuildContext context) {
    final mq = MediaQuery.of(context);
    final width = mq.size.width;

    final isMobile = _isMobile(context);
    final isTablet = _isTablet(context);
    final isDesktop = _isDesktop(context);

    final maxContentWidth = isDesktop ? 1100.0 : double.infinity;

    return Scaffold(
      appBar: AppBar(
        title: const Text('Product Quote Builder'),
        actions: [
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 12.0),
            child: Center(child: Text(describeEnum(_quote.status).toUpperCase())),
          ),
          IconButton(
            tooltip: 'Preview',
            icon: const Icon(Icons.preview),
            onPressed: () => Navigator.of(context).push(MaterialPageRoute(
              builder: (_) => QuotePreviewPage(quote: _quote, currencyFormat: _currencyFormat),
            )),
          ),
        ],
      ),
      body: Center(
        child: ConstrainedBox(
          constraints: BoxConstraints(maxWidth: maxContentWidth),
          child: Form(
            key: _formKey,
            child: LayoutBuilder(builder: (context, constraints) {
              return SingleChildScrollView(
                padding: const EdgeInsets.all(16.0),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    _buildClientSection(isMobile),
                    const SizedBox(height: 12),
                    _buildControlsRow(isMobile),
                    const SizedBox(height: 12),
                    _buildItemsCard(isMobile, isTablet, isDesktop),
                    const SizedBox(height: 12),
                    _buildTotalsCard(),
                    const SizedBox(height: 12),
                    _buildActionsRow(),
                    const SizedBox(height: 16),
                    Text('Screen width: ${width.toStringAsFixed(0)}  •  Mode: ${isMobile ? "Mobile" : isTablet ? "Tablet" : "Desktop"}',
                        style: const TextStyle(fontSize: 12, color: Colors.grey)),
                  ],
                ),
              );
            }),
          ),
        ),
      ),
    );
  }

  Widget _buildClientSection(bool isMobile) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(12.0),
        child: isMobile
            ? Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: _clientFields(),
              )
            : Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Expanded(
                    flex: 2,
                    child: Column(children: _clientFields(leftOnly: true)),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    flex: 1,
                    child: Column(
                      children: [
                        DropdownButtonFormField<TaxMode>(
                          value: _quote.taxMode,
                          decoration: const InputDecoration(labelText: 'Tax mode'),
                          items: const [
                            DropdownMenuItem(value: TaxMode.exclusive, child: Text('Tax Exclusive')),
                            DropdownMenuItem(value: TaxMode.inclusive, child: Text('Tax Inclusive')),
                          ],
                          onChanged: (v) => setState(() {
                            if (v != null) _quote.taxMode = v;
                          }),
                        ),
                        const SizedBox(height: 12),
                        DropdownButtonFormField<String>(
                          value: _quote.currencyCode,
                          decoration: const InputDecoration(labelText: 'Currency'),
                          items: const [
                            DropdownMenuItem(value: 'INR', child: Text('INR')),
                            DropdownMenuItem(value: 'USD', child: Text('USD')),
                            DropdownMenuItem(value: 'EUR', child: Text('EUR')),
                          ],
                          onChanged: (c) {
                            if (c != null) _updateCurrency(c);
                          },
                        ),
                      ],
                    ),
                  )
                ],
              ),
      ),
    );
  }

  List<Widget> _clientFields({bool leftOnly = false}) {
    final widgets = <Widget>[
      const Align(alignment: Alignment.centerLeft, child: Text('Client Information', style: TextStyle(fontSize: 16, fontWeight: FontWeight.w600))),
      const SizedBox(height: 8),
      TextFormField(
        initialValue: _quote.clientName,
        decoration: const InputDecoration(labelText: 'Client name'),
        onChanged: (v) => setState(() => _quote.clientName = v),
      ),
      TextFormField(
        initialValue: _quote.clientAddress,
        decoration: const InputDecoration(labelText: 'Client address'),
        onChanged: (v) => setState(() => _quote.clientAddress = v),
        maxLines: 2,
      ),
      TextFormField(
        initialValue: _quote.reference,
        decoration: const InputDecoration(labelText: 'Reference / PO #'),
        onChanged: (v) => setState(() => _quote.reference = v),
      ),
    ];
    if (leftOnly) {
      return widgets;
    }
    widgets.addAll([
      const SizedBox(height: 8),
      DropdownButtonFormField<TaxMode>(
        value: _quote.taxMode,
        decoration: const InputDecoration(labelText: 'Tax mode'),
        items: const [
          DropdownMenuItem(value: TaxMode.exclusive, child: Text('Tax Exclusive')),
          DropdownMenuItem(value: TaxMode.inclusive, child: Text('Tax Inclusive')),
        ],
        onChanged: (v) => setState(() {
          if (v != null) _quote.taxMode = v;
        }),
      ),
      const SizedBox(height: 8),
      DropdownButtonFormField<String>(
        value: _quote.currencyCode,
        decoration: const InputDecoration(labelText: 'Currency'),
        items: const [
          DropdownMenuItem(value: 'INR', child: Text('INR')),
          DropdownMenuItem(value: 'USD', child: Text('USD')),
          DropdownMenuItem(value: 'EUR', child: Text('EUR')),
        ],
        onChanged: (c) {
          if (c != null) _updateCurrency(c);
        },
      ),
    ]);

    return widgets;
  }

  Widget _buildControlsRow(bool isMobile) {
    return Row(
      children: [
        Expanded(
          child: Card(
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 12.0, vertical: 8),
              child: Row(
                children: [
                  const Icon(Icons.info_outline),
                  const SizedBox(width: 8),
                  Expanded(child: Text('Tax mode: ${describeEnum(_quote.taxMode)} — ${_quote.taxMode == TaxMode.exclusive ? "Tax added per item" : "Tax included in rates"}')),
                  const SizedBox(width: 8),
                  Text('Items: ${_quote.items.length}'),
                ],
              ),
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildItemsCard(bool isMobile, bool isTablet, bool isDesktop) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(8.0),
        child: Column(
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                const Text('Line Items', style: TextStyle(fontSize: 16, fontWeight: FontWeight.w600)),
                ElevatedButton.icon(
                  onPressed: _addItem,
                  icon: const Icon(Icons.add),
                  label: const Text('Add item'),
                )
              ],
            ),
            const SizedBox(height: 8),
            if (isDesktop)
              Padding(
                padding: const EdgeInsets.symmetric(vertical: 6.0),
                child: Row(
                  children: const [
                    Expanded(flex: 4, child: Text('Description', style: TextStyle(fontWeight: FontWeight.w600))),
                    SizedBox(width: 8),
                    SizedBox(width: 80, child: Text('Qty', style: TextStyle(fontWeight: FontWeight.w600))),
                    SizedBox(width: 100, child: Text('Rate', style: TextStyle(fontWeight: FontWeight.w600))),
                    SizedBox(width: 100, child: Text('Discount', style: TextStyle(fontWeight: FontWeight.w600))),
                    SizedBox(width: 80, child: Text('Tax %', style: TextStyle(fontWeight: FontWeight.w600))),
                    SizedBox(width: 120, child: Text('Total', style: TextStyle(fontWeight: FontWeight.w600))),
                    SizedBox(width: 48),
                  ],
                ),
              ),
            const SizedBox(height: 6),
            ListView.separated(
              shrinkWrap: true,
              physics: const NeverScrollableScrollPhysics(),
              itemCount: _quote.items.length,
              separatorBuilder: (_, __) => const Divider(),
              itemBuilder: (context, idx) {
                final it = _quote.items[idx];
                if (isDesktop) {
                  return Padding(
                    padding: const EdgeInsets.symmetric(vertical: 6.0),
                    child: Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Expanded(flex: 4, child: _nameField(it, idx)),
                        const SizedBox(width: 8),
                        SizedBox(width: 80, child: _qtyField(it)),
                        const SizedBox(width: 8),
                        SizedBox(width: 100, child: _rateField(it)),
                        const SizedBox(width: 8),
                        SizedBox(width: 100, child: _discountField(it)),
                        const SizedBox(width: 8),
                        SizedBox(width: 80, child: _taxField(it)),
                        const SizedBox(width: 8),
                        SizedBox(
                          width: 120,
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.end,
                            children: [
                              Text(_fmt(_itemTotal(it)), style: const TextStyle(fontWeight: FontWeight.w600)),
                              const Text('Total', style: TextStyle(fontSize: 12)),
                            ],
                          ),
                        ),
                        IconButton(
                          tooltip: 'Remove item',
                          icon: const Icon(Icons.delete_outline),
                          onPressed: () => _removeItem(idx),
                        ),
                      ],
                    ),
                  );
                } else if (isTablet) {
                  return Padding(
                    padding: const EdgeInsets.symmetric(vertical: 6.0),
                    child: Row(
                      children: [
                        Expanded(
                          flex: 2,
                          child: Column(
                            children: [
                              _nameField(it, idx),
                              const SizedBox(height: 8),
                              Row(
                                children: [
                                  Expanded(child: _qtyField(it)),
                                  const SizedBox(width: 8),
                                  Expanded(child: _rateField(it)),
                                ],
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          flex: 1,
                          child: Column(
                            children: [
                              _discountField(it),
                              const SizedBox(height: 8),
                              _taxField(it),
                              const SizedBox(height: 8),
                              Align(
                                alignment: Alignment.centerRight,
                                child: Text(_fmt(_itemTotal(it)), style: const TextStyle(fontWeight: FontWeight.w600)),
                              ),
                              Align(
                                alignment: Alignment.centerRight,
                                child: IconButton(
                                  tooltip: 'Remove item',
                                  icon: const Icon(Icons.delete_outline),
                                  onPressed: () => _removeItem(idx),
                                ),
                              )
                            ],
                          ),
                        )
                      ],
                    ),
                  );
                } else {
                  return Padding(
                    padding: const EdgeInsets.symmetric(vertical: 6.0),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        _nameField(it, idx),
                        const SizedBox(height: 8),
                        Row(
                          children: [
                            Expanded(child: _qtyField(it)),
                            const SizedBox(width: 8),
                            Expanded(child: _rateField(it)),
                          ],
                        ),
                        const SizedBox(height: 8),
                        Row(
                          children: [
                            Expanded(child: _discountField(it)),
                            const SizedBox(width: 8),
                            Expanded(child: _taxField(it)),
                          ],
                        ),
                        const SizedBox(height: 8),
                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            Text('Total: ${_fmt(_itemTotal(it))}', style: const TextStyle(fontWeight: FontWeight.w600)),
                            IconButton(
                              tooltip: 'Remove item',
                              icon: const Icon(Icons.delete_outline),
                              onPressed: () => _removeItem(idx),
                            ),
                          ],
                        )
                      ],
                    ),
                  );
                }
              },
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildTotalsCard() {
    final subtotal = _subtotal();
    final grand = _grandTotal();
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(12.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            const Text('Summary', style: TextStyle(fontSize: 16, fontWeight: FontWeight.w600),),
            const SizedBox(height: 8),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                const Text('Subtotal'),
                Text(_fmt(subtotal)),
              ],
            ),
            const SizedBox(height: 6),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text('Tax mode: ${describeEnum(_quote.taxMode)}'),
                Text(_quote.taxMode == TaxMode.exclusive ? 'Tax added per item' : 'Tax included in rates'),
              ],
            ),
            const Divider(),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                const Text('Grand Total', style: TextStyle(fontSize: 16, fontWeight: FontWeight.w700)),
                Text(_fmt(grand), style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w700)),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildActionsRow() {
  return Wrap(
    spacing: 10,
    runSpacing: 10,
    children: [
      ElevatedButton.icon(
        onPressed: _saveLocal,
        icon: const Icon(Icons.save),
        label: const Text('Save locally'),
      ),
      ElevatedButton.icon(
        onPressed: _sendQuoteSimulation,
        icon: const Icon(Icons.send),
        label: const Text('Send (simulate)'),
      ),
      ElevatedButton.icon(
        onPressed: _acceptQuoteSimulation,
        icon: const Icon(Icons.check_circle_outline),
        label: const Text('Mark Accepted'),
      ),
      OutlinedButton.icon(
        onPressed: () {
          Navigator.of(context).push(MaterialPageRoute(
            builder: (_) => QuotePreviewPage(
              quote: _quote,
              currencyFormat: _currencyFormat,
            ),
          ));
        },
        icon: const Icon(Icons.preview_outlined),
        label: const Text('Preview'),
      ),
    ],
  );
}

}
