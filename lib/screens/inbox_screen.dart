import 'package:flutter/material.dart';
import 'package:latihan_firebase_mobile/api/api_service.dart';
import 'package:latihan_firebase_mobile/models/app_notification.dart';
import 'package:latihan_firebase_mobile/notification_detail_screen.dart';

class InboxScreen extends StatefulWidget {
  const InboxScreen({super.key});

  @override
  State<InboxScreen> createState() => _InboxScreenState();
}

class _InboxScreenState extends State<InboxScreen> {
  late Future<NotificationPage> _inboxFuture;

  @override
  void initState() {
    super.initState();
    _inboxFuture = ApiService.getNotifications();
  }

  Future<void> _refresh() async {
    setState(() {
      _inboxFuture = ApiService.getNotifications();
    });
    await _inboxFuture;
  }

  Future<void> _openItem(AppNotification item) async {
    if (!item.isRead) {
      try {
        await ApiService.markAsRead(item.id);
      } catch (_) {}
    }
    if (!mounted) return;
    await Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => NotificationDetailScreen(data: item.toDetailMap()),
      ),
    );
    _refresh();
  }

  Future<void> _deleteItem(AppNotification item) async {
    try {
      await ApiService.deleteNotification(item.id);
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Notifikasi dihapus')),
      );
      _refresh();
    } on ApiException catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(e.message)),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Kotak Masuk')),
      body: RefreshIndicator(
        onRefresh: _refresh,
        child: FutureBuilder<NotificationPage>(
          future: _inboxFuture,
          builder: (context, snapshot) {
            if (snapshot.connectionState == ConnectionState.waiting) {
              return const Center(child: CircularProgressIndicator());
            }
            if (snapshot.hasError) {
              return Center(
                child: Padding(
                  padding: const EdgeInsets.all(24),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text(
                        snapshot.error.toString(),
                        textAlign: TextAlign.center,
                      ),
                      const SizedBox(height: 12),
                      ElevatedButton(
                        onPressed: _refresh,
                        child: const Text('Coba lagi'),
                      ),
                    ],
                  ),
                ),
              );
            }

            final items = snapshot.data?.items ?? const <AppNotification>[];
            if (items.isEmpty) {
              return ListView(
                children: const [
                  SizedBox(height: 120),
                  Center(child: Text('Belum ada notifikasi')),
                ],
              );
            }

            return ListView.separated(
              itemCount: items.length,
              separatorBuilder: (_, __) => const Divider(height: 1),
              itemBuilder: (context, index) {
                final item = items[index];
                return Dismissible(
                  key: ValueKey(item.id),
                  direction: DismissDirection.endToStart,
                  background: Container(
                    color: Colors.red,
                    alignment: Alignment.centerRight,
                    padding: const EdgeInsets.symmetric(horizontal: 20),
                    child: const Icon(Icons.delete, color: Colors.white),
                  ),
                  onDismissed: (_) => _deleteItem(item),
                  child: ListTile(
                    tileColor: item.isRead
                        ? null
                        : Theme.of(context).colorScheme.primaryContainer
                            .withValues(alpha: 0.25),
                    title: Text(
                      item.title,
                      style: TextStyle(
                        fontWeight:
                            item.isRead ? FontWeight.normal : FontWeight.bold,
                      ),
                    ),
                    subtitle: Text(
                      item.body,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                    ),
                    trailing: item.isRead
                        ? null
                        : const Icon(Icons.circle, size: 10, color: Colors.blue),
                    onTap: () => _openItem(item),
                  ),
                );
              },
            );
          },
        ),
      ),
    );
  }
}