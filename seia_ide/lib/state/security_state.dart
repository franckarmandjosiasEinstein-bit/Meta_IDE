//seia_ide/lib/state/security_state.dart
import 'package:flutter/material.dart';
import '../models/contract.dart';

/// État de sécurité (comme systemd pour la validation)
class SecurityState extends ChangeNotifier {
  List<SecurityAlert> _alerts = [];
  bool _isValid = true;

  List<SecurityAlert> get alerts => List.unmodifiable(_alerts);
  bool get isValid => _isValid;

  /// Met à jour les alertes
  void updateAlerts(List<SecurityAlert> newAlerts) {
    _alerts = newAlerts;
    _isValid = !_alerts.any((a) => a.severity == 'critical');
    notifyListeners();
  }

  /// Ajoute une alerte
  void addAlert(SecurityAlert alert) {
    _alerts.add(alert);
    _isValid = !_alerts.any((a) => a.severity == 'critical');
    notifyListeners();
  }

  /// Supprime une alerte
  void removeAlert(SecurityAlert alert) {
    _alerts.remove(alert);
    _isValid = !_alerts.any((a) => a.severity == 'critical');
    notifyListeners();
  }

  /// Vérifie si le schéma est valide pour la compilation
  bool canCompile() => _isValid;

  /// Récupère les alertes critiques
  List<SecurityAlert> get criticalAlerts =>
      _alerts.where((a) => a.severity == 'critical').toList();

  /// Récupère les alertes par code
  List<SecurityAlert> getAlertsByCode(String code) =>
      _alerts.where((a) => a.code == code).toList();
}
