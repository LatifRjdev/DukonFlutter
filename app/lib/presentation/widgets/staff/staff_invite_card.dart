import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:dukonpro/l10n/app_localizations.dart';

import '../../../core/constants/app_colors.dart';
import '../../../core/constants/app_constants.dart';
import '../../../domain/entities/staff_member.dart';
import '../../blocs/staff_invite/staff_invite_cubit.dart';
import '../../l10n/app_message_l10n.dart';
import '../common/app_button.dart';
import '../common/app_snackbar.dart';
import 'staff_invite_sheet.dart';

/// On the profile of someone who has never signed in: says so and gives a new
/// code, for when the first one expired or got lost.
class StaffInviteCard extends StatelessWidget {
  final StaffMember member;

  const StaffInviteCard({super.key, required this.member});

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    return BlocConsumer<StaffInviteCubit, StaffInviteState>(
      listener: (context, state) {
        if (state.error case final error?) {
          AppSnackbar.error(context, error.resolve(l10n));
        }
        if (state.invite case final invite?) {
          StaffInviteSheet.show(
            context,
            invite: invite,
            phone: member.phone ?? '',
          );
        }
      },
      builder: (context, state) => Column(
        children: [
          Text(
            l10n.staffInvitePending,
            textAlign: TextAlign.center,
            style: const TextStyle(color: AppColors.warning, fontSize: 14),
          ),
          const SizedBox(height: AppConstants.spacingSm),
          AppButton(
            text: l10n.staffInviteNewButton,
            type: AppButtonType.outlined,
            isLoading: state.loading,
            onPressed: () => context
                .read<StaffInviteCubit>()
                .request(member.storeId, member.id),
          ),
        ],
      ),
    );
  }
}
