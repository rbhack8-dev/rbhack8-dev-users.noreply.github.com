import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../app/router/app_routes.dart';
import '../../../core/l10n/app_locale_provider.dart';
import '../../../core/l10n/app_strings.dart';
import '../../../core/responsive/responsive_layout.dart';
import '../../../core/theme/app_spacing.dart';
import '../../../shared/widgets/nidraquell_button.dart';
import '../../../shared/widgets/nidraquell_card.dart';
import '../../../shared/widgets/nidraquell_empty_state.dart';
import '../../../shared/widgets/nidraquell_error_view.dart';
import '../../../shared/widgets/nidraquell_loading_indicator.dart';
import '../../auth/presentation/auth_controller.dart';
import '../data/admin_models.dart';
import 'admin_controller.dart';

class AdminScreen extends ConsumerStatefulWidget {
  const AdminScreen({super.key});

  @override
  ConsumerState<AdminScreen> createState() => _AdminScreenState();
}

class _AdminScreenState extends ConsumerState<AdminScreen> {
  @override
  void initState() {
    super.initState();
    Future.microtask(() {
      ref.read(adminControllerProvider.notifier).initialize();
    });
  }

  @override
  Widget build(BuildContext context) {
    final locale = ref.watch(appLocaleProvider);
    final strings = AppStrings.of(locale);
    final authState = ref.watch(authControllerProvider);
    final adminState = ref.watch(adminControllerProvider);
    final scheme = Theme.of(context).colorScheme;
    final textTheme = Theme.of(context).textTheme;

    return Scaffold(
      appBar: AppBar(
        title: Text(strings.adminDashboardTitle),
        actions: [
          if (adminState.isAuthorized)
            IconButton(
              icon: const Icon(Icons.refresh_rounded),
              tooltip: 'Refresh',
              onPressed: () => ref
                  .read(adminControllerProvider.notifier)
                  .selectSection(adminState.selectedSection),
            ),
        ],
      ),
      body: SafeArea(
        child: !authState.isAuthenticated
            ? Center(
                child: Padding(
                  padding: const EdgeInsets.all(AppSpacing.lg),
                  child: NidraquellCard(
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(
                          Icons.admin_panel_settings_outlined,
                          size: 48,
                          color: scheme.secondary,
                        ),
                        const SizedBox(height: AppSpacing.md),
                        Text(
                          strings.adminLoginRequiredTitle,
                          style: textTheme.titleLarge,
                          textAlign: TextAlign.center,
                        ),
                        const SizedBox(height: AppSpacing.sm),
                        Text(
                          strings.adminLoginRequiredBody,
                          style: textTheme.bodyMedium,
                          textAlign: TextAlign.center,
                        ),
                        const SizedBox(height: AppSpacing.lg),
                        NidraquellButton(
                          label: strings.loginBtn,
                          variant: NidraquellButtonVariant.gold,
                          fullWidth: true,
                          onPressed: () => context.push(AppRoutes.login),
                        ),
                      ],
                    ),
                  ),
                ),
              )
            : adminState.isLoading && !adminState.isAuthorized
            ? const Center(child: NidraquellLoadingIndicator())
            : !adminState.isAuthorized
            ? Center(
                child: Padding(
                  padding: const EdgeInsets.all(AppSpacing.lg),
                  child: NidraquellCard(
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(
                          Icons.lock_outline_rounded,
                          size: 48,
                          color: scheme.error,
                        ),
                        const SizedBox(height: AppSpacing.md),
                        Text(
                          strings.adminAccessDeniedTitle,
                          style: textTheme.titleLarge,
                          textAlign: TextAlign.center,
                        ),
                        const SizedBox(height: AppSpacing.sm),
                        Text(
                          strings.adminAccessDeniedBody,
                          style: textTheme.bodyMedium,
                          textAlign: TextAlign.center,
                        ),
                        const SizedBox(height: AppSpacing.lg),
                        NidraquellButton(
                          label: 'Check Access Again',
                          variant: NidraquellButtonVariant.secondary,
                          fullWidth: true,
                          onPressed: () => ref
                              .read(adminControllerProvider.notifier)
                              .initialize(),
                        ),
                      ],
                    ),
                  ),
                ),
              )
            : ResponsiveContentContainer(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    // Active staff role badge
                    NidraquellCard(
                      child: Row(
                        children: [
                          Icon(
                            Icons.verified_user_rounded,
                            color: scheme.secondary,
                          ),
                          const SizedBox(width: AppSpacing.sm),
                          Expanded(
                            child: Text(
                              'Role: ${adminState.staffRole!.displayLabel}',
                              style: textTheme.titleMedium,
                            ),
                          ),
                          Chip(
                            label: Text(
                              adminState.staffRole!.canPublishContent
                                  ? 'Can Publish'
                                  : 'Review / Edit',
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: AppSpacing.sm),
                    // Section switcher
                    SingleChildScrollView(
                      scrollDirection: Axis.horizontal,
                      child: Row(
                        children: adminState.visibleSections.map((s) {
                          final selected = adminState.selectedSection == s;
                          return Padding(
                            padding: const EdgeInsets.only(right: 8),
                            child: ChoiceChip(
                              label: Text(s.label),
                              selected: selected,
                              onSelected: (_) => ref
                                  .read(adminControllerProvider.notifier)
                                  .selectSection(s),
                            ),
                          );
                        }).toList(),
                      ),
                    ),
                    if (adminState.message != null) ...[
                      const SizedBox(height: AppSpacing.sm),
                      Text(
                        adminState.message!,
                        style: textTheme.bodySmall?.copyWith(
                          color: scheme.secondary,
                        ),
                      ),
                    ],
                    if (adminState.error != null) ...[
                      const SizedBox(height: AppSpacing.sm),
                      NidraquellErrorView(
                        title: 'Action Failed',
                        message: adminState.error!,
                        retryLabel: 'Retry',
                        onRetry: () => ref
                            .read(adminControllerProvider.notifier)
                            .selectSection(adminState.selectedSection),
                      ),
                    ],
                    const SizedBox(height: AppSpacing.md),
                    Expanded(
                      child: adminState.isLoading
                          ? const Center(child: NidraquellLoadingIndicator())
                          : _buildSectionBody(adminState),
                    ),
                  ],
                ),
              ),
      ),
    );
  }

  Widget _buildSectionBody(AdminState state) {
    return switch (state.selectedSection) {
      AdminSection.analytics => _AnalyticsView(analytics: state.analytics),
      AdminSection.users => _RoleMembersView(
        members: state.roleMembers,
        canAssign: state.staffRole?.canManageUsersAndRoles ?? false,
        onAssign: (userId, role, notes) => ref
            .read(adminControllerProvider.notifier)
            .assignRole(userId: userId, role: role, notes: notes),
      ),
      AdminSection.reviews => _ReviewsView(
        reviews: state.reviews,
        onUpdateStatus: (id, status, notes) => ref
            .read(adminControllerProvider.notifier)
            .updateReview(reviewId: id, status: status, notes: notes),
      ),
      AdminSection.feedback => _FeedbackView(
        items: state.feedback,
        onUpdateStatus: (id, status) => ref
            .read(adminControllerProvider.notifier)
            .updateFeedback(feedbackId: id, status: status),
      ),
      AdminSection.subscriptions => _SubscriptionsView(
        items: state.subscriptions,
      ),
      _ => _ContentListView(
        items: state.contentItems,
        canPublish: state.staffRole?.canPublishContent ?? false,
        onTogglePublish: (item) =>
            ref.read(adminControllerProvider.notifier).togglePublish(item),
      ),
    };
  }
}

class _AnalyticsView extends StatelessWidget {
  const _AnalyticsView({required this.analytics});
  final AdminAnalytics? analytics;

  @override
  Widget build(BuildContext context) {
    final a = analytics;
    if (a == null) {
      return const NidraquellEmptyState(
        title: 'No analytics yet',
        message: 'Pull to refresh aggregate platform counts.',
        icon: Icons.analytics_outlined,
      );
    }

    final cards = <(String, String)>[
      ('Users', '${a.totalUsers}'),
      ('Standard Subs', '${a.activeStandardSubscriptions}'),
      ('Premium Subs', '${a.activePremiumSubscriptions}'),
      ('Traditions', '${a.publishedTraditions}/${a.totalTraditions}'),
      ('Techniques', '${a.publishedTechniques}/${a.totalTechniques}'),
      ('90-Day Course', '${a.publishedTherapyDays}/${a.totalTherapyDays}'),
      ('Lessons', '${a.publishedLessons}/${a.totalLessons}'),
      ('Videos', '${a.publishedVideos}/${a.totalVideos}'),
      ('Audio Tracks', '${a.publishedAudio}/${a.totalAudio}'),
      ('Meals', '${a.publishedMeals}/${a.totalMeals}'),
      ('Pending Reviews', '${a.pendingReviews}'),
      ('Open Feedback', '${a.openFeedback}'),
    ];

    return GridView.builder(
      gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
        crossAxisCount: 2,
        crossAxisSpacing: 12,
        mainAxisSpacing: 12,
        childAspectRatio: 1.65,
      ),
      itemCount: cards.length,
      itemBuilder: (context, index) {
        final (label, value) = cards[index];
        return NidraquellCard(
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                value,
                style: Theme.of(context).textTheme.headlineSmall,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
              ),
              const SizedBox(height: 4),
              Text(
                label,
                style: Theme.of(context).textTheme.bodySmall,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
              ),
            ],
          ),
        );
      },
    );
  }
}

class _ContentListView extends StatelessWidget {
  const _ContentListView({
    required this.items,
    required this.canPublish,
    required this.onTogglePublish,
  });

  final List<AdminContentItem> items;
  final bool canPublish;
  final ValueChanged<AdminContentItem> onTogglePublish;

  @override
  Widget build(BuildContext context) {
    if (items.isEmpty) {
      return const NidraquellEmptyState(
        title: 'No content records',
        message: 'Add content records via Supabase or admin workflows.',
        icon: Icons.inventory_2_outlined,
      );
    }

    final publishableTypes = const {
      'tradition',
      'technique',
      'therapy_day',
      'lesson',
      'hypnosis_video',
      'audio_track',
      'diet_plan',
      'meal_option',
      'daily_routine',
    };

    return ListView.separated(
      itemCount: items.length,
      separatorBuilder: (_, _) => const SizedBox(height: 8),
      itemBuilder: (context, index) {
        final item = items[index];
        final supportsPublish = publishableTypes.contains(item.entityType);
        return NidraquellCard(
          child: Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      item.title,
                      style: Theme.of(context).textTheme.titleMedium,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                    ),
                    if (item.subtitle.isNotEmpty) ...[
                      const SizedBox(height: 2),
                      Text(
                        item.subtitle,
                        style: Theme.of(context).textTheme.bodySmall,
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ],
                  ],
                ),
              ),
              if (supportsPublish)
                canPublish
                    ? Switch(
                        value: item.isPublished,
                        onChanged: (_) => onTogglePublish(item),
                      )
                    : Chip(label: Text(item.isPublished ? 'Live' : 'Draft')),
            ],
          ),
        );
      },
    );
  }
}

class _RoleMembersView extends StatefulWidget {
  const _RoleMembersView({
    required this.members,
    required this.canAssign,
    required this.onAssign,
  });

  final List<AdminRoleMember> members;
  final bool canAssign;
  final void Function(String userId, AdminRole role, String notes) onAssign;

  @override
  State<_RoleMembersView> createState() => _RoleMembersViewState();
}

class _RoleMembersViewState extends State<_RoleMembersView> {
  final _userIdCtrl = TextEditingController();
  final _notesCtrl = TextEditingController();
  AdminRole _role = AdminRole.contentEditor;

  @override
  void dispose() {
    _userIdCtrl.dispose();
    _notesCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return ListView(
      children: [
        if (widget.canAssign)
          NidraquellCard(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Text(
                  'Assign Staff Role',
                  style: Theme.of(context).textTheme.titleMedium,
                ),
                const SizedBox(height: AppSpacing.sm),
                TextField(
                  controller: _userIdCtrl,
                  decoration: const InputDecoration(
                    labelText: 'User UUID',
                    border: OutlineInputBorder(),
                  ),
                ),
                const SizedBox(height: AppSpacing.sm),
                DropdownButtonFormField<AdminRole>(
                  initialValue: _role,
                  decoration: const InputDecoration(
                    labelText: 'Role',
                    border: OutlineInputBorder(),
                  ),
                  items: AdminRole.values
                      .map(
                        (r) => DropdownMenuItem(
                          value: r,
                          child: Text(r.displayLabel),
                        ),
                      )
                      .toList(),
                  onChanged: (val) {
                    if (val != null) setState(() => _role = val);
                  },
                ),
                const SizedBox(height: AppSpacing.sm),
                TextField(
                  controller: _notesCtrl,
                  decoration: const InputDecoration(
                    labelText: 'Assignment note (optional)',
                    border: OutlineInputBorder(),
                  ),
                ),
                const SizedBox(height: AppSpacing.sm),
                NidraquellButton(
                  label: 'Save Role',
                  variant: NidraquellButtonVariant.gold,
                  onPressed: () {
                    final uid = _userIdCtrl.text.trim();
                    if (uid.isEmpty) return;
                    widget.onAssign(uid, _role, _notesCtrl.text);
                    _userIdCtrl.clear();
                    _notesCtrl.clear();
                  },
                ),
              ],
            ),
          ),
        const SizedBox(height: AppSpacing.md),
        if (widget.members.isEmpty)
          const NidraquellEmptyState(
            title: 'No staff members listed',
            message: 'Assigned admin and reviewer roles appear here.',
            icon: Icons.badge_outlined,
          )
        else
          ...widget.members.map(
            (m) => Padding(
              padding: const EdgeInsets.only(bottom: 8),
              child: NidraquellCard(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      m.role.displayLabel,
                      style: Theme.of(context).textTheme.titleMedium,
                    ),
                    Text(
                      m.userId,
                      style: Theme.of(context).textTheme.bodySmall,
                    ),
                    if (m.notes.isNotEmpty)
                      Text(
                        m.notes,
                        style: Theme.of(context).textTheme.bodySmall,
                      ),
                  ],
                ),
              ),
            ),
          ),
      ],
    );
  }
}

class _ReviewsView extends StatelessWidget {
  const _ReviewsView({required this.reviews, required this.onUpdateStatus});

  final List<AdminReviewItem> reviews;
  final void Function(String id, String status, String notes) onUpdateStatus;

  @override
  Widget build(BuildContext context) {
    if (reviews.isEmpty) {
      return const NidraquellEmptyState(
        title: 'No pending reviews',
        message: 'Safety, cultural, and nutrition reviews appear here.',
        icon: Icons.fact_check_outlined,
      );
    }
    return ListView.separated(
      itemCount: reviews.length,
      separatorBuilder: (_, _) => const SizedBox(height: 8),
      itemBuilder: (context, index) {
        final r = reviews[index];
        return NidraquellCard(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                '${r.entityType} · ${r.reviewDomain.toUpperCase()}',
                style: Theme.of(context).textTheme.titleMedium,
              ),
              Text(
                'Status: ${r.status}',
                style: Theme.of(context).textTheme.bodySmall,
              ),
              if (r.reviewNotes.isNotEmpty)
                Padding(
                  padding: const EdgeInsets.only(top: 4),
                  child: Text(
                    r.reviewNotes,
                    style: Theme.of(context).textTheme.bodySmall,
                  ),
                ),
              const SizedBox(height: 8),
              Wrap(
                spacing: 8,
                children: [
                  OutlinedButton(
                    onPressed: () =>
                        onUpdateStatus(r.id, 'in_review', r.reviewNotes),
                    child: const Text('In Review'),
                  ),
                  FilledButton(
                    onPressed: () =>
                        onUpdateStatus(r.id, 'approved', r.reviewNotes),
                    child: const Text('Approve'),
                  ),
                  TextButton(
                    onPressed: () =>
                        onUpdateStatus(r.id, 'rejected', r.reviewNotes),
                    child: const Text('Reject'),
                  ),
                ],
              ),
            ],
          ),
        );
      },
    );
  }
}

class _FeedbackView extends StatelessWidget {
  const _FeedbackView({required this.items, required this.onUpdateStatus});

  final List<AdminFeedbackItem> items;
  final void Function(String id, String status) onUpdateStatus;

  @override
  Widget build(BuildContext context) {
    if (items.isEmpty) {
      return const NidraquellEmptyState(
        title: 'No user feedback',
        message: 'Reports and feedback from users appear here.',
        icon: Icons.feedback_outlined,
      );
    }
    return ListView.separated(
      itemCount: items.length,
      separatorBuilder: (_, _) => const SizedBox(height: 8),
      itemBuilder: (context, index) {
        final f = items[index];
        return NidraquellCard(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                '${f.category} · ${f.status.toUpperCase()}',
                style: Theme.of(context).textTheme.titleMedium,
              ),
              const SizedBox(height: 4),
              Text(f.message, style: Theme.of(context).textTheme.bodyMedium),
              const SizedBox(height: 8),
              Wrap(
                spacing: 8,
                children: [
                  OutlinedButton(
                    onPressed: () => onUpdateStatus(f.id, 'reviewed'),
                    child: const Text('Mark Reviewed'),
                  ),
                  FilledButton(
                    onPressed: () => onUpdateStatus(f.id, 'resolved'),
                    child: const Text('Resolve'),
                  ),
                ],
              ),
            ],
          ),
        );
      },
    );
  }
}

class _SubscriptionsView extends StatelessWidget {
  const _SubscriptionsView({required this.items});
  final List<AdminSubscriptionSummary> items;

  @override
  Widget build(BuildContext context) {
    if (items.isEmpty) {
      return const NidraquellEmptyState(
        title: 'No subscriptions yet',
        message: 'Razorpay subscription records appear here.',
        icon: Icons.workspace_premium_outlined,
      );
    }
    return ListView.separated(
      itemCount: items.length,
      separatorBuilder: (_, _) => const SizedBox(height: 8),
      itemBuilder: (context, index) {
        final s = items[index];
        return NidraquellCard(
          child: Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      '${s.planCode.toUpperCase()} · ${s.status}',
                      style: Theme.of(context).textTheme.titleMedium,
                    ),
                    Text(
                      'User: ${s.userId}',
                      style: Theme.of(context).textTheme.bodySmall,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ],
                ),
              ),
              Chip(label: Text(s.provider)),
            ],
          ),
        );
      },
    );
  }
}
