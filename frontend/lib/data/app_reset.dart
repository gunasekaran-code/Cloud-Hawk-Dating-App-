import 'account_store.dart';
import 'match_engine.dart';
import 'profile_store.dart';

/// Forgets everything about the signed-in member on this device (sign out, account deleted).
void clearSignedInData() {
  currentUser.reset();
  account.reset();
  matchEngine.reset();
}
