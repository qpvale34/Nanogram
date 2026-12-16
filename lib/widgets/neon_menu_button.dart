import 'package:flutter/material.dart';

class NeonMenuButton extends StatelessWidget {
  const NeonMenuButton({
    super.key,
    required this.label,
    required this.icon,
    required this.highlighted,
    required this.neonColor,
    required this.onTap,
    this.enabled = true,
    this.compact = false,
  });

  final String label;
  final IconData icon;
  final bool highlighted;
  final Color neonColor;
  final VoidCallback onTap;
  final bool enabled;
  final bool compact;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      button: true,
      enabled: enabled,
      child: Opacity(
        opacity: enabled ? 1 : .42,
        child: Material(
          color: Colors.transparent,
          child: InkWell(
            onTap: enabled ? onTap : null,
            borderRadius: BorderRadius.circular(18),
            child: Ink(
              height: compact ? 48 : 56,
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(18),
                gradient: highlighted
                    ? const LinearGradient(
                        colors: [Color(0xFF08708E), Color(0xFF123252)],
                      )
                    : null,
                color: highlighted
                    ? null
                    : const Color(0xFF0E1B3A).withValues(alpha: 0.78),
                border: Border.all(
                  color: highlighted
                      ? neonColor
                      : neonColor.withValues(alpha: 0.45),
                  width: highlighted ? 1.8 : 1.2,
                ),
                boxShadow: highlighted
                    ? [
                        BoxShadow(
                          color: neonColor.withValues(alpha: 0.35),
                          blurRadius: 18,
                          offset: const Offset(0, 4),
                        ),
                      ]
                    : null,
              ),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Icon(icon, color: Colors.white, size: 24),
                  const SizedBox(width: 10),
                  Flexible(
                    child: FittedBox(
                      fit: BoxFit.scaleDown,
                      child: Text(
                        label,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          fontSize: 17,
                          fontWeight: FontWeight.w800,
                          letterSpacing: 1.0,
                          color: Colors.white,
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
