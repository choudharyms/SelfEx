// auth_button.dart — Selfex auth provider button

import 'package:flutter/material.dart';
import '../../../../core/theme/app_theme.dart';

class AuthButton extends StatelessWidget {
  final String id;
  final String label;
  final IconData icon;
  final VoidCallback? onTap;
  final bool outlined;
  final bool isLoading;

  const AuthButton({
    super.key,
    required this.id,
    required this.label,
    required this.icon,
    this.onTap,
    this.outlined = false,
    this.isLoading = false,
  });

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      key: Key(id),
      onTap: onTap,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 150),
        height: 52,
        decoration: BoxDecoration(
          color: outlined ? Colors.transparent : context.colors.accent,
          border: Border.all(
            color: outlined ? context.colors.divider : Colors.transparent,
            width: 1,
          ),
          borderRadius: BorderRadius.circular(14),
        ),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            if (isLoading)
              const SizedBox(
                width: 18,
                height: 18,
                child: CircularProgressIndicator(
                  strokeWidth: 2,
                  color: Colors.white,
                ),
              )
            else ...[
              Icon(
                icon,
                size: 20,
                color: outlined ? context.colors.textPrimary : Colors.white,
              ),
              const SizedBox(width: 10),
              Text(
                label,
                style: SelfexTextStyles.button(context).copyWith(
                  color: outlined ? context.colors.textPrimary : Colors.white,
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }
}
