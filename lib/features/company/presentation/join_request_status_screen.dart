import 'package:flutter/material.dart';

import '../../../core/constants/company_self_serve_strings.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/widgets/app_parts.dart';
import '../../../core/widgets/state_view.dart';
import '../data/repositories/api_company_join_request_repository.dart';
import '../domain/models/join_request.dart';
import '../domain/repositories/company_join_request_repository.dart';
import 'widgets/join_request_status_chip.dart';

/// Requester view of their own company join request (SRS AUTH-01-13, AUTH-01-14).
///
/// The status comes from `GET /api/companies/me/join-request`; the server also
/// decides [MyJoinRequest.canEscalate] so the button never appears before the
/// waiting period has run out. Escalation is allowed once and only when the
/// request is expired; `409` is shown as the server's answer, not hidden.
class JoinRequestStatusScreen extends StatefulWidget {
  const JoinRequestStatusScreen({super.key, this.repository});

  final ICompanyJoinRequestRepository? repository;

  @override
  State<JoinRequestStatusScreen> createState() =>
      _JoinRequestStatusScreenState();
}

class _JoinRequestStatusScreenState extends State<JoinRequestStatusScreen> {
  late final ICompanyJoinRequestRepository _repository =
      widget.repository ?? ApiCompanyJoinRequestRepository();

  MyJoinRequest? _request;
  bool _loading = true;
  bool _escalating = false;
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
      final request = await _repository.getMine();
      if (!mounted) return;
      setState(() {
        _request = request;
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
        _error = JoinRequestStrings.mineFailed;
        _loading = false;
      });
    }
  }

  Future<void> _escalate() async {
    if (_escalating) return;
    setState(() => _escalating = true);
    try {
      await _repository.escalate();
      if (!mounted) return;
      showAppSnack(context, JoinRequestStrings.escalated);
      await _load();
    } on JoinRequestException catch (e) {
      if (!mounted) return;
      showAppSnack(context, e.message);
      // The status may have changed on the server (for example it was decided
      // by support); reload so the screen matches the backend.
      await _load();
    } catch (_) {
      if (!mounted) return;
      showAppSnack(context, JoinRequestStrings.escalateFailed);
      await _load();
    } finally {
      if (mounted) setState(() => _escalating = false);
    }
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(
      title: const Text(JoinRequestStrings.myTitle),
      actions: [
        IconButton(
          tooltip: JoinRequestStrings.refresh,
          onPressed: _loading ? null : _load,
          icon: const Icon(Icons.refresh_rounded),
        ),
      ],
    ),
    body: SafeArea(
      child: RefreshIndicator(onRefresh: _load, child: _buildBody()),
    ),
  );

  Widget _buildBody() {
    final request = _request;
    if (_loading) return const ListSkeleton(count: 1);
    if (_error != null) {
      return StateView.error(
        title: _error!,
        onRetry: _load,
        retryKey: const Key('join_request_status_retry'),
      );
    }
    if (request == null) {
      return const StateView(
        icon: Icons.apartment_rounded,
        title: JoinRequestStrings.myEmpty,
      );
    }
    return ListView(
      physics: const AlwaysScrollableScrollPhysics(),
      padding: const EdgeInsets.all(AppSpace.lg),
      children: [
        _StatusCard(
          request: request,
          escalating: _escalating,
          onEscalate: _escalate,
        ),
      ],
    );
  }
}

class _StatusCard extends StatelessWidget {
  const _StatusCard({
    required this.request,
    required this.escalating,
    required this.onEscalate,
  });

  final MyJoinRequest request;
  final bool escalating;
  final VoidCallback onEscalate;

  @override
  Widget build(BuildContext context) => SectionCard(
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Row(
          children: [
            Expanded(
              child: Text(
                JoinRequestStrings.statusLabel,
                style: context.text.titleMedium,
              ),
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
        if (request.canEscalate) ...[
          const Divider(height: AppSpace.xl),
          Text(JoinRequestStrings.escalateHint, style: context.text.bodyMedium),
          const SizedBox(height: AppSpace.md),
          ElevatedButton(
            key: const Key('join_request_escalate'),
            onPressed: escalating ? null : onEscalate,
            child: escalating
                ? const ButtonSpinner()
                : const Text(JoinRequestStrings.escalate),
          ),
        ],
      ],
    ),
  );
}
