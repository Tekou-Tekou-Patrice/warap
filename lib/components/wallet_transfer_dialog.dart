import 'package:flutter/material.dart';

import '../services/api.dart';
import '../theme/app_theme.dart';
import 'wallet_password_dialog.dart';

class WalletTransferDialog extends StatefulWidget {
  const WalletTransferDialog({
    required this.senderId,
    this.initialRecipient,
    this.initialAmount,
    this.description,
    super.key,
  });

  final String senderId;
  final Map<String, dynamic>? initialRecipient;
  final String? initialAmount;
  final String? description;

  @override
  State<WalletTransferDialog> createState() => _WalletTransferDialogState();
}

class _WalletTransferDialogState extends State<WalletTransferDialog> {
  final search = TextEditingController();
  final amount = TextEditingController();
  List<Map<String, dynamic>> recipients = [];
  Map<String, dynamic>? selectedRecipient;
  bool searchByPhone = false;
  bool searching = false;
  bool sending = false;
  String? error;
  String? phoneLookupPassword;

  @override
  void initState() {
    super.initState();
    selectedRecipient = widget.initialRecipient;
    amount.text = widget.initialAmount ?? '';
  }

  @override
  void dispose() {
    search.dispose();
    amount.dispose();
    super.dispose();
  }

  String _recipientName(Map<String, dynamic> recipient) {
    final name = recipient['nom']?.toString().trim();
    if (name != null && name.isNotEmpty && name != 'null') return name;
    return recipient['telephone']?.toString() ?? 'Compte WARAP';
  }

  Future<void> findRecipients() async {
    final query = search.text.trim();
    if (query.isEmpty) {
      setState(() {
        error = 'Saisissez un nom, un métier ou un numéro de téléphone.';
        recipients = [];
      });
      return;
    }

    FocusScope.of(context).unfocus();
    setState(() {
      searching = true;
      error = null;
      recipients = [];
      selectedRecipient = null;
      phoneLookupPassword = null;
    });
    try {
      if (searchByPhone) {
        final password = await requestWalletPassword(
          context,
          title: 'Rechercher un destinataire',
          message:
              'Entrez votre mot de passe pour rechercher le compte associé à ce numéro.',
        );
        if (password == null || !mounted) return;
        final recipient = await api.get(
          '/api/wallets/${widget.senderId}/destinataire'
          '?telephone=${Uri.encodeQueryComponent(query)}',
          walletPassword: password,
        );
        if (recipient is! Map<String, dynamic> || recipient['userId'] == null) {
          throw Exception('Aucun compte WARAP trouvé avec ce numéro.');
        }
        if (recipient['userId'].toString() == widget.senderId) {
          throw Exception('Vous ne pouvez pas vous envoyer de l’argent.');
        }
        if (mounted) {
          setState(() {
            selectedRecipient = recipient;
            recipients = [recipient];
            phoneLookupPassword = password;
          });
        }
      } else {
        final result = await api.get(
          '/api/profils?query=${Uri.encodeQueryComponent(query)}',
        );
        if (result is! List) {
          throw const FormatException('Réponse de recherche invalide.');
        }
        final matches = result
            .whereType<Map<String, dynamic>>()
            .where(
              (profile) =>
                  profile['userId'] != null &&
                  profile['userId'].toString() != widget.senderId,
            )
            .toList();
        if (mounted) {
          setState(() {
            recipients = matches;
            if (matches.isEmpty) {
              error = 'Aucun profil trouvé pour « $query ».';
            }
          });
        }
      }
    } catch (exception) {
      if (mounted) {
        setState(() {
          error = exception.toString().replaceFirst('Exception: ', '');
        });
      }
    } finally {
      if (mounted) setState(() => searching = false);
    }
  }

  Future<void> transfer() async {
    final recipient = selectedRecipient;
    final value = double.tryParse(amount.text.trim().replaceAll(',', '.'));
    if (recipient == null || recipient['userId'] == null) {
      setState(() => error = 'Choisissez la personne qui recevra l’argent.');
      return;
    }
    if (value == null || value <= 0) {
      setState(() => error = 'Saisissez un montant supérieur à zéro.');
      return;
    }

    final password =
        phoneLookupPassword ??
        await requestWalletPassword(
          context,
          title: 'Confirmer le transfert',
          message:
              'Envoyer ${value.toStringAsFixed(0)} FCFA à ${_recipientName(recipient)} ? Entrez votre mot de passe pour confirmer.',
        );
    if (password == null || !mounted) return;
    phoneLookupPassword = null;

    setState(() {
      sending = true;
      error = null;
    });
    try {
      await api.post('/api/wallets/${widget.senderId}/paiement', {
        'destinataireId': recipient['userId'].toString(),
        'montant': value,
        'description':
            widget.description ??
            'Transfert wallet à ${_recipientName(recipient)}',
      }, walletPassword: password);
      if (mounted) {
        final messenger = ScaffoldMessenger.of(context);
        Navigator.pop(context, true);
        messenger.showSnackBar(
          SnackBar(
            content: Text(
              'Transfert de ${value.toStringAsFixed(0)} FCFA envoyé à ${_recipientName(recipient)}.',
            ),
          ),
        );
      }
    } catch (exception) {
      if (mounted) {
        setState(() {
          error = exception.toString().replaceFirst('Exception: ', '');
        });
      }
    } finally {
      if (mounted) setState(() => sending = false);
    }
  }

  @override
  Widget build(BuildContext context) => AlertDialog(
    title: const Text('Envoyer vers un wallet'),
    content: SizedBox(
      width: 420,
      child: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              'Choisissez un profil ou recherchez le numéro de téléphone utilisé à l’inscription.',
            ),
            const SizedBox(height: 8),
            Text(
              'Le montant envoyé peut être soumis aux frais de transaction WARAP.',
              style: TextStyle(color: Colors.grey.shade600, fontSize: 12),
            ),
            const SizedBox(height: 14),
            if (widget.initialRecipient == null) ...[
              SegmentedButton<bool>(
                segments: const [
                  ButtonSegment(
                    value: false,
                    icon: Icon(Icons.person_search_outlined),
                    label: Text('Profil'),
                  ),
                  ButtonSegment(
                    value: true,
                    icon: Icon(Icons.phone_outlined),
                    label: Text('Téléphone'),
                  ),
                ],
                selected: {searchByPhone},
                onSelectionChanged: sending
                    ? null
                    : (selection) {
                        setState(() {
                          searchByPhone = selection.first;
                          recipients = [];
                          selectedRecipient = null;
                          phoneLookupPassword = null;
                          error = null;
                        });
                      },
              ),
              const SizedBox(height: 12),
            ],
            if (widget.initialRecipient == null)
              Row(
                children: [
                  Expanded(
                    child: TextField(
                      controller: search,
                      enabled: !sending,
                      textInputAction: TextInputAction.search,
                      keyboardType: searchByPhone
                          ? TextInputType.phone
                          : TextInputType.text,
                      onSubmitted: (_) => findRecipients(),
                      decoration: InputDecoration(
                        labelText: searchByPhone
                            ? 'Numéro de téléphone'
                            : 'Nom, métier ou profil',
                        hintText: searchByPhone ? '6XXXXXXXX' : 'Ex. menuisier',
                      ),
                    ),
                  ),
                  const SizedBox(width: 8),
                  IconButton.filled(
                    tooltip: 'Rechercher',
                    onPressed: searching || sending ? null : findRecipients,
                    icon: searching
                        ? const SizedBox(
                            width: 18,
                            height: 18,
                            child: CircularProgressIndicator(strokeWidth: 2),
                          )
                        : const Icon(Icons.search),
                  ),
                ],
              ),
            if (selectedRecipient != null) ...[
              const SizedBox(height: 10),
              Card(
                color: paleYellow,
                child: ListTile(
                  leading: const CircleAvatar(
                    backgroundColor: Colors.white,
                    child: Icon(Icons.person, color: orange),
                  ),
                  title: Text(_recipientName(selectedRecipient!)),
                  subtitle: Text(
                    [
                          selectedRecipient!['titre'],
                          selectedRecipient!['telephone'],
                          selectedRecipient!['ville'],
                        ]
                        .where(
                          (value) =>
                              value != null &&
                              value.toString().trim().isNotEmpty,
                        )
                        .join(' · '),
                  ),
                  trailing: widget.initialRecipient == null
                      ? IconButton(
                          tooltip: 'Changer le destinataire',
                          onPressed: sending
                              ? null
                              : () => setState(() {
                                  selectedRecipient = null;
                                  phoneLookupPassword = null;
                                }),
                          icon: const Icon(Icons.close),
                        )
                      : null,
                ),
              ),
            ],
            if (recipients.isNotEmpty && selectedRecipient == null)
              ConstrainedBox(
                constraints: const BoxConstraints(maxHeight: 190),
                child: ListView.builder(
                  shrinkWrap: true,
                  itemCount: recipients.length,
                  itemBuilder: (context, index) {
                    final profile = recipients[index];
                    return ListTile(
                      leading: const CircleAvatar(
                        child: Icon(Icons.person_outline),
                      ),
                      title: Text(_recipientName(profile)),
                      subtitle: Text(
                        [
                              profile['titre'],
                              profile['telephone'],
                              profile['ville'],
                            ]
                            .where(
                              (value) =>
                                  value != null &&
                                  value.toString().trim().isNotEmpty,
                            )
                            .join(' · '),
                      ),
                      onTap: sending
                          ? null
                          : () => setState(() {
                              selectedRecipient = profile;
                              error = null;
                            }),
                    );
                  },
                ),
              ),
            if (selectedRecipient != null) ...[
              const SizedBox(height: 12),
              TextField(
                controller: amount,
                enabled: !sending,
                keyboardType: const TextInputType.numberWithOptions(
                  decimal: true,
                ),
                decoration: const InputDecoration(
                  labelText: 'Montant à envoyer (FCFA)',
                ),
              ),
            ],
            if (error != null) ...[
              const SizedBox(height: 10),
              Text(error!, style: const TextStyle(color: red)),
            ],
          ],
        ),
      ),
    ),
    actions: [
      TextButton(
        onPressed: sending ? null : () => Navigator.pop(context, false),
        child: const Text('Annuler'),
      ),
      if (selectedRecipient != null)
        FilledButton(
          onPressed: sending ? null : transfer,
          style: FilledButton.styleFrom(backgroundColor: green),
          child: sending
              ? const SizedBox(
                  width: 18,
                  height: 18,
                  child: CircularProgressIndicator(strokeWidth: 2),
                )
              : const Text('Envoyer'),
        ),
    ],
  );
}
