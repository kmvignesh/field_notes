import 'dart:async';

import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../app_controller.dart';
import '../data/visit.dart';
import 'visit_form.dart';

class TodayScreen extends ConsumerStatefulWidget {
  const TodayScreen({super.key, this.recoveryError});
  final String? recoveryError;
  @override
  ConsumerState<TodayScreen> createState() => _TodayScreenState();
}

class _TodayScreenState extends ConsumerState<TodayScreen>
    with WidgetsBindingObserver {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    ref.read(appProvider.notifier).active = state == AppLifecycleState.resumed;
    if (state == AppLifecycleState.resumed) {
      unawaited(ref.read(appProvider.notifier).refresh());
      unawaited(ref.read(appProvider.notifier).sync());
    }
  }

  Future<void> _newVisit() async {
    final saved = await Navigator.of(context)
        .push<bool>(MaterialPageRoute(builder: (_) => const VisitForm()));
    if (saved == true && mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Visit saved on this phone')),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final state = ref.watch(appProvider);
    final now = DateTime.now();
    final today = state.visits
        .where((v) => DateUtils.isSameDay(v.createdAt, now))
        .toList();
    final pending = state.visits.where((v) => !v.synced).length;
    return Scaffold(
      appBar: AppBar(
        title: const Row(
          children: [
            Icon(Icons.route_rounded),
            SizedBox(width: 10),
            Text(
              'FIELDNOTES',
              style: TextStyle(
                fontSize: 16,
                fontWeight: FontWeight.w800,
                letterSpacing: 2,
              ),
            ),
          ],
        ),
      ),
      floatingActionButton: FloatingActionButton.extended(
        key: const Key('logVisit'),
        onPressed: _newVisit,
        icon: const Icon(Icons.add),
        label: const Text('Log a visit'),
      ),
      body: SafeArea(
        child: RefreshIndicator(
          onRefresh: () async {
            await ref.read(appProvider.notifier).refresh();
            await ref.read(appProvider.notifier).sync(force: true);
          },
          child: ListView(
            padding: const EdgeInsets.fromLTRB(20, 12, 20, 110),
            children: [
              Text(
                MaterialLocalizations.of(context).formatFullDate(now),
                style: Theme.of(context).textTheme.labelLarge
                    ?.copyWith(color: const Color(0xFF66746D)),
              ),
              const SizedBox(height: 8),
              Text(
                'Today’s visits',
                style: Theme.of(context).textTheme.headlineLarge
                    ?.copyWith(fontWeight: FontWeight.w800),
              ),
              const SizedBox(height: 6),
              const Text('Every stop counts. Every visit stays saved.'),
              const SizedBox(height: 24),
              Row(
                children: [
                  Expanded(
                    child: SummaryTile(
                      number: '${today.length}',
                      label: 'VISITS TODAY',
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: SummaryTile(
                      number: '$pending',
                      label: 'WAITING TO SYNC',
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 18),
              Container(
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  color: const Color(0xFFE6F0E8),
                  borderRadius: BorderRadius.circular(16),
                ),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Icon(
                      Icons.verified_user_outlined,
                      color: Color(0xFF146B54),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Text(
                        pending == 0
                            ? 'All caught up. Visits are saved on this phone.'
                            : 'Saved on this phone. $pending ${pending == 1 ? 'visit will' : 'visits will'} retry automatically.',
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 12),
              Card(
                margin: EdgeInsets.zero,
                child: SwitchListTile(
                  key: const Key('serviceToggle'),
                  title: const Text('Demo sync service'),
                  subtitle: Text(
                    state.serviceAvailable
                        ? 'Available · local stub'
                        : 'Unavailable · uploads will retry',
                  ),
                  value: state.serviceAvailable,
                  onChanged: ref.read(appProvider.notifier).setService,
                ),
              ),
              if (pending > 0)
                Align(
                  alignment: Alignment.centerRight,
                  child: TextButton.icon(
                    key: const Key('retrySync'),
                    onPressed: state.uploadingId == null
                        ? () => ref.read(appProvider.notifier).sync(force: true)
                        : null,
                    icon: const Icon(Icons.sync),
                    label: const Text('Retry pending visits'),
                  ),
                ),
              if (widget.recoveryError != null)
                Padding(
                  padding: const EdgeInsets.symmetric(vertical: 12),
                  child: Text(
                    widget.recoveryError!,
                    style: TextStyle(
                      color: Theme.of(context).colorScheme.error,
                    ),
                  ),
                ),
              if (ref.read(photosProvider).recovered != null)
                TextButton.icon(
                  onPressed: _newVisit,
                  icon: const Icon(Icons.photo),
                  label: const Text('Recovered photo · finish logging visit'),
                ),
              if (state.error != null)
                Card(
                  child: ListTile(
                    title: Text(state.error!),
                    trailing: TextButton(
                      onPressed: ref.read(appProvider.notifier).refresh,
                      child: const Text('Retry'),
                    ),
                  ),
                ),
              const SizedBox(height: 18),
              const Text(
                'YOUR STOPS',
                style: TextStyle(
                  fontSize: 12,
                  letterSpacing: 1.8,
                  fontWeight: FontWeight.w700,
                ),
              ),
              const SizedBox(height: 12),
              if (state.loading)
                const Center(
                  child: Padding(
                    padding: EdgeInsets.all(32),
                    child: CircularProgressIndicator(),
                  ),
                )
              else if (today.isEmpty)
                const EmptyVisits()
              else
                ...today.map(
                  (v) => VisitCard(
                    key: ValueKey(v.id),
                    visit: v,
                    syncing: state.uploadingId == v.id,
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }
}

class SummaryTile extends StatelessWidget {
  const SummaryTile({super.key, required this.number, required this.label});
  final String number;
  final String label;
  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.all(18),
    decoration: BoxDecoration(
      color: Colors.white,
      borderRadius: BorderRadius.circular(16),
      border: Border.all(color: const Color(0xFFE1E5DD)),
    ),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          number,
          style: Theme.of(context).textTheme.headlineMedium
              ?.copyWith(fontWeight: FontWeight.w700),
        ),
        const SizedBox(height: 6),
        Text(label, style: const TextStyle(fontSize: 10, letterSpacing: 1.1)),
      ],
    ),
  );
}

class EmptyVisits extends StatelessWidget {
  const EmptyVisits({super.key});
  @override
  Widget build(BuildContext context) => const Padding(
    padding: EdgeInsets.symmetric(vertical: 32),
    child: Column(
      children: [
        Icon(Icons.storefront_outlined, size: 52, color: Color(0xFF718677)),
        SizedBox(height: 16),
        Text(
          'Your first stop starts here',
          style: TextStyle(fontSize: 18, fontWeight: FontWeight.w600),
        ),
        SizedBox(height: 8),
        Text(
          'Log a visit, even without a signal.',
          textAlign: TextAlign.center,
        ),
      ],
    ),
  );
}

class VisitCard extends ConsumerWidget {
  const VisitCard({super.key, required this.visit, required this.syncing});
  final Visit visit;
  final bool syncing;
  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final status = visit.synced
        ? 'Synced'
        : syncing
        ? 'Syncing'
        : visit.attempts > 0
        ? 'Retry scheduled'
        : 'Pending';
    final color = visit.synced
        ? const Color(0xFF146B54)
        : const Color(0xFF8B600F);
    return Card(
      margin: const EdgeInsets.only(bottom: 14),
      elevation: 0,
      color: Colors.white,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(18),
        side: const BorderSide(color: Color(0xFFE1E5DD)),
      ),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                ClipRRect(
                  borderRadius: BorderRadius.circular(12),
                  child: Image.file(
                    ref.read(photosProvider).file(visit.photoName),
                    width: 76,
                    height: 76,
                    fit: BoxFit.cover,
                    cacheWidth: 240,
                    errorBuilder: (_, _, _) => const SizedBox(
                      width: 76,
                      height: 76,
                      child: Icon(
                        Icons.broken_image_outlined,
                        semanticLabel: 'Photo unavailable',
                      ),
                    ),
                  ),
                ),
                const SizedBox(width: 14),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        visit.shop,
                        style: const TextStyle(
                          fontSize: 19,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                      const SizedBox(height: 5),
                      Text(visit.outcome),
                      const SizedBox(height: 6),
                      Text(
                        MaterialLocalizations.of(context).formatTimeOfDay(
                          TimeOfDay.fromDateTime(visit.createdAt),
                        ),
                        style: Theme.of(context).textTheme.bodySmall,
                      ),
                    ],
                  ),
                ),
              ],
            ),
            if (visit.note.isNotEmpty)
              Padding(
                padding: const EdgeInsets.only(top: 14),
                child: Text(visit.note),
              ),
            const Divider(height: 26),
            Row(
              children: [
                Icon(
                  visit.synced
                      ? Icons.cloud_done_outlined
                      : syncing
                      ? Icons.sync
                      : Icons.schedule,
                  size: 17,
                  color: color,
                ),
                const SizedBox(width: 7),
                Text(
                  status,
                  style: TextStyle(
                    color: color,
                    fontSize: 12,
                    fontWeight: FontWeight.w600,
                  ),
                ),
                const Spacer(),
                const Icon(Icons.phone_android, size: 14, color: Colors.grey),
                const SizedBox(width: 4),
                const Text(
                  'Saved locally',
                  style: TextStyle(fontSize: 11, color: Colors.grey),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
