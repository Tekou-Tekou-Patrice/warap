import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:url_launcher/url_launcher.dart';

import '../components/common.dart';
import '../components/wallet_transfer_dialog.dart';
import '../components/wallet_password_dialog.dart';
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
  bool hideBalance = true;
  @override
  void initState() {
    super.initState();
  }

  @override
  void didUpdateWidget(covariant WalletPage oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.userId != widget.userId) {
      wallet = null;
      history = [];
      hideBalance = true;
    }
  }

  Future<void> load(String walletPassword) async {
    if (widget.userId == null) return;
    setState(() => loading = true);
    try {
      final result = await Future.wait([
        api.get(
          '/api/wallets/${widget.userId}',
          walletPassword: walletPassword,
        ),
        api.get(
          '/api/wallets/${widget.userId}/transactions',
          walletPassword: walletPassword,
        ),
      ]);
      setState(() {
        wallet = result[0] as Map<String, dynamic>;
        history = result[1] as List<dynamic>;
        hideBalance = false;
      });
    } catch (error) {
      if (mounted) {
        message(
          context,
          error.toString().contains('401')
              ? 'Mot de passe incorrect.'
              : 'Impossible de charger le portefeuille : $error',
        );
      }
    } finally {
      if (mounted) setState(() => loading = false);
    }
  }

  Future<void> _toggleBalance() async {
    if (!hideBalance) {
      setState(() {
        hideBalance = true;
        wallet = null;
        history = [];
      });
      return;
    }
    final password = await requestWalletPassword(
      context,
      title: 'Afficher le solde',
    );
    if (password != null && mounted) await load(password);
  }

  Future<void> _refreshWallet() async {
    if (hideBalance) return;
    final password = await requestWalletPassword(
      context,
      title: 'Actualiser le portefeuille',
    );
    if (password != null && mounted) await load(password);
  }

  Future<void> _refreshAfterWalletAction(String password) async {
    if (!hideBalance && mounted) await load(password);
  }

  Future<void> _openWalletAction({required bool withdrawal}) async {
    final password = await requestWalletPassword(
      context,
      title: withdrawal ? 'Confirmer le retrait' : 'Confirmer le dépôt',
      message: 'Entrez votre mot de passe avant de continuer.',
    );
    if (password == null || !mounted) return;
    try {
      final result =
          await api.get(
                '/api/wallets/${widget.userId}',
                walletPassword: password,
              )
              as Map<String, dynamic>;
      final balance = _asDouble(result['solde']);
      if (!mounted) return;
      await showDialog<void>(
        context: context,
        builder: (_) => withdrawal
            ? WithdrawalDialog(
                userId: widget.userId!,
                balance: balance,
                walletPassword: password,
                onDone: () => _refreshAfterWalletAction(password),
              )
            : DepositDialog(
                userId: widget.userId!,
                walletPassword: password,
                onDone: () => _refreshAfterWalletAction(password),
              ),
      );
    } catch (error) {
      if (!mounted) return;
      message(context, 'Vérification refusée : $error');
    }
  }

  Future<void> _openTransfer() async {
    final sent = await showDialog<bool>(
      context: context,
      builder: (_) => WalletTransferDialog(senderId: widget.userId!),
    );
    if (sent == true && mounted && !hideBalance) {
      setState(() {
        hideBalance = true;
        wallet = null;
        history = [];
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    if (widget.userId == null) {
      return const Locked(
        icon: Icons.account_balance_wallet_outlined,
        title: 'Votre portefeuille',
        text: 'Créez un compte pour accéder à votre solde et vos transactions.',
      );
    }
    return Scaffold(
      appBar: AppBar(title: const Text('Mon portefeuille')),
      body: RefreshIndicator(
        onRefresh: _refreshWallet,
        child: ListView(
          padding: const EdgeInsets.all(20),
          children: [
            const Header(
              'Mon portefeuille',
              subtitle: 'Gérez vos paiements en toute simplicité.',
            ),
            Container(
              padding: const EdgeInsets.all(22),
              decoration: BoxDecoration(
                gradient: const LinearGradient(
                  colors: [green, Color(0xFF0B5D34)],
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
                      onPressed: loading ? null : _toggleBalance,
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
                          onPressed: () => _openWalletAction(withdrawal: false),
                          icon: const Icon(Icons.add),
                          label: const Text('Déposer'),
                        ),
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: OutlinedButton.icon(
                          onPressed: () => _openWalletAction(withdrawal: true),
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
                  const SizedBox(height: 10),
                  SizedBox(
                    width: double.infinity,
                    child: OutlinedButton.icon(
                      onPressed: _openTransfer,
                      icon: const Icon(Icons.send_outlined),
                      label: const Text('Envoyer de l’argent à un utilisateur'),
                      style: OutlinedButton.styleFrom(
                        foregroundColor: Colors.white,
                        side: const BorderSide(color: Colors.white54),
                      ),
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 24),
            const Text(
              'Historique récent',
              style: TextStyle(fontSize: 19, fontWeight: FontWeight.bold),
            ),
            if (hideBalance)
              const Padding(
                padding: EdgeInsets.all(20),
                child: Center(
                  child: Text(
                    'Appuyez sur l’œil et entrez votre mot de passe pour consulter le portefeuille.',
                  ),
                ),
              ),
            if (loading) const LinearProgressIndicator(),
            if (!hideBalance && !loading && history.isEmpty)
              const Padding(
                padding: EdgeInsets.all(30),
                child: Center(child: Text('Aucune transaction.')),
              ),
            if (!hideBalance)
              ...history
                  .take(10)
                  .map(
                    (item) => Card(
                      elevation: 0,
                      child: ListTile(
                        contentPadding: EdgeInsets.zero,
                        leading: const CircleAvatar(
                          backgroundColor: paleYellow,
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
    required this.walletPassword,
    required this.onDone,
    super.key,
  });
  final String userId;
  final double balance;
  final String walletPassword;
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
    title: const Text('Retirer du portefeuille'),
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
              style: TextStyle(color: red),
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
      }, walletPassword: widget.walletPassword);
      if (mounted) {
        message(context, 'Demande de retrait enregistrée.');
        Navigator.pop(context);
        await widget.onDone();
      }
    } catch (error) {
      if (mounted) message(context, error.toString());
    } finally {
      if (mounted) setState(() => loading = false);
    }
  }
}

class DepositDialog extends StatefulWidget {
  const DepositDialog({
    required this.userId,
    required this.walletPassword,
    required this.onDone,
    super.key,
  });
  final String userId;
  final String walletPassword;
  final Future<void> Function() onDone;

  @override
  State<DepositDialog> createState() => _DepositDialogState();
}

class _DepositDialogState extends State<DepositDialog> {
  final amount = TextEditingController();
  final customerEmail = TextEditingController();
  final customerName = TextEditingController();
  final orangeCode = TextEditingController();

  bool isSasPay = true;
  String selectedProvider = 'ORANGE_MONEY';
  bool loading = false;
  bool loadingSettings = true;
  bool checkingStatus = false;
  String? currentDepositId;
  String? checkoutUrl;
  String? paymentStatus;
  Timer? pollTimer;
  int pollAttempts = 0;

  String orangeNumber = '';
  String mtnNumber = '';

  @override
  void initState() {
    super.initState();
    loadUserDataAndSettings();
  }

  @override
  void dispose() {
    pollTimer?.cancel();
    amount.dispose();
    customerEmail.dispose();
    customerName.dispose();
    orangeCode.dispose();
    super.dispose();
  }

  Future<void> loadUserDataAndSettings() async {
    try {
      final settings =
          await api.get('/api/admin/settings') as Map<String, dynamic>;
      if (mounted) {
        setState(() {
          orangeNumber = settings['orangeNumber']?.toString().trim() ?? '';
          mtnNumber = settings['mtnNumber']?.toString().trim() ?? '';
          loadingSettings = false;
        });
      }
    } catch (_) {
      if (mounted) setState(() => loadingSettings = false);
    }

    try {
      final prof = await api.getProfile(widget.userId);
      if (mounted) {
        setState(() {
          customerEmail.text = prof['email']?.toString().trim() ?? '';
          customerName.text = prof['nom']?.toString().trim() ?? '';
        });
      }
    } catch (_) {}
  }

  Future<void> submitSasPay() async {
    final rawAmount = num.tryParse(amount.text.trim().replaceAll(',', '.'));
    if (rawAmount == null || rawAmount <= 0 || rawAmount % 1 != 0) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Saisissez un montant valide en FCFA, sans décimales.'),
        ),
      );
      return;
    }
    if (customerEmail.text.trim().isEmpty || customerName.text.trim().isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Saisissez votre nom et votre adresse e-mail.'),
        ),
      );
      return;
    }

    setState(() {
      loading = true;
      paymentStatus = 'Création du lien de paiement SasPay...';
    });

    try {
      final res =
          await api.post('/api/wallets/${widget.userId}/depot/saspay', {
                'montant': rawAmount,
                'customerEmail': customerEmail.text.trim(),
                'customerName': customerName.text.trim(),
              }, walletPassword: widget.walletPassword)
              as Map<String, dynamic>;

      final sessionId = res['checkoutSessionId']?.toString();
      final link = res['checkoutUrl']?.toString();
      if (sessionId == null ||
          sessionId.isEmpty ||
          link == null ||
          link.isEmpty) {
        throw Exception('Lien ou identifiant de paiement manquant.');
      }

      setState(() {
        currentDepositId = sessionId;
        checkoutUrl = link;
        paymentStatus = 'Ouvrez la page SasPay et confirmez le paiement.';
        loading = false;
        pollAttempts = 0;
      });

      startPolling(sessionId);
      var opened = false;
      try {
        opened = await launchUrl(
          Uri.parse(link),
          mode: LaunchMode.externalApplication,
        );
      } catch (_) {}
      if (!opened && mounted) {
        setState(() {
          paymentStatus =
              'Le lien est prêt. Appuyez sur « Ouvrir le paiement » pour continuer.';
        });
      }
    } catch (e) {
      if (mounted) {
        setState(() {
          loading = false;
          paymentStatus = null;
        });
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(SnackBar(content: Text('Erreur: $e')));
      }
    }
  }

  void startPolling(String depositId) {
    pollTimer?.cancel();
    pollTimer = Timer.periodic(const Duration(seconds: 3), (timer) async {
      pollAttempts++;
      if (pollAttempts > 20) {
        timer.cancel();
        if (mounted) {
          setState(() {
            paymentStatus =
                'Le délai d’attente automatique est dépassé. Si vous avez validé sur votre téléphone, cliquez sur "Vérifier le statut".';
          });
        }
        return;
      }
      await checkStatus(depositId, fromTimer: true);
    });
  }

  Future<void> checkStatus(String depositId, {bool fromTimer = false}) async {
    if (checkingStatus) return;
    checkingStatus = true;
    try {
      final tx =
          await api.get(
                '/api/wallets/${widget.userId}/depot/saspay/check/$depositId',
                walletPassword: widget.walletPassword,
              )
              as Map<String, dynamic>;
      final statut = tx['statut']?.toString();

      if (statut == 'COMPLETEE') {
        pollTimer?.cancel();
        if (mounted) {
          setState(() {
            paymentStatus = 'Paiement confirmé avec succès !';
          });
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(
              backgroundColor: green,
              content: Text('Votre portefeuille a été crédité avec succès !'),
            ),
          );
          await widget.onDone();
          if (mounted) {
            Navigator.pop(context);
          }
        }
      } else if (statut == 'ECHOUEE') {
        pollTimer?.cancel();
        if (mounted) {
          setState(() {
            paymentStatus =
                'La transaction a échoué ou a été refusée par votre opérateur.';
          });
        }
      }
    } catch (e) {
      if (!fromTimer && mounted) {
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(SnackBar(content: Text('Vérification impossible: $e')));
      }
    } finally {
      checkingStatus = false;
    }
  }

  String? get ussdCode {
    final value = amount.text.trim();
    final code = orangeCode.text.trim();
    if (selectedProvider == 'MTN_MOMO') {
      if (mtnNumber.isEmpty) return null;
      return 'Préparez le paiement MoMo avec le numéro configuré: $mtnNumber.';
    }
    if (orangeNumber.isEmpty || code.isEmpty || value.isEmpty) {
      return null;
    }
    return '#150*1*1*$orangeNumber*$value*1*1*$code#';
  }

  Future<void> launchOrangeMoney() async {
    final code = ussdCode;
    if (code == null) return;
    final uri = Uri(scheme: 'tel', path: code);
    final messenger = ScaffoldMessenger.of(context);
    try {
      final launched = await launchUrl(
        uri,
        mode: LaunchMode.externalApplication,
      );
      if (!launched && mounted) {
        await Clipboard.setData(ClipboardData(text: code));
        messenger.showSnackBar(
          const SnackBar(content: Text('Le code USSD a été copié.')),
        );
      }
    } catch (error) {
      if (mounted) {
        await Clipboard.setData(ClipboardData(text: code));
        messenger.showSnackBar(SnackBar(content: Text('Code copié : $code')));
      }
    }
  }

  @override
  Widget build(BuildContext context) => AlertDialog(
    title: const Text('Dépôt dans le portefeuille'),
    content: SingleChildScrollView(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: ChoiceChip(
                  label: const Text('Lien SasPay'),
                  selected: isSasPay,
                  onSelected: currentDepositId != null
                      ? null
                      : (v) => setState(() => isSasPay = true),
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: ChoiceChip(
                  label: const Text('USSD Manuel'),
                  selected: !isSasPay,
                  onSelected: currentDepositId != null
                      ? null
                      : (v) => setState(() => isSasPay = false),
                ),
              ),
            ],
          ),
          const SizedBox(height: 16),
          if (!isSasPay)
            DropdownButtonFormField<String>(
              initialValue: selectedProvider,
              decoration: const InputDecoration(labelText: 'Moyen de paiement'),
              items: const [
                DropdownMenuItem(
                  value: 'ORANGE_MONEY',
                  child: Text('Orange Money Cameroun'),
                ),
                DropdownMenuItem(
                  value: 'MTN_MOMO',
                  child: Text('MTN Mobile Money Cameroun'),
                ),
              ],
              onChanged: currentDepositId != null
                  ? null
                  : (value) {
                      if (value != null) {
                        setState(() => selectedProvider = value);
                      }
                    },
            ),
          const SizedBox(height: 12),
          TextField(
            controller: amount,
            enabled: currentDepositId == null,
            keyboardType: TextInputType.number,
            decoration: const InputDecoration(
              labelText: 'Montant (FCFA)',
              hintText: 'Ex: 500',
            ),
          ),
          const SizedBox(height: 12),
          if (isSasPay) ...[
            TextField(
              controller: customerName,
              enabled: currentDepositId == null,
              decoration: const InputDecoration(labelText: 'Nom du client'),
            ),
            const SizedBox(height: 12),
            TextField(
              controller: customerEmail,
              enabled: currentDepositId == null,
              keyboardType: TextInputType.emailAddress,
              decoration: const InputDecoration(labelText: 'Adresse e-mail'),
            ),
            if (checkoutUrl != null) ...[
              const SizedBox(height: 12),
              OutlinedButton.icon(
                onPressed: () => launchUrl(
                  Uri.parse(checkoutUrl!),
                  mode: LaunchMode.externalApplication,
                ),
                icon: const Icon(Icons.open_in_new),
                label: const Text('Ouvrir le paiement'),
              ),
            ],
            if (paymentStatus != null) ...[
              const SizedBox(height: 16),
              Container(
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: Colors.blue.withValues(alpha: 0.1),
                  borderRadius: BorderRadius.circular(10),
                  border: Border.all(color: Colors.blue.withValues(alpha: 0.3)),
                ),
                child: Column(
                  children: [
                    if (currentDepositId != null &&
                        pollTimer?.isActive == true &&
                        !paymentStatus!.contains('succès') &&
                        !paymentStatus!.contains('échoué'))
                      const Padding(
                        padding: EdgeInsets.only(bottom: 8),
                        child: SizedBox(
                          width: 24,
                          height: 24,
                          child: CircularProgressIndicator(strokeWidth: 2.5),
                        ),
                      ),
                    Text(
                      paymentStatus!,
                      textAlign: TextAlign.center,
                      style: const TextStyle(
                        fontWeight: FontWeight.w500,
                        fontSize: 13,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ] else ...[
            if (selectedProvider == 'ORANGE_MONEY') ...[
              TextField(
                controller: orangeCode,
                keyboardType: TextInputType.text,
                decoration: const InputDecoration(
                  labelText: 'Code OM *',
                  hintText: 'Code du compte Orange Money',
                ),
                onChanged: (_) => setState(() {}),
              ),
              const SizedBox(height: 12),
            ],
            SelectableText(
              ussdCode ?? 'Saisissez le montant pour générer l’instruction.',
              style: const TextStyle(fontFamily: 'monospace', fontSize: 12),
            ),
          ],
        ],
      ),
    ),
    actions: [
      TextButton(
        onPressed: loading ? null : () => Navigator.pop(context),
        child: const Text('Fermer'),
      ),
      if (isSasPay) ...[
        if (currentDepositId != null)
          OutlinedButton.icon(
            onPressed: () => checkStatus(currentDepositId!),
            icon: const Icon(Icons.refresh, size: 18),
            label: const Text('Vérifier statut'),
          )
        else
          FilledButton(
            onPressed: loading ? null : submitSasPay,
            child: loading
                ? const SizedBox(
                    width: 18,
                    height: 18,
                    child: CircularProgressIndicator(
                      strokeWidth: 2,
                      color: Colors.white,
                    ),
                  )
                : const Text('Créer le lien SasPay'),
          ),
      ] else
        FilledButton(
          onPressed: launchOrangeMoney,
          child: const Text('Composer USSD'),
        ),
    ],
  );
}
