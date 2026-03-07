// lib/screens/offline_setup_screen.dart
import 'package:flutter/material.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:provider/provider.dart';
import '../models/chess_models.dart';
import '../providers/game_provider.dart';
import 'offline_game_screen.dart';

class OfflineSetupScreen extends StatefulWidget {
  const OfflineSetupScreen({super.key});

  @override
  State<OfflineSetupScreen> createState() => _OfflineSetupScreenState();
}

class _OfflineSetupScreenState extends State<OfflineSetupScreen> {
  AIDifficulty _selectedDifficulty = AIDifficulty.medium;
  PlayerColor _selectedColor = PlayerColor.white;

  @override
  Widget build(BuildContext context) {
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
              // App Bar
              _buildAppBar(context),
              Expanded(
                child: SingleChildScrollView(
                  padding: const EdgeInsets.all(20),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const SizedBox(height: 10),
                      _buildSectionTitle('Choose Difficulty'),
                      const SizedBox(height: 16),
                      _buildDifficultyCards(),
                      const SizedBox(height: 32),
                      _buildSectionTitle('Play As'),
                      const SizedBox(height: 16),
                      _buildColorSelector(),
                      const SizedBox(height: 48),
                      _buildStartButton(context),
                    ],
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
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
            'Offline Game',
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

  Widget _buildSectionTitle(String title) {
    return Text(
      title,
      style: const TextStyle(
        color: Colors.white70,
        fontSize: 14,
        fontWeight: FontWeight.w600,
        letterSpacing: 1.5,
      ),
    ).animate().fadeIn().slideX(begin: -0.1);
  }

  Widget _buildDifficultyCards() {
    final difficulties = [
      _DifficultyInfo(
        difficulty: AIDifficulty.easy,
        label: 'Easy',
        description: 'Random moves\nPerfect for beginners',
        icon: '🐣',
        color: const Color(0xFF4CAF50),
      ),
      _DifficultyInfo(
        difficulty: AIDifficulty.medium,
        label: 'Medium',
        description: 'Strategic play\nGood challenge',
        icon: '⚔️',
        color: const Color(0xFFFF9800),
      ),
      _DifficultyInfo(
        difficulty: AIDifficulty.impossible,
        label: 'Impossible',
        description: 'Depth 5+ engine\nNearly unbeatable',
        icon: '💀',
        color: const Color(0xFFF44336),
      ),
    ];

    return Column(
      children: difficulties
          .asMap()
          .entries
          .map((entry) => Padding(
                padding: const EdgeInsets.only(bottom: 12),
                child: _DifficultyCard(
                  info: entry.value,
                  isSelected: _selectedDifficulty == entry.value.difficulty,
                  onTap: () => setState(
                      () => _selectedDifficulty = entry.value.difficulty),
                ),
              ).animate(delay: Duration(milliseconds: entry.key * 100))
              .fadeIn()
              .slideX(begin: 0.2))
          .toList(),
    );
  }

  Widget _buildColorSelector() {
    return Row(
      children: [
        Expanded(
          child: _ColorCard(
            color: PlayerColor.white,
            isSelected: _selectedColor == PlayerColor.white,
            onTap: () => setState(() => _selectedColor = PlayerColor.white),
          ),
        ),
        const SizedBox(width: 12),
        Expanded(
          child: _ColorCard(
            color: PlayerColor.black,
            isSelected: _selectedColor == PlayerColor.black,
            onTap: () => setState(() => _selectedColor = PlayerColor.black),
          ),
        ),
      ],
    ).animate().fadeIn(delay: 400.ms);
  }

  Widget _buildStartButton(BuildContext context) {
    return SizedBox(
      width: double.infinity,
      child: ElevatedButton(
        onPressed: () {
          context.read<GameProvider>().initGame(
                difficulty: _selectedDifficulty,
                playerColor: _selectedColor,
              );
          Navigator.push(
            context,
            MaterialPageRoute(builder: (_) => const OfflineGameScreen()),
          );
        },
        style: ElevatedButton.styleFrom(
          backgroundColor: const Color(0xFFD4A017),
          foregroundColor: Colors.white,
          padding: const EdgeInsets.symmetric(vertical: 16),
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
        ),
        child: const Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(Icons.play_arrow, size: 24),
            SizedBox(width: 8),
            Text(
              'Start Game',
              style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
            ),
          ],
        ),
      ),
    ).animate().fadeIn(delay: 500.ms).slideY(begin: 0.2);
  }
}

class _DifficultyInfo {
  final AIDifficulty difficulty;
  final String label;
  final String description;
  final String icon;
  final Color color;

  const _DifficultyInfo({
    required this.difficulty,
    required this.label,
    required this.description,
    required this.icon,
    required this.color,
  });
}

class _DifficultyCard extends StatelessWidget {
  final _DifficultyInfo info;
  final bool isSelected;
  final VoidCallback onTap;

  const _DifficultyCard({
    required this.info,
    required this.isSelected,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 200),
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: isSelected ? info.color.withOpacity(0.2) : Colors.white.withOpacity(0.05),
          borderRadius: BorderRadius.circular(12),
          border: Border.all(
            color: isSelected ? info.color : Colors.white12,
            width: isSelected ? 2 : 1,
          ),
        ),
        child: Row(
          children: [
            Text(info.icon, style: const TextStyle(fontSize: 32)),
            const SizedBox(width: 16),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    info.label,
                    style: TextStyle(
                      color: isSelected ? info.color : Colors.white,
                      fontSize: 18,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  Text(
                    info.description,
                    style: const TextStyle(color: Colors.white54, fontSize: 12),
                  ),
                ],
              ),
            ),
            if (isSelected)
              Icon(Icons.check_circle, color: info.color, size: 24),
          ],
        ),
      ),
    );
  }
}

class _ColorCard extends StatelessWidget {
  final PlayerColor color;
  final bool isSelected;
  final VoidCallback onTap;

  const _ColorCard({
    required this.color,
    required this.isSelected,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final isWhite = color == PlayerColor.white;
    final label = isWhite ? 'White' : 'Black';
    final piece = isWhite ? '♔' : '♚';
    final fgColor = isWhite ? Colors.black : Colors.white;
    final bgColor = isWhite ? Colors.white : const Color(0xFF1A1A2E);
    final borderColor = isSelected ? const Color(0xFFD4A017) : Colors.white12;

    return GestureDetector(
      onTap: onTap,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 200),
        padding: const EdgeInsets.symmetric(vertical: 20),
        decoration: BoxDecoration(
          color: bgColor,
          borderRadius: BorderRadius.circular(12),
          border: Border.all(
            color: borderColor,
            width: isSelected ? 2 : 1,
          ),
        ),
        child: Column(
          children: [
            Text(piece, style: TextStyle(fontSize: 36, color: fgColor)),
            const SizedBox(height: 8),
            Text(
              label,
              style: TextStyle(
                color: fgColor,
                fontSize: 16,
                fontWeight: FontWeight.bold,
              ),
            ),
            Text(
              isWhite ? 'First move' : 'Second move',
              style: TextStyle(color: fgColor.withOpacity(0.5), fontSize: 11),
            ),
          ],
        ),
      ),
    );
  }
}
