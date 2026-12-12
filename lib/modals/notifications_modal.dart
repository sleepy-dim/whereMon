import 'package:flutter/material.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:provider/provider.dart';

import '../state/app_state.dart';
import '../theme/app_theme.dart';
import '../utils/formatters.dart';

Future<void> showNotificationsModal({
  required BuildContext context,
  required AppPalette palette,
}) {
  return showDialog(
    context: context,
    builder: (ctx) => _NotificationsDialog(palette: palette),
  );
}

class _NotificationsDialog extends StatefulWidget {
  final AppPalette palette;
  const _NotificationsDialog({required this.palette});

  @override
  State<_NotificationsDialog> createState() => _NotificationsDialogState();
}

class _NotificationsDialogState extends State<_NotificationsDialog> {
  String _tab = 'warnings'; // 'warnings' | 'general'

  @override
  Widget build(BuildContext context) {
    final state = context.watch<AppState>();
    final notifications = state.notificationLog;
    final warnings = notifications
        .where((n) => n.type == 'alert' || n.type == 'debt')
        .toList();
    final general = notifications.where((n) => n.type == 'success').toList();

    return Dialog(
      backgroundColor: widget.palette.card,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
      child: ConstrainedBox(
        constraints: BoxConstraints(
          maxHeight: MediaQuery.of(context).size.height * 0.65,
        ),
        child: Padding(
          padding: const EdgeInsets.all(20),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Notifications',
                        style: TextStyle(
                          color: widget.palette.text,
                          fontSize: 18,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                      if (notifications.any((n) => !n.isRead))
                        GestureDetector(
                          onTap: state.markAllNotificationsAsRead,
                          child: Text(
                            'Mark all as read',
                            style: TextStyle(
                              color: widget.palette.primary,
                              fontSize: 12,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                        ),
                    ],
                  ),
                  IconButton(
                    onPressed: () => Navigator.of(context).pop(),
                    icon: Icon(LucideIcons.x, color: widget.palette.text),
                  ),
                ],
              ),
              Divider(color: widget.palette.border),
              const SizedBox(height: 8),
              Row(
                children: [
                  Expanded(
                    child: GestureDetector(
                      onTap: () => setState(() => _tab = 'warnings'),
                      child: Container(
                        padding: const EdgeInsets.symmetric(vertical: 8),
                        decoration: BoxDecoration(
                          color: _tab == 'warnings'
                              ? widget.palette.danger.withValues(alpha: 0.15)
                              : widget.palette.card,
                          borderRadius: BorderRadius.circular(10),
                          border: Border.all(
                            color: _tab == 'warnings'
                                ? widget.palette.danger
                                : widget.palette.border,
                          ),
                        ),
                        alignment: Alignment.center,
                        child: Text(
                          'Warnings${warnings.isNotEmpty ? ' (${warnings.length})' : ''}',
                          style: TextStyle(
                            color: _tab == 'warnings'
                                ? widget.palette.danger
                                : widget.palette.textSecondary,
                            fontWeight: FontWeight.bold,
                            fontSize: 12,
                          ),
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: GestureDetector(
                      onTap: () => setState(() => _tab = 'general'),
                      child: Container(
                        padding: const EdgeInsets.symmetric(vertical: 8),
                        decoration: BoxDecoration(
                          color: _tab == 'general'
                              ? widget.palette.success.withValues(alpha: 0.15)
                              : widget.palette.card,
                          borderRadius: BorderRadius.circular(10),
                          border: Border.all(
                            color: _tab == 'general'
                                ? widget.palette.success
                                : widget.palette.border,
                          ),
                        ),
                        alignment: Alignment.center,
                        child: Text(
                          '📣 General${general.isNotEmpty ? ' (${general.length})' : ''}',
                          style: TextStyle(
                            color: _tab == 'general'
                                ? widget.palette.success
                                : widget.palette.textSecondary,
                            fontWeight: FontWeight.bold,
                            fontSize: 12,
                          ),
                        ),
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 12),
              Expanded(
                child: ListView(
                  shrinkWrap: true,
                  children: _tab == 'warnings'
                      ? (warnings.isEmpty
                            ? [
                                Padding(
                                  padding: const EdgeInsets.all(20),
                                  child: Text(
                                    'No warnings 🎉',
                                    textAlign: TextAlign.center,
                                    style: TextStyle(
                                      color: widget.palette.textSecondary,
                                    ),
                                  ),
                                ),
                              ]
                            : warnings.map((n) {
                                final color = n.type == 'debt'
                                    ? Colors.orange
                                    : widget.palette.danger;
                                return GestureDetector(
                                  onTap: () =>
                                      state.markNotificationAsRead(n.id),
                                  child: Opacity(
                                    opacity: n.isRead ? 0.6 : 1,
                                    child: Container(
                                      margin: const EdgeInsets.only(bottom: 8),
                                      padding: const EdgeInsets.all(12),
                                      decoration: BoxDecoration(
                                        color: color.withValues(alpha: 0.12),
                                        borderRadius: BorderRadius.circular(12),
                                        border: Border(
                                          left: BorderSide(
                                            color: color,
                                            width: 3,
                                          ),
                                        ),
                                      ),
                                      child: Row(
                                        children: [
                                          Container(
                                            width: 30,
                                            height: 30,
                                            decoration: BoxDecoration(
                                              color: color,
                                              shape: BoxShape.circle,
                                            ),
                                            alignment: Alignment.center,
                                            child: const Icon(
                                              LucideIcons.alertTriangle,
                                              size: 14,
                                              color: Colors.white,
                                            ),
                                          ),
                                          const SizedBox(width: 10),
                                          Expanded(
                                            child: Column(
                                              crossAxisAlignment:
                                                  CrossAxisAlignment.start,
                                              children: [
                                                Text(
                                                  n.title,
                                                  style: TextStyle(
                                                    color: widget.palette.text,
                                                    fontWeight: FontWeight.w600,
                                                    fontSize: 13,
                                                  ),
                                                ),
                                                Text(
                                                  '${n.date}${n.amount > 0 ? ' • ${formatCurrency(n.amount, state.settings.currency)}' : ''}',
                                                  style: TextStyle(
                                                    color: widget
                                                        .palette
                                                        .textSecondary,
                                                    fontSize: 11,
                                                  ),
                                                ),
                                              ],
                                            ),
                                          ),
                                        ],
                                      ),
                                    ),
                                  ),
                                );
                              }).toList())
                      : (general.isEmpty
                            ? [
                                Padding(
                                  padding: const EdgeInsets.all(20),
                                  child: Text(
                                    'No activity yet',
                                    textAlign: TextAlign.center,
                                    style: TextStyle(
                                      color: widget.palette.textSecondary,
                                    ),
                                  ),
                                ),
                              ]
                            : general.map((n) {
                                return ListTile(
                                  onTap: () =>
                                      state.markNotificationAsRead(n.id),
                                  leading: CircleAvatar(
                                    radius: 15,
                                    backgroundColor: widget.palette.success,
                                    child: const Icon(
                                      LucideIcons.checkCircle2,
                                      size: 14,
                                      color: Colors.white,
                                    ),
                                  ),
                                  title: Text(
                                    n.title,
                                    style: TextStyle(
                                      color: widget.palette.text,
                                      fontSize: 13,
                                    ),
                                  ),
                                  subtitle: Text(
                                    '${n.date}${n.amount > 0 ? ' • ${formatCurrency(n.amount, state.settings.currency)}' : ''}',
                                    style: TextStyle(
                                      color: widget.palette.textSecondary,
                                      fontSize: 11,
                                    ),
                                  ),
                                );
                              }).toList()),
                ),
              ),
              if (_tab == 'general' && general.isNotEmpty)
                TextButton(
                  onPressed: state.clearNotificationHistory,
                  child: Text(
                    'Clear History',
                    style: TextStyle(
                      color: widget.palette.danger,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }
}
