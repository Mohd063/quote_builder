
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:quote_builder/main.dart';
import 'package:intl/intl.dart';

class QuotePreviewPage extends StatelessWidget {
  final QuoteData quote;
  final NumberFormat currencyFormat;

  const QuotePreviewPage({super.key, required this.quote, required this.currencyFormat});

  double _itemTotal(LineItem it, TaxMode mode) {
    final base = (it.rate - it.discount) * it.qty;
    if (mode == TaxMode.exclusive) {
      return base + base * (it.taxPercent / 100);
    }
    return base;
  }

  @override
  Widget build(BuildContext context) {
    final subtotal = quote.items.fold(0.0, (p, e) => p + ((e.rate - e.discount) * e.qty));
   // final subtotal = quote.items.fold(0.0, (p, e) => p + ((e.rate - e.discount* e.qty)-e.discount));
    final grand = quote.items.fold(0.0, (p, e) => p + _itemTotal(e, quote.taxMode));

    return Scaffold(
      appBar: AppBar(
        title: const Text('Quote Preview'),
        actions: [
          IconButton(
            icon: const Icon(Icons.print),
            onPressed: () {
              ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Use device print/export to save as PDF')));
            },
          )
        ],
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(12.0),
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 900),
            child: Card(
              elevation: 4,
              child: Padding(
                padding: const EdgeInsets.all(24.0),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            const Text('Your Company', style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold)),
                            const SizedBox(height: 6),
                            Text('Address line 1', style: TextStyle(color: Colors.grey.shade700)),
                            Text('Address line 2', style: TextStyle(color: Colors.grey.shade700)),
                          ],
                        ),
                        Column(
                          crossAxisAlignment: CrossAxisAlignment.end,
                          children: [
                            Text('QUOTE', style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold, color: Theme.of(context).colorScheme.primary)),
                            const SizedBox(height: 6),
                            Text('Status: ${describeEnum(quote.status)}'),
                          ],
                        )
                      ],
                    ),
                    const Divider(height: 24),
                    Text('Bill To:', style: const TextStyle(fontWeight: FontWeight.w600)),
                    const SizedBox(height: 6),
                    Text(quote.clientName),
                    Text(quote.clientAddress),
                    const SizedBox(height: 12),
                    Text('Reference: ${quote.reference}'),
                    const SizedBox(height: 12),
                    Table(
                      columnWidths: const {
                        0: FlexColumnWidth(10),
                        1: FlexColumnWidth(7),
                        2: FlexColumnWidth(7),
                        3: FlexColumnWidth(10),
                        4: FlexColumnWidth(10),
                      },
                      border: TableBorder.all(color: Colors.grey.shade300),
                      children: [
                        TableRow(
                          decoration: BoxDecoration(color: Colors.grey.shade100),
                          children: const [
                            Padding(padding: EdgeInsets.all(8.0), child: Text('Description', style: TextStyle(fontWeight: FontWeight.w600))),
                            Padding(padding: EdgeInsets.all(8.0), child: Text('Qty', style: TextStyle(fontWeight: FontWeight.w600))),
                            Padding(padding: EdgeInsets.all(8.0), child: Text('Rate', style: TextStyle(fontWeight: FontWeight.w600))),
                            Padding(padding: EdgeInsets.all(8.0), child: Text('Tax %', style: TextStyle(fontWeight: FontWeight.w600))),
                            Padding(padding: EdgeInsets.all(8.0), child: Text('Amount', style: TextStyle(fontWeight: FontWeight.w600))),
                          ],
                        ),
                        ...quote.items.map((it) {
                          final amt = _itemTotal(it, quote.taxMode);
                          return TableRow(children: [
                            Padding(padding: const EdgeInsets.all(10.0), child: Text(it.name)),
                            Padding(padding: const EdgeInsets.all(8.0), child: Text(it.qty.toString())),
                            Padding(padding: const EdgeInsets.all(8.0), child: Text(currencyFormat.format(it.rate))),
                            Padding(padding: const EdgeInsets.all(8.0), child: Text('${it.taxPercent}%')),
                            Padding(padding: const EdgeInsets.all(8.0), child: Text(currencyFormat.format(amt))),
                          ]);
                        }).toList(),
                        TableRow(children: [
                          const SizedBox.shrink(),
                          const SizedBox.shrink(),
                          const SizedBox.shrink(),
                          Padding(padding: const EdgeInsets.all(8.0), child: Text('Subtotal', style: TextStyle(fontWeight: FontWeight.w600))),
                          Padding(padding: const EdgeInsets.all(8.0), child: Text(currencyFormat.format(subtotal))),
                        ]),
                        TableRow(children: [
                          const SizedBox.shrink(),
                          const SizedBox.shrink(),
                          const SizedBox.shrink(),
                          Padding(padding: const EdgeInsets.all(8.0), child: Text('Grand Total', style: TextStyle(fontWeight: FontWeight.w700))),
                          Padding(padding: const EdgeInsets.all(8.0), child: Text(currencyFormat.format(grand), style: const TextStyle(fontWeight: FontWeight.w700))),
                        ]),
                      ],
                    ),
                    const SizedBox(height: 18),
                    Text('Notes', style: const TextStyle(fontWeight: FontWeight.w600)),
                    const SizedBox(height: 8),
                    const Text('Thank you for your business. This is a system-generated quote.'),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
