import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:man_digital/core/access/access_control.dart';
import 'package:man_digital/core/network/authed_api.dart';
import 'package:man_digital/core/utils/format.dart';
import 'package:man_digital/core/widgets/access_denied_view.dart';
import 'package:man_digital/features/auth/providers/auth_provider.dart';
import 'package:man_digital/l10n/app_localizations.dart';
import 'package:man_digital/core/widgets/skeleton.dart';

/// Tables suivies par le journal serveur, dans l'ordre des filtres.
const List<String> _auditTables = <String>[
  'users',
  'members',
  'families',
  'donations',
  'financial_transactions',
  'groups',
  'group_memberships',
];

const int _pageSize = 50;

String auditTableLabel(AppLocalizations l10n, String table) {
  switch (table) {
    case 'users':
      return l10n.auditEntityUser;
    case 'members':
      return l10n.auditEntityMember;
    case 'families':
      return l10n.auditEntityFamily;
    case 'donations':
      return l10n.auditEntityDonation;
    case 'financial_transactions':
      return l10n.auditEntityTransaction;
    case 'groups':
      return l10n.auditEntityDepartment;
    case 'group_memberships':
      return l10n.auditEntityMembership;
    default:
      return table;
  }
}

String auditActionLabel(AppLocalizations l10n, String action) {
  switch (action) {
    case 'create':
      return l10n.auditActionCreate;
    case 'update':
      return l10n.auditActionUpdate;
    case 'delete':
    case 'soft_delete':
      return l10n.auditActionSoftDelete;
    case 'change_password':
      return l10n.auditActionPasswordChange;
    default:
      return action;
  }
}

/// Journal d'audit du serveur (super administrateur et pasteur), filtrable et paginé.
class AdminAuditScreen extends ConsumerStatefulWidget {
  const AdminAuditScreen({super.key});

  @override
  ConsumerState<AdminAuditScreen> createState() => _AdminAuditScreenState();
}

class _AdminAuditScreenState extends ConsumerState<AdminAuditScreen> {
  final List<Map<String, dynamic>> _items = <Map<String, dynamic>>[];
  String? _table;
  int _total = 0;
  int _page = 0;
  bool _loading = false;
  Object? _error;

  @override
  void initState() {
    super.initState();
    Future<void>.microtask(_reload);
  }

  Future<void> _reload() async {
    _items.clear();
    _page = 0;
    _total = 0;
    await _loadMore();
  }

  Future<void> _loadMore() async {
    if (!ref.read(authProvider).isOnline) return;
    setState(() {
      _loading = true;
      _error = null;
    });
    final String? table = _table;
    try {
      final Response<Map<String, dynamic>> response = await ref
          .read(authedApiProvider)
          .send(
            (Dio dio) => dio.get<Map<String, dynamic>>(
              '/admin/audit-logs',
              queryParameters: <String, dynamic>{
                'page': _page + 1,
                'size': _pageSize,
                'table_name': ?table,
              },
            ),
          );
      if (!mounted || table != _table) return;
      final Map<String, dynamic> data = response.data ?? <String, dynamic>{};
      setState(() {
        _items.addAll(
          (data['items'] as List<dynamic>? ?? <dynamic>[]).map(
            (dynamic e) => Map<String, dynamic>.from(e as Map),
          ),
        );
        _total = (data['total'] as num?)?.toInt() ?? _items.length;
        _page += 1;
        _loading = false;
      });
    } on DioException catch (error) {
      if (!mounted || table != _table) return;
      setState(() {
        _error = error;
        _loading = false;
      });
    }
  }

  void _selectTable(String? table) {
    if (table == _table) return;
    setState(() => _table = table);
    _reload();
  }

  @override
  Widget build(BuildContext context) {
    final AppLocalizations l10n = AppLocalizations.of(context)!;
    final AuthState auth = ref.watch(authProvider);
    if (auth.user == null || !canViewAuditLog(auth.user!.role)) {
      return Scaffold(
        appBar: AppBar(title: Text(l10n.adminAuditTitle)),
        body: const AccessDeniedView(),
      );
    }
    return Scaffold(
      appBar: AppBar(
        title: Text(l10n.adminAuditTitle),
        actions: <Widget>[
          IconButton(
            tooltip: l10n.actionRefresh,
            onPressed: _loading ? null : _reload,
            icon: const Icon(Icons.refresh),
          ),
        ],
      ),
      body: Column(
        children: <Widget>[
          SizedBox(
            height: 56,
            child: ListView(
              scrollDirection: Axis.horizontal,
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
              children: <Widget>[
                for (final String? table in <String?>[null, ..._auditTables])
                  Padding(
                    padding: const EdgeInsets.only(right: 8),
                    child: ChoiceChip(
                      label: Text(
                        table == null
                            ? l10n.adminAuditFilterAll
                            : auditTableLabel(l10n, table),
                      ),
                      selected: _table == table,
                      onSelected: (_) => _selectTable(table),
                    ),
                  ),
              ],
            ),
          ),
          Expanded(child: _body(l10n, auth)),
        ],
      ),
    );
  }

  Widget _message(String text) => Center(
    child: Padding(
      padding: const EdgeInsets.all(24),
      child: Text(text, textAlign: TextAlign.center),
    ),
  );

  Widget _body(AppLocalizations l10n, AuthState auth) {
    if (!auth.isOnline) return _message(l10n.adminAuditOfflineEmpty);
    if (_items.isEmpty) {
      if (_loading) return const SkeletonList();
      if (_error != null) {
        return _message(
          l10n.adminAuditUnavailable(serverMessage(_error!) ?? '$_error'),
        );
      }
      return _message(l10n.adminAuditApiEmpty);
    }
    final bool hasMore = _items.length < _total;
    return RefreshIndicator(
      onRefresh: _reload,
      child: ListView.separated(
        padding: const EdgeInsets.fromLTRB(16, 4, 16, 24),
        itemCount: _items.length + 1,
        separatorBuilder: (_, _) => const SizedBox(height: 8),
        itemBuilder: (BuildContext context, int i) {
          if (i == _items.length) {
            return Column(
              children: <Widget>[
                Text(l10n.adminAuditCount(_items.length, _total)),
                if (hasMore)
                  TextButton.icon(
                    onPressed: _loading ? null : _loadMore,
                    icon: const Icon(Icons.expand_more),
                    label: Text(l10n.adminAuditLoadMore),
                  ),
              ],
            );
          }
          final Map<String, dynamic> entry = _items[i];
          return Card(
            child: ListTile(
              leading: const Icon(Icons.history),
              title: Text(
                '${auditTableLabel(l10n, '${entry['table_name']}')} · '
                '${auditActionLabel(l10n, '${entry['action']}')}',
              ),
              subtitle: Text(
                l10n.adminAuditBy(
                  (entry['user_phone_number'] ?? l10n.adminAuditSystemAuthor)
                      .toString(),
                  _when(entry),
                ),
              ),
              trailing: const Icon(Icons.chevron_right),
              onTap: () => _showDetail(context, l10n, entry),
            ),
          );
        },
      ),
    );
  }
}

String _when(Map<String, dynamic> entry) {
  final DateTime? date = DateTime.tryParse('${entry['created_at'] ?? ''}');
  return date == null ? '-' : formatDateTime(date);
}

String _show(AppLocalizations l10n, Object? value) {
  if (value == null || value == '') return l10n.adminAuditEmptyValue;
  if (value is bool) return value ? l10n.adminAuditYes : l10n.adminAuditNo;
  return value.toString();
}

void _showDetail(
  BuildContext context,
  AppLocalizations l10n,
  Map<String, dynamic> entry,
) {
  final Map<String, dynamic> before = Map<String, dynamic>.from(
    entry['before'] as Map? ?? <String, dynamic>{},
  );
  final Map<String, dynamic> after = Map<String, dynamic>.from(
    entry['after'] as Map? ?? <String, dynamic>{},
  );
  const Set<String> hidden = <String>{'id', 'created_at', 'updated_at'};
  final List<String> fields =
      <String>{...before.keys, ...after.keys}
          .where(
            (String k) =>
                !hidden.contains(k) && '${before[k]}' != '${after[k]}',
          )
          .toList()
        ..sort();
  showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    showDragHandle: true,
    builder: (BuildContext context) => SafeArea(
      child: ConstrainedBox(
        constraints: BoxConstraints(
          maxHeight: MediaQuery.sizeOf(context).height * 0.8,
        ),
        child: ListView(
          shrinkWrap: true,
          padding: const EdgeInsets.fromLTRB(20, 0, 20, 20),
          children: <Widget>[
            Text(
              '${auditTableLabel(l10n, '${entry['table_name']}')} · '
              '${auditActionLabel(l10n, '${entry['action']}')}',
              style: Theme.of(context).textTheme.titleLarge,
            ),
            const SizedBox(height: 4),
            Text(
              l10n.adminAuditBy(
                (entry['user_phone_number'] ?? l10n.adminAuditSystemAuthor)
                    .toString(),
                _when(entry),
              ),
            ),
            const Divider(height: 24),
            Text(
              l10n.adminAuditFieldsTitle,
              style: Theme.of(context).textTheme.titleMedium,
            ),
            const SizedBox(height: 8),
            if (fields.isEmpty) Text(l10n.adminAuditNoDetail),
            for (final String field in fields)
              Padding(
                padding: const EdgeInsets.only(bottom: 8),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: <Widget>[
                    Text(field, style: Theme.of(context).textTheme.labelLarge),
                    SelectableText(
                      entry['before'] == null
                          ? _show(l10n, after[field])
                          : '${_show(l10n, before[field])}  →  ${_show(l10n, after[field])}',
                    ),
                  ],
                ),
              ),
          ],
        ),
      ),
    ),
  );
}
