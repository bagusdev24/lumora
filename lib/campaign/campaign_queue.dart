/// A bounded, local, sequential job queue. One design renders at a time.
///
/// Every transition is saved before the next step. An item's project id is
/// reserved and saved before work starts, so a retry after any interruption
/// finds work that was already published instead of making a second copy.
/// What the design will be is saved with the reservation, so that retry also
/// knows whether the published page was edited since.
/// Nothing runs in the background: when the app stops, the job stops, and
/// it is reported as interrupted the next time the campaign opens.
library;

import 'package:flutter/foundation.dart';

import '../projects/project_store.dart' show ProjectStore;
import 'campaign_model.dart';

/// A failure of one item with a stable [code] for the review screen.
class CampaignWorkError implements Exception {
  const CampaignWorkError(this.code);
  final String code;
  @override
  String toString() => 'CampaignWorkError($code)';
}

typedef CampaignWorker = Future<CampaignItem> Function(
  Campaign campaign,
  CampaignItem item,
);
typedef CampaignSaver = Future<Campaign> Function(Campaign campaign);

class CampaignRunner extends ChangeNotifier {
  CampaignRunner(
    this._campaign, {
    required this.save,
    required this.worker,
    this.prepare,
  });

  Campaign _campaign;
  final CampaignSaver save;
  final CampaignWorker worker;

  /// Completes a reserved item before it is saved and worked on.
  final CampaignWorker? prepare;

  bool _running = false, _pause = false, _cancel = false;

  /// A save failed (often a full disk). The run stopped; nothing was lost
  /// that was already saved.
  bool storageFailed = false;

  Campaign get campaign => _campaign;
  bool get running => _running;

  /// Item being rendered, if any.
  String? current;

  int get completed => _campaign.count(ItemState.done);
  int get total => _campaign.items.length;

  /// Replaces the campaign while idle, for example after edits.
  set campaign(Campaign value) {
    if (_running) throw StateError('Campaign is generating');
    _campaign = value;
    notifyListeners();
  }

  void pause() {
    if (_running) _pause = true;
  }

  void cancel() {
    if (_running) _cancel = true;
  }

  Future<void> _commit(Campaign next) async {
    _campaign = await save(next);
    notifyListeners();
  }

  Campaign _with(String id, CampaignItem item) => _campaign.copyWith(
    items: [for (final i in _campaign.items) i.id == id ? item : i],
  );

  /// Runs queued items until none is left, or until paused or cancelled
  /// between items.
  Future<void> start() async {
    if (_running) return;
    _running = true;
    _pause = _cancel = false;
    storageFailed = false;
    notifyListeners();
    try {
      await _commit(_campaign.copyWith(job: JobState.running));
      while (true) {
        if (_cancel || _pause) {
          await _commit(
            _campaign.copyWith(
              job: _cancel ? JobState.cancelled : JobState.paused,
            ),
          );
          break;
        }
        final next = _campaign.items
            .where((i) => i.state == ItemState.queued)
            .firstOrNull;
        if (next == null) {
          await _commit(_campaign.copyWith(job: JobState.completed));
          break;
        }
        var claimed = next.copyWith(
          state: ItemState.running,
          project: next.project ?? ProjectStore.newId(),
          error: null,
        );
        try {
          claimed = await prepare?.call(_campaign, claimed) ?? claimed;
        } on Object {
          // The worker meets the same problem and fails this item alone.
        }
        await _commit(_with(next.id, claimed));
        current = next.id;
        notifyListeners();
        CampaignItem result;
        try {
          result = await worker(_campaign, claimed);
        } on CampaignWorkError catch (e) {
          result = claimed.copyWith(state: ItemState.failed, error: e.code);
        } on Object catch (e) {
          debugPrint('Lumora: campaign item failed: ${e.runtimeType}');
          result = claimed.copyWith(
            state: ItemState.failed,
            error: 'generateFailed',
          );
        }
        current = null;
        await _commit(_with(next.id, result));
      }
    } on Object catch (e) {
      // The disk still says running; reopening reports it as interrupted.
      // Here the item goes back to the queue the same way, to be resumed.
      debugPrint('Lumora: campaign save failed: ${e.runtimeType}');
      storageFailed = true;
      _campaign = _campaign.copyWith(job: JobState.running).reconciled();
    } finally {
      _running = false;
      current = null;
      notifyListeners();
    }
  }

  Future<void> _change(ItemState from, ItemState to) async {
    if (_running) return;
    await _commit(
      _campaign.copyWith(
        items: [
          for (final i in _campaign.items)
            i.state == from ? i.copyWith(state: to, error: null) : i,
        ],
      ),
    );
  }

  /// Failed items go back to the queue with their reserved projects.
  Future<void> retryFailed() => _change(ItemState.failed, ItemState.queued);

  Future<void> skipFailed() => _change(ItemState.failed, ItemState.skipped);
}
