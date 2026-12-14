import 'dart:async';

import 'package:flutter/material.dart';

import '../l10n/language.dart';

const placementDuration = Duration(milliseconds: 340);
const blastDuration = Duration(milliseconds: 950);
const retryDelay = Duration(seconds: 1);

class BlastSequence {
  Timer? _timer;

  void start({required VoidCallback onRetryReady}) {
    cancel();
    _timer = Timer(retryDelay, onRetryReady);
  }

  void cancel() => _timer?.cancel();
}

class PlacementResult extends StatelessWidget {
  const PlacementResult({
    super.key,
    required this.busy,
    required this.showRetry,
    required this.reset,
    required this.detail,
    required this.onRetry,
    required this.child,
  });

  final bool busy, showRetry, reset;
  final String detail;
  final VoidCallback onRetry;
  final Widget child;

  @override
  Widget build(BuildContext context) => Stack(
    fit: StackFit.expand,
    children: [
      AbsorbPointer(absorbing: busy, child: child),
      if (showRetry)
        Positioned.fill(
          child: Material(
            color: const Color(0xaa050c19),
            child: Center(
              child: SingleChildScrollView(
                padding: const EdgeInsets.all(10),
                child: Container(
                  margin: const EdgeInsets.symmetric(horizontal: 12),
                  constraints: const BoxConstraints(maxWidth: 360),
                  padding: const EdgeInsets.all(20),
                  decoration: BoxDecoration(
                    color: const Color(0xff091b2d),
                    borderRadius: BorderRadius.circular(16),
                    border: Border.all(
                      color: const Color(0xffbd392e),
                      width: 1.5,
                    ),
                  ),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: <Widget>[
                      Text(
                        context.tr('PATLADI!', 'EXPLODED!'),
                        style: const TextStyle(
                          color: Color(0xFFFCA5A5),
                          fontSize: 16,
                          fontWeight: FontWeight.w900,
                        ),
                      ),
                      const SizedBox(height: 6),
                      Text(
                        detail,
                        textAlign: TextAlign.center,
                        style: const TextStyle(
                          color: Color(0xFFE2E8F0),
                          fontSize: 12,
                        ),
                      ),
                      const SizedBox(height: 10),
                      Text(
                        reset
                            ? context.tr(
                                'Zor mod · Bu model sıfırlandı.',
                                'Hard mode · This model was reset.',
                              )
                            : context.tr(
                                'Kolay mod · Blokların korundu.',
                                'Easy mode · Your blocks were kept.',
                              ),
                        textAlign: TextAlign.center,
                        style: const TextStyle(color: Color(0xffb2d9ed)),
                      ),
                      const SizedBox(height: 14),
                      Wrap(
                        spacing: 8,
                        runSpacing: 8,
                        alignment: WrapAlignment.center,
                        children: <Widget>[
                          ElevatedButton(
                            onPressed: onRetry,
                            style: ElevatedButton.styleFrom(
                              backgroundColor: const Color(0xffbd392e),
                              foregroundColor: Colors.white,
                            ),
                            child: Text(context.tr('Tekrar Dene', 'Try Again')),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ),
    ],
  );
}
