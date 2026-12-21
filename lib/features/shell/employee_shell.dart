import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/config/app_config.dart';
import '../../core/theme/app_spacing.dart';
import '../../core/widgets/app_button.dart';
import '../../core/widgets/app_card.dart';
import '../auth/domain/auth_user.dart';
import '../auth/presentation/widgets/delete_account_dialog.dart';
import '../auth/presentation/widgets/legal_links.dart';
import '../auth/presentation/widgets/link_employer_sheet.dart';
import '../auth/providers/auth_notifier.dart';
import '../auth/providers/auth_state.dart';
import '../cart/presentation/cart_fab.dart';
import '../cart/presentation/cart_screen.dart';
import '../cart/providers/cart_notifier.dart';
import '../credit/presentation/credit_account_screen.dart';
import '../home/presentation/home_screen.dart';
import '../home/providers/home_providers.dart';
import '../marketplace/presentation/marketplace_screen.dart';
import '../notifications/presentation/notifications_screen.dart';
import '../nutrition/presentation/daily_meal_plan_screen.dart';
import '../orders/presentation/orders_screen.dart';
import '../packages/presentation/packages_screen.dart';
import '../wishlist/presentation/saved_items_screen.dart';
import 'employee_bottom_nav.dart';

const _employeeDestinations = [
  EmployeeNavDestination(
    label: 'Home',
    icon: Icons.home_outlined,
    selectedIcon: Icons.home,
  ),
  EmployeeNavDestination(
    label: 'Marketplace',
    icon: Icons.storefront_outlined,
    selectedIcon: Icons.storefront,
  ),
  EmployeeNavDestination(
    label: 'Meals',
    icon: Icons.restaurant_menu_outlined,
    selectedIcon: Icons.restaurant_menu,
  ),
  EmployeeNavDestination(
    label: 'Credit',
    icon: Icons.credit_score_outlined,
    selectedIcon: Icons.credit_score,
  ),
  EmployeeNavDestination(
    label: 'Profile',
    icon: Icons.person_outline,
    selectedIcon: Icons.person,
  ),
];

/// Employee app shell: 5-tab bottom nav with Home as the default.
class EmployeeShell extends ConsumerStatefulWidget {
  const EmployeeShell({super.key, this.initialIndex = 0});

  /// Defaults to Home (index 0).
  final int initialIndex;

  @override
  ConsumerState<EmployeeShell> createState() => _EmployeeShellState();
}

class _EmployeeShellState extends ConsumerState<EmployeeShell> {
  final _marketplaceNavKey = GlobalKey<NavigatorState>();

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      final requested = ref.read(requestedEmployeeTabProvider.notifier).take();
      final chosen = ref.read(employeeTabIndexProvider);
      // Keep a tab a deep link already selected in this frame. Otherwise a
      // cold start would be forced back to Home after that selection.
      final index = (requested ?? (chosen != 0 ? chosen : widget.initialIndex))
          .clamp(0, _employeeDestinations.length - 1);
      ref.read(employeeTabIndexProvider.notifier).setIndex(index);
      ref.read(cartNotifierProvider.notifier).load();
    });
  }

  void _openCart() {
    _marketplaceNavKey.currentState?.push(
      MaterialPageRoute<void>(builder: (_) => const CartScreen()),
    );
  }

  void _openPackages() {
    ref
        .read(employeeTabIndexProvider.notifier)
        .setIndex(EmployeeTabs.marketplace);
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _marketplaceNavKey.currentState?.push(
        MaterialPageRoute<void>(builder: (_) => const PackagesScreen()),
      );
    });
  }

  @override
  Widget build(BuildContext context) {
    final index = ref
        .watch(employeeTabIndexProvider)
        .clamp(0, _employeeDestinations.length - 1);

    return Scaffold(
      body: IndexedStack(
        index: index,
        children: [
          HomeScreen(
            onOpenPackages: _openPackages,
          ),
          Navigator(
            key: _marketplaceNavKey,
            onGenerateRoute: (settings) {
              return MaterialPageRoute<void>(
                builder: (_) => const MarketplaceScreen(),
                settings: settings,
              );
            },
          ),
          const MealsTab(),
          const CreditAccountScreen(),
          const _EmployeeProfileTab(),
        ],
      ),
      floatingActionButton: index == EmployeeTabs.marketplace
          ? CartFab(onPressed: _openCart)
          : null,
      bottomNavigationBar: EmployeeBottomNav(
        selectedIndex: index,
        destinations: _employeeDestinations,
        onDestinationSelected: (i) {
          ref.read(employeeTabIndexProvider.notifier).setIndex(i);
        },
      ),
    );
  }
}

class _ProfileLink extends StatelessWidget {
  const _ProfileLink({
    required this.icon,
    required this.label,
    required this.onTap,
  });

  final IconData icon;
  final String label;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return AppCard(
      onTap: onTap,
      child: Row(
        children: [
          Icon(icon, color: Theme.of(context).colorScheme.primary),
          const SizedBox(width: AppSpacing.md),
          Expanded(
            child: Text(label, style: Theme.of(context).textTheme.titleSmall),
          ),
          const Icon(Icons.chevron_right),
        ],
      ),
    );
  }
}

class _EmployeeProfileTab extends ConsumerWidget {
  const _EmployeeProfileTab();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final auth = ref.watch(authNotifierProvider);
    final user = auth is AuthAuthenticated ? auth.user : null;
    final colorScheme = Theme.of(context).colorScheme;

    return SafeArea(
      child: ListView(
        padding: const EdgeInsets.all(AppSpacing.xl),
        children: [
          Text(
            'Profile',
            style: Theme.of(
              context,
            ).textTheme.headlineSmall?.copyWith(fontWeight: FontWeight.w800),
          ),
          const SizedBox(height: AppSpacing.xl),
          if (user != null) ...[
            CircleAvatar(
              radius: 36,
              backgroundColor: colorScheme.tertiaryContainer,
              foregroundColor: colorScheme.onTertiaryContainer,
              child: Text(
                '${user.firstName.isNotEmpty ? user.firstName[0] : ''}'
                        '${user.lastName.isNotEmpty ? user.lastName[0] : ''}'
                    .toUpperCase(),
                style: Theme.of(
                  context,
                ).textTheme.titleLarge?.copyWith(fontWeight: FontWeight.w700),
              ),
            ),
            const SizedBox(height: AppSpacing.lg),
            Text(
              '${user.firstName} ${user.lastName}',
              style: Theme.of(context).textTheme.titleLarge,
            ),
            const SizedBox(height: AppSpacing.xs),
            Text(
              user.email,
              style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                color: colorScheme.onSurfaceVariant,
              ),
            ),
            if (user.companyName != null) ...[
              const SizedBox(height: AppSpacing.sm),
              Text(
                user.companyName!,
                style: Theme.of(context).textTheme.bodyMedium,
              ),
            ],
            if (user.needsEmployerLink) ...[
              const SizedBox(height: AppSpacing.lg),
              const LinkEmployerBanner(),
            ],
            const SizedBox(height: AppSpacing.xl),
            AppCard(
              onTap: () {
                Navigator.of(context).push(
                  MaterialPageRoute<void>(builder: (_) => const OrdersScreen()),
                );
              },
              child: Row(
                children: [
                  Icon(Icons.receipt_long_outlined, color: colorScheme.primary),
                  const SizedBox(width: AppSpacing.md),
                  Expanded(
                    child: Text(
                      'My orders',
                      style: Theme.of(context).textTheme.titleSmall,
                    ),
                  ),
                  const Icon(Icons.chevron_right),
                ],
              ),
            ),
            const SizedBox(height: AppSpacing.md),
            AppCard(
              onTap: () {
                Navigator.of(context).push(
                  MaterialPageRoute<void>(
                    builder: (_) => const SavedItemsScreen(),
                  ),
                );
              },
              child: Row(
                children: [
                  Icon(Icons.favorite_outline, color: colorScheme.tertiary),
                  const SizedBox(width: AppSpacing.md),
                  Expanded(
                    child: Text(
                      'Saved Items',
                      style: Theme.of(context).textTheme.titleSmall,
                    ),
                  ),
                  const Icon(Icons.chevron_right),
                ],
              ),
            ),
            const SizedBox(height: AppSpacing.md),
            AppCard(
              onTap: () {
                ref
                    .read(employeeTabIndexProvider.notifier)
                    .setIndex(EmployeeTabs.meals);
              },
              child: Row(
                children: [
                  Icon(
                    Icons.restaurant_menu_outlined,
                    color: colorScheme.secondary,
                  ),
                  const SizedBox(width: AppSpacing.md),
                  Expanded(
                    child: Text(
                      'Meals & questionnaire',
                      style: Theme.of(context).textTheme.titleSmall,
                    ),
                  ),
                  const Icon(Icons.chevron_right),
                ],
              ),
            ),
            const SizedBox(height: AppSpacing.md),
            _ProfileLink(
              icon: Icons.notifications_none_rounded,
              label: 'Notifications',
              onTap: () => Navigator.of(context).push(
                MaterialPageRoute<void>(
                  builder: (_) => const NotificationsScreen(),
                ),
              ),
            ),
            const SizedBox(height: AppSpacing.xl),
            Text(
              'Help & legal',
              style: Theme.of(context).textTheme.labelLarge?.copyWith(
                color: colorScheme.onSurfaceVariant,
              ),
            ),
            const SizedBox(height: AppSpacing.md),
            _ProfileLink(
              icon: Icons.support_agent_outlined,
              label: 'Contact support',
              onTap: () =>
                  openExternalUrl('mailto:${AppConfig.supportEmail}'),
            ),
            const SizedBox(height: AppSpacing.md),
            _ProfileLink(
              icon: Icons.privacy_tip_outlined,
              label: 'Privacy policy',
              onTap: () => openExternalUrl(AppConfig.privacyPolicyUrl),
            ),
            const SizedBox(height: AppSpacing.md),
            _ProfileLink(
              icon: Icons.description_outlined,
              label: 'Terms of service',
              onTap: () => openExternalUrl(AppConfig.termsUrl),
            ),
            const SizedBox(height: AppSpacing.xxl),
          ],
          AppButton(
            label: 'Log out',
            variant: AppButtonVariant.outlined,
            icon: Icons.logout,
            onPressed: () => ref.read(authNotifierProvider.notifier).logout(),
          ),
          if (user != null) ...[
            const SizedBox(height: AppSpacing.md),
            AppButton(
              label: 'Delete account',
              variant: AppButtonVariant.text,
              icon: Icons.delete_forever_outlined,
              onPressed: () => confirmDeleteAccount(context, ref),
            ),
            const SizedBox(height: AppSpacing.lg),
            Text(
              'Pantri ${AppConfig.appVersion}',
              textAlign: TextAlign.center,
              style: Theme.of(context).textTheme.bodySmall?.copyWith(
                color: colorScheme.onSurfaceVariant,
              ),
            ),
          ],
        ],
      ),
    );
  }
}
