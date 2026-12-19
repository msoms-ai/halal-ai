import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:url_launcher/url_launcher.dart';

import '../core/config/app_config.dart';
import '../core/l10n/app_localizations.dart';
import '../core/theme/app_theme.dart';
import '../models/country_info.dart';
import '../providers/app_provider.dart';

/// Settings screen for Language, Light/Dark Theme, Country (manual or Auto Detect),
/// Gemini API configuration, and developer link (msoms.ai).
class SettingsScreen extends StatefulWidget {
  const SettingsScreen({super.key});

  @override
  State<SettingsScreen> createState() => _SettingsScreenState();
}

class _SettingsScreenState extends State<SettingsScreen> {
  late final TextEditingController _apiKeyController;
  late final TextEditingController _modelController;
  bool _obscureApiKey = true;
  bool _detectingLocation = false;

  @override
  void initState() {
    super.initState();
    final provider = context.read<AppProvider>();
    _apiKeyController = TextEditingController(text: provider.geminiApiKey);
    _modelController = TextEditingController(text: provider.geminiModel);
  }

  @override
  void dispose() {
    _apiKeyController.dispose();
    _modelController.dispose();
    super.dispose();
  }

  Future<void> _autoDetectLocation() async {
    if (_detectingLocation) return;
    setState(() => _detectingLocation = true);
    final provider = context.read<AppProvider>();
    final l10n = AppLocalizations.of(context);

    try {
      final detected = await provider.autoDetectCountry();
      if (!mounted) return;
      if (detected != null) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              '${l10n.locationDetectedSuccess} ${detected.flag} ${detected.displayName(provider.isArabic)}',
            ),
          ),
        );
      } else {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(l10n.locationDetectFailed)),
        );
      }
    } finally {
      if (mounted) {
        setState(() => _detectingLocation = false);
      }
    }
  }

  Future<void> _saveGeminiSettings() async {
    final l10n = AppLocalizations.of(context);
    await context.read<AppProvider>().saveGeminiConfig(
          apiKey: _apiKeyController.text,
          model: _modelController.text,
        );
    if (!mounted) return;
    FocusScope.of(context).unfocus();
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(l10n.settingsSaved)),
    );
  }

  Future<void> _openDeveloperSite() async {
    final uri = Uri.parse(AppConfig.developerUrl);
    await launchUrl(uri, mode: LaunchMode.externalApplication);
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final provider = context.watch<AppProvider>();

    return Scaffold(
      appBar: AppBar(title: Text(l10n.settingsTitle)),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(16, 8, 16, 32),
        children: [
          // Country & Location Section
          _SectionTitle(title: l10n.locationSection),
          Card(
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Text(
                    l10n.locationExplanation,
                    style: Theme.of(context).textTheme.bodySmall?.copyWith(
                          color: Theme.of(context).colorScheme.onSurfaceVariant,
                        ),
                  ),
                  const SizedBox(height: 14),
                  DropdownButtonFormField<String>(
                    value: provider.country.isoCode,
                    isExpanded: true,
                    decoration: InputDecoration(
                      labelText: l10n.selectCountryLabel,
                      prefixIcon: const Icon(Icons.public_rounded),
                    ),
                    items: CountryInfo.supportedCountries
                        .map(
                          (c) => DropdownMenuItem<String>(
                            value: c.isoCode,
                            child: Text(
                              '${c.flag}  ${c.displayName(provider.isArabic)} (${c.currencyCode})',
                              overflow: TextOverflow.ellipsis,
                            ),
                          ),
                        )
                        .toList(),
                    onChanged: (iso) {
                      if (iso != null) {
                        provider.setCountry(CountryInfo.byIsoCode(iso));
                      }
                    },
                  ),
                  const SizedBox(height: 12),
                  ElevatedButton.icon(
                    onPressed:
                        _detectingLocation ? null : _autoDetectLocation,
                    icon: _detectingLocation
                        ? const SizedBox(
                            width: 18,
                            height: 18,
                            child: CircularProgressIndicator(
                              strokeWidth: 2,
                              color: Colors.white,
                            ),
                          )
                        : const Icon(Icons.my_location_rounded),
                    label: Text(
                      _detectingLocation
                          ? l10n.detectingLocation
                          : l10n.autoDetectCountry,
                    ),
                  ),
                ],
              ),
            ),
          ),

          const SizedBox(height: 18),

          // Appearance & Language Section
          _SectionTitle(title: l10n.appearanceSection),
          Card(
            child: Column(
              children: [
                ListTile(
                  leading: const Icon(Icons.translate_rounded),
                  title: Text(l10n.languageLabel),
                  trailing: SegmentedButton<String>(
                    segments: [
                      ButtonSegment<String>(
                        value: 'ar',
                        label: Text(l10n.arabicLanguage),
                      ),
                      ButtonSegment<String>(
                        value: 'en',
                        label: Text(l10n.englishLanguage),
                      ),
                    ],
                    selected: {provider.locale.languageCode},
                    onSelectionChanged: (selection) {
                      provider.setLanguage(selection.first);
                    },
                  ),
                ),
                const Divider(height: 1),
                SwitchListTile(
                  secondary: Icon(
                    provider.isDarkMode
                        ? Icons.dark_mode_rounded
                        : Icons.light_mode_rounded,
                  ),
                  title: Text(
                    provider.isDarkMode
                        ? l10n.darkThemeLabel
                        : l10n.lightThemeLabel,
                  ),
                  value: provider.isDarkMode,
                  onChanged: provider.setDarkMode,
                ),
              ],
            ),
          ),

          const SizedBox(height: 18),

          // Gemini AI Configuration Section
          _SectionTitle(title: l10n.aiConfigSection),
          Card(
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  TextField(
                    controller: _apiKeyController,
                    obscureText: _obscureApiKey,
                    decoration: InputDecoration(
                      labelText: l10n.apiKeyLabel,
                      hintText: l10n.apiKeyHint,
                      prefixIcon: const Icon(Icons.key_rounded),
                      suffixIcon: IconButton(
                        onPressed: () =>
                            setState(() => _obscureApiKey = !_obscureApiKey),
                        icon: Icon(
                          _obscureApiKey
                              ? Icons.visibility_outlined
                              : Icons.visibility_off_outlined,
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(height: 12),
                  TextField(
                    controller: _modelController,
                    decoration: InputDecoration(
                      labelText: l10n.modelLabel,
                      prefixIcon: const Icon(Icons.auto_awesome_rounded),
                    ),
                  ),
                  const SizedBox(height: 12),
                  OutlinedButton.icon(
                    onPressed: _saveGeminiSettings,
                    icon: const Icon(Icons.save_outlined),
                    label: Text(l10n.saveSettings),
                  ),
                ],
              ),
            ),
          ),

          const SizedBox(height: 18),

          // Developer Link Section (msoms.ai)
          _SectionTitle(title: l10n.aboutDeveloperSection),
          Card(
            child: ListTile(
              leading: CircleAvatar(
                backgroundColor: AppTheme.primaryEmerald.withOpacity(0.14),
                child: const Icon(
                  Icons.code_rounded,
                  color: AppTheme.primaryEmerald,
                ),
              ),
              title: const Text(
                AppConfig.developerName,
                style: TextStyle(fontWeight: FontWeight.w700),
              ),
              subtitle: Text('${l10n.developedBy} ${AppConfig.developerName}'),
              trailing: TextButton.icon(
                onPressed: _openDeveloperSite,
                icon: const Icon(Icons.open_in_new_rounded, size: 18),
                label: Text(l10n.visitWebsite),
              ),
              onTap: _openDeveloperSite,
            ),
          ),
        ],
      ),
    );
  }
}

class _SectionTitle extends StatelessWidget {
  const _SectionTitle({required this.title});

  final String title;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 8, left: 4, right: 4),
      child: Text(
        title,
        style: Theme.of(context).textTheme.titleSmall?.copyWith(
              color: AppTheme.primaryEmerald,
              fontWeight: FontWeight.w700,
            ),
      ),
    );
  }
}
