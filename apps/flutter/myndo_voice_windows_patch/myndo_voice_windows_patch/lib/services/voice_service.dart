import 'dart:async';
import 'dart:ffi';
import 'dart:io';

class VoiceService {
  VoiceService._();

  static final VoiceService instance = VoiceService._();

  static const int _vkLeftWindows = 0x5B;
  static const int _vkH = 0x48;
  static const int _keyUp = 0x0002;

  late final void Function(int, int, int, int) _keybdEvent =
      DynamicLibrary.open('user32.dll')
          .lookupFunction<
            Void Function(Uint8, Uint8, Uint32, IntPtr),
            void Function(int, int, int, int)
          >('keybd_event');

  bool _isListening = false;

  bool get isListening => _isListening;

  Future<void> toggleWindowsVoiceTyping() async {
    if (!Platform.isWindows) {
      throw UnsupportedError(
        'Ta različica glasovnega vnosa trenutno deluje v sistemu Windows.',
      );
    }

    // TextField mora najprej dobiti fokus, šele nato odpremo Windows Voice Typing.
    await Future<void>.delayed(const Duration(milliseconds: 180));

    _pressWindowsH();
    _isListening = !_isListening;
  }

  Future<void> stopListening() async {
    if (!_isListening) return;

    _pressWindowsH();
    _isListening = false;
  }

  Future<void> cancelListening() => stopListening();

  void _pressWindowsH() {
    _keybdEvent(_vkLeftWindows, 0, 0, 0);
    _keybdEvent(_vkH, 0, 0, 0);
    _keybdEvent(_vkH, 0, _keyUp, 0);
    _keybdEvent(_vkLeftWindows, 0, _keyUp, 0);
  }
}
