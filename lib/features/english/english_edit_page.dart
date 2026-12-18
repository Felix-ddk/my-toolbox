import 'dart:async';

import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

import '../../core/theme/app_theme.dart';
import '../../core/widgets/confirm_dialog.dart';
import 'english_db.dart';

/// 英语学习：当日笔记编辑页（标题固定为当日日期）
class EnglishEditPage extends StatefulWidget {
  final String date; // yyyy-MM-dd

  const EnglishEditPage({super.key, required this.date});

  @override
  State<EnglishEditPage> createState() => _EnglishEditPageState();
}

class _EnglishEditPageState extends State<EnglishEditPage> {
  final EnglishDb _db = EnglishDb.instance;

  final _wordController = TextEditingController();
  final _sentenceController = TextEditingController();
  final _paragraphController = TextEditingController();

  bool _loaded = false;
  Timer? _saveTimer;

  String get _title => DateFormat('yyyy年M月d日').format(DateTime.parse(widget.date));

  @override
  void initState() {
    super.initState();
    _load();
  }

  @override
  void dispose() {
    _saveTimer?.cancel();
    _wordController.dispose();
    _sentenceController.dispose();
    _paragraphController.dispose();
    super.dispose();
  }

  Future<void> _load() async {
    final note = await _db.getNote(widget.date);
    if (!mounted) return;
    setState(() {
      _wordController.text = note?.word ?? '';
      _sentenceController.text = note?.sentence ?? '';
      _paragraphController.text = note?.paragraph ?? '';
      _loaded = true;
    });
  }

  void _scheduleSave() {
    _saveTimer?.cancel();
    _saveTimer = Timer(const Duration(milliseconds: 400), () async {
      await _db.updateNote(
        widget.date,
        word: _wordController.text,
        sentence: _sentenceController.text,
        paragraph: _paragraphController.text,
      );
    });
  }

  Future<void> _showMoreMenu() async {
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
              title: const Text('删除这天笔记', style: TextStyle(color: AppColors.danger)),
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
        title: '删除 $_title 的笔记？',
        content: '今日单词、句子、段落将一并删除，无法恢复',
        confirmText: '删除',
        danger: true,
      );
      if (ok) {
        await _db.deleteNote(widget.date);
        if (mounted) Navigator.of(context).pop();
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        title: Text(_title),
        actions: [
          IconButton(
            icon: const Icon(Icons.more_horiz),
            tooltip: '菜单',
            onPressed: _showMoreMenu,
          ),
        ],
      ),
      body: !_loaded
          ? const Center(child: CircularProgressIndicator(color: AppColors.primary))
          : ListView(
              padding: const EdgeInsets.all(AppSpacing.lg),
              children: [
                _buildSectionCard(
                  icon: Icons.translate,
                  title: '今日单词',
                  hint: '今天学了哪些单词？随手记下来…',
                  controller: _wordController,
                  minLines: 4,
                ),
                const SizedBox(height: AppSpacing.md),
                _buildSectionCard(
                  icon: Icons.format_quote,
                  title: '今日句子',
                  hint: '记下今天打动你的英文句子…',
                  controller: _sentenceController,
                  minLines: 4,
                ),
                const SizedBox(height: AppSpacing.md),
                _buildSectionCard(
                  icon: Icons.subject,
                  title: '今日段落',
                  hint: '摘录或写下今日的英文段落…',
                  controller: _paragraphController,
                  minLines: 6,
                ),
                const SizedBox(height: AppSpacing.md),
                Text(
                  '内容输入后自动保存，无需手动保存',
                  style: AppTextStyle.caption,
                  textAlign: TextAlign.center,
                ),
                const SizedBox(height: AppSpacing.xl),
              ],
            ),
    );
  }

  Widget _buildSectionCard({
    required IconData icon,
    required String title,
    required String hint,
    required TextEditingController controller,
    required int minLines,
  }) {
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
            children: [
              Container(
                width: 28,
                height: 28,
                decoration: const BoxDecoration(
                  color: AppColors.primaryLight,
                  shape: BoxShape.circle,
                ),
                child: Icon(icon, size: 16, color: AppColors.primary),
              ),
              const SizedBox(width: AppSpacing.sm),
              Text(title, style: AppTextStyle.sectionTitle),
            ],
          ),
          const SizedBox(height: AppSpacing.sm),
          Text('自动保存', style: AppTextStyle.caption),
          const SizedBox(height: AppSpacing.md),
          TextField(
            controller: controller,
            maxLines: null,
            minLines: minLines,
            style: AppTextStyle.body,
            onChanged: (_) => _scheduleSave(),
            decoration: InputDecoration(
              hintText: hint,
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
