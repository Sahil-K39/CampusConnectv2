import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../../app/app_controller.dart';
import '../../../core/network/api_client.dart';
import '../../../core/payments/cashfree_payment_service.dart';
import '../../../core/models/app_models.dart';
import '../../../core/theme/brand_tokens.dart';
import '../../shared/widgets/auth_required_card.dart';

class SubscriptionScreen extends StatefulWidget {
  const SubscriptionScreen({super.key});

  @override
  State<SubscriptionScreen> createState() => _SubscriptionScreenState();
}

class _SubscriptionScreenState extends State<SubscriptionScreen> {
  final _paymentService = CashfreePaymentService();
  final _couponController = TextEditingController();

  SubscriptionInfo? _subscription;
  bool _loading = true;
  bool _busy = false;
  String? _error;
  String _couponCode = '';
  CouponValidationResult? _couponPreview;
  String? _couponPlan;

  static const _plans = <_PlanMeta>[
    _PlanMeta(
      id: 'student',
      title: 'Student Premium',
      price: 59,
      period: '/month',
      accent: BrandTokens.primary,
      bulletPoints: [
        'Browse up to 200 listings',
        'Advanced accommodation filters',
        'Price alerts, partner deals, and priority support',
      ],
    ),
    _PlanMeta(
      id: 'owner_basic',
      title: 'Owner Basic',
      price: 299,
      period: '/month',
      accent: BrandTokens.warning,
      bulletPoints: [
        'Publish and manage listings',
        'View analytics and enquiries',
        'Verified owner presence and booking tools',
      ],
    ),
    _PlanMeta(
      id: 'owner_priority',
      title: 'Owner Priority',
      price: 799,
      period: '/month',
      accent: BrandTokens.primaryStrong,
      bulletPoints: [
        'Priority placement in results',
        'Featured visibility for your listings',
        'Homepage and smart search promotion',
      ],
    ),
    _PlanMeta(
      id: 'owner_yearly',
      title: 'Owner Yearly',
      price: 3000,
      period: '/year',
      accent: BrandTokens.success,
      bulletPoints: [
        'Twelve months of owner access',
        'Cheaper than paying monthly all year',
        'Good fit for long-term providers',
      ],
    ),
  ];

  @override
  void initState() {
    super.initState();
    _load();
  }

  @override
  void dispose() {
    _couponController.dispose();
    super.dispose();
  }

  Future<void> _load() async {
    setState(() {
      _loading = true;
      _error = null;
    });

    try {
      final subscription = await context.read<AppController>().repository.fetchMySubscription();
      if (!mounted) return;
      setState(() {
        _subscription = subscription;
      });
    } catch (error) {
      if (!mounted) return;
      setState(() {
        _error = error.toString();
      });
    } finally {
      if (mounted) {
        setState(() {
          _loading = false;
        });
      }
    }
  }

  bool _isPlanActive(String planId) {
    final subscription = _subscription;
    if (subscription == null || !subscription.isPremium) return false;
    return subscription.subscriptionType == planId ||
        (planId == 'owner_basic' && subscription.subscriptionType == 'owner');
  }

  Future<void> _validateCoupon(String planId) async {
    if (_couponCode.trim().isEmpty) return;

    setState(() {
      _busy = true;
      _error = null;
    });

    try {
      final preview = await context.read<AppController>().repository.validateCoupon(
            couponCode: _couponCode,
            subscriptionType: planId,
          );
      if (!mounted) return;
      setState(() {
        _couponPreview = preview;
        _couponPlan = planId;
      });
    } catch (error) {
      if (!mounted) return;
      setState(() {
        _couponPreview = null;
        _couponPlan = null;
        _error = error.toString();
      });
    } finally {
      if (mounted) {
        setState(() {
          _busy = false;
        });
      }
    }
  }

  Future<void> _activatePlan(_PlanMeta plan) async {
    final controller = context.read<AppController>();
    final messenger = ScaffoldMessenger.of(context);

    setState(() {
      _busy = true;
      _error = null;
    });

    try {
      final preview = _couponPlan == plan.id ? _couponPreview : null;
      SubscriptionInfo subscription;

      if (preview?.isFree == true) {
        subscription = await controller.repository.applyCouponFree(
          couponCode: preview!.code,
          subscriptionType: plan.id,
        );
      } else {
        try {
          final order = await controller.repository.createSubscriptionOrder(
            subscriptionType: plan.id,
            couponCode: preview?.code,
          );
          final paidOrderId = await _paymentService.startCheckout(order);
          subscription = await controller.repository.verifySubscriptionOrder(
            orderId: paidOrderId,
            couponCode: preview?.code,
          );
        } on ApiException catch (error) {
          if (!error.message.toLowerCase().contains('cashfree not configured')) {
            rethrow;
          }
          subscription = await controller.repository.upgradeSubscription(
            plan.id,
            couponCode: preview?.code,
          );
        }
      }

      if (!mounted) return;

      if (plan.id.startsWith('owner') && controller.user?.role == 'student') {
        await controller.promoteToOwner();
      } else {
        await controller.refreshUser();
      }

      setState(() {
        _subscription = subscription;
        _couponPreview = null;
        _couponPlan = null;
        _couponCode = '';
      });
      _couponController.clear();

      messenger.showSnackBar(
        SnackBar(content: Text('${plan.title} activated successfully.')),
      );
    } catch (error) {
      if (!mounted) return;
      setState(() {
        _error = error.toString();
      });
    } finally {
      if (mounted) {
        setState(() {
          _busy = false;
        });
      }
    }
  }

  Future<void> _cancelSubscription() async {
    setState(() {
      _busy = true;
      _error = null;
    });

    try {
      await context.read<AppController>().repository.cancelSubscription();
      await _load();
    } catch (error) {
      if (!mounted) return;
      setState(() {
        _error = error.toString();
      });
    } finally {
      if (mounted) {
        setState(() {
          _busy = false;
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final controller = context.watch<AppController>();
    final theme = Theme.of(context);

    if (!controller.isSignedIn) {
      return Scaffold(
        appBar: AppBar(title: const Text('Subscriptions')),
        body: ListView(
          padding: const EdgeInsets.fromLTRB(20, 8, 20, 24),
          children: [
            AuthRequiredCard(
              title: 'Sign in to manage plans',
              body: 'Subscription status is tied to your CampusConnect account and reused across web and mobile.',
              onPressed: () {
                Navigator.of(context).pop();
              },
              buttonLabel: 'Back',
            ),
          ],
        ),
      );
    }

    return Scaffold(
      appBar: AppBar(
        title: const Text('Subscriptions'),
      ),
      body: RefreshIndicator(
        onRefresh: _load,
        child: _loading
            ? ListView(
                physics: AlwaysScrollableScrollPhysics(),
                children: [
                  SizedBox(height: 220),
                  Center(child: CircularProgressIndicator()),
                ],
              )
            : ListView(
                physics: const AlwaysScrollableScrollPhysics(),
                padding: const EdgeInsets.fromLTRB(20, 8, 20, 28),
                children: [
                  Container(
                    padding: const EdgeInsets.all(24),
                    decoration: BoxDecoration(
                      gradient: BrandTokens.heroGradient,
                      borderRadius: BorderRadius.circular(30),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          _subscription?.isPremium == true
                              ? 'Your premium access is active'
                              : 'Upgrade your CampusConnect account',
                          style: theme.textTheme.headlineSmall?.copyWith(
                            color: Colors.white,
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                        const SizedBox(height: 10),
                        Text(
                          _subscription?.isPremium == true
                              ? 'Plan: ${_subscription?.subscriptionType ?? _subscription?.plan}.'
                              : 'This mobile screen now uses the same Cashfree order flow as the web app when keys are configured, with the backend dev fallback kept for local testing.',
                          style: theme.textTheme.bodyLarge?.copyWith(
                            color: Colors.white.withValues(alpha: 0.92),
                            height: 1.45,
                          ),
                        ),
                        if ((_subscription?.expiresAt ?? '').isNotEmpty) ...[
                          const SizedBox(height: 14),
                          Chip(
                            label: Text('Valid until ${_subscription!.expiresAt}'),
                          ),
                        ],
                      ],
                    ),
                  ),
                  const SizedBox(height: 20),
                  Card(
                    child: Padding(
                      padding: const EdgeInsets.all(20),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'Coupon code',
                            style: theme.textTheme.titleMedium?.copyWith(
                              fontWeight: FontWeight.w800,
                            ),
                          ),
                          const SizedBox(height: 8),
                          TextField(
                            controller: _couponController,
                            onChanged: (value) => _couponCode = value,
                            decoration: const InputDecoration(
                              hintText: 'FREEMONTH, STUDENT10, WELCOME50',
                              border: OutlineInputBorder(),
                            ),
                          ),
                          if (_couponPreview != null) ...[
                            const SizedBox(height: 10),
                            Text(
                              'Applied to ${_couponPlan ?? ''}: ${_couponPreview!.code} -> '
                              '${_couponPreview!.isFree ? 'free activation' : 'Rs ${_couponPreview!.finalPrice}'}',
                              style: theme.textTheme.bodySmall?.copyWith(
                                color: theme.colorScheme.primary,
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                          ],
                        ],
                      ),
                    ),
                  ),
                  if (_error != null) ...[
                    const SizedBox(height: 14),
                    Card(
                      color: theme.colorScheme.errorContainer,
                      child: Padding(
                        padding: const EdgeInsets.all(16),
                        child: Text(
                          _error!,
                          style: TextStyle(color: theme.colorScheme.onErrorContainer),
                        ),
                      ),
                    ),
                  ],
                  const SizedBox(height: 16),
                  for (final plan in _plans) ...[
                    _PlanCard(
                      plan: plan,
                      active: _isPlanActive(plan.id),
                      busy: _busy,
                      canValidateCoupon: _couponCode.trim().isNotEmpty,
                      onValidateCoupon: () => _validateCoupon(plan.id),
                      onActivate: () => _activatePlan(plan),
                    ),
                    const SizedBox(height: 14),
                  ],
                  if (_subscription?.isPremium == true) ...[
                    const SizedBox(height: 4),
                    OutlinedButton.icon(
                      onPressed: _busy ? null : _cancelSubscription,
                      icon: const Icon(Icons.cancel_outlined),
                      label: const Text('Cancel current subscription'),
                    ),
                  ],
                ],
              ),
      ),
    );
  }
}

class _PlanMeta {
  const _PlanMeta({
    required this.id,
    required this.title,
    required this.price,
    required this.period,
    required this.accent,
    required this.bulletPoints,
  });

  final String id;
  final String title;
  final int price;
  final String period;
  final Color accent;
  final List<String> bulletPoints;
}

class _PlanCard extends StatelessWidget {
  const _PlanCard({
    required this.plan,
    required this.active,
    required this.busy,
    required this.canValidateCoupon,
    required this.onValidateCoupon,
    required this.onActivate,
  });

  final _PlanMeta plan;
  final bool active;
  final bool busy;
  final bool canValidateCoupon;
  final VoidCallback onValidateCoupon;
  final VoidCallback onActivate;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Expanded(
                  child: Text(
                    plan.title,
                    style: theme.textTheme.titleLarge?.copyWith(
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                ),
                if (active)
                  Chip(
                    backgroundColor: plan.accent.withValues(alpha: 0.12),
                    label: Text(
                      'Active',
                      style: TextStyle(color: plan.accent, fontWeight: FontWeight.w700),
                    ),
                  ),
              ],
            ),
            const SizedBox(height: 6),
            Text(
              'Rs ${plan.price}${plan.period}',
              style: theme.textTheme.headlineSmall?.copyWith(
                color: plan.accent,
                fontWeight: FontWeight.w800,
              ),
            ),
            const SizedBox(height: 14),
            for (final bullet in plan.bulletPoints) ...[
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Icon(Icons.check_circle_rounded, size: 18, color: plan.accent),
                  const SizedBox(width: 10),
                  Expanded(child: Text(bullet)),
                ],
              ),
              if (bullet != plan.bulletPoints.last) const SizedBox(height: 10),
            ],
            const SizedBox(height: 18),
            Row(
              children: [
                OutlinedButton(
                  onPressed: busy || !canValidateCoupon ? null : onValidateCoupon,
                  child: const Text('Validate coupon'),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: FilledButton(
                    onPressed: busy || active ? null : onActivate,
                    style: FilledButton.styleFrom(
                      backgroundColor: plan.accent,
                    ),
                    child: Text(active ? 'Already active' : 'Activate'),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
