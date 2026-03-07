// lib/screens/settings_screen.dart
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../providers/settings_provider.dart';

class SettingsScreen extends StatelessWidget {
  const SettingsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Consumer<SettingsProvider>(
      builder: (context, settings, _) {
        return Scaffold(
          body: Container(
            decoration: const BoxDecoration(
              gradient: LinearGradient(
                begin: Alignment.topCenter,
                end: Alignment.bottomCenter,
                colors: [Color(0xFF1A0F0A), Color(0xFF2C1810)],
              ),
            ),
            child: SafeArea(
              child: Column(
                children: [
                  _buildAppBar(context),
                  Expanded(
                    child: ListView(
                      padding: const EdgeInsets.all(16),
                      children: [
                        _buildSection('Appearance', [
                          _buildThemeTile(context, settings),
                          _buildBoardStyleTile(context, settings),
                        ]),
                        const SizedBox(height: 20),
                        _buildSection('Gameplay', [
                          _buildSwitchTile(
                            'Show Legal Moves',
                            'Highlight valid squares when piece selected',
                            Icons.grid_on,
                            settings.showLegalMoves,
                            (_) => settings.toggleLegalMoves(),
                          ),
                          _buildSwitchTile(
                            'Show Last Move',
                            'Highlight the previous move on the board',
                            Icons.history,
                            settings.showLastMove,
                            (_) => settings.toggleLastMove(),
                          ),
                          _buildSwitchTile(
                            'Animations',
                            'Enable smooth piece animations',
                            Icons.animation,
                            settings.animationsEnabled,
                            (_) => settings.toggleAnimations(),
                          ),
                        ]),
                        const SizedBox(height: 20),
                        _buildSection('Audio', [
                          _buildSwitchTile(
                            'Sound Effects',
                            'Play sounds for moves and captures',
                            Icons.volume_up,
                            settings.soundEnabled,
                            (_) => settings.toggleSound(),
                          ),
                        ]),
                        const SizedBox(height: 20),
                        _buildSection('About', [
                          _buildInfoTile('Version', '1.0.0'),
                          _buildInfoTile('Engine', 'Custom Alpha-Beta Minimax'),
                          _buildInfoTile('Online', 'Firebase Realtime Database'),
                        ]),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),
        );
      },
    );
  }

  Widget _buildAppBar(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 8),
      child: Row(
        children: [
          IconButton(
            icon: const Icon(Icons.arrow_back_ios, color: Colors.white70),
            onPressed: () => Navigator.pop(context),
          ),
          const Text(
            'Settings',
            style: TextStyle(
              color: Colors.white,
              fontSize: 20,
              fontWeight: FontWeight.bold,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildSection(String title, List<Widget> children) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Padding(
          padding: const EdgeInsets.only(left: 4, bottom: 8),
          child: Text(
            title.toUpperCase(),
            style: const TextStyle(
              color: Color(0xFFD4A017),
              fontSize: 12,
              fontWeight: FontWeight.w600,
              letterSpacing: 1.5,
            ),
          ),
        ),
        Container(
          decoration: BoxDecoration(
            color: Colors.white.withOpacity(0.05),
            borderRadius: BorderRadius.circular(12),
            border: Border.all(color: Colors.white12),
          ),
          child: Column(
            children: children.asMap().entries.map((entry) {
              final isLast = entry.key == children.length - 1;
              return Column(
                children: [
                  entry.value,
                  if (!isLast) Divider(color: Colors.white12, height: 1),
                ],
              );
            }).toList(),
          ),
        ),
      ],
    );
  }

  Widget _buildSwitchTile(
    String title,
    String subtitle,
    IconData icon,
    bool value,
    Function(bool) onChanged,
  ) {
    return ListTile(
      leading: Icon(icon, color: const Color(0xFFD4A017), size: 22),
      title: Text(title, style: const TextStyle(color: Colors.white, fontSize: 15)),
      subtitle: Text(subtitle, style: const TextStyle(color: Colors.white38, fontSize: 12)),
      trailing: Switch.adaptive(
        value: value,
        onChanged: onChanged,
        activeColor: const Color(0xFFD4A017),
      ),
    );
  }

  Widget _buildThemeTile(BuildContext context, SettingsProvider settings) {
    return ListTile(
      leading: const Icon(Icons.brightness_6, color: Color(0xFFD4A017), size: 22),
      title: const Text('Theme', style: TextStyle(color: Colors.white, fontSize: 15)),
      trailing: DropdownButton<ThemeMode>(
        value: settings.themeMode,
        dropdownColor: const Color(0xFF2C1810),
        style: const TextStyle(color: Colors.white, fontSize: 14),
        underline: const SizedBox(),
        items: const [
          DropdownMenuItem(value: ThemeMode.light, child: Text('Light')),
          DropdownMenuItem(value: ThemeMode.dark, child: Text('Dark')),
          DropdownMenuItem(value: ThemeMode.system, child: Text('System')),
        ],
        onChanged: (v) {
          if (v != null) settings.setThemeMode(v);
        },
      ),
    );
  }

  Widget _buildBoardStyleTile(BuildContext context, SettingsProvider settings) {
    final styles = ['Classic', 'Wood', 'Marble', 'Green'];
    return ListTile(
      leading: const Icon(Icons.grid_view, color: Color(0xFFD4A017), size: 22),
      title: const Text('Board Style', style: TextStyle(color: Colors.white, fontSize: 15)),
      trailing: DropdownButton<int>(
        value: settings.boardStyle,
        dropdownColor: const Color(0xFF2C1810),
        style: const TextStyle(color: Colors.white, fontSize: 14),
        underline: const SizedBox(),
        items: styles.asMap().entries.map((e) =>
          DropdownMenuItem(value: e.key, child: Text(e.value)),
        ).toList(),
        onChanged: (v) {
          if (v != null) settings.setBoardStyle(v);
        },
      ),
    );
  }

  Widget _buildInfoTile(String label, String value) {
    return ListTile(
      title: Text(label, style: const TextStyle(color: Colors.white70, fontSize: 14)),
      trailing: Text(value, style: const TextStyle(color: Colors.white38, fontSize: 13)),
    );
  }
}
