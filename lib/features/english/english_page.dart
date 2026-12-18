import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

import '../../core/theme/app_theme.dart';
import '../../core/widgets/confirm_dialog.dart';
import '../../core/widgets/empty_state.dart';
import 'english_db.dart';
import 'english_edit_page.dart';

/// 英语学习：笔记列表页（一天一条，右上角加号新建当日笔记）
class EnglishPage extends StatefulWidget {
  const EnglishPage({super.key});

  @override
  State<EnglishPage> createState() => _EnglishPageState();
}

class _EnglishPageState extends State<EnglishPage> {
  final EnglishDb _db = EnglishDb.instance;
  List<EnglishNote> _notes = [];
  bool _loaded = false;

  String get _today => DateFormat('yyyy-MM-dd').format(DateTime.now());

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

  Future<void> _openToday() async {
    // 一天一条：已有今日笔记直接打开，没有则先创建再打开
    if (await _db.getNote(_today) == null) {
      await _db.createNote(_today);
    }
    if (!mounted) return;
    await Navigator.of(context).push(MaterialPageRoute(
      builder: (_) => EnglishEditPage(date: _today),
    ));
    await _load();
  }

  Future<void> _openNote(EnglishNote note) async {
    await Navigator.of(context).push(MaterialPageRoute(
      builder: (_) => EnglishEditPage(date: note.date),
    ));
    await _load();
  }

  Future<void> _deleteNote(EnglishNote note) async {
    final ok = await showConfirmDialog(
      context,
      title: '删除 ${_formatDate(note.date)} 的笔记？',
      content: '今日单词、句子、段落将一并删除，无法恢复',
      confirmText: '删除',
      danger: true,
    );
    if (!ok) return;
    await _db.deleteNote(note.date);
    await _load();
  }

  String _formatDate(String date) => DateFormat('yyyy年M月d日').format(DateTime.parse(date));

  String _preview(EnglishNote note) {
    final parts = <String>[
      if (note.word.trim().isNotEmpty) note.word.trim().split('\n').first,
      if (note.sentence.trim().isNotEmpty) note.sentence.trim().split('\n').first,
      if (note.paragraph.trim().isNotEmpty) note.paragraph.trim().split('\n').first,
    ];
    return parts.isEmpty ? '还没有记录内容，点击开始学习' : parts.join(' · ');
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        title: const Text('英语学习'),
        actions: [
          IconButton(
            icon: const Icon(Icons.add),
            tooltip: '新建今日笔记',
            onPressed: _openToday,
          ),
        ],
      ),
      body: !_loaded
          ? const SizedBox.shrink()
          : _notes.isEmpty
              ? const EmptyState(
                  icon: Icons.translate,
                  title: '开始你的英语学习',
                  subtitle: '点击右上角 + 新建今日笔记，记录单词、句子和段落',
                )
              : ListView.builder(
                  padding: const EdgeInsets.all(AppSpacing.lg),
                  itemCount: _notes.length,
                  itemBuilder: (context, index) {
                    final note = _notes[index];
                    final isToday = note.date == _today;
                    return Padding(
                      padding: const EdgeInsets.only(bottom: AppSpacing.md),
                      child: Material(
                        color: AppColors.card,
                        borderRadius: AppRadius.card,
                        child: InkWell(
                          onTap: () => _openNote(note),
                          borderRadius: AppRadius.card,
                          child: Container(
                            padding: const EdgeInsets.all(AppSpacing.lg),
                            decoration: BoxDecoration(
                              borderRadius: AppRadius.card,
                              boxShadow: AppTextStyle.cardShadow,
                            ),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Row(
                                  children: [
                                    Expanded(
                                      child: Text(
                                        _formatDate(note.date),
                                        style: AppTextStyle.sectionTitle,
                                        maxLines: 1,
                                        overflow: TextOverflow.ellipsis,
                                      ),
                                    ),
                                    if (isToday) ...[
                                      Container(
                                        padding: const EdgeInsets.symmetric(
                                          horizontal: AppSpacing.sm,
                                          vertical: 2,
                                        ),
                                        decoration: BoxDecoration(
                                          color: AppColors.primaryLight,
                                          borderRadius: AppRadius.circular(AppRadius.sm),
                                        ),
                                        child: const Text(
                                          '今天',
                                          style: TextStyle(
                                            fontSize: AppTextStyle.sizeXs,
                                            fontWeight: AppTextStyle.w600,
                                            color: AppColors.primary,
                                          ),
                                        ),
                                      ),
                                      const SizedBox(width: AppSpacing.sm),
                                    ],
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
                                const SizedBox(height: AppSpacing.xs),
                                Text(
                                  _preview(note),
                                  style: note.isEmpty ? AppTextStyle.caption : AppTextStyle.bodySecondary,
                                  maxLines: 2,
                                  overflow: TextOverflow.ellipsis,
                                ),
                              ],
                            ),
                          ),
                        ),
                      ),
                    );
                  },
                ),
    );
  }
}
