import 'package:flutter/material.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import '../theme/app_theme.dart';

Future<void> showHelpModal({
  required BuildContext context,
  required VoidCallback onOpenTutorial,
  required AppPalette palette,
}) {
  return showModalBottomSheet(
    context: context,
    isScrollControlled: true,
    backgroundColor: Colors.transparent,
    builder: (ctx) => _HelpSheet(
      onOpenTutorial: onOpenTutorial,
      palette: palette,
    ),
  );
}

class _HelpSheet extends StatefulWidget {
  final VoidCallback onOpenTutorial;
  final AppPalette palette;

  const _HelpSheet({required this.onOpenTutorial, required this.palette});

  @override
  State<_HelpSheet> createState() => _HelpSheetState();
}

class _HelpSheetState extends State<_HelpSheet> {
  String? _expandedId;

  static const _topics = [
    (
      'getting-started',
      'Getting Started',
      'Welcome to the app! You can track your daily expenses and income. Tap the "+" button on the Home screen to log a new transaction.',
    ),
    (
      'accounts-wallets',
      'Accounts & Wallets',
      'You can manage separate balances across various accounts (like Cash, Bank, Credit Card). Enable this in Settings > Capabilities. When adding a transaction, you can select its associated account or perform a "Transfer" between accounts.',
    ),
    (
      'smart-tags',
      'Smart Tags & Filtering',
      'Include hashtags (e.g., #Vacation) in your transaction notes. On the Home screen, a list of your tags will automatically appear below your balance, allowing you to instantly filter your records.',
    ),
    (
      'heat-map',
      'Interactive Heat-Map',
      'Tap the calendar icon on the Home screen to see the Heat-Map Calendar. Days are color-coded based on the intensity of your spending (red) or income (green). Tap any day to see its detailed transactions.',
    ),
    (
      'receipt-ocr',
      'Receipt Attachments',
      'When adding an Expense, you can attach a photo of your receipt from the camera or gallery for record keeping.',
    ),
    (
      'bill-split',
      'Bill-Splitting & Debt',
      'Tap the "Divide" icon on the Home screen to split a bill. When saving a person\'s share, toggle "Add to Debt Tracker" to automatically track who owes you money in the Me tab.',
    ),
    (
      'budgets-alerts',
      'Budgets & Smart Alerts',
      'Set monthly limits in Monthly Budgets. The app alerts you when your spending approaches your configured thresholds (e.g. 50%, 75%, 90%).',
    ),
    (
      'health-score',
      'Financial Health Score',
      'The widget grades your financial habits based on your savings rate, budget adherence, debt ratio, and emergency balance.',
    ),
  ];

  @override
  Widget build(BuildContext context) {
    return Container(
      height: MediaQuery.of(context).size.height * 0.85,
      decoration: BoxDecoration(
        color: widget.palette.background,
        borderRadius: const BorderRadius.vertical(top: Radius.circular(24)),
      ),
      child: Column(
        children: [
          Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              border: Border(bottom: BorderSide(color: widget.palette.border)),
            ),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                GestureDetector(
                  onTap: () => Navigator.of(context).pop(),
                  child: Container(
                    padding: const EdgeInsets.all(8),
                    decoration: BoxDecoration(
                      color: widget.palette.border,
                      shape: BoxShape.circle,
                    ),
                    child: Icon(LucideIcons.x,
                        size: 20, color: widget.palette.text),
                  ),
                ),
                Text(
                  'Help & Support',
                  style: TextStyle(
                    color: widget.palette.text,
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
                Row(
                  children: [
                    Icon(LucideIcons.bookOpen,
                        size: 18, color: widget.palette.primary),
                    const SizedBox(width: 8),
                    Text(
                      'APP TUTORIAL & FEATURES',
                      style: TextStyle(
                        color: widget.palette.text,
                        fontSize: 15,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 16),
                for (final topic in _topics)
                  Container(
                    margin: const EdgeInsets.only(bottom: 8),
                    decoration: BoxDecoration(
                      color: widget.palette.card,
                      borderRadius: BorderRadius.circular(12),
                      border: Border.all(color: widget.palette.border),
                    ),
                    child: Column(
                      children: [
                        ListTile(
                          title: Text(
                            topic.$2,
                            style: TextStyle(
                              color: widget.palette.text,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                          trailing: Icon(
                            _expandedId == topic.$1
                                ? LucideIcons.chevronUp
                                : LucideIcons.chevronDown,
                            size: 20,
                            color: widget.palette.textSecondary,
                          ),
                          onTap: () => setState(() {
                            _expandedId =
                                _expandedId == topic.$1 ? null : topic.$1;
                          }),
                        ),
                        if (_expandedId == topic.$1)
                          Padding(
                            padding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
                            child: Text(
                              topic.$3,
                              style: TextStyle(
                                color: widget.palette.textSecondary,
                                height: 1.45,
                              ),
                            ),
                          ),
                      ],
                    ),
                  ),
                const SizedBox(height: 24),
                ElevatedButton.icon(
                  onPressed: () {
                    Navigator.of(context).pop();
                    widget.onOpenTutorial();
                  },
                  icon: const Icon(LucideIcons.play, color: Colors.black),
                  label: const Text(
                    'Re-watch App Tutorial',
                    style: TextStyle(
                      color: Colors.black,
                      fontWeight: FontWeight.bold,
                      fontSize: 16,
                    ),
                  ),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: widget.palette.primary,
                    padding: const EdgeInsets.symmetric(vertical: 16),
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
}

class OnboardingOverlay extends StatefulWidget {
  final VoidCallback onFinish;
  final VoidCallback onSkip;
  final AppPalette palette;

  const OnboardingOverlay({
    super.key,
    required this.onFinish,
    required this.onSkip,
    required this.palette,
  });

  @override
  State<OnboardingOverlay> createState() => _OnboardingOverlayState();
}

class _OnboardingOverlayState extends State<OnboardingOverlay> {
  final _controller = PageController();
  int _index = 0;

  late final List<({String title, String desc, IconData icon, Color color})>
      _steps = [
    (
      title: 'Welcome to Where Money',
      desc:
          "The ultimate tool for financial clarity. We'll help you track every dollar, reach your goals, and master your spending habits.",
      icon: LucideIcons.activity,
      color: widget.palette.primary,
    ),
    (
      title: 'Precision Tracking',
      desc:
          'Log Expenses, Income, or Transfers with a single tap. Attach receipt photos to your records for stress-free record keeping.',
      icon: LucideIcons.plus,
      color: const Color(0xFFFF6B6B),
    ),
    (
      title: 'Custom Categories',
      desc:
          'Personalize your experience by adding custom categories with 100+ icons and vibrant colors.',
      icon: LucideIcons.layoutGrid,
      color: const Color(0xFF4ECDC4),
    ),
    (
      title: 'Adaptive Budgets',
      desc:
          'Set monthly limits for any category and get alerts when you hit 50%, 75%, and 90% of your budget.',
      icon: LucideIcons.pieChart,
      color: const Color(0xFFFFD700),
    ),
    (
      title: 'Recurring Automation',
      desc:
          'Set up Recurring Profiles for rent, subscriptions, or salary, and let us handle the rest.',
      icon: LucideIcons.calendar,
      color: const Color(0xFFA29BFE),
    ),
    (
      title: 'Smart Bill Splitting',
      desc:
          'Easily divide costs with friends and automatically add balances to the Debt Tracker.',
      icon: LucideIcons.divide,
      color: const Color(0xFFFD79A8),
    ),
    (
      title: 'Accounts & Portfolio',
      desc:
          'Manage multiple Wallets (Cash, Bank, Credit) and track Assets like Stocks, Crypto, or Gold.',
      icon: LucideIcons.creditCard,
      color: const Color(0xFFFAB1A0),
    ),
    (
      title: 'AI Dictation & Smart Input',
      desc:
          'Speak or type natural phrases like "Lunch 25" or ask "How much did I spend on food this month?".',
      icon: LucideIcons.zap,
      color: const Color(0xFF81ECEC),
    ),
    (
      title: "You're Ready!",
      desc:
          'Customize your settings, and open Account to connect Google for cloud backup. This guide is always available in Help.',
      icon: LucideIcons.checkCircle2,
      color: widget.palette.primary,
    ),
  ];

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final current = _steps[_index];
    return Scaffold(
      backgroundColor: widget.palette.background,
      body: SafeArea(
        child: Column(
          children: [
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 12),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  TextButton(
                    onPressed: widget.onSkip,
                    child: Text(
                      'Skip',
                      style: TextStyle(
                        color: widget.palette.textSecondary,
                        fontSize: 16,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
                  Row(
                    children: List.generate(_steps.length, (i) {
                      final active = i == _index;
                      return AnimatedContainer(
                        duration: const Duration(milliseconds: 200),
                        width: active ? 20 : 8,
                        height: 8,
                        margin: const EdgeInsets.symmetric(horizontal: 3),
                        decoration: BoxDecoration(
                          color: active ? current.color : widget.palette.border,
                          borderRadius: BorderRadius.circular(4),
                        ),
                      );
                    }),
                  ),
                  const SizedBox(width: 48),
                ],
              ),
            ),
            Expanded(
              child: PageView.builder(
                controller: _controller,
                itemCount: _steps.length,
                onPageChanged: (i) => setState(() => _index = i),
                itemBuilder: (_, i) {
                  final step = _steps[i];
                  return Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 36),
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Container(
                          width: 180,
                          height: 180,
                          decoration: BoxDecoration(
                            color: Colors.white.withValues(alpha: 0.05),
                            shape: BoxShape.circle,
                          ),
                          alignment: Alignment.center,
                          child: i == 0
                              ? ClipOval(
                                  child: Image.asset(
                                    'assets/images/logo.png',
                                    width: 180,
                                    height: 180,
                                    fit: BoxFit.cover,
                                  ),
                                )
                              : Icon(step.icon, size: 78, color: step.color),
                        ),
                        const SizedBox(height: 36),
                        Text(
                          step.title,
                          textAlign: TextAlign.center,
                          style: TextStyle(
                            color: widget.palette.text,
                            fontSize: 26,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                        const SizedBox(height: 16),
                        Text(
                          step.desc,
                          textAlign: TextAlign.center,
                          style: TextStyle(
                            color: widget.palette.textSecondary,
                            fontSize: 16,
                            height: 1.5,
                          ),
                        ),
                      ],
                    ),
                  );
                },
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(30, 0, 30, 32),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  if (_index > 0)
                    IconButton(
                      onPressed: () => _controller.previousPage(
                        duration: const Duration(milliseconds: 250),
                        curve: Curves.easeOut,
                      ),
                      style: IconButton.styleFrom(
                        side: BorderSide(color: widget.palette.border),
                        fixedSize: const Size(52, 52),
                      ),
                      icon: Icon(LucideIcons.chevronLeft,
                          color: widget.palette.text),
                    )
                  else
                    const SizedBox(width: 52),
                  ElevatedButton.icon(
                    onPressed: () {
                      if (_index < _steps.length - 1) {
                        _controller.nextPage(
                          duration: const Duration(milliseconds: 250),
                          curve: Curves.easeOut,
                        );
                      } else {
                        widget.onFinish();
                      }
                    },
                    icon: const SizedBox.shrink(),
                    label: Row(
                      children: [
                        Text(
                          _index == _steps.length - 1
                              ? 'Get Started'
                              : 'Next',
                          style: const TextStyle(
                            color: Colors.black,
                            fontSize: 17,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                        if (_index < _steps.length - 1) ...[
                          const SizedBox(width: 6),
                          const Icon(LucideIcons.chevronRight,
                              size: 20, color: Colors.black),
                        ],
                      ],
                    ),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: current.color,
                      padding: const EdgeInsets.symmetric(
                          horizontal: 28, vertical: 16),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(28),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
