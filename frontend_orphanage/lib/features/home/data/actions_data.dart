import 'package:flutter/foundation.dart';

import '../../../core/config/app_assets.dart';

/// One "action" of the restaurant (a distribution, a purchase...).
@immutable
class RecentAction {
  const RecentAction({
    required this.title,
    required this.date,
    required this.summary,
    required this.imageAsset,
    required this.imageLabel,
  });

  final String title;
  final DateTime date;

  /// One line of text.
  final String summary;
  final String imageAsset;

  /// Description of the image for screen readers.
  final String imageLabel;
}

/// Static content for now; it will come from the API (admin area) later,
/// which is why it lives in data/ and not in core/strings.
final List<RecentAction> recentActions = [
  RecentAction(
    title: 'Distribution de Noël',
    date: DateTime(2026, 12, 20),
    summary: '320 assiettes de riz sauce tomate servies en une journée.',
    imageAsset: AppAssets.actionRice,
    imageLabel: 'Une assiette de riz sauce tomate',
  ),
  RecentAction(
    title: 'Cuisine rénovée',
    date: DateTime(2026, 12, 12),
    summary: 'De nouveaux fourneaux pour cuisiner plus vite et plus propre.',
    imageAsset: AppAssets.actionKitchen,
    imageLabel: 'Des plats en préparation dans la cuisine',
  ),
  RecentAction(
    title: 'Repas du dimanche',
    date: DateTime(2026, 12, 7),
    summary: 'Trois orphelinats de Yaoundé servis chaque dimanche midi.',
    imageAsset: AppAssets.actionServing,
    imageLabel: 'Des assiettes servies sur une table',
  ),
  RecentAction(
    title: 'Achats au marché',
    date: DateTime(2026, 11, 29),
    summary: 'Riz, huile et légumes achetés chez les producteurs locaux.',
    imageAsset: AppAssets.actionMarket,
    imageLabel: 'Un plat de sauce préparé avec des produits du marché',
  ),
];
