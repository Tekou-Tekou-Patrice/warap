import 'package:flutter/material.dart';

import '../services/api.dart';
import '../theme/app_theme.dart';

class PurchaseDialog extends StatefulWidget {
  const PurchaseDialog({
    required this.buyerId,
    required this.sellerId,
    required this.productTitle,
    required this.amount,
    super.key,
  });
  final String buyerId;
  final String sellerId;
  final String productTitle;
  final double amount;

  @override
  State<PurchaseDialog> createState() => _PurchaseDialogState();
}

class _PurchaseDialogState extends State<PurchaseDialog> {
  bool loading = false;
  String? deliveryMethod;
  bool agreementConfirmed = false;

  @override
  Widget build(BuildContext context) => AlertDialog(
    title: const Text('Confirmer l’achat'),
    content: Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          'Le montant de ${widget.amount} FCFA sera débité de votre wallet '
          'après votre accord avec le vendeur.',
        ),
        const SizedBox(height: 12),
        const Text(
          'Mode de remise',
          style: TextStyle(fontWeight: FontWeight.bold),
        ),
        RadioListTile<String>(
          contentPadding: EdgeInsets.zero,
          value: 'LIVRAISON',
          groupValue: deliveryMethod,
          onChanged: loading
              ? null
              : (value) => setState(() => deliveryMethod = value),
          title: const Text('Livraison par le vendeur'),
        ),
        RadioListTile<String>(
          contentPadding: EdgeInsets.zero,
          value: 'RETRAIT',
          groupValue: deliveryMethod,
          onChanged: loading
              ? null
              : (value) => setState(() => deliveryMethod = value),
          title: const Text('Je récupère le produit'),
        ),
        CheckboxListTile(
          contentPadding: EdgeInsets.zero,
          value: agreementConfirmed,
          onChanged: loading
              ? null
              : (value) => setState(() => agreementConfirmed = value == true),
          title: const Text('Nous avons convenu des modalités dans le chat.'),
          controlAffinity: ListTileControlAffinity.leading,
        ),
      ],
    ),
    actions: [
      TextButton(
        onPressed: loading ? null : () => Navigator.pop(context),
        child: const Text('Annuler'),
      ),
      FilledButton(
        onPressed: loading ? null : purchase,
        style: FilledButton.styleFrom(backgroundColor: green),
        child: loading
            ? const CircularProgressIndicator()
            : const Text('Acheter'),
      ),
    ],
  );

  Future<void> purchase() async {
    if (deliveryMethod == null || !agreementConfirmed) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text(
            'Discutez avec le vendeur, choisissez le mode de remise et confirmez votre accord.',
          ),
        ),
      );
      return;
    }
    setState(() => loading = true);
    try {
      await api.post('/api/wallets/${widget.buyerId}/paiement', {
        'destinataireId': widget.sellerId,
        'montant': widget.amount,
        'description': 'Achat de ${widget.productTitle} - $deliveryMethod',
      });
      if (mounted) {
        Navigator.pop(context);
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Achat effectué avec succès.')),
        );
      }
    } catch (error) {
      if (mounted) {
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(SnackBar(content: Text(error.toString())));
      }
    } finally {
      if (mounted) setState(() => loading = false);
    }
  }
}
