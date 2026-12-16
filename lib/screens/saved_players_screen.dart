import 'package:flutter/material.dart';

import '../l10n/language.dart';
import '../services/game_feedback.dart';
import '../widgets/neon_menu_button.dart';

class SavedPlayersScreen extends StatelessWidget {
  const SavedPlayersScreen({
    super.key,
    required this.players,
    required this.hex,
    this.classic = false,
  });

  final List<String> players;
  final bool hex, classic;

  @override
  Widget build(BuildContext context) {
    const neonColor = Color(0xFF53DFF6);

    return Scaffold(
      backgroundColor: const Color(0xFF020C14),
      body: Container(
        decoration: const BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [Color(0xFF133C4E), Color(0xFF051421), Color(0xFF020C14)],
          ),
        ),
        child: SafeArea(
          child: LayoutBuilder(
            builder: (context, constraints) {
              final compact = constraints.maxWidth < 380;
              final horizontalPadding = compact ? 16.0 : 24.0;

              return Padding(
                padding: EdgeInsets.symmetric(
                  horizontal: horizontalPadding,
                  vertical: compact ? 12 : 18,
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Row(
                      children: [
                        IconButton(
                          onPressed: () {
                            GameFeedback.button(context);
                            Navigator.pop(context);
                          },
                          icon: const Icon(
                            Icons.arrow_back,
                            color: Colors.white,
                          ),
                          tooltip: context.tr('Geri', 'Back'),
                        ),
                        const SizedBox(width: 8),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                hex
                                    ? 'Hekzagram 3D'
                                    : classic
                                    ? 'Nanogram 3D'
                                    : 'Dihegram 3D',
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: TextStyle(
                                  color: neonColor,
                                  fontSize: compact ? 12 : 13,
                                  fontWeight: FontWeight.w700,
                                  letterSpacing: 1.1,
                                ),
                              ),
                              Text(
                                context.tr(
                                  'Kayıtlı oyuncular',
                                  'Saved players',
                                ),
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: TextStyle(
                                  color: Colors.white,
                                  fontSize: compact ? 20 : 24,
                                  fontWeight: FontWeight.w800,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                    SizedBox(height: compact ? 16 : 22),
                    Expanded(
                      child: players.isEmpty
                          ? Center(
                              child: Text(
                                context.tr(
                                  'Kayıtlı oyuncu bulunamadı.',
                                  'No saved players found.',
                                ),
                                textAlign: TextAlign.center,
                                style: TextStyle(
                                  color: Colors.white.withValues(alpha: 0.7),
                                  fontSize: compact ? 14 : 16,
                                ),
                              ),
                            )
                          : ListView.separated(
                              itemCount: players.length,
                              separatorBuilder: (_, _) =>
                                  SizedBox(height: compact ? 10 : 12),
                              itemBuilder: (context, index) {
                                final name = players[index];
                                return NeonMenuButton(
                                  key: ValueKey('saved_player_$name'),
                                  label: name,
                                  icon: Icons.person_outline,
                                  highlighted: index == 0,
                                  neonColor: neonColor,
                                  onTap: () {
                                    GameFeedback.button(context);
                                    Navigator.pop(context, name);
                                  },
                                );
                              },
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
