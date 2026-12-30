/// Passed as `extra` to `/home` to have it open on a certain tab.
///
/// Each one counts once and is told apart by identity: the router builds the
/// page anew with the same `extra` whenever something is opened over it, and
/// that must not bring the cashier back here.
class HomeTab {
  final int index;

  HomeTab.till() : index = 2;
}
