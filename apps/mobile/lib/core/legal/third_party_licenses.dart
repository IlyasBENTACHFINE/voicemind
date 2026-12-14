import 'package:flutter/foundation.dart';

/// Notices for code and model weights that are not Dart packages (those are
/// registered automatically). Shown in Settings → About → Open-source
/// licenses. See docs/architecture/offline-transcription.md, "Licenses".
void registerThirdPartyLicenses() {
  LicenseRegistry.addLicense(() async* {
    yield LicenseEntryWithLineBreaks([
      'whisper.cpp',
      'ggml',
    ], _mit('Copyright (c) 2023-2026 The ggml authors'));
    yield LicenseEntryWithLineBreaks([
      'OpenAI Whisper (model weights: ggml-tiny, ggml-base)',
    ], _mit('Copyright (c) 2022 OpenAI'));
    yield LicenseEntryWithLineBreaks([
      'nlohmann/json',
    ], _mit('Copyright (c) 2013-2022 Niels Lohmann'));
    yield const LicenseEntryWithLineBreaks(
      ['dr_wav'],
      'Public domain (Unlicense) or MIT No Attribution, '
      'Copyright 2020 David Reid. https://github.com/mackron/dr_libs',
    );
  });
}

const String _mitBody = '''
Permission is hereby granted, free of charge, to any person obtaining a copy
of this software and associated documentation files (the "Software"), to deal
in the Software without restriction, including without limitation the rights
to use, copy, modify, merge, publish, distribute, sublicense, and/or sell
copies of the Software, and to permit persons to whom the Software is
furnished to do so, subject to the following conditions:

The above copyright notice and this permission notice shall be included in all
copies or substantial portions of the Software.

THE SOFTWARE IS PROVIDED "AS IS", WITHOUT WARRANTY OF ANY KIND, EXPRESS OR
IMPLIED, INCLUDING BUT NOT LIMITED TO THE WARRANTIES OF MERCHANTABILITY,
FITNESS FOR A PARTICULAR PURPOSE AND NONINFRINGEMENT. IN NO EVENT SHALL THE
AUTHORS OR COPYRIGHT HOLDERS BE LIABLE FOR ANY CLAIM, DAMAGES OR OTHER
LIABILITY, WHETHER IN AN ACTION OF CONTRACT, TORT OR OTHERWISE, ARISING FROM,
OUT OF OR IN CONNECTION WITH THE SOFTWARE OR THE USE OR OTHER DEALINGS IN THE
SOFTWARE.''';

String _mit(String copyright) => 'MIT License\n\n$copyright\n\n$_mitBody';
