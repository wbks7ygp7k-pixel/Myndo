import 'package:isar_community/isar.dart';
import 'package:path_provider/path_provider.dart';

import '../models/memory_item.dart';

class MemoryService {
  MemoryService._();

  static final MemoryService instance = MemoryService._();

  Isar? _isar;

  Future<void> initialize() async {
    if (_isar != null) return;

    final directory = await getApplicationDocumentsDirectory();

    _isar = await Isar.open(
      [MemoryItemSchema],
      directory: directory.path,
      name: 'myndo_memory',
    );
  }

  Isar get database {
    final isar = _isar;

    if (isar == null) {
      throw StateError('MemoryService še ni inicializiran.');
    }

    return isar;
  }

  Future<void> saveMemory(MemoryItem item) async {
    item.updatedAt = DateTime.now();

    await database.writeTxn(() async {
      await database.memoryItems.put(item);
    });
  }

  Future<List<MemoryItem>> getAllMemories() async {
    return database.memoryItems.where().findAll();
  }

  Future<void> deleteMemory(int id) async {
    await database.writeTxn(() async {
      await database.memoryItems.delete(id);
    });
  }
}
