import 'package:flutter/material.dart';

class VoiceButton extends StatelessWidget {
  const VoiceButton({
    super.key,
    required this.isListening,
    required this.isBusy,
    required this.onPressed,
  });

  final bool isListening;
  final bool isBusy;
  final VoidCallback? onPressed;

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;

    return Tooltip(
      message: isListening ? 'Ustavi poslušanje' : 'Začni govoriti',
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 220),
        width: isListening ? 148 : 132,
        height: 48,
        child: FilledButton.icon(
          onPressed: isBusy ? null : onPressed,
          style: FilledButton.styleFrom(
            backgroundColor:
                isListening ? colorScheme.error : colorScheme.primary,
            foregroundColor:
                isListening ? colorScheme.onError : colorScheme.onPrimary,
          ),
          icon: isBusy
              ? const SizedBox.square(
                  dimension: 18,
                  child: CircularProgressIndicator(strokeWidth: 2),
                )
              : Icon(isListening ? Icons.stop_rounded : Icons.mic_rounded),
          label: Text(
            isBusy
                ? 'Pripravljam …'
                : isListening
                    ? 'Ustavi'
                    : 'Govori',
          ),
        ),
      ),
    );
  }
}
