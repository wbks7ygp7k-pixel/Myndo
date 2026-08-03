import 'dart:convert';
import 'dart:io';

import 'package:flutter/foundation.dart';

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
$OutputEncoding = [Console]::OutputEncoding = [Text.UTF8Encoding]::new()
$language = (Get-WinUserLanguageList)[0].LanguageTag
Write-Output $language
if (-not $language.StartsWith('sl')) { exit 2 }
Add-Type -Namespace Myndo -Name Keyboard -MemberDefinition '[System.Runtime.InteropServices.DllImport("user32.dll")] public static extern void keybd_event(byte virtualKey, byte scanCode, uint flags, System.UIntPtr extraInfo);'
$keyUp = 2
[Myndo.Keyboard]::keybd_event(0x5B, 0, 0, [UIntPtr]::Zero)
[Myndo.Keyboard]::keybd_event(0x48, 0, 0, [UIntPtr]::Zero)
[Myndo.Keyboard]::keybd_event(0x48, 0, $keyUp, [UIntPtr]::Zero)
[Myndo.Keyboard]::keybd_event(0x5B, 0, $keyUp, [UIntPtr]::Zero)
''';
    final encodedScript = base64Encode(
      script.codeUnits.expand((unit) => [unit & 0xff, unit >> 8]).toList(),
    );

    final result = await Process.run(
      'powershell.exe',
      [
        '-NoProfile',
        '-NonInteractive',
        '-ExecutionPolicy',
        'Bypass',
        '-EncodedCommand',
        encodedScript,
      ],
      stdoutEncoding: utf8,
      stderrEncoding: utf8,
    );

    debugPrint('Voice typing exit code: ${result.exitCode}');
    debugPrint('Voice typing raw stdout: ${result.stdout}');
    debugPrint('Voice typing raw stderr: ${result.stderr}');

    if (result.exitCode == 2) {
      throw Exception(
        'Windows glasovno tipkanje ni nastavljeno na slovenščino. '
        'Izberi slovenski jezik s tipkama Windows + preslednica.',
      );
    }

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
