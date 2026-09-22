import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:url_launcher/url_launcher.dart';

import '../components/common.dart';
import '../services/api.dart';
import '../theme/app_theme.dart';

class WalletPage extends StatefulWidget {
  const WalletPage({required this.userId, super.key});
  final String? userId;
  @override
  State<WalletPage> createState() => _WalletPageState();
}

class _WalletPageState extends State<WalletPage> {
  Map<String, dynamic>? wallet;
  List<dynamic> history = [];
  bool loading = false;
  bool hideBalance = false;
  @override
  void initState() {
    super.initState();
    load();
  }

  @override
  void didUpdateWidget(covariant WalletPage oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.userId != widget.userId) load();
  }

  Future<void> load() async {
    if (widget.userId == null) return;
    setState(() => loading = true);
    try {
      final result = await Future.wait([
        api.get('/api/wallets/${widget.userId}'),
        api.get('/api/wallets/${widget.userId}/transactions'),
      ]);
      setState(() {
        wallet = result[0] as Map<String, dynamic>;
        history = result[1] as List<dynamic>;
      });
    } catch (_) {
      if (mounted) message(context, 'Impossible de charger le wallet.');
    } finally {
      if (mounted) setState(() => loading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    if (widget.userId == null)
      return const Locked(
        icon: Icons.account_balance_wallet_outlined,
        title: 'Votre wallet',
        text: 'Créez un compte pour accéder à votre solde et vos transactions.',
      );
    return Scaffold(
      appBar: AppBar(title: const Text('Mon wallet')),
      body: RefreshIndicator(
        onRefresh: load,
        child: ListView(
          padding: const EdgeInsets.all(20),
          children: [
            const Header(
              'Mon wallet',
              subtitle: 'Gérez vos paiements en toute simplicité.',
            ),
            Container(
              padding: const EdgeInsets.all(22),
              decoration: BoxDecoration(
                gradient: const LinearGradient(
                  colors: [Color(0xFF1C2733), Color(0xFF34495E)],
                ),
                borderRadius: BorderRadius.circular(22),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text(
                    'Solde disponible',
                    style: TextStyle(color: Colors.white70),
                  ),
                  const SizedBox(height: 8),
                  Text(
                    hideBalance
                        ? '•••••• FCFA'
                        : '${wallet?['solde'] ?? '—'} FCFA',
                    style: const TextStyle(
                      color: Colors.white,
                      fontSize: 30,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                  Align(
                    alignment: Alignment.centerRight,
                    child: IconButton(
                      tooltip: hideBalance
                          ? 'Afficher le solde'
                          : 'Masquer le solde',
                      onPressed: () =>
                          setState(() => hideBalance = !hideBalance),
                      color: Colors.white,
                      icon: Icon(
                        hideBalance
                            ? Icons.visibility_outlined
                            : Icons.visibility_off_outlined,
                      ),
                    ),
                  ),
                  const SizedBox(height: 18),
                  Row(
                    children: [
                      Expanded(
                        child: FilledButton.icon(
                          onPressed: () => showDialog(
                            context: context,
                            builder: (_) => DepositDialog(
                              userId: widget.userId!,
                              onDone: load,
                            ),
                          ),
                          icon: const Icon(Icons.add),
                          label: const Text('Déposer'),
                        ),
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: OutlinedButton.icon(
                          onPressed: () => showDialog(
                            context: context,
                            builder: (_) => WithdrawalDialog(
                              userId: widget.userId!,
                              balance: _asDouble(wallet?['solde']),
                              onDone: load,
                            ),
                          ),
                          icon: const Icon(Icons.arrow_upward),
                          label: const Text('Retirer'),
                          style: OutlinedButton.styleFrom(
                            foregroundColor: Colors.white,
                            side: const BorderSide(color: Colors.white54),
                          ),
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
            const SizedBox(height: 24),
            const Text(
              'Historique récent',
              style: TextStyle(fontSize: 19, fontWeight: FontWeight.bold),
            ),
            if (loading) const LinearProgressIndicator(),
            if (!loading && history.isEmpty)
              const Padding(
                padding: EdgeInsets.all(30),
                child: Center(child: Text('Aucune transaction.')),
              ),
            ...history
                .take(10)
                .map(
                  (item) => Card(
                    elevation: 0,
                    child: ListTile(
                      contentPadding: EdgeInsets.zero,
                      leading: const CircleAvatar(
                        backgroundColor: Color(0xFFFFE9D6),
                        child: Icon(Icons.swap_horiz, color: orange),
                      ),
                      title: Text(
                        item['description']?.toString() ??
                            item['type']?.toString() ??
                            'Transaction',
                      ),
                      subtitle: Text(
                        item['statut']?.toString() ?? 'EN_ATTENTE',
                      ),
                      trailing: Text(
                        '${item['montant'] ?? ''} FCFA',
                        style: const TextStyle(fontWeight: FontWeight.bold),
                      ),
                    ),
                  ),
                ),
          ],
        ),
      ),
    );
  }

  double _asDouble(dynamic value) =>
      double.tryParse(value?.toString() ?? '') ?? 0;
}

class WithdrawalDialog extends StatefulWidget {
  const WithdrawalDialog({
    required this.userId,
    required this.balance,
    required this.onDone,
    super.key,
  });
  final String userId;
  final double balance;
  final Future<void> Function() onDone;

  @override
  State<WithdrawalDialog> createState() => _WithdrawalDialogState();
}

class _WithdrawalDialogState extends State<WithdrawalDialog> {
  final amount = TextEditingController();
  bool loading = false;
  double commissionPercent = 0;

  @override
  void initState() {
    super.initState();
    loadCommission();
  }

  Future<void> loadCommission() async {
    try {
      final settings =
          await api.get('/api/admin/settings') as Map<String, dynamic>;
      if (mounted) {
        setState(() {
          commissionPercent =
              double.tryParse(
                settings['withdrawalCommissionPercent']?.toString() ?? '',
              ) ??
              0;
        });
      }
    } catch (_) {}
  }

  double get requested =>
      double.tryParse(amount.text.trim().replaceAll(',', '.')) ?? 0;
  double get fee => requested * commissionPercent / 100;
  double get total => requested;
  double get net => requested - fee;

  @override
  Widget build(BuildContext context) => AlertDialog(
    title: const Text('Retirer du wallet'),
    content: Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text('Solde disponible : ${widget.balance.toStringAsFixed(0)} FCFA'),
        const SizedBox(height: 12),
        TextField(
          controller: amount,
          keyboardType: const TextInputType.numberWithOptions(decimal: true),
          decoration: const InputDecoration(
            labelText: 'Montant demandé (FCFA)',
            helperText: 'La commission est déduite du montant retiré.',
          ),
          onChanged: (_) => setState(() {}),
        ),
        const SizedBox(height: 12),
        Text(
          'Commission (${commissionPercent.toStringAsFixed(2)} %) : '
          '${fee.toStringAsFixed(2)} FCFA',
        ),
        Text('Débit total : ${total.toStringAsFixed(2)} FCFA'),
        Text('Montant net reçu : ${net.toStringAsFixed(2)} FCFA'),
        if (total > widget.balance && requested > 0)
          const Padding(
            padding: EdgeInsets.only(top: 8),
            child: Text(
              'Le montant demandé dépasse le solde disponible.',
              style: TextStyle(color: Colors.red),
            ),
          ),
      ],
    ),
    actions: [
      TextButton(
        onPressed: loading ? null : () => Navigator.pop(context),
        child: const Text('Annuler'),
      ),
      FilledButton(
        onPressed: loading || requested <= 0 || total > widget.balance
            ? null
            : submit,
        child: loading
            ? const SizedBox(
                width: 18,
                height: 18,
                child: CircularProgressIndicator(strokeWidth: 2),
              )
            : const Text('Demander le retrait'),
      ),
    ],
  );

  Future<void> submit() async {
    setState(() => loading = true);
    try {
      await api.post('/api/wallets/${widget.userId}/retrait', {
        'montant': requested,
        'provider': 'WARAP',
        'description': 'Demande de retrait WARAP',
      });
      if (mounted) {
        Navigator.pop(context);
        await widget.onDone();
        message(context, 'Demande de retrait enregistrée.');
      }
    } catch (error) {
      if (mounted) message(context, error.toString());
    } finally {
      if (mounted) setState(() => loading = false);
    }
  }
}

class DepositDialog extends StatefulWidget {
  const DepositDialog({required this.userId, required this.onDone, super.key});
  final String userId;
  final Future<void> Function() onDone;

  @override
  State<DepositDialog> createState() => _DepositDialogState();
}

class _DepositDialogState extends State<DepositDialog> {
  final amount = TextEditingController();
  final orangeCode = TextEditingController();
  bool loading = false;
  bool loadingSettings = true;
  String orangeNumber = '';
  String mtnNumber = '';
  String selectedProvider = 'ORANGE';

  @override
  void initState() {
    super.initState();
    loadSettings();
  }

  Future<void> loadSettings() async {
    try {
      final data = await api.get('/api/admin/settings') as Map<String, dynamic>;
      if (mounted) {
        setState(() {
          orangeNumber = data['orangeNumber']?.toString().trim() ?? '';
          mtnNumber = data['mtnNumber']?.toString().trim() ?? '';
          loadingSettings = false;
        });
      }
    } catch (_) {
      if (mounted) setState(() => loadingSettings = false);
    }
  }

  String get activeReceiverNumber {
    if (selectedProvider == 'MTN') return mtnNumber;
    return orangeNumber;
  }

  String? get ussdCode {
    final value = amount.text.trim();
    final code = orangeCode.text.trim();
    if (selectedProvider == 'MTN') {
      if (mtnNumber.isEmpty) return null;
      return 'Préparez le paiement MoMo avec le numéro configuré: $mtnNumber. Le backend est prêt pour le callback MTN.';
    }
    if (orangeNumber.isEmpty || code.isEmpty || value.isEmpty) {
      return null;
    }
    return '#150*1*1*$orangeNumber*$value*1*1*$code#';
  }

  Future<void> launchOrangeMoney() async {
    final code = ussdCode;
    if (code == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text(
            'Le numéro du fournisseur doit être configuré par l’administrateur, puis saisissez votre code de paiement.',
          ),
        ),
      );
      return;
    }
    final uri = Uri(scheme: 'tel', path: code);
    try {
      final launched = await launchUrl(
        uri,
        mode: LaunchMode.externalApplication,
      );
      if (!launched && mounted) {
        await Clipboard.setData(ClipboardData(text: code));
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text(
              'Orange Money ne peut pas être ouvert automatiquement. Le code a été copié.',
            ),
          ),
        );
      }
    } catch (error) {
      if (mounted) {
        await Clipboard.setData(ClipboardData(text: code));
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Impossible d’ouvrir Orange Money : $error')),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) => AlertDialog(
    title: const Text('Dépôt wallet'),
    content: Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        if (loadingSettings) const LinearProgressIndicator(),
        if (!loadingSettings && activeReceiverNumber.isEmpty)
          const Text(
            'Le compte de réception Orange Money ou MTN n’est pas encore configuré par l’administrateur.',
          ),
        const SizedBox(height: 12),
        DropdownButtonFormField<String>(
          value: selectedProvider,
          decoration: const InputDecoration(labelText: 'Moyen de paiement'),
          items: const [
            DropdownMenuItem(value: 'ORANGE', child: Text('Orange Money')),
            DropdownMenuItem(value: 'MTN', child: Text('MTN MoMo')),
          ],
          onChanged: (value) {
            if (value != null) setState(() => selectedProvider = value);
          },
        ),
        const SizedBox(height: 12),
        TextField(
          controller: amount,
          keyboardType: TextInputType.number,
          decoration: const InputDecoration(labelText: 'Montant FCFA'),
          onChanged: (_) => setState(() {}),
        ),
        const SizedBox(height: 12),
        if (selectedProvider == 'ORANGE')
          TextField(
            controller: orangeCode,
            keyboardType: TextInputType.text,
            decoration: const InputDecoration(
              labelText: 'Code OM *',
              hintText: 'Code du compte Orange Money',
            ),
            onChanged: (_) => setState(() {}),
          )
        else
          Text(
            'Le callback MTN sera validé côté backend une fois le paiement confirmé par le fournisseur.',
            style: TextStyle(
              color: Theme.of(context).textTheme.bodySmall?.color,
            ),
          ),
        const SizedBox(height: 12),
        const Align(
          alignment: Alignment.centerLeft,
          child: Text(
            'Instruction de paiement',
            style: TextStyle(fontWeight: FontWeight.bold),
          ),
        ),
        const SizedBox(height: 6),
        SelectableText(
          ussdCode ??
              'Le code ou l’instruction sera généré après le montant et le fournisseur.',
          style: const TextStyle(fontFamily: 'monospace', fontSize: 12),
        ),
        if (ussdCode != null)
          Row(
            children: [
              Expanded(
                child: OutlinedButton.icon(
                  onPressed: launchOrangeMoney,
                  icon: const Icon(Icons.phone_android),
                  label: Text(
                    selectedProvider == 'ORANGE'
                        ? 'Exécuter le code Orange Money'
                        : 'Préparer le paiement MoMo',
                  ),
                ),
              ),
              IconButton(
                tooltip: 'Copier l’instruction',
                onPressed: () =>
                    Clipboard.setData(ClipboardData(text: ussdCode!)),
                icon: const Icon(Icons.copy),
              ),
            ],
          ),
      ],
    ),
    actions: [
      TextButton(
        onPressed: loading ? null : () => Navigator.pop(context),
        child: const Text('Annuler'),
      ),
      FilledButton(
        onPressed: loading
            ? null
            : () async {
                if (ussdCode == null) {
                  ScaffoldMessenger.of(context).showSnackBar(
                    const SnackBar(
                      content: Text(
                        'Saisissez le montant et le fournisseur avant de continuer.',
                      ),
                    ),
                  );
                  return;
                }
                await launchOrangeMoney();
              },
        child: const Text('Suivant'),
      ),
    ],
  );
}
