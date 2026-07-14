//seia_ide/lib/widgets/alert_banner.dart
import 'package:flutter/material.dart';
import '../models/contract.dart';

/// Bannière d'alertes de sécurité (comme dmesg sous Linux)
class AlertBanner extends StatelessWidget {
  final List<SecurityAlert> alerts;

  const AlertBanner({super.key, required this.alerts});

  @override
  Widget build(BuildContext context) {
    if (alerts.isEmpty) {
      return const SizedBox.shrink();
    }

    final criticalAlerts = alerts
        .where((a) => a.severity == 'critical')
        .toList();
    final hasCritical = criticalAlerts.isNotEmpty;

    return Container(
      margin: const EdgeInsets.all(8.0),
      padding: const EdgeInsets.all(12.0),
      decoration: BoxDecoration(
        color: hasCritical ? Colors.red[50] : Colors.amber[50],
        border: Border.all(
          color: hasCritical ? Colors.red : Colors.amber,
          width: 2.0,
        ),
        borderRadius: BorderRadius.circular(8.0),
        boxShadow: [
          BoxShadow(
            color: Colors.black12,
            blurRadius: 4.0,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(
            hasCritical
                ? '⚠️  ${criticalAlerts.length} ERREUR(S) CRITIQUE(S)'
                : 'ℹ️  ${alerts.length} Avertissement(s)',
            style: TextStyle(
              color: hasCritical ? Colors.red[800] : Colors.amber[800],
              fontWeight: FontWeight.bold,
              fontSize: 16,
            ),
          ),
          const SizedBox(height: 8),
          ...alerts
              .take(5)
              .map(
                (alert) => Padding(
                  padding: const EdgeInsets.only(bottom: 4.0),
                  child: Text(
                    '• [${alert.code}] ${alert.message}',
                    style: TextStyle(
                      color: alert.severity == 'critical'
                          ? Colors.red[700]
                          : Colors.amber[700],
                      fontSize: 14,
                    ),
                  ),
                ),
              ),
          if (alerts.length > 5)
            Padding(
              padding: const EdgeInsets.only(top: 4.0),
              child: Text(
                '+ ${alerts.length - 5} autre(s) alerte(s)',
                style: TextStyle(color: Colors.grey[600], fontSize: 12),
              ),
            ),
        ],
      ),
    );
  }
}

