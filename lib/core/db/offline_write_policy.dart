/// Retry only writes whose observable server effect is safely repeatable.
/// This list is deliberately narrow and backed by a read-only API review.
/// Changing it requires verifying the corresponding server implementation.
abstract final class OfflineWritePolicy {
  static const uncertainOutcome =
      'The server may have accepted this operation. reconcile before retry.';

  static bool canRetry({required String feature, required String opType}) {
    if (feature == 'school') return opType == 'block_answer';
    if (feature == 'learning') {
      return opType == 'submit_answer' || opType.startsWith('save_attempt:');
    }
    if (feature == 'adventure') {
      return opType == 'avatar_select' || opType == 'avatar_equip';
    }
    return false;
  }
}
