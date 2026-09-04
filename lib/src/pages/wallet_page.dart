import 'package:flutter/material.dart';

import '../app.dart';
import '../models.dart';
import '../ui.dart';

class WalletPage extends StatefulWidget {
  const WalletPage({super.key});

  @override
  State<WalletPage> createState() => _WalletPageState();
}

class _WalletPageState extends State<WalletPage> {
  static const _presets = [5.0, 10.0, 20.0, 50.0];
  static const _methods = [
    _TopUpMethod(id: 'card', label: 'Carte bancaire', subtitle: 'Visa / Mastercard', icon: Icons.credit_card_rounded),
    _TopUpMethod(id: 'd17', label: 'D17', subtitle: 'Application mobile', icon: Icons.phone_iphone_rounded),
    _TopUpMethod(id: 'sobflous', label: 'Sobflous', subtitle: 'Portefeuille electronique', icon: Icons.account_balance_wallet_rounded),
  ];

  final TextEditingController _amountController = TextEditingController(text: '10');
  late Future<WalletInfo> _future;
  bool _initialized = false;
  bool _busy = false;
  String _method = 'card';

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (!_initialized) {
      _future = _load();
      _initialized = true;
    }
  }

  @override
  void dispose() {
    _amountController.dispose();
    super.dispose();
  }

  Future<WalletInfo> _load() async {
    final scope = AppScope.of(context);
    final token = scope.session.token;
    if (token == null) throw ApiException('Login required.');
    final wallet = await scope.api.fetchWallet(token);
    scope.session.updateWalletBalance(wallet.balance);
    return wallet;
  }

  Future<void> _refresh() async {
    setState(() => _future = _load());
    await _future;
  }

  double? _parseAmount() {
    final raw = _amountController.text.trim().replaceAll(',', '.');
    final amount = double.tryParse(raw);
    if (amount == null || amount <= 0) return null;
    return amount;
  }

  Future<void> _topUp() async {
    final amount = _parseAmount();
    final messenger = ScaffoldMessenger.of(context);
    if (amount == null) {
      messenger.showSnackBar(const SnackBar(content: Text('Montant invalide.')));
      return;
    }

    final scope = AppScope.of(context);
    final token = scope.session.token;
    if (token == null) {
      messenger.showSnackBar(const SnackBar(content: Text('Login required.')));
      return;
    }

    setState(() => _busy = true);
    try {
      final wallet = await scope.api.topUpWallet(
        token: token,
        amount: amount,
        method: _method,
      );
      scope.session.updateWalletBalance(wallet.balance);
      if (!mounted) return;
      messenger.showSnackBar(
        SnackBar(content: Text('Wallet recharge: ${formatMoney(wallet.balance)}')),
      );
      await _refresh();
    } on ApiException catch (e) {
      if (!mounted) return;
      messenger.showSnackBar(SnackBar(content: Text(e.message)));
    } catch (e) {
      if (!mounted) return;
      messenger.showSnackBar(SnackBar(content: Text('Recharge impossible: $e')));
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final sessionBalance = AppScope.of(context).session.user?.walletBalance ?? 0;

    return Scaffold(
      appBar: AppBar(
        backgroundColor: const Color(0xFF1CB7B0),
        foregroundColor: Colors.white,
        title: const Text('Wallet RentGo'),
      ),
      body: FutureBuilder<WalletInfo>(
        future: _future,
        builder: (context, snapshot) {
          final wallet = snapshot.data;
          final balance = wallet?.balance ?? sessionBalance;

          return ListView(
            padding: const EdgeInsets.fromLTRB(20, 20, 20, 28),
            children: [
              AppPanel(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Solde disponible',
                      style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                        color: kRentGoText.withValues(alpha: 0.62),
                      ),
                    ),
                    const SizedBox(height: 8),
                    Text(
                      formatMoney(balance),
                      style: Theme.of(context).textTheme.headlineMedium?.copyWith(
                        fontWeight: FontWeight.w900,
                      ),
                    ),
                    const SizedBox(height: 10),
                    Text(
                      balance <= 0
                          ? 'Rechargez votre wallet pour reserver ou demarrer une location.'
                          : 'Les trajets sont payes uniquement depuis ce wallet.',
                      style: Theme.of(context).textTheme.bodyMedium,
                    ),
                  ],
                ),
              ),
              if (snapshot.hasError) ...[
                const SizedBox(height: 16),
                AppPanel(
                  child: Text(
                    snapshot.error.toString(),
                    style: TextStyle(color: Colors.red.shade700),
                  ),
                ),
              ],
              const SizedBox(height: 22),
              Text('Recharger', style: Theme.of(context).textTheme.titleLarge),
              const SizedBox(height: 12),
              Wrap(
                spacing: 10,
                runSpacing: 10,
                children: [
                  for (final amount in _presets)
                    ChoiceChip(
                      label: Text('${amount.toStringAsFixed(0)} TND'),
                      selected: _parseAmount() == amount,
                      onSelected: (_) {
                        setState(() => _amountController.text = amount.toStringAsFixed(0));
                      },
                    ),
                ],
              ),
              const SizedBox(height: 14),
              TextField(
                controller: _amountController,
                keyboardType: const TextInputType.numberWithOptions(decimal: true),
                decoration: const InputDecoration(
                  labelText: 'Montant (TND)',
                  prefixIcon: Icon(Icons.payments_rounded),
                ),
                onChanged: (_) => setState(() {}),
              ),
              const SizedBox(height: 18),
              for (final method in _methods)
                _PaymentMethod(
                  label: method.label,
                  subtitle: method.subtitle,
                  icon: method.icon,
                  selected: _method == method.id,
                  onTap: () => setState(() => _method = method.id),
                ),
              const SizedBox(height: 8),
              AppButton(
                label: 'Ajouter de l\'argent',
                icon: Icons.add_card_rounded,
                expanded: true,
                isBusy: _busy,
                onPressed: _busy ? null : _topUp,
              ),
              const SizedBox(height: 24),
              Text('Transactions', style: Theme.of(context).textTheme.titleLarge),
              const SizedBox(height: 12),
              if (wallet == null && snapshot.connectionState == ConnectionState.waiting)
                const Padding(
                  padding: EdgeInsets.symmetric(vertical: 24),
                  child: Center(child: CircularProgressIndicator()),
                )
              else if ((wallet?.transactions ?? const []).isEmpty)
                AppPanel(
                  child: Text(
                    'Aucune transaction pour le moment.',
                    style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                      color: kRentGoText.withValues(alpha: 0.62),
                    ),
                  ),
                )
              else
                for (final tx in wallet!.transactions)
                  Padding(
                    padding: const EdgeInsets.only(bottom: 10),
                    child: AppPanel(
                      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
                      child: Row(
                        children: [
                          CircleAvatar(
                            backgroundColor: tx.direction == 'credit'
                                ? const Color(0xFFE7FAF7)
                                : const Color(0xFFFFF0CF),
                            child: Icon(
                              tx.direction == 'credit'
                                  ? Icons.south_west_rounded
                                  : Icons.north_east_rounded,
                              color: tx.direction == 'credit'
                                  ? kRentGoPrimary
                                  : const Color(0xFFFF982F),
                            ),
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  tx.method.toUpperCase(),
                                  style: Theme.of(context).textTheme.titleMedium,
                                ),
                                Text(
                                  formatDateTime(tx.createdAt),
                                  style: Theme.of(context).textTheme.bodySmall?.copyWith(
                                    color: kRentGoText.withValues(alpha: 0.62),
                                  ),
                                ),
                              ],
                            ),
                          ),
                          Text(
                            '${tx.direction == 'credit' ? '+' : '-'}${formatMoney(tx.amount)}',
                            style: TextStyle(
                              fontWeight: FontWeight.w900,
                              color: tx.direction == 'credit'
                                  ? const Color(0xFF17A866)
                                  : kRentGoText,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
            ],
          );
        },
      ),
    );
  }
}

class _TopUpMethod {
  const _TopUpMethod({
    required this.id,
    required this.label,
    required this.subtitle,
    required this.icon,
  });

  final String id;
  final String label;
  final String subtitle;
  final IconData icon;
}

class _PaymentMethod extends StatelessWidget {
  const _PaymentMethod({
    required this.label,
    required this.subtitle,
    required this.icon,
    required this.selected,
    required this.onTap,
  });

  final String label;
  final String subtitle;
  final IconData icon;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: Material(
        color: Colors.white,
        borderRadius: BorderRadius.circular(26),
        child: InkWell(
          onTap: onTap,
          borderRadius: BorderRadius.circular(26),
          child: Container(
            padding: const EdgeInsets.all(18),
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(26),
              border: Border.all(
                color: selected ? const Color(0xFF18BDB7) : Colors.transparent,
                width: 2,
              ),
            ),
            child: Row(
              children: [
                CircleAvatar(
                  backgroundColor: const Color(0xFFE7FAF7),
                  child: Icon(icon, color: const Color(0xFF18BDB7)),
                ),
                const SizedBox(width: 14),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(label, style: Theme.of(context).textTheme.titleMedium),
                      Text(
                        subtitle,
                        style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                          color: kRentGoText.withValues(alpha: 0.62),
                        ),
                      ),
                    ],
                  ),
                ),
                Icon(
                  selected
                      ? Icons.radio_button_checked_rounded
                      : Icons.radio_button_unchecked_rounded,
                  color: selected ? const Color(0xFF18BDB7) : Colors.grey.shade300,
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
