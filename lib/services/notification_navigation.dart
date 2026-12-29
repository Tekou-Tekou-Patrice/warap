import 'package:flutter/material.dart';

import '../pages/ambassador_management_page.dart';
import '../pages/ambassador_proposals_page.dart';
import '../pages/ambassador_space_page.dart';
import '../pages/applications_page.dart';
import '../pages/chat_room_page.dart';
import '../pages/company_events_page.dart';
import '../pages/responses_page.dart';

class NotificationNavigation {
  static Future<void> open({
    required BuildContext context,
    required String userId,
    required String type,
    required Map<String, dynamic> data,
    required String title,
    required String message,
  }) async {
    final page = switch (type) {
      'MESSAGE' => _messagePage(data, userId),
      'CANDIDATURE' => ResponsesPage(userId: userId),
      'CANDIDATURE_STATUS' => ApplicationsPage(userId: userId),
      'AMBASSADOR_INVITATION' => AmbassadorProposalsPage(userId: userId),
      'AMBASSADOR_RESPONSE' => AmbassadorManagementPage(
        entrepriseUserId: userId,
      ),
      'AMBASSADOR_COMMISSION' => AmbassadorSpacePage(userId: userId),
      'EVENT_REGISTRATION' => CompanyEventsPage(companyUserId: userId),
      _ => null,
    };
    if (page == null) {
      await showDialog<void>(
        context: context,
        builder: (dialogContext) => AlertDialog(
          title: Text(title),
          content: Text(message),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(dialogContext),
              child: const Text('Fermer'),
            ),
          ],
        ),
      );
      return;
    }
    await Navigator.of(
      context,
    ).push(MaterialPageRoute<void>(builder: (_) => page));
  }

  static Widget? _messagePage(Map<String, dynamic> data, String userId) {
    final senderId = data['senderId']?.toString();
    final productId = data['productId']?.toString();
    if (senderId == null ||
        senderId.isEmpty ||
        productId == null ||
        productId.isEmpty) {
      return null;
    }
    return ChatRoomPage(
      userId: userId,
      otherUserId: senderId,
      productId: productId,
      title: 'Discussion produit',
    );
  }
}
