import 'dart:async';
import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import 'features/auth/presentation/login_page.dart';
import 'features/auth/presentation/signup_page.dart';
import 'features/groups/presentation/group_list_page.dart';
import 'features/groups/presentation/group_detail_page.dart';
import 'features/expenses/presentation/add_expense_page.dart';
import 'features/expenses/presentation/settle_up_page.dart';
import 'features/invites/presentation/invite_page.dart';
import 'features/invites/presentation/join_group_page.dart';
import 'features/payments/presentation/payment_methods_page.dart';

GoRouter buildRouter() => GoRouter(
  initialLocation: '/',
  routes: [
    GoRoute(path: '/login', builder: (_, __) => const LoginPage()),
    GoRoute(path: '/signup', builder: (_, __) => const SignUpPage()),
    GoRoute(path: '/', builder: (_, __) => const GroupListPage()),
    GoRoute(
      path: '/groups/:id',
      builder: (ctx, st) => GroupDetailPage(groupId: st.pathParameters['id']!),
    ),
    GoRoute(
      path: '/groups/:id/add',
      builder: (ctx, st) => AddExpensePage(groupId: st.pathParameters['id']!),
    ),
    GoRoute(
      path: '/groups/:id/settle',
      builder: (ctx, st) => SettleUpPage(groupId: st.pathParameters['id']!),
    ),
    GoRoute(
      path: '/groups/:id/invite',
      builder: (ctx, st) => InvitePage(groupId: st.pathParameters['id']!),
    ),
    GoRoute(path: '/join', builder: (_, __) => const JoinGroupPage()),
    GoRoute(
      path: '/groups/:id/payments',
      builder: (ctx, st) => PaymentMethodsPage(groupId: st.pathParameters['id']!),
    ),
  ],
  errorBuilder: (context, state) => Scaffold(
    appBar: AppBar(title: const Text('ไม่พบหน้าเพจ')),
    body: Center(
      child: Column(mainAxisSize: MainAxisSize.min, children: [
        Text('${state.error ?? "Page not found"}'),
        const SizedBox(height: 12),
        FilledButton(onPressed: () => context.go('/'), child: const Text('กลับหน้าแรก')),
      ]),
    ),
  ),
  redirect: (context, state) {
    final session = Supabase.instance.client.auth.currentSession;
    final loc = state.matchedLocation.split('?').first;
    const publicPaths = {'/login', '/signup'};
    final isPublic = publicPaths.contains(loc);
    if (session == null && !isPublic) return '/login';
    if (session != null && isPublic) return '/';
    return null;
  },
  refreshListenable:
      GoRouterRefreshStream(Supabase.instance.client.auth.onAuthStateChange),
);

class GoRouterRefreshStream extends ChangeNotifier {
  GoRouterRefreshStream(Stream<AuthState> stream) {
    _sub = stream.listen((_) => notifyListeners());
  }
  late final StreamSubscription _sub;
  @override
  void dispose() { _sub.cancel(); super.dispose(); }
}
