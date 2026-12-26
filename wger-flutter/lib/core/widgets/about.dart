/*
 * This file is part of wger Workout Manager <https://github.com/wger-project>.
 * Copyright (c) 2020 - 2026 wger Team
 *
 * wger Workout Manager is free software: you can redistribute it and/or modify
 * it under the terms of the GNU Affero General Public License as published by
 * the Free Software Foundation, either version 3 of the License, or
 * (at your option) any later version.
 *
 * This program is distributed in the hope that it will be useful,
 * but WITHOUT ANY WARRANTY; without even the implied warranty of
 * MERCHANTABILITY or FITNESS FOR A PARTICULAR PURPOSE.  See the
 * GNU Affero General Public License for more details.
 *
 * You should have received a copy of the GNU Affero General Public License
 * along with this program.  If not, see <http://www.gnu.org/licenses/>.
 */

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:wger/core/consts.dart';
import 'package:wger/core/errors.dart' show buildGithubIssueUrl, collectAppVersion;
import 'package:wger/core/helpers.dart' show makePageUri;
import 'package:wger/core/logs.dart';
import 'package:wger/core/misc.dart';
import 'package:wger/core/network/auth_notifier.dart';
import 'package:wger/core/wide_screen_wrapper.dart';
import 'package:wger/l10n/generated/app_localizations.dart';
import 'package:wger/powersync/sync_diagnostics.dart' show collectSyncDiagnostics;

import 'log_overview.dart';

class AboutPage extends ConsumerWidget {
  static String routeName = '/AboutPage';

  const AboutPage({super.key});

  Widget _buildSectionSpacer() => const SizedBox(height: 24.0);

  // Helper function for section headers
  Widget _buildSectionHeader(BuildContext context, String title) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 8.0),
      child: Text(
        title,
        style: Theme.of(context).textTheme.titleLarge?.copyWith(fontWeight: FontWeight.bold),
      ),
    );
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final authState = ref.watch(authProvider).value;
    final i18n = AppLocalizations.of(context);
    final today = DateTime.now();

    // The terms are the server operator's, not ours, so point at the instance
    // the user is actually connected to
    final serverUrl = authState?.serverUrl;

    return Scaffold(
      appBar: AppBar(title: Text(i18n.aboutPageTitle)),
      body: WidescreenWrapper(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(20.0),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Image.asset(
                    'assets/rpgenda/logo.png',
                    width: 108,
                    semanticLabel: 'RPGenda',
                  ),
                  const SizedBox(width: 20),
                  Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      const Text(
                        'RPGenda',
                        style: TextStyle(
                          fontSize: 23,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                      Text(
                        'App: ${authState?.applicationVersion?.version ?? 'N/A'}\n'
                        'Server: ${authState?.serverVersion ?? 'N/A'}',
                        style: Theme.of(context).textTheme.bodySmall,
                      ),
                      Padding(
                        padding: const EdgeInsets.only(top: 4.0),
                        child: Text(
                          '\u{a9} ${today.year} wger contributors',
                          style: Theme.of(context).textTheme.bodySmall,
                        ),
                      ),
                    ],
                  ),
                ],
              ),

              _buildSectionSpacer(),
              _buildSectionHeader(context, i18n.aboutWhySupportTitle),
              Text(i18n.aboutDescription),

              _buildSectionSpacer(),
              _buildSectionHeader(context, i18n.aboutContributeTitle),
              Text(i18n.aboutContributeText),
              ListTile(
                leading: const Icon(Icons.bug_report),
                trailing: const Icon(Icons.arrow_outward),
                title: Text(i18n.aboutBugsListTitle),
                contentPadding: EdgeInsets.zero,
                // Pre-fill the report with the app logs and the sync
                // snapshot, so user-initiated issues carry the same context
                // as crash reports
                onTap: () async {
                  final url = buildGithubIssueUrl(
                    applicationLogs: InMemoryLogStore().getFormattedLogs(),
                    syncDiagnostics: await collectSyncDiagnostics(),
                    appVersion: await collectAppVersion(),
                    serverVersion: authState?.serverVersion,
                  );
                  if (context.mounted) {
                    launchURL(url, context);
                  }
                },
              ),
              ListTile(
                leading: const Icon(Icons.translate),
                trailing: const Icon(Icons.arrow_outward),
                title: Text(i18n.aboutTranslationListTitle),
                contentPadding: EdgeInsets.zero,
                onTap: () => launchURL(WEBLATE_URL, context),
              ),
              ListTile(
                leading: const Icon(Icons.code),
                trailing: const Icon(Icons.arrow_outward),
                title: Text(i18n.aboutSourceListTitle),
                contentPadding: EdgeInsets.zero,
                onTap: () => launchURL(GITHUB_REPO_URL, context),
              ),
              _buildSectionHeader(context, i18n.others),

              ListTile(
                leading: const Icon(Icons.article),
                trailing: const Icon(Icons.chevron_right),
                title: Text(i18n.applicationLogs),
                contentPadding: EdgeInsets.zero,
                onTap: () {
                  Navigator.of(context).pushNamed(LogOverviewPage.routeName);
                },
              ),
              ListTile(
                leading: const Icon(Icons.article),
                trailing: const Icon(Icons.chevron_right),
                title: Text(i18n.aboutViewLicensesTitle),
                contentPadding: EdgeInsets.zero,
                onTap: () {
                  showLicensePage(
                    context: context,
                    applicationName: 'RPGenda',
                    applicationVersion:
                        'App: ${authState?.applicationVersion?.version ?? 'N/A'} / '
                        'Server: ${authState?.serverVersion ?? 'N/A'}',
                    applicationLegalese: '\u{a9} ${today.year} wger contributors',
                  );
                },
              ),
              ListTile(
                leading: const Icon(Icons.article),
                trailing: const Icon(Icons.arrow_outward),
                title: Text(i18n.aboutViewDocsTitle),
                contentPadding: EdgeInsets.zero,
                onTap: () => launchURL(GITHUB_REPO_URL, context),
              ),
              if (serverUrl != null)
                ListTile(
                  leading: const Icon(Icons.privacy_tip),
                  trailing: const Icon(Icons.arrow_outward),
                  title: Text(i18n.aboutPrivacyPolicyTitle),
                  contentPadding: EdgeInsets.zero,
                  onTap: () =>
                      launchURL(makePageUri(serverUrl, TERMS_OF_SERVICE_PATH).toString(), context),
                ),
            ],
          ),
        ),
      ),
    );
  }
}
