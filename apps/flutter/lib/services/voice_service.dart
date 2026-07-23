import 'dart:io';

class VoiceService {
  VoiceService._();

  static final VoiceService instance = VoiceService._();

  Future<void> openWindowsVoiceTyping() async {
    if (!Platform.isWindows) {
      throw UnsupportedError(
        'Ta različica glasovnega vnosa trenutno deluje v Windows.',
      );
    }

    const script = r'''
Add-Type @"
using System;
using System.Runtime.InteropServices;
public static class MyndoKeyboard {
  [DllImport("user32.dll", SetLastError = true)]
  public static extern void keybd_event(byte bVk, byte bScan, uint dwFlags, UIntPtr dwExtraInfo);
}
"@

$KEYEVENTF_KEYUP = 0x0002
$VK_LWIN = 0x5B
$VK_H = 0x48

[MyndoKeyboard]::keybd_event($VK_LWIN, 0, 0, [UIntPtr]::Zero)
Start-Sleep -Milliseconds 80
[MyndoKeyboard]::keybd_event($VK_H, 0, 0, [UIntPtr]::Zero)
Start-Sleep -Milliseconds 80
[MyndoKeyboard]::keybd_event($VK_H, 0, $KEYEVENTF_KEYUP, [UIntPtr]::Zero)
[MyndoKeyboard]::keybd_event($VK_LWIN, 0, $KEYEVENTF_KEYUP, [UIntPtr]::Zero)
''';

    final result = await Process.run(
      'powershell.exe',
      const [
        '-NoProfile',
        '-NonInteractive',
        '-ExecutionPolicy',
        'Bypass',
        '-Command',
        script,
      ],
      runInShell: true,
    );

    if (result.exitCode != 0) {
      final message = result.stderr.toString().trim();
      throw Exception(
        message.isEmpty
            ? 'Windows glasovnega tipkanja ni bilo mogoče odpreti.'
            : message,
      );
    }
  }
}
