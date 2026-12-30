import 'package:material_ui/material_ui.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/demo/demo_data.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/widgets/adaptive.dart';
import '../../auth/presentation/auth_providers.dart';

/// The main shell after sign-in: a bottom navigation bar with four tabs.
///
/// Only the Home tab has content in milestone 1. Chats, Library and Quizzes
/// show a friendly "coming soon" state and get built in milestones 3–5.
class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  int _tab = 0;

  @override
  Widget build(BuildContext context) {
    final pages = <Widget>[
      const _HomeTab(),
      const _ComingSoon(title: 'Chats', milestone: 3),
      const _ComingSoon(title: 'Library', milestone: 4),
      const _ComingSoon(title: 'Quizzes', milestone: 5),
    ];

    return Scaffold(
      // IndexedStack keeps each tab alive, so switching tabs doesn't lose
      // scroll position.
      body: IndexedStack(index: _tab, children: pages),
      bottomNavigationBar: NavigationBar(
        selectedIndex: _tab,
        onDestinationSelected: (i) => setState(() => _tab = i),
        backgroundColor: Theme.of(context).colorScheme.surfaceContainerLow,
        indicatorColor: Theme.of(context).colorScheme.primaryContainer,
        destinations: [
          NavigationDestination(
            icon: Icon(AppIcons.home(context)),
            selectedIcon: Icon(AppIcons.homeFilled(context)),
            label: 'Home',
          ),
          NavigationDestination(
            icon: Icon(AppIcons.chat(context)),
            selectedIcon: Icon(AppIcons.chatFilled(context)),
            label: 'Chats',
          ),
          NavigationDestination(
            icon: Icon(AppIcons.library(context)),
            selectedIcon: Icon(AppIcons.libraryFilled(context)),
            label: 'Library',
          ),
          NavigationDestination(
            icon: Icon(AppIcons.quiz(context)),
            selectedIcon: Icon(AppIcons.quizFilled(context)),
            label: 'Quizzes',
          ),
        ],
      ),
    );
  }
}

/// The Home tab: greeting, streak card, quick actions and recent chats.
class _HomeTab extends ConsumerWidget {
  const _HomeTab();

  /// "Good morning" / "Good afternoon" / "Good evening" based on the clock.
  String _greeting() {
    final h = DateTime.now().hour;
    if (h < 12) return 'Good morning';
    if (h < 17) return 'Good afternoon';
    return 'Good evening';
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final text = Theme.of(context).textTheme;
    final scheme = Theme.of(context).colorScheme;
    // Name and class come from the student's profile (saved at sign-up),
    // falling back to the login metadata, then a neutral word. Never fall
    // back to a sample name: a real student would be greeted as someone else.
    final user = ref.watch(authStateProvider).value;
    final profile = ref.watch(myProfileProvider).value;
    final firstName = profile?.firstName.trim() ?? '';
    final name = firstName.isNotEmpty
        ? firstName
        : (user?.firstName ?? 'Student');
    final levelSummary = profile?.summary ?? '';

    return SafeArea(
      child: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 640),
          child: ListView(
            padding: const EdgeInsets.fromLTRB(20, 16, 20, 32),
            children: [
              // ---- Header -------------------------------------------------
              Row(
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          _greeting(),
                          style: text.bodyLarge?.copyWith(
                            color: scheme.onSurfaceVariant,
                          ),
                        ),
                        Text('$name 👋', style: text.headlineLarge),
                        if (levelSummary.isNotEmpty)
                          Text(
                            levelSummary,
                            style: text.labelLarge?.copyWith(
                              color: scheme.primary,
                            ),
                          ),
                      ],
                    ),
                  ),
                  // Avatar doubles as a temporary sign-out button until the
                  // Profile screen exists.
                  PopupMenuButton<String>(
                    tooltip: 'Account',
                    onSelected: (_) =>
                        ref.read(authRepositoryProvider).signOut(),
                    itemBuilder: (_) => const [
                      PopupMenuItem(value: 'out', child: Text('Sign out')),
                    ],
                    child: CircleAvatar(
                      radius: 24,
                      backgroundColor: scheme.primaryContainer,
                      child: Text(
                        name.characters.first,
                        style: text.titleLarge?.copyWith(
                          color: scheme.onPrimaryContainer,
                        ),
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 24),

              // ---- Streak / progress card -----------------------------------
              const _StreakCard(),
              const SizedBox(height: 28),

              // ---- Quick actions --------------------------------------------
              Text('What would you like to do?', style: text.titleLarge),
              const SizedBox(height: 14),
              GridView(
                shrinkWrap: true,
                physics: const NeverScrollableScrollPhysics(),
                // A fixed tile height (not an aspect ratio) so tiles never
                // get too short on narrow phones; it grows with the user's
                // text-size setting so large text doesn't overflow either.
                gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
                  crossAxisCount: 2,
                  mainAxisSpacing: 12,
                  crossAxisSpacing: 12,
                  mainAxisExtent: MediaQuery.textScalerOf(context).scale(150),
                ),
                children:
                    [
                          _ActionTile(
                            icon: AppIcons.chat(context),
                            label: 'Ask your tutor',
                            hint: 'Explain any topic',
                          ),
                          _ActionTile(
                            icon: AppIcons.summarise(context),
                            label: 'Summarise notes',
                            hint: 'PDF, slides, photos',
                          ),
                          _ActionTile(
                            icon: AppIcons.quiz(context),
                            label: 'Take a quiz',
                            hint: 'Test what you know',
                          ),
                          _ActionTile(
                            icon: AppIcons.solve(context),
                            label: 'Solve a problem',
                            hint: 'Maths, physics, more',
                          ),
                        ]
                        .animate(interval: 70.ms)
                        .fadeIn(duration: 400.ms)
                        .scaleXY(begin: 0.92, curve: Curves.easeOutBack),
              ),
              const SizedBox(height: 28),

              // ---- Recent chats ---------------------------------------------
              Text('Continue studying', style: text.titleLarge),
              const SizedBox(height: 12),
              for (final chat in DemoData.recentChats) ...[
                _RecentChatTile(chat: chat),
                const SizedBox(height: 10),
              ],
            ],
          ),
        ),
      ),
    );
  }
}

/// The espresso card showing the study streak and weekly progress ring.
class _StreakCard extends StatelessWidget {
  const _StreakCard();

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    const progress = DemoData.weeklyAnswered / DemoData.weeklyGoal;

    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        gradient: AppColors.heroGradient,
        borderRadius: BorderRadius.circular(26),
        boxShadow: [
          BoxShadow(
            color: AppColors.espresso.withValues(alpha: 0.35),
            blurRadius: 24,
            offset: const Offset(0, 10),
          ),
        ],
      ),
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Icon(AppIcons.flame(context), color: AppColors.gold),
                    const SizedBox(width: 6),
                    Flexible(
                      child: Text(
                        '${DemoData.streakDays}-day streak',
                        style: text.titleMedium?.copyWith(
                          color: AppColors.gold,
                        ),
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 10),
                Text(
                  'Keep it going for ${DemoData.examGoal}',
                  style: text.headlineSmall?.copyWith(color: AppColors.cream),
                ),
                const SizedBox(height: 6),
                Text(
                  '${DemoData.weeklyAnswered} of ${DemoData.weeklyGoal} questions this week',
                  style: text.bodyMedium?.copyWith(color: AppColors.cream),
                ),
              ],
            ),
          ),
          const SizedBox(width: 16),
          // Weekly progress ring that animates from 0 to its value.
          SizedBox.square(
            dimension: 78,
            child: TweenAnimationBuilder<double>(
              tween: Tween(begin: 0, end: progress),
              duration: const Duration(milliseconds: 1400),
              curve: Curves.easeOutCubic,
              builder: (_, value, _) => Stack(
                fit: StackFit.expand,
                children: [
                  CircularProgressIndicator(
                    value: value,
                    strokeWidth: 7,
                    strokeCap: StrokeCap.round,
                    color: AppColors.gold,
                    backgroundColor: AppColors.cream.withValues(alpha: 0.15),
                  ),
                  Center(
                    child: Text(
                      '${(value * 100).round()}%',
                      style: text.titleMedium?.copyWith(color: AppColors.cream),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    ).animate().fadeIn(duration: 500.ms).slideY(begin: 0.15);
  }
}

/// One of the four quick-action cards.
class _ActionTile extends StatelessWidget {
  const _ActionTile({
    required this.icon,
    required this.label,
    required this.hint,
  });

  final IconData icon;
  final String label;
  final String hint;

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    final scheme = Theme.of(context).colorScheme;

    return Card(
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        // Features arrive in later milestones; tell the user politely.
        onTap: () => ScaffoldMessenger.of(context)
            .showSnackBar(SnackBar(content: Text('$label is coming soon.'))),
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Container(
                padding: const EdgeInsets.all(10),
                decoration: BoxDecoration(
                  color: scheme.primaryContainer.withValues(alpha: 0.6),
                  borderRadius: BorderRadius.circular(14),
                ),
                child: Icon(icon, color: scheme.onPrimaryContainer),
              ),
              const Spacer(),
              Text(
                label,
                style: text.titleMedium,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
              ),
              Text(
                hint,
                style: text.bodySmall?.copyWith(color: scheme.onSurfaceVariant),
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// A row in "Continue studying".
class _RecentChatTile extends StatelessWidget {
  const _RecentChatTile({required this.chat});
  final DemoChat chat;

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    final scheme = Theme.of(context).colorScheme;

    return Card(
      child: ListTile(
        contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
        title: Text(chat.title, style: text.titleMedium),
        subtitle: Text(
          chat.preview,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: text.bodySmall?.copyWith(color: scheme.onSurfaceVariant),
        ),
        leading: CircleAvatar(
          backgroundColor: scheme.secondaryContainer,
          child: Text(
            chat.subject.characters.first,
            style: text.titleMedium?.copyWith(
              color: scheme.onSecondaryContainer,
            ),
          ),
        ),
        trailing: Text(
          chat.updatedLabel,
          style: text.labelSmall?.copyWith(color: scheme.onSurfaceVariant),
        ),
      ),
    );
  }
}

/// Placeholder for tabs that are built in later milestones.
class _ComingSoon extends StatelessWidget {
  const _ComingSoon({required this.title, required this.milestone});

  final String title;
  final int milestone;

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    final scheme = Theme.of(context).colorScheme;

    return SafeArea(
      child: Center(
        child: Padding(
          padding: const EdgeInsets.all(32),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(
                Icons.construction_rounded,
                size: 56,
                color: scheme.secondary,
              ),
              const SizedBox(height: 16),
              Text(title, style: text.headlineMedium),
              const SizedBox(height: 8),
              Text(
                'This part of the app is being built (milestone $milestone).',
                textAlign: TextAlign.center,
                style: text.bodyLarge?.copyWith(color: scheme.onSurfaceVariant),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
