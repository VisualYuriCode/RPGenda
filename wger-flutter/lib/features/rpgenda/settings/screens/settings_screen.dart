import 'package:material_ui/material_ui.dart';
import 'package:wger/core/local_mode.dart';
import 'package:wger/core/widgets/about.dart';
import 'package:wger/features/account/widgets/settings/health_sync.dart';
import 'package:wger/features/measurements/screens/measurement_categories_screen.dart';
import 'package:wger/features/rpgenda/catalogue/screens/catalogue_screen.dart';
import 'package:wger/features/rpgenda/widgets/design.dart';
import 'package:wger/features/rpgenda/widgets/pixel_button.dart';
import 'package:wger/features/trophies/screens/trophy_screen.dart';

class RpgSettingsScreen extends StatelessWidget {
  const RpgSettingsScreen({super.key});
  @override
  Widget build(BuildContext context) => ListView(
    padding: const EdgeInsets.all(24),
    children: [
      const RpgHeading('Configurações', back: false),
      const RpgPanel(
        child: Text(
          localMode
              ? 'Modo local • seus treinos ficam salvos neste aparelho.'
              : 'Modo conectado • dados vinculados à sua conta no servidor.',
        ),
      ),
      PixelButton(
        onPressed: () =>
            Navigator.push(context, MaterialPageRoute<void>(builder: (_) => const RpgCatalogue())),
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
