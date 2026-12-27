import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../l10n/l10n.dart';
import '../../theme.dart';

const restPresets = [60, 90, 120, 180];

/// "1:30": minutos y segundos con cero a la izquierda.
String clock(int sec) =>
    '${sec ~/ 60}:${(sec % 60).toString().padLeft(2, '0')}';

/// Hoja con cuenta regresiva de descanso. Avisa con vibración y sonido al
/// llegar a 0.
// shortcut: solo corre con la hoja abierta (sin notificación del sistema);
// subir a flutter_local_notifications si se pide aviso con la app en segundo plano.
Future<void> showRestTimer(BuildContext context) => showModalBottomSheet<void>(
  context: context,
  backgroundColor: GymColors.tarjeta,
  builder: (_) => const _RestTimer(),
);

class _RestTimer extends StatefulWidget {
  const _RestTimer();
  @override
  State<_RestTimer> createState() => _RestTimerState();
}

class _RestTimerState extends State<_RestTimer> {
  Timer? _timer;
  int _left = 0;
  bool _done = false;

  void _start(int sec) {
    _timer?.cancel();
    setState(() {
      _left = sec;
      _done = false;
    });
    _timer = Timer.periodic(const Duration(seconds: 1), (t) {
      if (_left <= 1) {
        t.cancel();
        HapticFeedback.heavyImpact();
        SystemSound.play(SystemSoundType.alert);
        setState(() {
          _left = 0;
          _done = true;
        });
      } else {
        setState(() => _left--);
      }
    });
  }

  void _stop() {
    _timer?.cancel();
    setState(() {
      _left = 0;
      _done = false;
    });
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final l10n = l10nOf(context);
    final running = _left > 0;
    return SafeArea(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(
              l10n.restTimerTitle,
              style: const TextStyle(fontSize: 17, fontWeight: FontWeight.w700),
            ),
            const SizedBox(height: 12),
            Text(
              _done ? l10n.restTimerDone : clock(_left),
              key: const ValueKey('rest-display'),
              style: TextStyle(
                fontSize: 56,
                fontWeight: FontWeight.w800,
                color: _done ? GymColors.acento : null,
              ),
            ),
            const SizedBox(height: 16),
            Wrap(
              spacing: 8,
              children: [
                for (final s in restPresets)
                  ActionChip(label: Text(clock(s)), onPressed: () => _start(s)),
              ],
            ),
            if (running) ...[
              const SizedBox(height: 12),
              TextButton(onPressed: _stop, child: Text(l10n.restTimerStop)),
            ],
          ],
        ),
      ),
    );
  }
}
