import 'package:flutter/material.dart';

import '../models/prayer.dart';

/// One icon and color for each status, the same on every screen. The icons are
/// different too, so the user does not need to see the colors.
({IconData icon, Color color}) statusStyle(
  BuildContext context,
  PrayerStatus? status,
) {
  final colors = Theme.of(context).colorScheme;
  return switch (status) {
    PrayerStatus.offered => (icon: Icons.check_circle, color: colors.primary),
    PrayerStatus.missed => (icon: Icons.cancel, color: colors.error),
    PrayerStatus.qazaDone => (icon: Icons.restore, color: colors.tertiary),
    null => (icon: Icons.radio_button_unchecked, color: colors.outline),
  };
}
