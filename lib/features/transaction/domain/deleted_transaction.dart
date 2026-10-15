import 'transaction.dart';
import 'transaction_item.dart';

/// What undo puts back. The row plus its item rows, snapshotted before the delete:
/// `transaksi_item` is `ON DELETE CASCADE`, so after the delete there is nothing left
/// to re-attach. See `DATABASE.md` §5.7.
class DeletedTransaction {
  const DeletedTransaction({required this.transaction, this.items = const []});

  final Transaction transaction;
  final List<TransactionItem> items;
}
