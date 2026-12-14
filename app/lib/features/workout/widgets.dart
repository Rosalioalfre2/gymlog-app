import 'package:flutter/material.dart';

import '../../theme.dart';

/// Botón lima grande (alto 64, radio 20) del diseño.
class PrimaryButton extends StatelessWidget {
  const PrimaryButton(this.label, {super.key, required this.onPressed});
  final String label;
  final VoidCallback? onPressed;

  @override
  Widget build(BuildContext context) => SizedBox(
    width: double.infinity,
    height: 64,
    child: FilledButton(
      onPressed: onPressed,
      style: FilledButton.styleFrom(
        backgroundColor: GymColors.acento,
        foregroundColor: GymColors.sobreAcento,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
      ),
      child: Text(
        label,
        style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w700),
      ),
    ),
  );
}

class OutlineAccentButton extends StatelessWidget {
  const OutlineAccentButton(this.label, {super.key, required this.onPressed});
  final String label;
  final VoidCallback? onPressed;

  @override
  Widget build(BuildContext context) => SizedBox(
    width: double.infinity,
    height: 56,
    child: OutlinedButton(
      onPressed: onPressed,
      style: OutlinedButton.styleFrom(
        foregroundColor: GymColors.acento,
        backgroundColor: GymColors.tarjeta,
        side: const BorderSide(color: GymColors.acento, width: 1.5),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(18)),
      ),
      child: Text(
        label,
        style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w700),
      ),
    ),
  );
}

/// Contenedor redondeado de fondo tarjeta.
class GymCard extends StatelessWidget {
  const GymCard({
    super.key,
    required this.child,
    this.color = GymColors.tarjeta,
    this.border,
    this.padding = const EdgeInsets.all(16),
  });
  final Widget child;
  final Color color;
  final Border? border;
  final EdgeInsetsGeometry padding;

  @override
  Widget build(BuildContext context) => Container(
    width: double.infinity,
    padding: padding,
    decoration: BoxDecoration(
      color: color,
      border: border,
      borderRadius: BorderRadius.circular(18),
    ),
    child: child,
  );
}

const titleStyle = TextStyle(
  fontSize: 28,
  fontWeight: FontWeight.w700,
  color: GymColors.texto,
);
const mutedStyle = TextStyle(fontSize: 14, color: GymColors.textoTenue);

/// Texto lima "Cambiar" con zona de toque de 48 px.
class LinkButton extends StatelessWidget {
  const LinkButton(this.label, {super.key, required this.onPressed});
  final String label;
  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) => TextButton(
    onPressed: onPressed,
    style: TextButton.styleFrom(
      minimumSize: const Size(48, 48),
      foregroundColor: GymColors.acento,
    ),
    child: Text(
      label,
      style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 14),
    ),
  );
}
