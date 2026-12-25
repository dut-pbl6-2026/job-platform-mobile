import 'package:flutter/material.dart';

import '../../../core/constants/company_self_serve_strings.dart';
import '../../../core/session/auth_session.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/widgets/app_parts.dart';
import '../../../core/widgets/state_view.dart';
import '../data/repositories/api_company_join_request_repository.dart';
import '../domain/models/join_request.dart';
import '../domain/repositories/company_join_request_repository.dart';
import 'widgets/join_request_status_chip.dart';

/// Company admin view of join requests (SRS AUTH-01-12, AUTH-01-13).
///
/// Only the company creator is the admin in this version; job-svc enforces it
/// and answers `403` for anyone else, so the screen shows that message instead
/// of hiding the entry point from other recruiters. Approving links the
/// requester to the company; rejecting is final for that account.
class JoinRequestsScreen extends StatefulWidget {
  const JoinRequestsScreen({super.key, this.repository, this.companyId});

  final ICompanyJoinRequestRepository? repository;

  /// Overrides the company id from the session (used by tests).
  final String? companyId;

  @override
  State<JoinRequestsScreen> createState() => _JoinRequestsScreenState();
}

class _JoinRequestsScreenState extends State<JoinRequestsScreen> {
  late final ICompanyJoinRequestRepository _repository =
      widget.repository ?? ApiCompanyJoinRequestRepository();

  List<CompanyJoinRequest> _requests = const [];
  int _total = 0;
  int _page = 0;
  bool _hasMore = false;
  bool _loading = true;
  bool _loadingMore = false;
  String? _error;
  String? _busyRequestId;

  String? get _companyId =>
      widget.companyId ??
      AuthSession.instance.currentUser?.companyId ??
      AuthSession.instance.companyId;

  @override
  void initState() {
    super.initState();
    _load();
  }

  /// Loads the first page and replaces the list.
  Future<void> _load() async {
    final companyId = _companyId;
    if (companyId == null || companyId.isEmpty) {
      setState(() {
        _loading = false;
        _error = null;
      });
      return;
    }
    setState(() {
      _loading = true;
      _loadingMore = false;
      _error = null;
    });
    try {
      final page = await _repository.listForCompany(companyId);
      if (!mounted) return;
      setState(() {
        _requests = page.items;
        _total = page.total;
        _page = page.page;
        _hasMore = page.hasMore;
        _loading = false;
      });
    } on JoinRequestException catch (e) {
      if (!mounted) return;
      setState(() {
        _error = e.message;
        _loading = false;
      });
    } catch (_) {
      // A payload change or any other throw must not leave the spinner up
      // forever: the screen shows the same retry as a mapped failure.
      if (!mounted) return;
      setState(() {
        _error = JoinRequestStrings.listFailed;
        _loading = false;
      });
    }
  }

  /// Appends the next page. The server's `total` decides whether a next page
  /// exists, so a truncated list is never presented as the whole list.
  Future<void> _loadMore() async {
    final companyId = _companyId;
    if (companyId == null || companyId.isEmpty) return;
    if (_loading || _loadingMore || !_hasMore) return;
    setState(() => _loadingMore = true);
    try {
      final page = await _repository.listForCompany(companyId, page: _page + 1);
      if (!mounted) return;
      setState(() {
        _requests = [..._requests, ...page.items];
        _total = page.total;
        _page = page.page;
        _hasMore = page.hasMore;
        _loadingMore = false;
      });
    } on JoinRequestException catch (e) {
      if (!mounted) return;
      setState(() => _loadingMore = false);
      showAppSnack(context, e.message);
    } catch (_) {
      if (!mounted) return;
      setState(() => _loadingMore = false);
      showAppSnack(context, JoinRequestStrings.listFailed);
    }
  }

  Future<void> _approve(CompanyJoinRequest request) async {
    final companyId = _companyId;
    if (companyId == null || companyId.isEmpty) return;
    setState(() => _busyRequestId = request.id);
    try {
      await _repository.approve(companyId: companyId, requestId: request.id);
      if (!mounted) return;
      showAppSnack(context, JoinRequestStrings.approved);
      await _load();
    } on JoinRequestException catch (e) {
      if (!mounted) return;
      showAppSnack(context, e.message);
    } catch (_) {
      if (!mounted) return;
      showAppSnack(context, JoinRequestStrings.decideFailed);
    } finally {
      if (mounted) setState(() => _busyRequestId = null);
    }
  }

  Future<void> _reject(CompanyJoinRequest request) async {
    final companyId = _companyId;
    if (companyId == null || companyId.isEmpty) return;
    final reason = await _askRejectReason();
    // A null result means the dialog was dismissed: no request is sent.
    if (reason == null || !mounted) return;
    setState(() => _busyRequestId = request.id);
    try {
      await _repository.reject(
        companyId: companyId,
        requestId: request.id,
        reason: reason,
      );
      if (!mounted) return;
      showAppSnack(context, JoinRequestStrings.rejected);
      await _load();
    } on JoinRequestException catch (e) {
      if (!mounted) return;
      showAppSnack(context, e.message);
    } catch (_) {
      if (!mounted) return;
      showAppSnack(context, JoinRequestStrings.decideFailed);
    } finally {
      if (mounted) setState(() => _busyRequestId = null);
    }
  }

  Future<String?> _askRejectReason() => showDialog<String>(
    context: context,
    builder: (dialogContext) => const _RejectReasonDialog(),
  );

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(
      title: const Text(JoinRequestStrings.adminTitle),
      actions: [
        IconButton(
          tooltip: JoinRequestStrings.refresh,
          onPressed: _loading ? null : _load,
          icon: const Icon(Icons.refresh_rounded),
        ),
      ],
    ),
    body: SafeArea(
      child: RefreshIndicator(onRefresh: _load, child: _buildBody(context)),
    ),
  );

  Widget _buildBody(BuildContext context) {
    if ((_companyId ?? '').isEmpty) {
      return const StateView(
        icon: Icons.apartment_rounded,
        title: JoinRequestStrings.noCompany,
      );
    }
    if (_loading) return const ListSkeleton(count: 3);
    if (_error != null) {
      return StateView.error(
        title: _error!,
        onRetry: _load,
        retryKey: const Key('join_requests_retry'),
      );
    }
    if (_requests.isEmpty) {
      return const StateView(
        icon: Icons.group_add_outlined,
        title: JoinRequestStrings.adminEmpty,
        message: JoinRequestStrings.adminDescription,
      );
    }

    return ListView(
      physics: const AlwaysScrollableScrollPhysics(),
      padding: const EdgeInsets.all(AppSpace.lg),
      children: [
        Text(
          JoinRequestStrings.adminDescription,
          style: context.text.bodyMedium,
        ),
        const SizedBox(height: AppSpace.lg),
        if (_requests.length > 1)
          Padding(
            padding: const EdgeInsets.only(bottom: AppSpace.sm),
            child: Text(
              JoinRequestStrings.showingCount(_requests.length, _total),
              key: const Key('join_requests_count'),
              style: context.text.bodySmall,
            ),
          ),
        for (final request in _requests) ...[
          _JoinRequestCard(
            request: request,
            busy: _busyRequestId == request.id,
            onApprove: () => _approve(request),
            onReject: () => _reject(request),
          ),
          const SizedBox(height: AppSpace.md),
        ],
        if (_hasMore)
          OutlinedButton(
            key: const Key('join_requests_load_more'),
            onPressed: _loadingMore ? null : _loadMore,
            child: _loadingMore
                ? const ButtonSpinner()
                : const Text(JoinRequestStrings.loadMore),
          ),
      ],
    );
  }
}

/// The list endpoint names no requester, so a card is identified by its date.
class _JoinRequestCard extends StatelessWidget {
  const _JoinRequestCard({
    required this.request,
    required this.busy,
    required this.onApprove,
    required this.onReject,
  });

  final CompanyJoinRequest request;
  final bool busy;
  final VoidCallback onApprove;
  final VoidCallback onReject;

  @override
  Widget build(BuildContext context) => SectionCard(
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Row(
          children: [
            Expanded(
              child: Text('Yêu cầu tham gia', style: context.text.titleMedium),
            ),
            JoinRequestStatusChip(status: request.status),
          ],
        ),
        const SizedBox(height: AppSpace.sm),
        InfoRow(
          icon: Icons.send_outlined,
          label: JoinRequestStrings.createdLabel,
          value: formatJoinRequestDate(request.createdAt),
        ),
        InfoRow(
          icon: Icons.hourglass_bottom_rounded,
          label: JoinRequestStrings.expiresLabel,
          value: formatJoinRequestDate(request.expiresAt),
        ),
        if (request.decisionReason != null &&
            request.decisionReason!.isNotEmpty)
          InfoRow(
            icon: Icons.notes_rounded,
            label: JoinRequestStrings.reasonLabel,
            value: request.decisionReason!,
          ),
        if (request.status.isPending) ...[
          const SizedBox(height: AppSpace.md),
          Row(
            children: [
              Expanded(
                child: OutlinedButton(
                  key: Key('join_request_reject_${request.id}'),
                  onPressed: busy ? null : onReject,
                  child: const Text(JoinRequestStrings.reject),
                ),
              ),
              const SizedBox(width: AppSpace.md),
              Expanded(
                child: FilledButton(
                  key: Key('join_request_approve_${request.id}'),
                  onPressed: busy ? null : onApprove,
                  child: busy
                      ? const ButtonSpinner()
                      : const Text(JoinRequestStrings.approve),
                ),
              ),
            ],
          ),
        ],
      ],
    ),
  );
}

class _RejectReasonDialog extends StatefulWidget {
  const _RejectReasonDialog();

  @override
  State<_RejectReasonDialog> createState() => _RejectReasonDialogState();
}

class _RejectReasonDialogState extends State<_RejectReasonDialog> {
  final _controller = TextEditingController();

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => AlertDialog(
    title: const Text(JoinRequestStrings.reject),
    content: TextField(
      key: const Key('join_request_reject_reason'),
      controller: _controller,
      maxLines: 3,
      maxLength: 500,
      decoration: const InputDecoration(
        labelText: JoinRequestStrings.rejectReasonLabel,
        hintText: JoinRequestStrings.rejectReasonHint,
      ),
    ),
    actions: [
      TextButton(
        onPressed: () => Navigator.of(context).pop(),
        child: const Text(JoinRequestStrings.cancel),
      ),
      FilledButton(
        key: const Key('join_request_reject_confirm'),
        onPressed: () => Navigator.of(context).pop(_controller.text.trim()),
        child: const Text(JoinRequestStrings.rejectConfirm),
      ),
    ],
  );
}
