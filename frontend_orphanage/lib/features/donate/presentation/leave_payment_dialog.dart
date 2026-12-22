import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/strings/app_strings.dart';
import '../../../core/theme/app_text_styles.dart';
import '../state/donation_flow_notifier.dart';

/// Asks "Un paiement est en cours… Quitter ?". True when the donor leaves.
Future<bool> confirmLeavePayment(BuildContext context) async {
  final leave = await showDialog<bool>(
    context: context,
    builder: (context) => AlertDialog(
      title: Text(AppStrings.leaveTitle, style: AppTextStyles.sectionTitle),
      content: Text(AppStrings.leaveMessage, style: AppTextStyles.body),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(context).pop(false),
          child: Text(AppStrings.stay.toUpperCase()),
        ),
        ElevatedButton(
          onPressed: () => Navigator.of(context).pop(true),
          child: Text(AppStrings.leave.toUpperCase()),
        ),
      ],
    ),
  );
  return leave ?? false;
}

/// go_router `onExit` for /donate: lets the donor leave freely, except
/// while a payment is waiting for confirmation.
Future<bool> canLeaveDonatePage(BuildContext context) async {
  final container = ProviderScope.containerOf(context, listen: false);
  if (!container.read(donationFlowProvider).isPaymentInProgress) return true;
  if (!context.mounted) return true;
  final leave = await confirmLeavePayment(context);
  if (leave) container.read(donationFlowProvider.notifier).cancelPayment();
  return leave;
}
