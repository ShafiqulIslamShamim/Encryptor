import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter/services.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'converters/crypto_converters.dart';

/// Port of the Android `PasswordManager`.
///
/// The original stores the password / private key inside Android
/// `EncryptedSharedPreferences` ("PrivatePrefs"). This port uses
/// `flutter_secure_storage` (Android Keystore / iOS Keychain) so the secret is
/// never kept in plain `SharedPreferences`. Values written by an older version
/// are migrated on [init]. All user-facing strings and validation rules stay
/// identical to the Java implementation.
class PasswordManager {
  PasswordManager._();

  static const String prefsName = 'PrivatePrefs';
  static const String passwordKey = 'password_key';
  static const String privateKeyKey = 'private_key';

  static final FlutterSecureStorage _storage = FlutterSecureStorage();

  static Future<String?> _read(String key) async {
    try {
      return await _storage.read(key: key);
    } catch (_) {
      return null;
    }
  }

  static Future<void> _write(String key, String value) async {
    await _storage.write(key: key, value: value);
    // A changed secret invalidates the cached PBKDF2 key.
    CryptoConverters.clearCache();
  }

  /// Mirrors `PasswordManager.init(context)`.
  ///
  /// Also handles the one-time migration from the old, unencrypted storage.
  static Future<void> init() async {
    final prefs = await SharedPreferences.getInstance();
    for (final key in [passwordKey, privateKeyKey]) {
      final legacyValue = prefs.getString(key);
      if (legacyValue == null) continue;
      try {
        await _storage.write(key: key, value: legacyValue);
        await prefs.remove(key);
      } catch (_) {
        // Keep the old value if secure storage is unavailable (e.g. web).
      }
    }
  }

  static Future<bool> isPasswordSet() async {
    return (await _read(passwordKey)) != null;
  }

  static Future<bool> isPrivateKeySet() async {
    return (await _read(privateKeyKey)) != null;
  }

  static Future<String> getPrivateKey() async {
    return await _read(privateKeyKey) ?? '';
  }

  static Future<String> getPassword() async {
    return await _read(passwordKey) ?? '';
  }

  static Future<void> setPassword(String password) async {
    await _write(passwordKey, password);
  }

  static Future<void> setPrivateKey(String key) async {
    await _write(privateKeyKey, key);
  }

  /// Mirrors the "Reset" action in `showPasswordPrompt`.
  static Future<void> resetAll() async {
    await _storage.delete(key: passwordKey);
    await _storage.delete(key: privateKeyKey);
    CryptoConverters.clearCache();
  }

  /// Port of `showSetPasswordDialog`.
  ///
  /// Returns true when a password was saved (the caller then opens the
  /// private-key dialog).
  static Future<bool> showSetPasswordDialog(BuildContext context) async {
    final controller = TextEditingController();
    bool obscure = true;
    String? error;
    bool saved = false;

    await showDialog<void>(
      context: context,
      barrierDismissible: false,
      builder: (dialogContext) {
        return StatefulBuilder(
          builder: (context, setState) {
            return AlertDialog(
              title: const Text('Set Password'),
              content: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  const Text('Set a password to protect your private key.'),
                  const SizedBox(height: 16),
                  _SecretField(
                    controller: controller,
                    hintText: 'Minimum 8 characters',
                    errorText: error,
                    obscure: obscure,
                    onVisibilityChanged: (visible) =>
                        setState(() => obscure = !visible),
                  ),
                ],
              ),
              actions: [
                TextButton(
                  onPressed: () => Navigator.of(dialogContext).pop(),
                  child: const Text('Cancel'),
                ),
                FilledButton(
                  onPressed: () async {
                    final password = controller.text;
                    String? validation;
                    if (password.length < 8) {
                      validation = 'Password must be at least 8 characters long.';
                    } else if (!RegExp(r'[A-Za-z]').hasMatch(password)) {
                      validation = 'Password must contain at least one letter.';
                    } else if (!RegExp(r'\d').hasMatch(password)) {
                      validation = 'Password must contain at least one number.';
                    }
                    if (validation != null) {
                      setState(() => error = validation);
                      return;
                    }
                    await setPassword(password);
                    saved = true;
                    if (context.mounted) Navigator.of(dialogContext).pop();
                  },
                  child: const Text('Save'),
                ),
              ],
            );
          },
        );
      },
    );
    controller.dispose();
    return saved;
  }

  /// Port of `showPasswordPrompt`. Returns true on a successful match.
  static Future<bool> showPasswordPrompt(BuildContext context) async {
    final controller = TextEditingController();
    bool obscure = true;
    String? error;
    bool matched = false;

    await showDialog<void>(
      context: context,
      barrierDismissible: false,
      builder: (dialogContext) {
        return StatefulBuilder(
          builder: (context, setState) {
            return AlertDialog(
              title: const Text('Enter Password'),
              content: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  _SecretField(
                    controller: controller,
                    hintText: 'Enter password',
                    errorText: error,
                    obscure: obscure,
                    onVisibilityChanged: (visible) =>
                        setState(() => obscure = !visible),
                  ),
                ],
              ),
              actions: [
                TextButton(
                  onPressed: () => Navigator.of(dialogContext).pop(),
                  child: const Text('Cancel'),
                ),
                TextButton(
                  onPressed: () async {
                    final confirm = await showDialog<bool>(
                      context: dialogContext,
                      builder: (confirmContext) => AlertDialog(
                        title: const Text('Reset password?'),
                        content: const Text(
                          'This permanently deletes the password and private '
                          'key. Previously encrypted text can no longer be '
                          'decrypted.',
                        ),
                        actions: [
                          TextButton(
                            onPressed: () =>
                                Navigator.of(confirmContext).pop(false),
                            child: const Text('Cancel'),
                          ),
                          FilledButton(
                            onPressed: () =>
                                Navigator.of(confirmContext).pop(true),
                            child: const Text('Reset'),
                          ),
                        ],
                      ),
                    );
                    if (confirm != true) return;
                    await resetAll();
                    if (dialogContext.mounted) {
                      Navigator.of(dialogContext).pop();
                      ScaffoldMessenger.of(dialogContext).showSnackBar(
                        const SnackBar(
                          content: Text('Password and private key reset'),
                        ),
                      );
                    }
                  },
                  child: const Text('Reset'),
                ),
                FilledButton(
                  onPressed: () async {
                    // Read at submit time so a password changed elsewhere
                    // while the dialog was open is not silently accepted.
                    final expected = await getPassword();
                    if (controller.text == expected) {
                      matched = true;
                      Navigator.of(dialogContext).pop();
                    } else {
                      setState(() => error = 'Incorrect password');
                    }
                  },
                  child: const Text('OK'),
                ),
              ],
            );
          },
        );
      },
    );
    controller.dispose();
    return matched;
  }

  /// Port of `showPrivateKeyDialog`.
  static Future<void> showPrivateKeyDialog(BuildContext context) async {
    final prefill = await getPrivateKey();
    final controller = TextEditingController(text: prefill);
    bool obscure = true;
    String? error;

    await showDialog<void>(
      context: context,
      barrierDismissible: false,
      builder: (dialogContext) {
        return StatefulBuilder(
          builder: (context, setState) {
            return AlertDialog(
              title: const Text('Private Key'),
              content: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  _SecretField(
                    controller: controller,
                    hintText: 'Enter private key',
                    errorText: error,
                    obscure: obscure,
                    onVisibilityChanged: (visible) =>
                        setState(() => obscure = !visible),
                  ),
                ],
              ),
              actions: [
                TextButton(
                  onPressed: () => Navigator.of(dialogContext).pop(),
                  child: const Text('Cancel'),
                ),
                TextButton(
                  onPressed: () async {
                    final key = controller.text;
                    if (key.isEmpty) {
                      setState(() =>
                          error = 'You must input at least a character.');
                      return;
                    }
                    await Clipboard.setData(ClipboardData(text: key));
                    if (context.mounted) {
                      ScaffoldMessenger.of(context).showSnackBar(
                        const SnackBar(
                          content: Text('Private key copied to clipboard'),
                        ),
                      );
                    }
                  },
                  child: const Text('Copy'),
                ),
                FilledButton(
                  onPressed: () async {
                    final key = controller.text;
                    if (key.isEmpty) {
                      setState(() =>
                          error = 'You must input at least a character.');
                      return;
                    }
                    await setPrivateKey(key);
                    if (context.mounted) {
                      Navigator.of(dialogContext).pop();
                      ScaffoldMessenger.of(context).showSnackBar(
                        const SnackBar(content: Text('Private key saved')),
                      );
                    }
                  },
                  child: const Text('Save'),
                ),
              ],
            );
          },
        );
      },
    );
    controller.dispose();
  }

  /// Port of `startBiometricAuth`.
  ///
  /// The Android version first tries BiometricPrompt when device security is
  /// set up, falling back to a password flow. This cross-platform port uses
  /// the password flow directly (no native biometric plugin dependency).
  static Future<void> startBiometricAuth(
    BuildContext context, {
    bool optionMenuItem = false,
  }) async {
    if (!optionMenuItem) {
      if (await showSetPasswordDialog(context)) {
        await showPrivateKeyDialog(context);
      }
      return;
    }

    if (await isPrivateKeySet()) {
      if (await showPasswordPrompt(context)) {
        await showPrivateKeyDialog(context);
      }
    } else {
      if (await showSetPasswordDialog(context)) {
        await showPrivateKeyDialog(context);
      }
    }
  }
}

/// The obscured text field plus its "Show Password" checkbox, shared by all
/// three password dialogs so their appearance and behaviour stay identical.
class _SecretField extends StatelessWidget {
  final TextEditingController controller;
  final String hintText;
  final String? errorText;
  final bool obscure;
  final ValueChanged<bool> onVisibilityChanged;

  const _SecretField({
    required this.controller,
    required this.hintText,
    required this.errorText,
    required this.obscure,
    required this.onVisibilityChanged,
  });

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        TextField(
          controller: controller,
          obscureText: obscure,
          decoration: InputDecoration(
            hintText: hintText,
            errorText: errorText,
            border: const OutlineInputBorder(),
            suffixIcon: IconButton(
              icon: Icon(obscure ? Icons.visibility : Icons.visibility_off),
              onPressed: () => onVisibilityChanged(obscure),
            ),
          ),
        ),
        CheckboxListTile(
          contentPadding: EdgeInsets.zero,
          title: const Text('Show Password'),
          value: !obscure,
          onChanged: (value) => onVisibilityChanged(value ?? false),
        ),
      ],
    );
  }
}
