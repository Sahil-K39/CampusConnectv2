import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../../app/app_controller.dart';
import '../../../core/models/app_models.dart';
import '../../auth/presentation/auth_screen.dart';
import '../../listings/presentation/listing_detail_screen.dart';
import '../../shared/widgets/auth_required_card.dart';

class NotificationsScreen extends StatefulWidget {
  const NotificationsScreen({super.key});

  @override
  State<NotificationsScreen> createState() => _NotificationsScreenState();
}

class _NotificationsScreenState extends State<NotificationsScreen> {
  NotificationFeed? _feed;
  bool _loading = true;
  bool _busy = false;
  String? _error;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    setState(() {
      _loading = true;
      _error = null;
    });

    try {
      final feed = await context.read<AppController>().repository.fetchNotifications();
      if (!mounted) return;
      setState(() {
        _feed = feed;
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

  Future<void> _markAllRead() async {
    if ((_feed?.unreadCount ?? 0) == 0 || _busy) return;

    setState(() {
      _busy = true;
      _error = null;
    });

    try {
      await context.read<AppController>().repository.markAllNotificationsRead();
      if (!mounted) return;
      final current = _feed;
      if (current != null) {
        setState(() {
          _feed = NotificationFeed(
            notifications: current.notifications
                .map(
                  (item) => NotificationItem(
                    id: item.id,
                    type: item.type,
                    title: item.title,
                    message: item.message,
                    read: true,
                    createdAt: item.createdAt,
                    listingId: item.listingId,
                  ),
                )
                .toList(),
            unreadCount: 0,
          );
        });
      }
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

  Future<void> _deleteNotification(String id) async {
    setState(() {
      _busy = true;
      _error = null;
    });

    try {
      await context.read<AppController>().repository.deleteNotification(id);
      if (!mounted) return;
      final current = _feed;
      if (current == null) return;
      final updated = current.notifications.where((item) => item.id != id).toList();
      final unreadCount = updated.where((item) => !item.read).length;
      setState(() {
        _feed = NotificationFeed(
          notifications: updated,
          unreadCount: unreadCount,
        );
      });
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

  Future<void> _openNotification(NotificationItem item) async {
    if (!item.read) {
      try {
        await context.read<AppController>().repository.markNotificationRead(item.id);
      } catch (_) {
        // Keep the tap flow working even if marking as read fails.
      }
    }

    if (!mounted) return;

    final current = _feed;
    if (current != null) {
      final updated = current.notifications
          .map(
            (entry) => entry.id == item.id
                ? NotificationItem(
                    id: entry.id,
                    type: entry.type,
                    title: entry.title,
                    message: entry.message,
                    read: true,
                    createdAt: entry.createdAt,
                    listingId: entry.listingId,
                  )
                : entry,
          )
          .toList();

      setState(() {
        _feed = NotificationFeed(
          notifications: updated,
          unreadCount: updated.where((entry) => !entry.read).length,
        );
      });
    }

    if ((item.listingId ?? '').isEmpty) return;

    await Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => ListingDetailScreen(listingId: item.listingId!),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final controller = context.watch<AppController>();
    final theme = Theme.of(context);

    if (!controller.isSignedIn) {
      return Scaffold(
        appBar: AppBar(title: const Text('Notifications')),
        body: ListView(
          padding: const EdgeInsets.fromLTRB(20, 8, 20, 24),
          children: [
            AuthRequiredCard(
              title: 'Sign in to view alerts and updates',
              body: 'Your booking updates, admin announcements, price alerts, and listing verification messages all appear here.',
              onPressed: () {
                Navigator.of(context).push(
                  MaterialPageRoute<void>(
                    builder: (_) => const AuthScreen(),
                  ),
                );
              },
            ),
          ],
        ),
      );
    }

    final notifications = _feed?.notifications ?? const <NotificationItem>[];

    return Scaffold(
      appBar: AppBar(
        title: const Text('Notifications'),
        actions: [
          TextButton(
            onPressed: (_feed?.unreadCount ?? 0) == 0 || _busy ? null : _markAllRead,
            child: const Text('Read all'),
          ),
        ],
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
            : _error != null
                ? ListView(
                    physics: const AlwaysScrollableScrollPhysics(),
                    padding: const EdgeInsets.fromLTRB(20, 8, 20, 24),
                    children: [
                      Card(
                        child: Padding(
                          padding: const EdgeInsets.all(24),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                'Could not load notifications',
                                style: theme.textTheme.titleMedium?.copyWith(
                                  fontWeight: FontWeight.w800,
                                ),
                              ),
                              const SizedBox(height: 8),
                              Text(_error!),
                              const SizedBox(height: 16),
                              OutlinedButton.icon(
                                onPressed: _load,
                                icon: const Icon(Icons.refresh_rounded),
                                label: const Text('Retry'),
                              ),
                            ],
                          ),
                        ),
                      ),
                    ],
                  )
                : notifications.isEmpty
                    ? ListView(
                        physics: const AlwaysScrollableScrollPhysics(),
                        padding: const EdgeInsets.fromLTRB(20, 8, 20, 24),
                        children: const [
                          Card(
                            child: Padding(
                              padding: EdgeInsets.all(24),
                              child: Text('No notifications yet.'),
                            ),
                          ),
                        ],
                      )
                    : ListView.separated(
                        physics: const AlwaysScrollableScrollPhysics(),
                        padding: const EdgeInsets.fromLTRB(20, 8, 20, 28),
                        itemCount: notifications.length + 1,
                        separatorBuilder: (_, __) => const SizedBox(height: 12),
                        itemBuilder: (context, index) {
                          if (index == 0) {
                            return Text(
                              '${notifications.length} notification${notifications.length == 1 ? '' : 's'}'
                              ' - ${_feed?.unreadCount ?? 0} unread',
                              style: theme.textTheme.bodyMedium?.copyWith(
                                color: theme.colorScheme.onSurfaceVariant,
                              ),
                            );
                          }

                          final item = notifications[index - 1];
                          return Card(
                            color: item.read
                                ? null
                                : theme.colorScheme.primaryContainer.withValues(alpha: 0.4),
                            child: ListTile(
                              contentPadding: const EdgeInsets.all(18),
                              onTap: () => _openNotification(item),
                              leading: CircleAvatar(
                                backgroundColor: item.read
                                    ? theme.colorScheme.surfaceContainerHighest
                                    : theme.colorScheme.primaryContainer,
                                child: Icon(
                                  item.read
                                      ? Icons.notifications_none_rounded
                                      : Icons.notifications_active_rounded,
                                  color: item.read
                                      ? theme.colorScheme.onSurfaceVariant
                                      : theme.colorScheme.primary,
                                ),
                              ),
                              title: Text(
                                item.title,
                                style: theme.textTheme.titleSmall?.copyWith(
                                  fontWeight: FontWeight.w800,
                                ),
                              ),
                              subtitle: Padding(
                                padding: const EdgeInsets.only(top: 8),
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                      item.message,
                                      style: theme.textTheme.bodyMedium?.copyWith(height: 1.45),
                                    ),
                                    if (item.createdAt.isNotEmpty) ...[
                                      const SizedBox(height: 8),
                                      Text(
                                        item.createdAt,
                                        style: theme.textTheme.bodySmall?.copyWith(
                                          color: theme.colorScheme.onSurfaceVariant,
                                        ),
                                      ),
                                    ],
                                  ],
                                ),
                              ),
                              trailing: IconButton(
                                onPressed: _busy ? null : () => _deleteNotification(item.id),
                                icon: const Icon(Icons.delete_outline_rounded),
                              ),
                            ),
                          );
                        },
                      ),
      ),
    );
  }
}
