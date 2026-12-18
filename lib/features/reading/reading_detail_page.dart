import 'dart:async';

import 'package:flutter/material.dart';

import '../../core/theme/app_theme.dart';
import '../../core/widgets/confirm_dialog.dart';
import 'reading_db.dart';

/// 阅读助手：读书笔记详情（问题复盘 + 自由记录）
class ReadingDetailPage extends StatefulWidget {
  final int noteId;

  const ReadingDetailPage({super.key, required this.noteId});

  @override
  State<ReadingDetailPage> createState() => _ReadingDetailPageState();
}

class _ReadingDetailPageState extends State<ReadingDetailPage> {
  final ReadingDb _db = ReadingDb.instance;

  final _titleController = TextEditingController();
  final _authorController = TextEditingController();
  final _freeTextController = TextEditingController();

  List<BookQuestion> _questions = [];
  final Map<int, TextEditingController> _answerControllers = {};
  bool _loaded = false;

  Timer? _saveTimer;

  @override
  void initState() {
    super.initState();
    _load();
  }

  @override
  void dispose() {
    _saveTimer?.cancel();
    _titleController.dispose();
    _authorController.dispose();
    _freeTextController.dispose();
    for (final c in _answerControllers.values) {
      c.dispose();
    }
    super.dispose();
  }

  Future<void> _load() async {
    final note = await _db.getNote(widget.noteId);
    final questions = await _db.getQuestions(widget.noteId);
    if (!mounted) return;
    setState(() {
      _titleController.text = note?.title ?? '';
      _authorController.text = note?.author ?? '';
      _freeTextController.text = note?.freeText ?? '';
      _questions = questions;
      for (final q in questions) {
        _answerControllers.putIfAbsent(q.id!, () => TextEditingController(text: q.answer));
      }
      _loaded = true;
    });
  }

  void _scheduleMetaSave() {
    _saveTimer?.cancel();
    _saveTimer = Timer(const Duration(milliseconds: 400), () async {
      await _db.updateNoteMeta(
        widget.noteId,
        title: _titleController.text.trim(),
        author: _authorController.text.trim(),
      );
    });
  }

  void _scheduleAnswerSave(int questionId, String answer) {
    _saveTimer?.cancel();
    _saveTimer = Timer(const Duration(milliseconds: 400), () async {
      await _db.updateAnswer(questionId, answer);
    });
  }

  void _scheduleFreeTextSave(String text) {
    _saveTimer?.cancel();
    _saveTimer = Timer(const Duration(milliseconds: 400), () async {
      await _db.updateFreeText(widget.noteId, text);
    });
  }

  Future<void> _addQuestion() async {
    final controller = TextEditingController();
    final text = await showDialog<String>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('添加复盘问题'),
        content: TextField(
          controller: controller,
          autofocus: true,
          maxLines: 3,
          decoration: const InputDecoration(hintText: '输入你想复盘的问题…'),
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('取消')),
          TextButton(
            onPressed: () {
              if (controller.text.trim().isEmpty) return;
              Navigator.pop(ctx, controller.text.trim());
            },
            child: const Text('添加'),
          ),
        ],
      ),
    );
    if (text == null) return;
    await _db.addQuestion(widget.noteId, text);
    final questions = await _db.getQuestions(widget.noteId);
    if (!mounted) return;
    setState(() {
      _questions = questions;
      for (final q in questions) {
        _answerControllers.putIfAbsent(q.id!, () => TextEditingController(text: q.answer));
      }
    });
  }

  Future<void> _removeQuestion(BookQuestion q) async {
    final ok = await showConfirmDialog(
      context,
      title: '删除这个问题？',
      content: q.question,
      confirmText: '删除',
      danger: true,
    );
    if (!ok) return;
    await _db.deleteQuestion(q.id!);
    _answerControllers.remove(q.id)?.dispose();
    final questions = await _db.getQuestions(widget.noteId);
    if (!mounted) return;
    setState(() => _questions = questions);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        title: Text(_titleController.text.isEmpty ? '读书笔记' : _titleController.text),
        actions: [
          IconButton(
            icon: const Icon(Icons.more_horiz),
            tooltip: '菜单',
            onPressed: () => _showMoreMenu(),
          ),
        ],
      ),
      body: !_loaded
          ? const Center(child: CircularProgressIndicator(color: AppColors.primary))
          : ListView(
              padding: const EdgeInsets.all(AppSpacing.lg),
              children: [
                _buildMetaCard(),
                const SizedBox(height: AppSpacing.md),
                for (var i = 0; i < _questions.length; i++) ...[
                  _buildQuestionCard(i, _questions[i]),
                  const SizedBox(height: AppSpacing.md),
                ],
                _buildAddQuestionButton(),
                const SizedBox(height: AppSpacing.md),
                _buildFreeTextCard(),
                const SizedBox(height: AppSpacing.xl),
              ],
            ),
    );
  }

  Future<void> _showMoreMenu() async {
    final note = await _db.getNote(widget.noteId);
    if (!mounted || note == null) return;
    final action = await showModalBottomSheet<String>(
      context: context,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(AppRadius.lg)),
      ),
      builder: (ctx) => SafeArea(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            ListTile(
              leading: const Icon(Icons.delete_outline, color: AppColors.danger),
              title: const Text('删除这本笔记', style: TextStyle(color: AppColors.danger)),
              onTap: () => Navigator.pop(ctx, 'delete'),
            ),
          ],
        ),
      ),
    );
    if (action == 'delete') {
      if (!mounted) return;
      final ok = await showConfirmDialog(
        context,
        title: '删除《${note.title}》？',
        content: '笔记及其所有复盘问题将一并删除',
        confirmText: '删除',
        danger: true,
      );
      if (ok) {
        await _db.deleteNote(widget.noteId);
        if (mounted) Navigator.of(context).pop();
      }
    }
  }

  Widget _buildMetaCard() {
    return Container(
      decoration: BoxDecoration(
        color: AppColors.card,
        borderRadius: AppRadius.card,
        boxShadow: AppTextStyle.cardShadow,
      ),
      padding: const EdgeInsets.all(AppSpacing.lg),
      child: Column(
        children: [
          TextField(
            controller: _titleController,
            onChanged: (_) => _scheduleMetaSave(),
            style: AppTextStyle.sectionTitle,
            decoration: InputDecoration(
              labelText: '书名',
              labelStyle: AppTextStyle.caption,
              border: InputBorder.none,
              hintText: '输入书名…',
              hintStyle: AppTextStyle.caption,
            ),
          ),
          const Divider(height: 1),
          TextField(
            controller: _authorController,
            onChanged: (_) => _scheduleMetaSave(),
            style: AppTextStyle.body,
            decoration: InputDecoration(
              labelText: '作者',
              labelStyle: AppTextStyle.caption,
              border: InputBorder.none,
              hintText: '输入作者…',
              hintStyle: AppTextStyle.caption,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildQuestionCard(int index, BookQuestion q) {
    final controller = _answerControllers[q.id!]!;
    return Container(
      decoration: BoxDecoration(
        color: AppColors.card,
        borderRadius: AppRadius.card,
        boxShadow: AppTextStyle.cardShadow,
      ),
      padding: const EdgeInsets.all(AppSpacing.lg),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Container(
                width: 24,
                height: 24,
                alignment: Alignment.center,
                decoration: const BoxDecoration(
                  color: AppColors.primaryLight,
                  shape: BoxShape.circle,
                ),
                child: Text(
                  '${index + 1}',
                  style: const TextStyle(
                    fontSize: AppTextStyle.sizeSm,
                    fontWeight: FontWeight.w700,
                    color: AppColors.primary,
                  ),
                ),
              ),
              const SizedBox(width: AppSpacing.sm),
              Expanded(
                child: Text(q.question, style: AppTextStyle.body),
              ),
              IconButton(
                onPressed: () => _removeQuestion(q),
                icon: const Icon(Icons.close, size: 18, color: AppColors.textSecondary),
                tooltip: '删除问题',
                visualDensity: VisualDensity.compact,
              ),
            ],
          ),
          const SizedBox(height: AppSpacing.sm),
          TextField(
            controller: controller,
            maxLines: null,
            minLines: 3,
            style: AppTextStyle.body,
            onChanged: (v) => _scheduleAnswerSave(q.id!, v),
            decoration: InputDecoration(
              hintText: '写下你的回答…',
              hintStyle: AppTextStyle.caption,
              filled: true,
              fillColor: AppColors.background,
              border: OutlineInputBorder(
                borderRadius: AppRadius.circular(AppRadius.md),
                borderSide: BorderSide.none,
              ),
              contentPadding: const EdgeInsets.all(AppSpacing.md),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildAddQuestionButton() {
    return Material(
      color: AppColors.primaryLight,
      borderRadius: AppRadius.circular(AppRadius.md),
      child: InkWell(
        onTap: _addQuestion,
        borderRadius: AppRadius.circular(AppRadius.md),
        child: const Padding(
          padding: EdgeInsets.symmetric(vertical: AppSpacing.md),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(Icons.add, size: 18, color: AppColors.primary),
              SizedBox(width: AppSpacing.xs),
              Text(
                '添加复盘问题',
                style: TextStyle(
                  fontSize: AppTextStyle.sizeMd,
                  fontWeight: FontWeight.w600,
                  color: AppColors.primary,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildFreeTextCard() {
    return Container(
      decoration: BoxDecoration(
        color: AppColors.card,
        borderRadius: AppRadius.card,
        boxShadow: AppTextStyle.cardShadow,
      ),
      padding: const EdgeInsets.all(AppSpacing.lg),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text('想说的话', style: TextStyle(
            fontSize: AppTextStyle.sizeLg,
            fontWeight: FontWeight.w600,
            color: AppColors.textMain,
          )),
          const SizedBox(height: AppSpacing.sm),
          Text(
            '在这里写任何你想说的话（自动保存）',
            style: AppTextStyle.caption,
          ),
          const SizedBox(height: AppSpacing.md),
          TextField(
            controller: _freeTextController,
            maxLines: null,
            minLines: 6,
            style: AppTextStyle.body,
            onChanged: _scheduleFreeTextSave,
            decoration: InputDecoration(
              hintText: '写点什么吧…',
              hintStyle: AppTextStyle.caption,
              filled: true,
              fillColor: AppColors.background,
              border: OutlineInputBorder(
                borderRadius: AppRadius.circular(AppRadius.md),
                borderSide: BorderSide.none,
              ),
              contentPadding: const EdgeInsets.all(AppSpacing.md),
            ),
          ),
        ],
      ),
    );
  }
}
