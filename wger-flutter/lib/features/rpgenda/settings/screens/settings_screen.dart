import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:wger/core/local_mode.dart';
import 'package:wger/core/widgets/about.dart';
import 'package:wger/features/account/widgets/settings/health_sync.dart';
import 'package:wger/features/measurements/screens/measurement_categories_screen.dart';
import 'package:wger/features/rpgenda/account/account_session.dart';
import 'package:wger/features/rpgenda/account/account_sync.dart';
import 'package:wger/features/rpgenda/catalogue/screens/catalogue_screen.dart';
import 'package:wger/features/rpgenda/feel/prefs.dart';
import 'package:wger/features/rpgenda/feel/sfx.dart';
import 'package:wger/features/rpgenda/hero/hero_look.dart';
import 'package:wger/features/rpgenda/hero/hero_sprite.dart';
import 'package:wger/features/rpgenda/hero/screens/hero_screen.dart';
import 'package:wger/features/rpgenda/providers/rpgenda_controller.dart';
import 'package:wger/features/rpgenda/widgets/design.dart';
import 'package:wger/features/rpgenda/widgets/pixel_button.dart';
import 'package:wger/features/trophies/screens/trophy_screen.dart';

class RpgSettingsScreen extends ConsumerWidget {
  const RpgSettingsScreen({super.key});
  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final account = ref.watch(rpgAccountProvider).value;
    return ListView(
      padding: const EdgeInsets.all(24),
      children: [
        const RpgHeading('Configurações', back: false),
        if (account != null)
          _AccountPanel(account)
        else
          const RpgPanel(
            child: Text(
              localMode
                  ? 'Modo local • seus treinos ficam salvos neste aparelho.'
                  : 'Modo conectado • dados vinculados à sua conta no servidor.',
            ),
          ),
        const _HeroPanel(),
        const _FeelPanel(),
        PixelButton(
          onPressed: () => Navigator.push(
            context,
            MaterialPageRoute<void>(builder: (_) => const RpgCatalogue()),
          ),
          child: const Text('Todos os Exercícios'),
        ),
        if (!localMode) ...[
          const HealthSyncSettingsTile(),
          ListTile(
            title: const Text('Medidas de saúde'),
            trailing: const Icon(Icons.chevron_right),
            onTap: () => Navigator.pushNamed(context, MeasurementCategoriesScreen.routeName),
          ),
          ListTile(
            title: const Text('Troféus'),
            trailing: const Icon(Icons.chevron_right),
            onTap: () => Navigator.pushNamed(context, TrophyScreen.routeName),
          ),
        ],
        ListTile(
          title: const Text('Sobre o RPGenda'),
          trailing: const Icon(Icons.chevron_right),
          onTap: () => Navigator.pushNamed(context, AboutPage.routeName),
        ),
        const SizedBox(height: 24),
        const Text(
          'Os indicadores de vida e a insígnia são visuais. As regras de XP e recompensas ainda precisam ser definidas.',
          style: TextStyle(fontSize: 12),
        ),
      ],
    );
  }
}

/// The hero, and the way to change it.
class _HeroPanel extends ConsumerWidget {
  const _HeroPanel();
  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final hero =
        ref.watch(rpgendaProvider.select((data) => data.value?.hero)) ?? const RpgHeroLook();
    return RpgPanel(
      child: Row(
        children: [
          RpgHeroSprite(hero, size: 56),
          const SizedBox(width: 16),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                const RpgSectionLabel('Personagem'),
                const SizedBox(height: 4),
                Text(
                  hero.kindData.name,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    fontFamily: 'GrapeSoda',
                    fontSize: 28,
                    color: Colors.white,
                  ),
                ),
                const SizedBox(height: 12),
                PixelButton(
                  tone: PixelButtonTone.action,
                  onPressed: () => Navigator.push(
                    context,
                    MaterialPageRoute<void>(builder: (_) => const RpgHeroScreen()),
                  ),
                  child: const Text('Trocar'),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

/// Sound and motion, for this device.
class _FeelPanel extends ConsumerWidget {
  const _FeelPanel();
  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final prefs = ref.watch(rpgPrefsProvider);
    final notifier = ref.read(rpgPrefsProvider.notifier);
    return RpgPanel(
      padding: const EdgeInsets.fromLTRB(16, 16, 8, 8),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          const RpgSectionLabel('Som e animação'),
          _Toggle(
            label: 'Sons',
            hint: 'Efeitos nos botões e nas conquistas.',
            value: prefs.sound,
            onChanged: (on) async {
              await notifier.setSound(on);
              // Switching it on is heard at once.
              ref.read(rpgSfxProvider).play(RpgSound.confirm);
            },
          ),
          _Toggle(
            label: 'Animações',
            hint: 'Personagem, tochas e morcegos em movimento.',
            value: prefs.motion,
            onChanged: (on) {
              ref.read(rpgSfxProvider).play(RpgSound.tab);
              notifier.setMotion(on);
            },
          ),
        ],
      ),
    );
  }
}

class _Toggle extends StatelessWidget {
  const _Toggle({
    required this.label,
    required this.hint,
    required this.value,
    required this.onChanged,
  });
  final String label;
  final String hint;
  final bool value;
  final ValueChanged<bool> onChanged;

  @override
  Widget build(BuildContext context) => MergeSemantics(
    child: InkWell(
      onTap: () => onChanged(!value),
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 6),
        child: Row(
          children: [
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(label, style: rpgFieldText),
                  const SizedBox(height: 2),
                  Text(hint, style: rpgFieldLabel),
                ],
              ),
            ),
            Checkbox(value: value, onChanged: (on) => onChanged(on ?? false)),
          ],
        ),
      ),
    ),
  );
}

/// Who is signed in, whether the server has everything, and the way out.
class _AccountPanel extends ConsumerStatefulWidget {
  const _AccountPanel(this.account);
  final RpgAccount account;
  @override
  ConsumerState<_AccountPanel> createState() => _AccountPanelState();
}

class _AccountPanelState extends ConsumerState<_AccountPanel> {
  bool _leaving = false;

  Future<void> _signOut() async {
    setState(() => _leaving = true);
    final controller = ref.read(rpgendaProvider.notifier);
    try {
      // The copy on this device is removed on the way out, so first make sure the
      // server has all of it.
      final sent = await controller.flush();
      if (!mounted) {
        return;
      }
      if (!sent &&
          !await rpgConfirm(
            context,
            'Sair sem sincronizar?',
            'Algumas alterações ainda não chegaram ao servidor. Elas ficam guardadas neste '
                'aparelho e são enviadas quando você entrar de novo nesta conta.',
            accept: 'Sair',
          )) {
        return;
      }
      await controller.signOut();
    } finally {
      if (mounted) {
        setState(() => _leaving = false);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final status = switch (ref.watch(rpgSyncStatusProvider)) {
      RpgSyncStatus.synced => 'Treinos salvos na sua conta.',
      RpgSyncStatus.pending => 'Salvando alterações na sua conta…',
      RpgSyncStatus.offline =>
        'Sem conexão. As alterações ficam neste aparelho e são enviadas quando a rede voltar.',
      RpgSyncStatus.failed =>
        'Não foi possível salvar na conta. As alterações continuam neste aparelho.',
    };
    return RpgPanel(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          const RpgSectionLabel('Conta'),
          const SizedBox(height: 4),
          Text(
            widget.account.username,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: const TextStyle(fontFamily: 'GrapeSoda', fontSize: 28, color: Colors.white),
          ),
          const SizedBox(height: 4),
          Text(status, style: rpgFieldLabel),
          const SizedBox(height: 16),
          PixelButton(
            tone: PixelButtonTone.neutral,
            onPressed: _leaving ? null : _signOut,
            child: Text(_leaving ? 'Saindo…' : 'Sair da conta'),
          ),
        ],
      ),
    );
  }
}
