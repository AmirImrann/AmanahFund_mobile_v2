import 'package:flutter/material.dart';

/// Colors taken from the AmanahFund website, so both look the same.
class AppColors {
  static const primary = Color(0xFF087F68);
  static const brandDark = Color(0xFF18332B);
  static const background = Color(0xFFF6F8F7);
  static const border = Color(0xFFE2E8F0);
  static const heading = Color(0xFF0F172A);
  static const text = Color(0xFF334155);
  static const muted = Color(0xFF64748B);
  static const tint = Color(0xFFF0FDFA);
  static const tintText = Color(0xFF115E59);
  static const danger = Color(0xFFB91C1C);
}

const _fieldRadius = BorderRadius.all(Radius.circular(8));

ThemeData buildAppTheme() {
  final scheme = ColorScheme.fromSeed(seedColor: AppColors.primary).copyWith(
    primary: AppColors.primary,
    onPrimary: Colors.white,
    surface: Colors.white,
    onSurface: AppColors.heading,
    error: AppColors.danger,
  );

  OutlineInputBorder border(Color color, [double width = 1]) {
    return OutlineInputBorder(
      borderRadius: _fieldRadius,
      borderSide: BorderSide(color: color, width: width),
    );
  }

  const buttonShape = RoundedRectangleBorder(borderRadius: _fieldRadius);
  const buttonText = TextStyle(
    fontFamily: 'DM Sans',
    fontSize: 15,
    fontWeight: FontWeight.w600,
  );

  return ThemeData(
    useMaterial3: true,
    colorScheme: scheme,
    fontFamily: 'DM Sans',
    scaffoldBackgroundColor: AppColors.background,
    dividerColor: AppColors.border,
    appBarTheme: const AppBarTheme(
      backgroundColor: Colors.white,
      surfaceTintColor: Colors.transparent,
      foregroundColor: AppColors.heading,
      elevation: 0,
      scrolledUnderElevation: 0,
      centerTitle: false,
      shape: Border(bottom: BorderSide(color: AppColors.border)),
      titleTextStyle: TextStyle(
        fontFamily: 'DM Sans',
        fontSize: 17,
        fontWeight: FontWeight.w600,
        color: AppColors.heading,
      ),
    ),
    inputDecorationTheme: InputDecorationTheme(
      filled: true,
      fillColor: Colors.white,
      hintStyle: const TextStyle(color: AppColors.muted),
      contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 14),
      border: border(const Color(0xFFCBD5E1)),
      enabledBorder: border(const Color(0xFFCBD5E1)),
      disabledBorder: border(AppColors.border),
      focusedBorder: border(AppColors.primary, 2),
      errorBorder: border(AppColors.danger),
      focusedErrorBorder: border(AppColors.danger, 2),
    ),
    filledButtonTheme: FilledButtonThemeData(
      style: FilledButton.styleFrom(
        minimumSize: const Size(64, 48),
        shape: buttonShape,
        textStyle: buttonText,
      ),
    ),
    outlinedButtonTheme: OutlinedButtonThemeData(
      style: OutlinedButton.styleFrom(
        minimumSize: const Size(64, 48),
        foregroundColor: AppColors.text,
        side: const BorderSide(color: Color(0xFFCBD5E1)),
        shape: buttonShape,
        textStyle: buttonText,
      ),
    ),
    snackBarTheme: const SnackBarThemeData(
      behavior: SnackBarBehavior.floating,
      shape: buttonShape,
    ),
  );
}

String money(dynamic value) {
  final amount = double.tryParse(value?.toString() ?? '') ?? 0;
  final parts = amount.toStringAsFixed(2).split('.');
  final whole = parts[0].replaceAllMapped(
    RegExp(r'(\d)(?=(\d{3})+$)'),
    (match) => '${match[1]},',
  );

  return 'RM $whole.${parts[1]}';
}

double toNumber(dynamic value) => double.tryParse(value?.toString() ?? '') ?? 0;

/// Turns Laravel's date into, for example, 22 Dec 2026.
String formatDate(dynamic value) {
  final date = DateTime.tryParse(value?.toString() ?? '')?.toLocal();
  if (date == null) return 'Date unavailable';

  const months = [
    'Jan', 'Feb', 'Mar', 'Apr', 'May', 'Jun', //
    'Jul', 'Aug', 'Sep', 'Oct', 'Nov', 'Dec',
  ];

  return '${date.day} ${months[date.month - 1]} ${date.year}';
}

void showMessage(BuildContext context, String message, {bool isError = false}) {
  ScaffoldMessenger.of(context)
    ..hideCurrentSnackBar()
    ..showSnackBar(
      SnackBar(
        content: Text(message),
        backgroundColor: isError ? AppColors.danger : AppColors.primary,
      ),
    );
}

/// The same AmanahFund logo used on the website.
class BrandLogo extends StatelessWidget {
  final double size;

  const BrandLogo({super.key, this.size = 22});

  @override
  Widget build(BuildContext context) {
    return Text.rich(
      const TextSpan(
        text: 'Amanah',
        style: TextStyle(color: AppColors.primary),
        children: [
          TextSpan(text: 'Fund.', style: TextStyle(color: AppColors.brandDark)),
        ],
      ),
      style: TextStyle(fontSize: size, fontWeight: FontWeight.w800),
    );
  }
}

/// White rounded box, the same as the cards on the website.
class AppCard extends StatelessWidget {
  final Widget child;
  final VoidCallback? onTap;
  final EdgeInsetsGeometry padding;

  const AppCard({
    super.key,
    required this.child,
    this.onTap,
    this.padding = const EdgeInsets.all(18),
  });

  @override
  Widget build(BuildContext context) {
    return Material(
      color: Colors.white,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.all(Radius.circular(16)),
        side: BorderSide(color: AppColors.border),
      ),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onTap,
        child: Padding(
          padding: padding,
          child: SizedBox(width: double.infinity, child: child),
        ),
      ),
    );
  }
}

enum PillTone { green, amber, red, grey }

class StatusPill extends StatelessWidget {
  final String label;
  final PillTone tone;

  const StatusPill(this.label, {super.key, this.tone = PillTone.green});

  /// Pill for a fund request's approval status.
  factory StatusPill.request(String status) {
    return StatusPill(
      status == 'Additional Documents Required' ? 'Documents needed' : status,
      tone: switch (status) {
        'Approved' => PillTone.green,
        'Rejected' => PillTone.red,
        _ => PillTone.amber,
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    final (background, foreground) = switch (tone) {
      PillTone.green => (AppColors.tint, AppColors.tintText),
      PillTone.amber => (const Color(0xFFFFFBEB), const Color(0xFF92400E)),
      PillTone.red => (const Color(0xFFFEF2F2), AppColors.danger),
      PillTone.grey => (const Color(0xFFF1F5F9), const Color(0xFF475569)),
    };

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
      decoration: BoxDecoration(
        color: background,
        borderRadius: BorderRadius.circular(99),
      ),
      child: Text(
        label,
        style: TextStyle(
          color: foreground,
          fontSize: 12,
          fontWeight: FontWeight.w600,
        ),
      ),
    );
  }
}

class PageHeading extends StatelessWidget {
  final String title;
  final String? subtitle;

  const PageHeading(this.title, {super.key, this.subtitle});

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          title,
          style: const TextStyle(
            fontSize: 24,
            fontWeight: FontWeight.w700,
            color: AppColors.heading,
          ),
        ),
        if (subtitle != null) ...[
          const SizedBox(height: 6),
          Text(
            subtitle!,
            style: const TextStyle(fontSize: 14, color: AppColors.muted),
          ),
        ],
      ],
    );
  }
}

class SectionTitle extends StatelessWidget {
  final String text;

  const SectionTitle(this.text, {super.key});

  @override
  Widget build(BuildContext context) {
    return Text(
      text,
      style: const TextStyle(
        fontSize: 16,
        fontWeight: FontWeight.w600,
        color: AppColors.heading,
      ),
    );
  }
}

/// A form field with its label above it.
class LabeledField extends StatelessWidget {
  final String label;
  final String? help;
  final Widget child;

  const LabeledField({
    super.key,
    required this.label,
    required this.child,
    this.help,
  });

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            label,
            style: const TextStyle(
              fontSize: 14,
              fontWeight: FontWeight.w600,
              color: AppColors.text,
            ),
          ),
          if (help != null) ...[
            const SizedBox(height: 4),
            Text(
              help!,
              style: const TextStyle(fontSize: 13, color: AppColors.muted),
            ),
          ],
          const SizedBox(height: 8),
          child,
        ],
      ),
    );
  }
}

/// Main button that shows a spinner and blocks double taps while busy.
class SubmitButton extends StatelessWidget {
  final String label;
  final bool busy;
  final VoidCallback? onPressed;

  const SubmitButton({
    super.key,
    required this.label,
    required this.busy,
    required this.onPressed,
  });

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: double.infinity,
      child: FilledButton(
        onPressed: busy ? null : onPressed,
        child: busy
            ? const SizedBox(
                width: 20,
                height: 20,
                child: CircularProgressIndicator(strokeWidth: 2),
              )
            : Text(label),
      ),
    );
  }
}

/// Empty or informational message inside a card.
class InfoCard extends StatelessWidget {
  final String message;

  const InfoCard(this.message, {super.key});

  @override
  Widget build(BuildContext context) {
    return AppCard(
      child: Text(message, style: const TextStyle(color: AppColors.muted)),
    );
  }
}

/// Loading spinner, error with retry, or the page itself.
class LoadState extends StatelessWidget {
  final bool loading;
  final String? error;
  final Future<void> Function() onRetry;
  final WidgetBuilder builder;

  const LoadState({
    super.key,
    required this.loading,
    required this.error,
    required this.onRetry,
    required this.builder,
  });

  @override
  Widget build(BuildContext context) {
    if (loading) return const Center(child: CircularProgressIndicator());

    if (error != null) {
      return Center(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(error!, textAlign: TextAlign.center),
              const SizedBox(height: 16),
              OutlinedButton(
                onPressed: onRetry,
                child: const Text('Try again'),
              ),
            ],
          ),
        ),
      );
    }

    return RefreshIndicator(onRefresh: onRetry, child: builder(context));
  }
}
