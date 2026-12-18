import 'package:flutter/material.dart';

import '../../core/theme/app_theme.dart';
import '../../core/widgets/app_button.dart';
import '../../core/widgets/confirm_dialog.dart';
import '../../core/widgets/empty_state.dart';
import 'reading_db.dart';
import 'reading_detail_page.dart';

/// 阅读助手：读书笔记列表
class ReadingListPage extends StatefulWidget {
  const ReadingListPage({super.key});

  @override
  State<ReadingListPage> createState() => _ReadingListPageState();
}

class _ReadingListPageState extends State<ReadingListPage> {
  final ReadingDb _db = ReadingDb.instance;
  List<BookNote> _notes = [];
  bool _loaded = false;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    final notes = await _db.getAllNotes();
    if (!mounted) return;
    setState(() {
      _notes = notes;
      _loaded = true;
    });
  }

  Future<void> _createNote() async {
    final titleController = TextEditingController();
    final authorController = TextEditingController();
    final title = await showDialog<String>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('新建读书笔记'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            TextField(
              controller: titleController,
              autofocus: true,
              decoration: const InputDecoration(labelText: '书名', hintText: '例如：认知觉醒'),
            ),
            const SizedBox(height: AppSpacing.md),
            TextField(
              controller: authorController,
              decoration: const InputDecoration(labelText: '作者', hintText: '例如：周岭'),
            ),
          ],
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('取消')),
          TextButton(
            onPressed: () {
              if (titleController.text.trim().isEmpty) {
                ScaffoldMessenger.of(ctx).showSnackBar(
                  const SnackBar(content: Text('请填写书名')),
                );
                return;
              }
              Navigator.pop(ctx, titleController.text.trim());
            },
            child: const Text('创建'),
          ),
        ],
      ),
    );
    if (title == null) return;
    final id = await _db.createNote(title, authorController.text.trim());
    if (!mounted) return;
    await _load();
    if (!mounted) return;
    Navigator.of(context).push(MaterialPageRoute(
      builder: (_) => ReadingDetailPage(noteId: id),
    )).then((_) => _load());
  }

  Future<void> _deleteNote(BookNote note) async {
    final ok = await showConfirmDialog(
      context,
      title: '删除《${note.title}》？',
      content: '笔记及其所有复盘问题将一并删除',
      confirmText: '删除',
      danger: true,
    );
    if (!ok) return;
    await _db.deleteNote(note.id!);
    await _load();
  }

  Future<void> _openDetail(BookNote note) async {
    await Navigator.of(context).push(MaterialPageRoute(
      builder: (_) => ReadingDetailPage(noteId: note.id!),
    ));
    await _load();
  }

  @override
  Widget build(BuildContext context) {
    if (!_loaded) return const SizedBox.shrink();
    return Column(
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(AppSpacing.lg, AppSpacing.md, AppSpacing.lg, 0),
          child: Row(
            children: [
              Text(
                _notes.isEmpty ? '还没有读书笔记' : '共 ${_notes.length} 本',
                style: AppTextStyle.caption,
              ),
              const Spacer(),
              AppButton(
                text: '新建笔记',
                icon: Icons.add,
                onPressed: _createNote,
              ),
            ],
          ),
        ),
        Expanded(
          child: _notes.isEmpty
              ? const EmptyState(
                  icon: Icons.menu_book_outlined,
                  title: '开始你的阅读复盘',
                  subtitle: '新建一本读书笔记，记录你想了解的问题和读后的收获',
                )
              : ListView.builder(
                  padding: const EdgeInsets.all(AppSpacing.lg),
                  itemCount: _notes.length,
                  itemBuilder: (context, index) {
                    final note = _notes[index];
                    return Padding(
                      padding: const EdgeInsets.only(bottom: AppSpacing.md),
                      child: Material(
                        color: AppColors.card,
                        borderRadius: AppRadius.card,
                        child: InkWell(
                          onTap: () => _openDetail(note),
                          borderRadius: AppRadius.card,
                          child: Container(
                            padding: const EdgeInsets.all(AppSpacing.lg),
                            decoration: BoxDecoration(
                              borderRadius: AppRadius.card,
                              boxShadow: AppTextStyle.cardShadow,
                            ),
                            child: Row(
                              children: [
                                Container(
                                  width: 44,
                                  height: 44,
                                  decoration: const BoxDecoration(
                                    color: AppColors.primaryLight,
                                    shape: BoxShape.circle,
                                  ),
                                  child: const Icon(
                                    Icons.menu_book_outlined,
                                    color: AppColors.primary,
                                    size: 22,
                                  ),
                                ),
                                const SizedBox(width: AppSpacing.md),
                                Expanded(
                                  child: Column(
                                    crossAxisAlignment: CrossAxisAlignment.start,
                                    children: [
                                      Text(
                                        note.title,
                                        style: AppTextStyle.sectionTitle,
                                        maxLines: 1,
                                        overflow: TextOverflow.ellipsis,
                                      ),
                                      const SizedBox(height: 2),
                                      Text(
                                        note.author.isEmpty
                                            ? '未填写作者'
                                            : note.author,
                                        style: AppTextStyle.caption,
                                        maxLines: 1,
                                        overflow: TextOverflow.ellipsis,
                                      ),
                                    ],
                                  ),
                                ),
                                const SizedBox(width: AppSpacing.sm),
                                Text(
                                  '${note.updatedAt.month}月${note.updatedAt.day}日',
                                  style: AppTextStyle.caption,
                                ),
                                IconButton(
                                  onPressed: () => _deleteNote(note),
                                  icon: const Icon(
                                    Icons.delete_outline,
                                    size: 20,
                                    color: AppColors.danger,
                                  ),
                                  tooltip: '删除',
                                ),
                              ],
                            ),
                          ),
                        ),
                      ),
                    );
                  },
                ),
        ),
      ],
    );
  }
}
