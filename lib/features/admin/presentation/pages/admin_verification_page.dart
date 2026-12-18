import 'dart:io';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../../../core/router/app_router.dart';
import '../../../../core/services/dependency_injection.dart';
import '../../../../core/theme/app_colors.dart';
import '../../domain/entities/admin.dart';
import '../bloc/admin_bloc.dart';
import '../bloc/admin_event.dart';
import '../bloc/admin_state.dart';

class AdminVerificationPage extends StatelessWidget {
  const AdminVerificationPage({
    super.key,
    this.bloc,
  });

  final AdminBloc? bloc;

  @override
  Widget build(BuildContext context) {
    if (bloc != null) {
      return BlocProvider<AdminBloc>.value(
        value: bloc!,
        child: const _AdminVerificationView(),
      );
    }

    AdminBloc? existingBloc;
    try {
      existingBloc = context.read<AdminBloc>();
    } catch (_) {
      existingBloc = null;
    }

    if (existingBloc != null) {
      return const _AdminVerificationView();
    }

    return BlocProvider<AdminBloc>(
      create: (_) => sl<AdminBloc>(),
      child: const _AdminVerificationView(),
    );
  }
}

class _AdminVerificationView extends StatefulWidget {
  const _AdminVerificationView();

  @override
  State<_AdminVerificationView> createState() => _AdminVerificationViewState();
}

class _AdminVerificationViewState extends State<_AdminVerificationView> {
  static const List<String> _accountTypes = ['All', 'Investor', 'Startup'];
  static const List<String> _statuses = [
    'All',
    'Pending',
    'UnderReview',
    'Approved',
    'Rejected',
  ];

  @override
  void initState() {
    super.initState();
    context
        .read<AdminBloc>()
        .add(const LoadAdminVerificationRequestsEvent(pageNumber: 1));
  }

  String _formatDate(DateTime dt) {
    final local = dt.toLocal();
    final y = local.year.toString().padLeft(4, '0');
    final m = local.month.toString().padLeft(2, '0');
    final d = local.day.toString().padLeft(2, '0');
    final hh = local.hour.toString().padLeft(2, '0');
    final mm = local.minute.toString().padLeft(2, '0');
    return '$y-$m-$d $hh:$mm';
  }

  Color _statusColor(String status) {
    switch (status.toLowerCase().replaceAll('_', '')) {
      case 'approved':
      case 'verified':
        return AppColors.success;
      case 'rejected':
        return AppColors.error;
      case 'pending':
      case 'underreview':
        return AppColors.warning;
      default:
        return AppColors.textMuted;
    }
  }

  Future<void> _pickDateRange(BuildContext context, AdminState state) async {
    final now = DateTime.now();
    final picked = await showDateRangePicker(
      context: context,
      firstDate: DateTime(2024, 1, 1),
      lastDate: DateTime(now.year + 1, 12, 31),
      initialDateRange: (state.submittedFromFilter != null &&
              state.submittedToFilter != null)
          ? DateTimeRange(
              start: state.submittedFromFilter!,
              end: state.submittedToFilter!,
            )
          : null,
    );

    if (picked != null && context.mounted) {
      final start = DateTime(
        picked.start.year,
        picked.start.month,
        picked.start.day,
      );
      final end = DateTime(
        picked.end.year,
        picked.end.month,
        picked.end.day,
        23,
        59,
        59,
      );
      context.read<AdminBloc>().add(
            LoadAdminVerificationRequestsEvent(
              pageNumber: 1,
              accountType: state.accountTypeFilter,
              status: state.statusFilter,
              submittedFrom: start,
              submittedTo: end,
            ),
          );
    }
  }

  void _showDownloadedDocumentInspector(
    BuildContext context,
    DownloadedVerificationDocument doc,
  ) {
    showDialog<void>(
      context: context,
      builder: (dialogCtx) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(18)),
        title: Row(
          children: [
            Icon(
              doc.isImage
                  ? Icons.image_outlined
                  : Icons.picture_as_pdf_outlined,
              color: AppColors.primary,
            ),
            const SizedBox(width: 8),
            Expanded(
              child: Text(
                doc.fileName,
                style: const TextStyle(
                  fontSize: 15,
                  fontWeight: FontWeight.bold,
                ),
                overflow: TextOverflow.ellipsis,
              ),
            ),
          ],
        ),
        content: SizedBox(
          width: 480,
          child: doc.isImage
              ? Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    ConstrainedBox(
                      constraints: const BoxConstraints(maxHeight: 360),
                      child: ClipRRect(
                        borderRadius: BorderRadius.circular(12),
                        child: InteractiveViewer(
                          child: Image.memory(
                            doc.bytes,
                            fit: BoxFit.contain,
                            errorBuilder: (_, _, _) => const Padding(
                              padding: EdgeInsets.all(24),
                              child: Text('Unable to render image preview.'),
                            ),
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(height: 10),
                    Text(
                      'Size: ${(doc.bytes.length / 1024).toStringAsFixed(1)} KB · ${doc.contentType}',
                      style: const TextStyle(
                        fontSize: 12,
                        color: AppColors.textMuted,
                      ),
                    ),
                  ],
                )
              : Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Container(
                      padding: const EdgeInsets.all(16),
                      decoration: BoxDecoration(
                        color: AppColors.cardSurface,
                        borderRadius: BorderRadius.circular(12),
                        border: Border.all(color: AppColors.cardBorder),
                      ),
                      child: Row(
                        children: [
                          const Icon(
                            Icons.verified_user_outlined,
                            color: AppColors.primary,
                            size: 32,
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  doc.fileName,
                                  style: const TextStyle(
                                    fontWeight: FontWeight.bold,
                                    fontSize: 14,
                                  ),
                                ),
                                const SizedBox(height: 4),
                                Text(
                                  'Authenticated private stream · ${(doc.bytes.length / 1024).toStringAsFixed(1)} KB',
                                  style: const TextStyle(
                                    fontSize: 12,
                                    color: AppColors.textSecondary,
                                  ),
                                ),
                                Text(
                                  'Content-Type: ${doc.contentType}',
                                  style: const TextStyle(
                                    fontSize: 11,
                                    color: AppColors.textMuted,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                    ),
                    if (!kIsWeb) ...[
                      const SizedBox(height: 14),
                      SizedBox(
                        width: double.infinity,
                        child: ElevatedButton.icon(
                          onPressed: () async {
                            try {
                              final safeName = doc.fileName
                                  .replaceAll(RegExp(r'[^a-zA-Z0-9._-]'), '_');
                              final tempFile = File(
                                '${Directory.systemTemp.path}${Platform.pathSeparator}fikraty_kyc_${doc.documentId}_$safeName',
                              );
                              await tempFile.writeAsBytes(doc.bytes, flush: true);
                              final uri = Uri.file(tempFile.path);
                              await launchUrl(uri);
                            } catch (e) {
                              if (dialogCtx.mounted) {
                                ScaffoldMessenger.of(dialogCtx).showSnackBar(
                                  SnackBar(
                                    content: Text('Could not open viewer: $e'),
                                    backgroundColor: AppColors.error,
                                  ),
                                );
                              }
                            }
                          },
                          icon: const Icon(Icons.open_in_new_rounded, size: 16),
                          label: const Text('Open in System Viewer'),
                          style: ElevatedButton.styleFrom(
                            backgroundColor: AppColors.primary,
                            foregroundColor: AppColors.white,
                          ),
                        ),
                      ),
                    ],
                  ],
                ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogCtx),
            child: const Text('Close'),
          ),
        ],
      ),
    );
  }

  void _openRequestDetailSheet(BuildContext context, int requestId) {
    final adminBloc = context.read<AdminBloc>();
    adminBloc.add(LoadAdminVerificationDetailEvent(requestId));

    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: AppColors.white,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (sheetCtx) => BlocProvider.value(
        value: adminBloc,
        child: DraggableScrollableSheet(
          expand: false,
          initialChildSize: 0.85,
          minChildSize: 0.5,
          maxChildSize: 0.95,
          builder: (ctx, scrollController) => _AdminRequestDetailSheet(
            requestId: requestId,
            scrollController: scrollController,
            formatDate: _formatDate,
            statusColor: _statusColor,
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return BlocConsumer<AdminBloc, AdminState>(
      listener: (context, state) {
        if (state.actionSuccessMessage != null) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text(state.actionSuccessMessage!),
              backgroundColor: AppColors.success,
              behavior: SnackBarBehavior.floating,
            ),
          );
          context.read<AdminBloc>().add(const ClearAdminFeedbackEvent());
        } else if (state.errorMessage != null) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text(state.errorMessage!),
              backgroundColor: AppColors.error,
              behavior: SnackBarBehavior.floating,
            ),
          );
          context.read<AdminBloc>().add(const ClearAdminFeedbackEvent());
        }

        if (state.downloadedDocument != null) {
          final doc = state.downloadedDocument!;
          context
              .read<AdminBloc>()
              .add(const ClearAdminDownloadedDocumentEvent());
          _showDownloadedDocumentInspector(context, doc);
        }
      },
      builder: (context, state) {
        return Scaffold(
          backgroundColor: AppColors.background,
          appBar: AppBar(
            backgroundColor: AppColors.navy,
            foregroundColor: AppColors.white,
            title: const Text(
              'Admin Verification Review',
              style: TextStyle(fontWeight: FontWeight.bold, fontSize: 18),
            ),
            actions: [
              IconButton(
                tooltip: 'Refresh Requests',
                icon: const Icon(Icons.refresh_rounded),
                onPressed: state.isLoadingList
                    ? null
                    : () => context.read<AdminBloc>().add(
                          LoadAdminVerificationRequestsEvent(
                            pageNumber: state.currentPage,
                            pageSize: state.pageSize,
                            accountType: state.accountTypeFilter,
                            status: state.statusFilter,
                          ),
                        ),
              ),
            ],
          ),
          body: Column(
            children: [
              _buildFilterBar(context, state),
              Expanded(
                child: _buildBodyContent(context, state),
              ),
              if (state.requestsPage != null &&
                  state.requestsPage!.totalCount > 0)
                _buildPaginationFooter(context, state),
            ],
          ),
        );
      },
    );
  }

  Widget _buildFilterBar(BuildContext context, AdminState state) {
    final hasDates = state.submittedFromFilter != null ||
        state.submittedToFilter != null;

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
      decoration: const BoxDecoration(
        color: AppColors.white,
        border: Border(bottom: BorderSide(color: AppColors.cardBorder)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            child: Row(
              children: [
                const Text(
                  'Account:',
                  style: TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.bold,
                    color: AppColors.textSecondary,
                  ),
                ),
                const SizedBox(width: 8),
                ..._accountTypes.map((type) {
                  final selected = state.accountTypeFilter == type;
                  return Padding(
                    padding: const EdgeInsets.only(right: 6),
                    child: ChoiceChip(
                      key: ValueKey('filter_account_$type'),
                      label: Text(type, style: const TextStyle(fontSize: 12)),
                      selected: selected,
                      onSelected: (_) {
                        context.read<AdminBloc>().add(
                              LoadAdminVerificationRequestsEvent(
                                pageNumber: 1,
                                accountType: type,
                                status: state.statusFilter,
                              ),
                            );
                      },
                    ),
                  );
                }),
                const SizedBox(width: 8),
                OutlinedButton.icon(
                  onPressed: () => _pickDateRange(context, state),
                  icon: const Icon(Icons.date_range_rounded, size: 15),
                  label: Text(
                    hasDates ? 'Date Filtered' : 'Date Filter',
                    style: const TextStyle(fontSize: 12),
                  ),
                ),
                if (hasDates)
                  IconButton(
                    tooltip: 'Clear Date Filter',
                    icon: const Icon(Icons.clear_rounded, size: 18),
                    onPressed: () {
                      context.read<AdminBloc>().add(
                            LoadAdminVerificationRequestsEvent(
                              pageNumber: 1,
                              accountType: state.accountTypeFilter,
                              status: state.statusFilter,
                              clearDateRange: true,
                            ),
                          );
                    },
                  ),
              ],
            ),
          ),
          const SizedBox(height: 8),
          SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            child: Row(
              children: [
                const Text(
                  'Status:',
                  style: TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.bold,
                    color: AppColors.textSecondary,
                  ),
                ),
                const SizedBox(width: 8),
                ..._statuses.map((st) {
                  final selected = state.statusFilter == st;
                  return Padding(
                    padding: const EdgeInsets.only(right: 6),
                    child: ChoiceChip(
                      key: ValueKey('filter_status_$st'),
                      label: Text(st, style: const TextStyle(fontSize: 12)),
                      selected: selected,
                      onSelected: (_) {
                        context.read<AdminBloc>().add(
                              LoadAdminVerificationRequestsEvent(
                                pageNumber: 1,
                                accountType: state.accountTypeFilter,
                                status: st,
                              ),
                            );
                      },
                    ),
                  );
                }),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildBodyContent(BuildContext context, AdminState state) {
    if (state.isLoadingList && state.requests.isEmpty) {
      return const Center(
        child: CircularProgressIndicator(color: AppColors.primary),
      );
    }

    if (state.isUnauthorized) {
      return Center(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Icon(Icons.lock_outline_rounded,
                  size: 56, color: AppColors.error),
              const SizedBox(height: 12),
              const Text(
                'Admin Access Required',
                style: TextStyle(
                  fontSize: 18,
                  fontWeight: FontWeight.bold,
                  color: AppColors.ink,
                ),
              ),
              const SizedBox(height: 6),
              Text(
                state.errorMessage ??
                    'You are not authorized to access verification review endpoints.',
                textAlign: TextAlign.center,
                style: const TextStyle(color: AppColors.textSecondary),
              ),
              const SizedBox(height: 16),
              ElevatedButton.icon(
                onPressed: () {
                  Navigator.pushNamed(context, AppRoutes.signIn);
                },
                icon: const Icon(Icons.login_rounded),
                label: const Text('Sign In with Admin Account'),
              ),
            ],
          ),
        ),
      );
    }

    if (state.errorMessage != null && state.requests.isEmpty) {
      return Center(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Icon(Icons.error_outline_rounded,
                  size: 52, color: AppColors.error),
              const SizedBox(height: 12),
              Text(
                state.errorMessage!,
                textAlign: TextAlign.center,
                style: const TextStyle(color: AppColors.textSecondary),
              ),
              const SizedBox(height: 16),
              ElevatedButton.icon(
                onPressed: () => context.read<AdminBloc>().add(
                      LoadAdminVerificationRequestsEvent(
                        pageNumber: state.currentPage,
                        accountType: state.accountTypeFilter,
                        status: state.statusFilter,
                      ),
                    ),
                icon: const Icon(Icons.refresh_rounded),
                label: const Text('Retry'),
              ),
            ],
          ),
        ),
      );
    }

    if (state.requests.isEmpty) {
      return Center(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Icon(Icons.fact_check_outlined,
                  size: 56, color: AppColors.textMuted),
              const SizedBox(height: 12),
              const Text(
                'No Verification Requests Found',
                style: TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.bold,
                  color: AppColors.ink,
                ),
              ),
              const SizedBox(height: 6),
              const Text(
                'Try adjusting your account type or status filters.',
                textAlign: TextAlign.center,
                style: TextStyle(fontSize: 13, color: AppColors.textSecondary),
              ),
            ],
          ),
        ),
      );
    }

    return RefreshIndicator(
      color: AppColors.primary,
      onRefresh: () async {
        context.read<AdminBloc>().add(
              LoadAdminVerificationRequestsEvent(
                pageNumber: state.currentPage,
                accountType: state.accountTypeFilter,
                status: state.statusFilter,
              ),
            );
      },
      child: ListView.separated(
        padding: const EdgeInsets.all(16),
        itemCount: state.requests.length,
        separatorBuilder: (_, _) => const SizedBox(height: 12),
        itemBuilder: (context, index) {
          final item = state.requests[index];
          final statusColor = _statusColor(item.status);
          final isStartup = item.accountType.toLowerCase() == 'startup';

          return InkWell(
            key: ValueKey('verification_request_card_${item.id}'),
            onTap: () => _openRequestDetailSheet(context, item.id),
            borderRadius: BorderRadius.circular(16),
            child: Container(
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: AppColors.white,
                borderRadius: BorderRadius.circular(16),
                border: Border.all(color: AppColors.cardBorder),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Container(
                        padding: const EdgeInsets.symmetric(
                            horizontal: 10, vertical: 4),
                        decoration: BoxDecoration(
                          color: isStartup
                              ? AppColors.primaryLight
                              : AppColors.secondarySoft,
                          borderRadius: BorderRadius.circular(20),
                        ),
                        child: Text(
                          item.accountType,
                          style: TextStyle(
                            fontSize: 11,
                            fontWeight: FontWeight.bold,
                            color: isStartup
                                ? AppColors.primary
                                : AppColors.secondary,
                          ),
                        ),
                      ),
                      const SizedBox(width: 8),
                      Text(
                        'Request #${item.id}',
                        style: const TextStyle(
                          fontSize: 12,
                          color: AppColors.textMuted,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                      const Spacer(),
                      Container(
                        padding: const EdgeInsets.symmetric(
                            horizontal: 10, vertical: 4),
                        decoration: BoxDecoration(
                          color: statusColor.withValues(alpha: 0.12),
                          borderRadius: BorderRadius.circular(20),
                        ),
                        child: Text(
                          item.status,
                          style: TextStyle(
                            fontSize: 11,
                            fontWeight: FontWeight.bold,
                            color: statusColor,
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 10),
                  Text(
                    isStartup
                        ? (item.startupName?.isNotEmpty == true
                            ? item.startupName!
                            : 'Startup #${item.startupId}')
                        : (item.applicantName?.isNotEmpty == true
                            ? item.applicantName!
                            : 'Investor #${item.userId}'),
                    style: const TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.bold,
                      color: AppColors.ink,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    'Applicant: ${item.applicantName ?? 'N/A'} (${item.applicantEmail ?? 'No email'})',
                    style: const TextStyle(
                      fontSize: 12.5,
                      color: AppColors.textSecondary,
                    ),
                  ),
                  const SizedBox(height: 8),
                  Row(
                    children: [
                      const Icon(Icons.schedule_rounded,
                          size: 14, color: AppColors.textMuted),
                      const SizedBox(width: 4),
                      Text(
                        _formatDate(item.submittedAt),
                        style: const TextStyle(
                          fontSize: 12,
                          color: AppColors.textMuted,
                        ),
                      ),
                      const SizedBox(width: 14),
                      const Icon(Icons.attach_file_rounded,
                          size: 14, color: AppColors.textMuted),
                      const SizedBox(width: 4),
                      Text(
                        '${item.documentCount} document(s)',
                        style: const TextStyle(
                          fontSize: 12,
                          color: AppColors.textMuted,
                        ),
                      ),
                      const Spacer(),
                      const Text(
                        'Inspect & Review ->',
                        style: TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.bold,
                          color: AppColors.primary,
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          );
        },
      ),
    );
  }

  Widget _buildPaginationFooter(BuildContext context, AdminState state) {
    final page = state.requestsPage!;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
      decoration: const BoxDecoration(
        color: AppColors.white,
        border: Border(top: BorderSide(color: AppColors.cardBorder)),
      ),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          OutlinedButton.icon(
            onPressed: (!page.hasPreviousPage || state.isLoadingList)
                ? null
                : () => context.read<AdminBloc>().add(
                      LoadAdminVerificationRequestsEvent(
                        pageNumber: page.pageNumber - 1,
                        pageSize: page.pageSize,
                        accountType: state.accountTypeFilter,
                        status: state.statusFilter,
                      ),
                    ),
            icon: const Icon(Icons.chevron_left_rounded, size: 18),
            label: const Text('Previous'),
          ),
          Text(
            'Page ${page.pageNumber} of ${page.totalPages == 0 ? 1 : page.totalPages} (${page.totalCount} total)',
            style: const TextStyle(
              fontSize: 12.5,
              fontWeight: FontWeight.w600,
              color: AppColors.textSecondary,
            ),
          ),
          OutlinedButton.icon(
            onPressed: (!page.hasNextPage || state.isLoadingList)
                ? null
                : () => context.read<AdminBloc>().add(
                      LoadAdminVerificationRequestsEvent(
                        pageNumber: page.pageNumber + 1,
                        pageSize: page.pageSize,
                        accountType: state.accountTypeFilter,
                        status: state.statusFilter,
                      ),
                    ),
            icon: const Icon(Icons.chevron_right_rounded, size: 18),
            label: const Text('Next'),
          ),
        ],
      ),
    );
  }
}

class _AdminRequestDetailSheet extends StatefulWidget {
  const _AdminRequestDetailSheet({
    required this.requestId,
    required this.scrollController,
    required this.formatDate,
    required this.statusColor,
  });

  final int requestId;
  final ScrollController scrollController;
  final String Function(DateTime) formatDate;
  final Color Function(String) statusColor;

  @override
  State<_AdminRequestDetailSheet> createState() =>
      _AdminRequestDetailSheetState();
}

class _AdminRequestDetailSheetState extends State<_AdminRequestDetailSheet> {
  void _showApproveDialog(
      BuildContext context, AdminVerificationRequestDetail detail) {
    final noteController = TextEditingController();
    final adminBloc = context.read<AdminBloc>();

    showDialog<void>(
      context: context,
      builder: (dCtx) => AlertDialog(
        title: const Text(
          'Approve Verification Request',
          style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16),
        ),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Confirm approval for ${detail.accountType} request #${detail.id}?',
              style: const TextStyle(fontSize: 13),
            ),
            const SizedBox(height: 12),
            TextField(
              key: const ValueKey('approve_review_note_input'),
              controller: noteController,
              maxLines: 3,
              maxLength: 500,
              decoration: const InputDecoration(
                labelText: 'Optional Review Note',
                hintText: 'e.g. Official documents verified and matched.',
                border: OutlineInputBorder(),
              ),
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dCtx),
            child: const Text('Cancel'),
          ),
          ElevatedButton(
            key: const ValueKey('confirm_approve_button'),
            onPressed: () {
              final note = noteController.text.trim();
              Navigator.pop(dCtx);
              adminBloc.add(
                ApproveAdminVerificationEvent(
                  requestId: detail.id,
                  reviewNote: note.isEmpty ? null : note,
                ),
              );
            },
            style: ElevatedButton.styleFrom(
              backgroundColor: AppColors.success,
              foregroundColor: AppColors.white,
            ),
            child: const Text('Approve'),
          ),
        ],
      ),
    );
  }

  void _showRejectDialog(
      BuildContext context, AdminVerificationRequestDetail detail) {
    final reasonController = TextEditingController();
    final formKey = GlobalKey<FormState>();
    final adminBloc = context.read<AdminBloc>();

    showDialog<void>(
      context: context,
      builder: (dCtx) => AlertDialog(
        title: const Text(
          'Reject Verification Request',
          style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16),
        ),
        content: Form(
          key: formKey,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text(
                'Please provide a clear rejection reason so the applicant can replace and resubmit their document.',
                style: TextStyle(fontSize: 12.5, color: AppColors.textSecondary),
              ),
              const SizedBox(height: 12),
              TextFormField(
                key: const ValueKey('reject_reason_input'),
                controller: reasonController,
                maxLines: 3,
                maxLength: 500,
                validator: (val) {
                  if (val == null || val.trim().isEmpty) {
                    return 'A rejection reason is required.';
                  }
                  return null;
                },
                decoration: const InputDecoration(
                  labelText: 'Rejection Reason *',
                  hintText: 'e.g. Document is blurry or expired.',
                  border: OutlineInputBorder(),
                ),
              ),
            ],
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dCtx),
            child: const Text('Cancel'),
          ),
          ElevatedButton(
            key: const ValueKey('confirm_reject_button'),
            onPressed: () {
              if (!formKey.currentState!.validate()) return;
              final reason = reasonController.text.trim();
              Navigator.pop(dCtx);
              adminBloc.add(
                RejectAdminVerificationEvent(
                  requestId: detail.id,
                  reason: reason,
                ),
              );
            },
            style: ElevatedButton.styleFrom(
              backgroundColor: AppColors.error,
              foregroundColor: AppColors.white,
            ),
            child: const Text('Reject Request'),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return BlocBuilder<AdminBloc, AdminState>(
      builder: (context, state) {
        final detail = state.selectedDetail;

        if (state.isLoadingDetail &&
            (detail == null || detail.id != widget.requestId)) {
          return const Center(
            child: CircularProgressIndicator(color: AppColors.primary),
          );
        }

        if (detail == null) {
          return Center(
            child: Padding(
              padding: const EdgeInsets.all(24),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  const Text('Could not load verification request details.'),
                  const SizedBox(height: 12),
                  ElevatedButton(
                    onPressed: () => context.read<AdminBloc>().add(
                          LoadAdminVerificationDetailEvent(widget.requestId),
                        ),
                    child: const Text('Retry'),
                  ),
                ],
              ),
            ),
          );
        }

        final statusCol = widget.statusColor(detail.status);

        return ListView(
          controller: widget.scrollController,
          padding: const EdgeInsets.all(20),
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(
                  'Verification Request #${detail.id}',
                  style: const TextStyle(
                    fontSize: 18,
                    fontWeight: FontWeight.bold,
                    color: AppColors.ink,
                  ),
                ),
                IconButton(
                  icon: const Icon(Icons.close_rounded),
                  onPressed: () => Navigator.pop(context),
                ),
              ],
            ),
            const Divider(),
            const SizedBox(height: 8),
            // Summary Metadata Card
            Container(
              padding: const EdgeInsets.all(14),
              decoration: BoxDecoration(
                color: AppColors.cardSurface,
                borderRadius: BorderRadius.circular(14),
                border: Border.all(color: AppColors.cardBorder),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  _buildDetailRow('Account Type', detail.accountType),
                  _buildDetailRow(
                      'Applicant Name', detail.applicantName ?? 'N/A'),
                  _buildDetailRow(
                      'Applicant Email', detail.applicantEmail ?? 'N/A'),
                  if (detail.startupId != null)
                    _buildDetailRow(
                      'Startup',
                      '${detail.startupName ?? 'Startup'} (ID: ${detail.startupId})',
                    ),
                  _buildDetailRow(
                      'Submitted At', widget.formatDate(detail.submittedAt)),
                  _buildDetailRow('Request Status', detail.status,
                      valueColor: statusCol),
                  _buildDetailRow(
                      'Target Status', detail.targetVerificationStatus),
                  if (detail.reviewedAt != null)
                    _buildDetailRow(
                        'Reviewed At', widget.formatDate(detail.reviewedAt!)),
                  if (detail.reviewedByName != null ||
                      detail.reviewedByUserId != null)
                    _buildDetailRow(
                      'Reviewed By',
                      detail.reviewedByName ??
                          'Admin #${detail.reviewedByUserId}',
                    ),
                  if (detail.reviewNote != null &&
                      detail.reviewNote!.isNotEmpty)
                    _buildDetailRow('Review Note / Reason', detail.reviewNote!),
                ],
              ),
            ),
            const SizedBox(height: 18),

            // Attached Documents
            const Text(
              'Attached Official Documents',
              style: TextStyle(
                fontSize: 15,
                fontWeight: FontWeight.bold,
                color: AppColors.ink,
              ),
            ),
            const SizedBox(height: 8),
            if (detail.documents.isEmpty)
              const Text(
                'No documents attached to this request.',
                style: TextStyle(color: AppColors.textMuted, fontSize: 13),
              )
            else
              ...detail.documents.map((doc) {
                return Container(
                  margin: const EdgeInsets.only(bottom: 10),
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: AppColors.white,
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(color: AppColors.cardBorder),
                  ),
                  child: Row(
                    children: [
                      const Icon(Icons.description_outlined,
                          color: AppColors.primary, size: 24),
                      const SizedBox(width: 10),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              doc.fileName ?? 'Document #${doc.id}',
                              style: const TextStyle(
                                fontWeight: FontWeight.bold,
                                fontSize: 13.5,
                              ),
                            ),
                            const SizedBox(height: 2),
                            Text(
                              'Type: ${doc.docType} · Status: ${doc.status}',
                              style: const TextStyle(
                                fontSize: 12,
                                color: AppColors.textSecondary,
                              ),
                            ),
                          ],
                        ),
                      ),
                      OutlinedButton.icon(
                        key: ValueKey('inspect_doc_button_${doc.id}'),
                        onPressed: state.isDownloadingDocument
                            ? null
                            : () {
                                context.read<AdminBloc>().add(
                                      DownloadAdminVerificationDocumentEvent(
                                        documentId: doc.id,
                                        fileName: doc.fileName,
                                      ),
                                    );
                              },
                        icon: state.isDownloadingDocument
                            ? const SizedBox(
                                width: 14,
                                height: 14,
                                child:
                                    CircularProgressIndicator(strokeWidth: 2),
                              )
                            : const Icon(Icons.visibility_outlined, size: 16),
                        label: const Text('Inspect'),
                      ),
                    ],
                  ),
                );
              }),

            const SizedBox(height: 18),

            // Previous Review History
            const Text(
              'Previous Review History',
              style: TextStyle(
                fontSize: 15,
                fontWeight: FontWeight.bold,
                color: AppColors.ink,
              ),
            ),
            const SizedBox(height: 8),
            if (detail.previousReviews.isEmpty)
              const Text(
                'No prior verification attempts for this target.',
                style: TextStyle(color: AppColors.textMuted, fontSize: 13),
              )
            else
              ...detail.previousReviews.map((hist) {
                final hColor = widget.statusColor(hist.status);
                return Container(
                  margin: const EdgeInsets.only(bottom: 8),
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: AppColors.cardSurface,
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(color: AppColors.cardBorder),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Text(
                            'Attempt #${hist.requestId}',
                            style: const TextStyle(
                              fontWeight: FontWeight.bold,
                              fontSize: 13,
                            ),
                          ),
                          Text(
                            hist.status,
                            style: TextStyle(
                              fontWeight: FontWeight.bold,
                              fontSize: 12,
                              color: hColor,
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 4),
                      Text(
                        'Submitted: ${widget.formatDate(hist.submittedAt)}',
                        style: const TextStyle(
                            fontSize: 11.5, color: AppColors.textMuted),
                      ),
                      if (hist.reviewedAt != null)
                        Text(
                          'Reviewed: ${widget.formatDate(hist.reviewedAt!)} by ${hist.reviewedByName ?? 'Admin #${hist.reviewedByUserId ?? ''}'}',
                          style: const TextStyle(
                              fontSize: 11.5, color: AppColors.textMuted),
                        ),
                      if (hist.reviewNote != null &&
                          hist.reviewNote!.isNotEmpty) ...[
                        const SizedBox(height: 4),
                        Text(
                          'Note: ${hist.reviewNote}',
                          style: const TextStyle(
                            fontSize: 12,
                            color: AppColors.textPrimary,
                          ),
                        ),
                      ],
                    ],
                  ),
                );
              }),

            const SizedBox(height: 24),

            // Approve / Reject Actions
            if (detail.canReview)
              Row(
                children: [
                  Expanded(
                    child: OutlinedButton.icon(
                      key: const ValueKey('open_reject_dialog_button'),
                      onPressed: state.isSubmittingDecision
                          ? null
                          : () => _showRejectDialog(context, detail),
                      icon: const Icon(Icons.cancel_outlined),
                      label: const Text('Reject'),
                      style: OutlinedButton.styleFrom(
                        foregroundColor: AppColors.error,
                        side: const BorderSide(color: AppColors.error),
                        padding: const EdgeInsets.symmetric(vertical: 14),
                      ),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: ElevatedButton.icon(
                      key: const ValueKey('open_approve_dialog_button'),
                      onPressed: state.isSubmittingDecision
                          ? null
                          : () => _showApproveDialog(context, detail),
                      icon: state.isSubmittingDecision
                          ? const SizedBox(
                              width: 16,
                              height: 16,
                              child: CircularProgressIndicator(
                                strokeWidth: 2,
                                color: AppColors.white,
                              ),
                            )
                          : const Icon(Icons.check_circle_outline_rounded),
                      label: const Text('Approve'),
                      style: ElevatedButton.styleFrom(
                        backgroundColor: AppColors.success,
                        foregroundColor: AppColors.white,
                        padding: const EdgeInsets.symmetric(vertical: 14),
                      ),
                    ),
                  ),
                ],
              ),
          ],
        );
      },
    );
  }

  Widget _buildDetailRow(String label, String value, {Color? valueColor}) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(
            width: 130,
            child: Text(
              label,
              style: const TextStyle(
                fontSize: 12.5,
                color: AppColors.textMuted,
                fontWeight: FontWeight.w500,
              ),
            ),
          ),
          Expanded(
            child: Text(
              value,
              style: TextStyle(
                fontSize: 13,
                fontWeight: FontWeight.w600,
                color: valueColor ?? AppColors.textPrimary,
              ),
            ),
          ),
        ],
      ),
    );
  }
}
