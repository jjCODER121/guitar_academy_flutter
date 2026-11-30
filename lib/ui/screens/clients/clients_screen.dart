import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/search/fuzzy_search.dart';
import '../../../core/theme/app_theme.dart';
import '../../../data/db/database.dart';
import '../../../state/providers.dart';
import '../../widgets/common.dart';

class ClientsScreen extends ConsumerStatefulWidget {
  const ClientsScreen({super.key});

  @override
  ConsumerState<ClientsScreen> createState() => _ClientsScreenState();
}

class _ClientsScreenState extends ConsumerState<ClientsScreen> {
  String _q = '';

  @override
  Widget build(BuildContext context) {
    final s = ref.watch(stringsProvider);
    final c = AppColors.of(context);
    final all = ref.watch(clientsProvider).valueOrNull ?? const <Client>[];
    final summaries = ref.watch(summariesProvider).valueOrNull ?? const [];
    var list = all;
    if (_q.trim().isNotEmpty) {
      list = FuzzySearch<Client>([for (final x in all) SearchEntry(value: x, text: '${x.name} ${x.phone} ${x.address}')])
          .search(_q)
          .map((h) => h.value)
          .toList();
    }
    return Scaffold(
      appBar: AppBar(title: Text(s.clients)),
      floatingActionButton: FloatingActionButton.extended(
        heroTag: 'newClient',
        backgroundColor: c.navy,
        foregroundColor: Colors.white,
        onPressed: () => context.push('/client/new'),
        icon: const Icon(Icons.person_add_alt),
        label: Text(s.newClient),
      ),
      body: Column(children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 12, 16, 8),
          child: TextField(
            decoration: InputDecoration(hintText: s.searchEstimates, prefixIcon: const Icon(Icons.search)),
            onChanged: (v) => setState(() => _q = v),
          ),
        ),
        Expanded(
          child: list.isEmpty
              ? EmptyState(icon: Icons.people_outline, text: s.nothingFound)
              : ListView.separated(
                  padding: const EdgeInsets.fromLTRB(16, 4, 16, 96),
                  itemCount: list.length,
                  separatorBuilder: (_, __) => const SizedBox(height: 8),
                  itemBuilder: (_, i) {
                    final x = list[i];
                    final n = summaries.where((e) => e.estimate.clientId == x.id).length;
                    return Material(
                      color: c.card,
                      borderRadius: BorderRadius.circular(14),
                      child: ListTile(
                        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
                        leading: CircleAvatar(
                          backgroundColor: c.chipBg,
                          child: Text(x.name.isEmpty ? '?' : x.name.characters.first.toUpperCase(),
                              style: TextStyle(color: Theme.of(context).colorScheme.primary, fontWeight: FontWeight.w700)),
                        ),
                        title: Text(x.name, style: const TextStyle(fontWeight: FontWeight.w700)),
                        subtitle: Text([x.phone, x.address].where((v) => v.isNotEmpty).join(' · ')),
                        trailing: Text(s.code == 'tg' ? '$n смета' : '$n', style: TextStyle(color: c.muted)),
                        onTap: () => context.push('/client/${x.id}'),
                      ),
                    );
                  },
                ),
        ),
      ]),
    );
  }
}
