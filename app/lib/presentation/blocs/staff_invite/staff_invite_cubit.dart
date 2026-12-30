import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../core/errors/app_message.dart';
import '../../../core/errors/error_messages.dart';
import '../../../core/errors/exceptions.dart';
import '../../../domain/entities/staff_invite.dart';
import '../../../domain/repositories/staff_repository.dart';

class StaffInviteState extends Equatable {
  final bool loading;
  final StaffInvite? invite;
  final AppMessage? error;

  const StaffInviteState({this.loading = false, this.invite, this.error});

  @override
  List<Object?> get props => [loading, invite, error];
}

/// Asks for a new invite code. Apart from `StaffBloc`, whose state is the page
/// itself: going through it would blank the profile while the code is fetched.
class StaffInviteCubit extends Cubit<StaffInviteState> {
  final StaffRepository _staffRepository;

  StaffInviteCubit({required StaffRepository staffRepository})
      : _staffRepository = staffRepository,
        super(const StaffInviteState());

  Future<void> request(String storeId, String staffId) async {
    emit(const StaffInviteState(loading: true));
    StaffInviteState result;
    try {
      result = StaffInviteState(
        invite: await _staffRepository.createInvite(storeId, staffId),
      );
    } on ServerException catch (e) {
      result = StaffInviteState(
        error: e.statusCode == 409
            ? AppMessage.staffInviteUnavailable
            : mapErrorToAppMessage(e),
      );
    } catch (e) {
      result = StaffInviteState(error: mapErrorToAppMessage(e));
    }
    if (!isClosed) emit(result);
  }
}
