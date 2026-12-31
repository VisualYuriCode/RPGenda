import 'dart:math' as math;

import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:wger/features/rpgenda/account/account_api.dart';
import 'package:wger/features/rpgenda/account/account_session.dart';
import 'package:wger/features/rpgenda/feel/sfx.dart';
import 'package:wger/features/rpgenda/providers/rpgenda_repository.dart';
import 'package:wger/features/rpgenda/widgets/background.dart';
import 'package:wger/features/rpgenda/widgets/design.dart';
import 'package:wger/features/rpgenda/widgets/pixel_button.dart';

/// Whether this device holds quests from before accounts existed that no account has
/// taken yet. Creating an account here moves them into it.
final rpgDeviceDataWaitingProvider = FutureProvider.autoDispose<bool>((ref) async {
  final storage = ref.watch(rpgendaStorageProvider);
  return await storage.read(rpgDeviceDataClaimedKey) == null &&
      await storage.read(rpgDeviceDataKey) != null;
});

/// Sign in or create an account, on the opening screen: it starts as the splash screen
/// leaves off, then the logo moves up and the form appears under it.
class RpgLoginScreen extends ConsumerStatefulWidget {
  const RpgLoginScreen({super.key});
  @override
  ConsumerState<RpgLoginScreen> createState() => _RpgLoginScreenState();
}

class _RpgLoginScreenState extends ConsumerState<RpgLoginScreen> {
  static const _move = Duration(milliseconds: 450);
  // The same rules as the server (rpgenda-api), checked here to answer without a request.
  static final _usernamePattern = RegExp(r'^[A-Za-z0-9_.-]{3,30}$');
  static const _passwordMin = 8;
  static const _logoRatio = 156 / 349;

  final _username = TextEditingController();
  final _password = TextEditingController();
  final _confirmation = TextEditingController();
  final _passwordFocus = FocusNode();
  final _confirmationFocus = FocusNode();
  bool _open = false, _creating = false, _busy = false, _hidden = true;
  String? _error;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) {
        setState(() => _open = true);
      }
    });
  }

  @override
  void dispose() {
    _username.dispose();
    _password.dispose();
    _confirmation.dispose();
    _passwordFocus.dispose();
    _confirmationFocus.dispose();
    super.dispose();
  }

  String? _validate() {
    if (!_usernamePattern.hasMatch(_username.text.trim())) {
      return 'O usuário deve ter de 3 a 30 letras, números, ponto, hífen ou sublinhado.';
    }
    if (!_creating) {
      return _password.text.isEmpty ? 'Informe a senha.' : null;
    }
    if (_password.text.length < _passwordMin) {
      return 'A senha deve ter pelo menos $_passwordMin caracteres.';
    }
    return _password.text == _confirmation.text ? null : 'As senhas não são iguais.';
  }

  Future<void> _submit() async {
    if (_busy) {
      return;
    }
    final invalid = _validate();
    if (invalid != null) {
      setState(() => _error = invalid);
      return;
    }
    setState(() {
      _busy = true;
      _error = null;
    });
    final accounts = ref.read(rpgAccountProvider.notifier);
    // Taken now: once the account is in, this screen is gone.
    final sfx = ref.read(rpgSfxProvider);
    try {
      await (_creating
          ? accounts.register(_username.text.trim(), _password.text)
          : accounts.login(_username.text.trim(), _password.text));
      // Lets the browser or the system offer to save the password.
      TextInput.finishAutofillContext();
      sfx.play(RpgSound.start);
    } on RpgApiException catch (error) {
      _fail(error.message);
    } on RpgOfflineException catch (error) {
      _fail(error.toString());
    } on Object {
      _fail('Não foi possível concluir. Tente de novo.');
    }
  }

  void _fail(String message) {
    if (mounted) {
      ref.read(rpgSfxProvider).play(RpgSound.error);
      setState(() {
        _busy = false;
        _error = message;
      });
    }
  }

  void _switch() => setState(() {
    _creating = !_creating;
    _error = null;
    _confirmation.clear();
  });

  Widget _field(
    String placeholder,
    TextEditingController controller, {
    required Iterable<String> autofill,
    FocusNode? focus,
    FocusNode? next,
    bool secret = false,
    int maxLength = 128,
    List<TextInputFormatter>? formatters,
  }) => RpgInputFrame(
    child: TextField(
      controller: controller,
      focusNode: focus,
      enabled: !_busy,
      style: rpgFieldText,
      decoration: rpgField(placeholder).copyWith(
        suffixIcon: !secret
            ? null
            : IconButton(
                tooltip: _hidden ? 'Mostrar senha' : 'Esconder senha',
                onPressed: () => setState(() => _hidden = !_hidden),
                icon: Icon(_hidden ? Icons.visibility : Icons.visibility_off, size: 20),
              ),
      ),
      obscureText: secret && _hidden,
      autocorrect: false,
      enableSuggestions: false,
      autofillHints: autofill,
      keyboardType: secret ? TextInputType.visiblePassword : TextInputType.text,
      textInputAction: next == null ? TextInputAction.done : TextInputAction.next,
      maxLength: maxLength,
      inputFormatters: formatters,
      onSubmitted: (_) => next == null ? _submit() : next.requestFocus(),
    ),
  );

  Widget _form(bool expired, bool deviceData) => RpgPanel(
    padding: const EdgeInsets.fromLTRB(20, 24, 20, 20),
    child: AutofillGroup(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(_creating ? 'Criar conta' : 'Entrar', style: rpgPageTitle),
          const SizedBox(height: 12),
          Text(
            _creating
                ? deviceData
                      ? 'Os treinos que já estão neste aparelho vão para a sua conta.'
                      : 'Seus treinos ficam salvos na conta e aparecem em qualquer aparelho.'
                : expired
                ? 'Sua sessão terminou. Entre de novo para continuar.'
                : 'Entre para ver seus treinos.',
            style: rpgFieldLabel,
          ),
          const SizedBox(height: 20),
          _field(
            'Usuário',
            _username,
            autofill: [if (_creating) AutofillHints.newUsername else AutofillHints.username],
            next: _passwordFocus,
            maxLength: 30,
            formatters: [FilteringTextInputFormatter.allow(RegExp('[A-Za-z0-9_.-]'))],
          ),
          const SizedBox(height: 12),
          _field(
            'Senha',
            _password,
            autofill: [if (_creating) AutofillHints.newPassword else AutofillHints.password],
            focus: _passwordFocus,
            next: _creating ? _confirmationFocus : null,
            secret: true,
          ),
          if (_creating) ...[
            const SizedBox(height: 12),
            _field(
              'Repita a senha',
              _confirmation,
              autofill: const [AutofillHints.newPassword],
              focus: _confirmationFocus,
              secret: true,
            ),
          ],
          if (_error case final error?) ...[
            const SizedBox(height: 12),
            Semantics(
              liveRegion: true,
              child: Text(
                error,
                style: rpgFieldLabel.copyWith(color: const Color(0xFFFF9B73)),
              ),
            ),
          ],
          const SizedBox(height: 20),
          PixelButton(
            onPressed: _busy ? null : _submit,
            child: Text(
              _busy
                  ? 'Aguarde…'
                  : _creating
                  ? 'Criar conta'
                  : 'Entrar',
            ),
          ),
          const SizedBox(height: 12),
          PixelButton(
            tone: PixelButtonTone.neutral,
            onPressed: _busy ? null : _switch,
            child: Text(_creating ? 'Já tenho conta' : 'Criar conta nova'),
          ),
        ],
      ),
    ),
  );

  @override
  Widget build(BuildContext context) {
    final expired = ref.watch(rpgAccountProvider.notifier).expired;
    final deviceData = ref.watch(rpgDeviceDataWaitingProvider).value ?? false;
    return RpgBackground(
      RpgBackdrop.splash,
      child: Scaffold(
        backgroundColor: Colors.transparent,
        body: SafeArea(
          child: LayoutBuilder(
            builder: (context, constraints) {
              // Where the splash screen draws the logo (see SplashScreen).
              final splashWidth = math.min(constraints.maxWidth, 402) * (348.87 / 401.98);
              final splashTop =
                  (constraints.maxHeight - splashWidth * _logoRatio) * (1 - 0.096) / 2;
              final logoWidth = _open ? math.min(splashWidth, 240.0) : splashWidth;
              return SingleChildScrollView(
                child: Column(
                  children: [
                    AnimatedContainer(
                      duration: _move,
                      curve: Curves.easeOutCubic,
                      height: _open ? 32 : math.max(splashTop, 0),
                    ),
                    AnimatedContainer(
                      duration: _move,
                      curve: Curves.easeOutCubic,
                      width: logoWidth,
                      height: logoWidth * _logoRatio,
                      child: Image.asset(
                        'assets/rpgenda/logo_transparent.png',
                        fit: BoxFit.contain,
                        filterQuality: FilterQuality.none,
                        semanticLabel: 'RPGenda',
                      ),
                    ),
                    const SizedBox(height: 24),
                    IgnorePointer(
                      ignoring: !_open,
                      child: AnimatedOpacity(
                        duration: _move,
                        curve: Curves.easeIn,
                        opacity: _open ? 1 : 0,
                        child: ConstrainedBox(
                          constraints: const BoxConstraints(maxWidth: 500),
                          child: Padding(
                            padding: const EdgeInsets.fromLTRB(24, 0, 24, 24),
                            child: _form(expired, deviceData),
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
              );
            },
          ),
        ),
      ),
    );
  }
}
