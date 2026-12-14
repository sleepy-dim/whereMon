import 'package:flutter/material.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../models/types.dart';
import '../services/groq_assistant_service.dart';
import '../theme/app_theme.dart';

Future<void> showSettingsModal({
  required BuildContext context,
  required AppSettings settings,
  required List<Category> categories,
  required ValueChanged<AppSettings> onUpdateSettings,
  required VoidCallback onClearData,
  required VoidCallback onExportCsv,
  required VoidCallback onExportPdf,
  required VoidCallback onOpenHelp,
  required AppPalette palette,
}) {
  return showModalBottomSheet(
    context: context,
    isScrollControlled: true,
    backgroundColor: Colors.transparent,
    builder: (ctx) => _SettingsSheet(
      settings: settings,
      categories: categories,
      onUpdateSettings: onUpdateSettings,
      onClearData: onClearData,
      onExportCsv: onExportCsv,
      onExportPdf: onExportPdf,
      onOpenHelp: onOpenHelp,
      palette: palette,
    ),
  );
}

class _SettingsSheet extends StatefulWidget {
  final AppSettings settings;
  final List<Category> categories;
  final ValueChanged<AppSettings> onUpdateSettings;
  final VoidCallback onClearData;
  final VoidCallback onExportCsv;
  final VoidCallback onExportPdf;
  final VoidCallback onOpenHelp;
  final AppPalette palette;

  const _SettingsSheet({
    required this.settings,
    required this.categories,
    required this.onUpdateSettings,
    required this.onClearData,
    required this.onExportCsv,
    required this.onExportPdf,
    required this.onOpenHelp,
    required this.palette,
  });

  @override
  State<_SettingsSheet> createState() => _SettingsSheetState();
}

class _SettingsSheetState extends State<_SettingsSheet> {
  late AppSettings _local;
  late TextEditingController _thresholdsController;
  final TextEditingController _groqApiKeyController = TextEditingController();
  bool _hasGroqApiKey = false;
  bool _isVerifyingGroqKey = false;
  bool _groqStatusIsError = false;
  String? _groqStatus;

  @override
  void initState() {
    super.initState();
    _local = widget.settings;
    _thresholdsController = TextEditingController(
      text: _local.budgetAlertThresholds.join(','),
    );
    _loadGroqApiKeyStatus();
  }

  @override
  void dispose() {
    _thresholdsController.dispose();
    _groqApiKeyController.dispose();
    super.dispose();
  }

  void _update(AppSettings next) {
    setState(() => _local = next);
    widget.onUpdateSettings(next);
  }

  Future<void> _loadGroqApiKeyStatus() async {
    try {
      final hasKey = await GroqAssistantService.instance.hasApiKey();
      if (!mounted) return;
      final consentWithoutKey = !hasKey && _local.enableGroqAssistant;
      if (consentWithoutKey) {
        _update(_local.copyWith(enableGroqAssistant: false));
      }
      setState(() {
        _hasGroqApiKey = hasKey;
        _groqStatus = hasKey
            ? 'A key is saved securely on this device.'
            : consentWithoutKey
            ? 'A saved key is required; Groq AI is disabled.'
            : null;
      });
    } on GroqAssistantException catch (error) {
      if (!mounted) return;
      setState(() {
        _groqStatus = error.message;
        _groqStatusIsError = true;
      });
    }
  }

  Future<void> _verifyAndSaveGroqApiKey() async {
    if (_isVerifyingGroqKey) return;
    setState(() {
      _isVerifyingGroqKey = true;
      _groqStatus = null;
      _groqStatusIsError = false;
    });

    try {
      final enteredKey = _groqApiKeyController.text.trim();
      if (enteredKey.isEmpty) {
        await GroqAssistantService.instance.verifySavedApiKey();
      } else {
        await GroqAssistantService.instance.verifyApiKey(enteredKey);
        await GroqAssistantService.instance.saveApiKey(enteredKey);
        _groqApiKeyController.clear();
      }
      if (!mounted) return;
      setState(() {
        _hasGroqApiKey = true;
        _groqStatus =
            'Key verified and saved securely. Enable Groq AI above to use it.';
      });
    } on GroqAssistantException catch (error) {
      if (!mounted) return;
      setState(() {
        _groqStatus = error.message;
        _groqStatusIsError = true;
      });
    } finally {
      if (mounted) setState(() => _isVerifyingGroqKey = false);
    }
  }

  Future<void> _removeGroqApiKey() async {
    try {
      await GroqAssistantService.instance.deleteApiKey();
      if (!mounted) return;
      _update(_local.copyWith(enableGroqAssistant: false));
      setState(() {
        _hasGroqApiKey = false;
        _groqStatus = 'Saved Groq API key removed.';
        _groqStatusIsError = false;
      });
    } on GroqAssistantException catch (error) {
      if (!mounted) return;
      setState(() {
        _groqStatus = error.message;
        _groqStatusIsError = true;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final palette = AppPalette.of(_local.theme);

    return Container(
      height: MediaQuery.of(context).size.height * 0.9,
      decoration: BoxDecoration(
        color: palette.background,
        borderRadius: const BorderRadius.vertical(top: Radius.circular(24)),
      ),
      child: Column(
        children: [
          Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              border: Border(bottom: BorderSide(color: palette.border)),
            ),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                GestureDetector(
                  onTap: () => Navigator.of(context).pop(),
                  child: Container(
                    padding: const EdgeInsets.all(8),
                    decoration: BoxDecoration(
                      color: palette.border,
                      shape: BoxShape.circle,
                    ),
                    child: Icon(LucideIcons.x, size: 20, color: palette.text),
                  ),
                ),
                Text(
                  'Settings',
                  style: TextStyle(
                    color: palette.text,
                    fontSize: 18,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                const SizedBox(width: 40),
              ],
            ),
          ),
          Expanded(
            child: ListView(
              padding: const EdgeInsets.all(20),
              children: [
                _sectionTitle(
                  _local.theme == 'dark' ? LucideIcons.moon : LucideIcons.sun,
                  'Appearance',
                  palette,
                ),
                _switchRow(
                  'Dark Mode',
                  'Switch between dark and light themes.',
                  _local.theme == 'dark',
                  (v) => _update(_local.copyWith(theme: v ? 'dark' : 'light')),
                  palette,
                ),
                const SizedBox(height: 24),
                _sectionTitle(LucideIcons.dollarSign, 'Currency', palette),
                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: CurrencyCode.values.map((curr) {
                    final selected = _local.currency == curr;
                    return GestureDetector(
                      onTap: () => _update(_local.copyWith(currency: curr)),
                      child: Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 14,
                          vertical: 10,
                        ),
                        decoration: BoxDecoration(
                          color: selected ? palette.primary : palette.card,
                          borderRadius: BorderRadius.circular(10),
                          border: Border.all(
                            color: selected ? palette.primary : palette.border,
                          ),
                        ),
                        child: Text(
                          curr.name,
                          style: TextStyle(
                            color: selected
                                ? Colors.black
                                : palette.textSecondary,
                            fontWeight: FontWeight.bold,
                            fontSize: 12,
                          ),
                        ),
                      ),
                    );
                  }).toList(),
                ),
                const SizedBox(height: 24),
                _sectionTitle(LucideIcons.zap, 'Capabilities', palette),
                _switchRow(
                  'Accounts & Wallets',
                  'Enable multi-wallet tracking and transfers.',
                  _local.enableWallets,
                  (v) => _update(_local.copyWith(enableWallets: v)),
                  palette,
                ),
                _switchRow(
                  'Include Assets in Balance',
                  'Add tracked assets total to main dashboard balance.',
                  _local.enableAssetBalance,
                  (v) => _update(_local.copyWith(enableAssetBalance: v)),
                  palette,
                ),
                _switchRow(
                  'Show Search Bar',
                  'Show transaction search bar on Home screen.',
                  _local.showSearchBar,
                  (v) => _update(_local.copyWith(showSearchBar: v)),
                  palette,
                ),
                const SizedBox(height: 24),
                _sectionTitle(
                  LucideIcons.sparkles,
                  'Optional Groq AI',
                  palette,
                ),
                Text(
                  'Your key is stored securely on this device. If you enable '
                  'Groq AI, your question and category-level totals/budgets '
                  'are sent to Groq; transaction notes, IDs, and the full '
                  'ledger are not. '
                  'Groq usage may incur charges on your account. Budget changes '
                  'and transaction commands continue to run locally.',
                  style: TextStyle(
                    color: palette.textSecondary,
                    fontSize: 12,
                    height: 1.4,
                  ),
                ),
                const SizedBox(height: 12),
                TextField(
                  controller: _groqApiKeyController,
                  onChanged: (_) => setState(() {}),
                  obscureText: true,
                  autocorrect: false,
                  enableSuggestions: false,
                  style: TextStyle(color: palette.text),
                  decoration: InputDecoration(
                    hintText: _hasGroqApiKey
                        ? 'Saved key hidden; enter a new key to replace'
                        : 'Enter your Groq API key',
                    hintStyle: TextStyle(color: palette.textSecondary),
                    filled: true,
                    fillColor: palette.card,
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(10),
                      borderSide: BorderSide.none,
                    ),
                  ),
                ),
                const SizedBox(height: 8),
                Row(
                  children: [
                    Expanded(
                      child: OutlinedButton.icon(
                        onPressed: _isVerifyingGroqKey
                            ? null
                            : _verifyAndSaveGroqApiKey,
                        icon: _isVerifyingGroqKey
                            ? SizedBox(
                                width: 16,
                                height: 16,
                                child: CircularProgressIndicator(
                                  strokeWidth: 2,
                                  color: palette.primary,
                                ),
                              )
                            : Icon(
                                LucideIcons.keyRound,
                                size: 16,
                                color: palette.text,
                              ),
                        label: Text(
                          _hasGroqApiKey &&
                                  _groqApiKeyController.text.trim().isEmpty
                              ? 'Verify saved key'
                              : 'Verify & save key',
                          style: TextStyle(color: palette.text),
                        ),
                        style: OutlinedButton.styleFrom(
                          side: BorderSide(color: palette.border),
                          padding: const EdgeInsets.symmetric(vertical: 14),
                        ),
                      ),
                    ),
                    if (_hasGroqApiKey) ...[
                      const SizedBox(width: 8),
                      IconButton(
                        tooltip: 'Remove saved Groq API key',
                        onPressed: _removeGroqApiKey,
                        icon: Icon(LucideIcons.trash2, color: palette.danger),
                      ),
                    ],
                  ],
                ),
                if (_groqStatus != null) ...[
                  const SizedBox(height: 6),
                  Text(
                    _groqStatus!,
                    style: TextStyle(
                      color: _groqStatusIsError
                          ? palette.danger
                          : palette.textSecondary,
                      fontSize: 12,
                    ),
                  ),
                ],
                const SizedBox(height: 8),
                _switchRow(
                  'Use Groq AI for questions',
                  'Send assistant questions and summarized spending data to Groq.',
                  _local.enableGroqAssistant,
                  (enabled) {
                    if (enabled && !_hasGroqApiKey) {
                      setState(() {
                        _groqStatus = 'Save and verify a Groq API key first.';
                        _groqStatusIsError = true;
                      });
                      return;
                    }
                    _update(_local.copyWith(enableGroqAssistant: enabled));
                  },
                  palette,
                ),
                const SizedBox(height: 24),
                _sectionTitle(LucideIcons.bell, 'Notifications', palette),
                _switchRow(
                  'System Notifications',
                  'Allow notifications for goals, debts, and summaries.',
                  _local.enableSystemNotifications,
                  (v) => _update(_local.copyWith(enableSystemNotifications: v)),
                  palette,
                ),
                _switchRow(
                  'Persistent Quick-Add Bar',
                  'Show ongoing notification shortcut on Android.',
                  _local.enablePersistentNotification,
                  (v) =>
                      _update(_local.copyWith(enablePersistentNotification: v)),
                  palette,
                ),
                _switchRow(
                  'Debt Reminders',
                  'Schedule reminders for upcoming and overdue debts.',
                  _local.enableDebtReminders,
                  (v) => _update(_local.copyWith(enableDebtReminders: v)),
                  palette,
                ),
                const SizedBox(height: 12),
                Text(
                  'Budget Alert Thresholds (%)',
                  style: TextStyle(
                    color: palette.text,
                    fontWeight: FontWeight.w600,
                  ),
                ),
                const SizedBox(height: 6),
                TextField(
                  controller: _thresholdsController,
                  onChanged: (val) {
                    final parsed = val
                        .split(',')
                        .map((s) => int.tryParse(s.trim()))
                        .whereType<int>()
                        .toList();
                    if (parsed.isNotEmpty) {
                      _update(_local.copyWith(budgetAlertThresholds: parsed));
                    }
                  },
                  style: TextStyle(color: palette.text),
                  decoration: InputDecoration(
                    hintText: '50,75,90',
                    filled: true,
                    fillColor: palette.card,
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(10),
                      borderSide: BorderSide.none,
                    ),
                  ),
                ),
                const SizedBox(height: 24),
                _sectionTitle(LucideIcons.download, 'Data & Exports', palette),
                const SizedBox(height: 8),
                Row(
                  children: [
                    Expanded(
                      child: OutlinedButton.icon(
                        onPressed: widget.onExportCsv,
                        icon: Icon(
                          LucideIcons.fileSpreadsheet,
                          size: 16,
                          color: palette.text,
                        ),
                        label: Text(
                          'Export CSV',
                          style: TextStyle(color: palette.text),
                        ),
                        style: OutlinedButton.styleFrom(
                          side: BorderSide(color: palette.border),
                          padding: const EdgeInsets.symmetric(vertical: 14),
                        ),
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: OutlinedButton.icon(
                        onPressed: widget.onExportPdf,
                        icon: Icon(
                          LucideIcons.fileText,
                          size: 16,
                          color: palette.text,
                        ),
                        label: Text(
                          'Export PDF',
                          style: TextStyle(color: palette.text),
                        ),
                        style: OutlinedButton.styleFrom(
                          side: BorderSide(color: palette.border),
                          padding: const EdgeInsets.symmetric(vertical: 14),
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 16),
                OutlinedButton.icon(
                  onPressed: () {
                    Navigator.of(context).pop();
                    widget.onOpenHelp();
                  },
                  icon: Icon(
                    LucideIcons.helpCircle,
                    size: 18,
                    color: palette.primary,
                  ),
                  label: Text(
                    'Help & Tutorial',
                    style: TextStyle(color: palette.text),
                  ),
                  style: OutlinedButton.styleFrom(
                    side: BorderSide(color: palette.border),
                    padding: const EdgeInsets.symmetric(vertical: 14),
                  ),
                ),
                const SizedBox(height: 24),
                ElevatedButton.icon(
                  onPressed: () {
                    showDialog(
                      context: context,
                      builder: (dCtx) => AlertDialog(
                        backgroundColor: palette.card,
                        title: Text(
                          'Clear All Data',
                          style: TextStyle(color: palette.text),
                        ),
                        content: Text(
                          'Are you sure? This will delete all transactions, goals, debts, and custom categories.',
                          style: TextStyle(color: palette.textSecondary),
                        ),
                        actions: [
                          TextButton(
                            onPressed: () => Navigator.of(dCtx).pop(),
                            child: const Text('Cancel'),
                          ),
                          TextButton(
                            onPressed: () {
                              Navigator.of(dCtx).pop();
                              Navigator.of(context).pop();
                              widget.onClearData();
                            },
                            child: Text(
                              'Delete',
                              style: TextStyle(color: palette.danger),
                            ),
                          ),
                        ],
                      ),
                    );
                  },
                  icon: const Icon(LucideIcons.trash2, color: Colors.white),
                  label: const Text(
                    'Clear All Data',
                    style: TextStyle(
                      color: Colors.white,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: palette.danger,
                    padding: const EdgeInsets.symmetric(vertical: 14),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _sectionTitle(IconData icon, String title, AppPalette palette) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: Row(
        children: [
          Icon(icon, size: 18, color: palette.primary),
          const SizedBox(width: 8),
          Text(
            title.toUpperCase(),
            style: TextStyle(
              color: palette.text,
              fontSize: 13,
              fontWeight: FontWeight.bold,
              letterSpacing: 0.6,
            ),
          ),
        ],
      ),
    );
  }

  Widget _switchRow(
    String title,
    String subtitle,
    bool value,
    ValueChanged<bool> onChanged,
    AppPalette palette,
  ) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 14),
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: TextStyle(
                    color: palette.text,
                    fontSize: 15,
                    fontWeight: FontWeight.w500,
                  ),
                ),
                Text(
                  subtitle,
                  style: TextStyle(color: palette.textSecondary, fontSize: 12),
                ),
              ],
            ),
          ),
          Switch(
            value: value,
            onChanged: onChanged,
            activeThumbColor: Colors.white,
            activeTrackColor: palette.primary,
          ),
        ],
      ),
    );
  }
}
