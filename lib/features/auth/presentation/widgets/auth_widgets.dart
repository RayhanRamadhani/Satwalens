import 'package:flutter/material.dart';

import '../../../../core/theme/app_theme.dart';

class AuthPageBackground extends StatelessWidget {
  const AuthPageBackground({required this.child, super.key});

  final Widget child;

  @override
  Widget build(BuildContext context) {
    return Stack(
      children: [
        const Positioned(
          top: -90,
          right: -65,
          child: _AuthGlow(color: AppColors.greenMint, size: 230),
        ),
        const Positioned(
          bottom: -100,
          left: -85,
          child: _AuthGlow(color: AppColors.yellowSoft, size: 230),
        ),
        SafeArea(child: child),
      ],
    );
  }
}

class AuthBrand extends StatelessWidget {
  const AuthBrand({this.compact = false, super.key});

  final bool compact;

  @override
  Widget build(BuildContext context) {
    final logo = Container(
      width: compact ? 56 : 76,
      height: compact ? 56 : 76,
      decoration: BoxDecoration(
        color: AppColors.white,
        borderRadius: BorderRadius.circular(compact ? 20 : 26),
        border: Border.all(color: AppColors.borderLight),
        boxShadow: [
          BoxShadow(
            color: AppColors.greenDeep.withValues(alpha: 0.08),
            blurRadius: 18,
            offset: const Offset(0, 8),
          ),
        ],
      ),
      child: Center(
        child: Text('🐾', style: TextStyle(fontSize: compact ? 26 : 34)),
      ),
    );
    final name = Text(
      'SatwaLens',
      style: TextStyle(
        color: AppColors.greenTitle,
        fontSize: compact ? 18 : 22,
        fontWeight: FontWeight.w700,
        letterSpacing: -0.3,
      ),
    );
    if (compact) {
      return Row(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [logo, const SizedBox(width: 10), name],
      );
    }

    return Column(children: [logo, const SizedBox(height: 12), name]);
  }
}

InputDecoration authInputDecoration({
  required String label,
  required String hint,
  required IconData icon,
  bool compact = false,
}) {
  OutlineInputBorder border(Color color, {double width = 1}) =>
      OutlineInputBorder(
        borderRadius: BorderRadius.circular(16),
        borderSide: BorderSide(color: color, width: width),
      );

  return InputDecoration(
    labelText: label,
    hintText: hint,
    prefixIcon: Icon(icon, color: AppColors.textMuted),
    filled: true,
    fillColor: AppColors.white,
    contentPadding: EdgeInsets.symmetric(
      horizontal: 16,
      vertical: compact ? 12 : 17,
    ),
    border: border(AppColors.borderLight),
    enabledBorder: border(AppColors.borderLight),
    focusedBorder: border(AppColors.green, width: 1.5),
    errorBorder: border(AppColors.redBorder),
    focusedErrorBorder: border(AppColors.redText, width: 1.5),
  );
}

class AuthMessage extends StatelessWidget {
  const AuthMessage({required this.message, super.key});

  final String message;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
      decoration: BoxDecoration(
        color: AppColors.redSoft,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: AppColors.redBorder),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Icon(Icons.error_outline, size: 18, color: AppColors.redText),
          const SizedBox(width: 8),
          Expanded(
            child: Text(
              message,
              style: const TextStyle(
                color: AppColors.redText,
                fontSize: 12,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _AuthGlow extends StatelessWidget {
  const _AuthGlow({required this.color, required this.size});

  final Color color;
  final double size;

  @override
  Widget build(BuildContext context) {
    return IgnorePointer(
      child: Container(
        width: size,
        height: size,
        decoration: BoxDecoration(
          color: color.withValues(alpha: 0.55),
          shape: BoxShape.circle,
        ),
      ),
    );
  }
}
