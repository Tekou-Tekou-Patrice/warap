import 'package:flutter/material.dart';

import '../services/api.dart';
import '../theme/app_theme.dart';

class PurchaseDialog extends StatefulWidget {
  const PurchaseDialog({
    required this.buyerId,
    required this.productId,
    required this.productTitle,
    required this.amount,
    super.key,
  });
  final String buyerId;
  final String productId;
  final String productTitle;
  final double amount;

  @override
  State<PurchaseDialog> createState() => _PurchaseDialogState();
}

class _PurchaseDialogState extends State<PurchaseDialog> {
  final password = TextEditingController();
  final promoCode = TextEditingController();
  bool loading = false;
  bool checkingCode = false;
  bool productReceived = false;
  bool showPassword = false;
  String? error;
  Map<String, dynamic>? quote;

  @override
  void dispose() {
    password.dispose();
    promoCode.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => AlertDialog(
    title: const Text('Confirmer la transaction'),
    content: Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text('${widget.productTitle} · ${widget.amount} FCFA'),
        const SizedBox(height: 12),
        TextField(
          controller: promoCode,
          textCapitalization: TextCapitalization.characters,
          onChanged: (_) => setState(() {
            quote = null;
            error = null;
          }),
          decoration: const InputDecoration(
            labelText: 'Code promo (facultatif)',
            prefixIcon: Icon(Icons.card_giftcard_outlined),
          ),
        ),
        Align(
          alignment: Alignment.centerRight,
          child: TextButton(
            onPressed: loading || checkingCode ? null : _checkPromoCode,
            child: checkingCode
                ? const SizedBox.square(
                    dimension: 18,
                    child: CircularProgressIndicator(strokeWidth: 2),
                  )
                : const Text('Vérifier le code'),
          ),
        ),
        if (quote != null) ...[
          Text('Prix initial : ${quote!['montantInitial']} FCFA'),
          Text('Réduction : ${quote!['reduction']} FCFA'),
          Text(
            'À payer : ${quote!['montantAPayer']} FCFA',
            style: const TextStyle(fontWeight: FontWeight.bold),
          ),
        ],
        const SizedBox(height: 8),
        CheckboxListTile(
          contentPadding: EdgeInsets.zero,
          value: productReceived,
          onChanged: loading
              ? null
              : (value) => setState(() {
                  productReceived = value == true;
                  showPassword = productReceived;
                  error = null;
                }),
          title: const Text('Je confirme avoir reçu le produit.'),
          controlAffinity: ListTileControlAffinity.leading,
        ),
        if (showPassword) ...[
          TextField(
            controller: password,
            obscureText: true,
            autofocus: true,
            decoration: const InputDecoration(
              labelText: 'Mot de passe du compte',
              prefixIcon: Icon(Icons.lock_outline),
            ),
          ),
        ],
        if (error != null)
          Padding(
            padding: const EdgeInsets.only(top: 8),
            child: Text(error!, style: const TextStyle(color: red)),
          ),
      ],
    ),
    actions: [
      TextButton(
        onPressed: loading ? null : () => Navigator.pop(context),
        child: const Text('Annuler'),
      ),
      if (productReceived)
        FilledButton(
          onPressed: loading || checkingCode ? null : purchase,
          style: FilledButton.styleFrom(backgroundColor: green),
          child: loading
              ? const SizedBox(
                  width: 18,
                  height: 18,
                  child: CircularProgressIndicator(strokeWidth: 2),
                )
              : const Text('Confirmer et payer'),
        ),
    ],
  );

  Future<void> purchase() async {
    if (!productReceived) {
      setState(() => error = 'Confirmez d’abord avoir reçu le produit.');
      return;
    }
    if (password.text.isEmpty) {
      setState(() => error = 'Saisissez le mot de passe de votre compte.');
      return;
    }
    if (promoCode.text.trim().isNotEmpty && quote == null) {
      setState(() => error = 'Vérifiez le code promo avant de payer.');
      return;
    }
    setState(() => loading = true);
    try {
      final expectedAmount = quote?['montantAPayer'] is num
          ? (quote!['montantAPayer'] as num).toDouble()
          : widget.amount;
      await api.post(
        '/api/produits/${widget.productId}/acheter?userId=${widget.buyerId}',
        {
          'produitRecu': true,
          'codePromo': promoCode.text.trim().isEmpty
              ? null
              : promoCode.text.trim(),
          'montantAttendu': expectedAmount,
        },
        walletPassword: password.text,
      );
      if (mounted) {
        Navigator.pop(context);
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Paiement effectué avec succès.')),
        );
      }
    } catch (error) {
      if (mounted) {
        setState(() {
          this.error = error.toString().replaceFirst('Exception: ', '');
          password.clear();
        });
      }
    } finally {
      if (mounted) setState(() => loading = false);
    }
  }

  Future<void> _checkPromoCode() async {
    setState(() {
      checkingCode = true;
      error = null;
    });
    try {
      final result = await api.post('/api/produits/${widget.productId}/devis', {
        'codePromo': promoCode.text.trim(),
      });
      if (result is! Map<String, dynamic>) {
        throw const FormatException('Réponse de prix invalide.');
      }
      if (!mounted) return;
      setState(() => quote = result);
    } catch (error) {
      if (mounted) {
        setState(() {
          quote = null;
          this.error = error.toString().replaceFirst('Exception: ', '');
        });
      }
    } finally {
      if (mounted) setState(() => checkingCode = false);
    }
  }
}
