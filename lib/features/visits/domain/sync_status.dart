/// Where a visit is in the sync flow.
///
/// pending -> syncing -> synced
///                    \-> failed -> syncing (retry) ...
enum SyncStatus { pending, syncing, synced, failed }
