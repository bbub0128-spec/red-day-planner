import 'package:material_ui/material_ui.dart';

import '../app_state.dart';
import '../models/special_day.dart';
import '../theme.dart';
import '../widgets/common.dart';
import 'auth_screen.dart';

class MyPageScreen extends StatelessWidget {
  const MyPageScreen({super.key, required this.state});
  final AppState state;

  @override
  Widget build(BuildContext context) {
    final user = state.user;
    if (user == null) {
      return PageBody(
        children: [
          const PageTitle('내 기록', subtitle: '로그인하면 즐겨찾기와 메모, 연휴 계획을 모아 볼 수 있어요.'),
          Align(
            alignment: Alignment.centerLeft,
            child: FilledButton(
              onPressed: () => openAuth(context, state),
              child: const Text('로그인'),
            ),
          ),
        ],
      );
    }

    return PageBody(
      children: [
        PageTitle('${user.name}님의 기록', subtitle: user.email),
        if (state.savedError case final error?)
          Padding(
            padding: const EdgeInsets.only(bottom: 16),
            child: Text(error, style: const TextStyle(color: AppColors.red)),
          ),
        _heading('즐겨찾기', state.bookmarks.length),
        if (state.bookmarks.isEmpty)
          const Paper(child: Text('달력이나 찾아보기에서 별표를 누르면 여기에 모여요.'))
        else
          Paper(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
            child: Column(
              children: [
                for (final (i, bookmark) in state.bookmarks.indexed) ...[
                  if (i > 0) const Divider(),
                  _bookmarkRow(context, bookmark),
                ],
              ],
            ),
          ),
        const SizedBox(height: 32),
        _heading('저장한 연휴', state.plans.length),
        if (state.plans.isEmpty)
          const Paper(child: Text('연휴 설계에서 마음에 드는 계획을 저장해 보세요.')),
        for (final plan in state.plans)
          Padding(
            padding: const EdgeInsets.only(bottom: 12),
            child: PlanCard(
              plan: plan,
              action: IconButton(
                tooltip: '계획 삭제',
                icon: const Icon(Icons.delete_outline),
                onPressed: () => runSigned(
                  context,
                  state,
                  () => state.togglePlan(plan),
                  done: '연휴 계획을 삭제했어요',
                ),
              ),
            ),
          ),
      ],
    );
  }

  Widget _heading(String text, int count) => Padding(
    padding: const EdgeInsets.only(bottom: 10),
    child: Text(
      '$text $count',
      style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w700),
    ),
  );

  Widget _bookmarkRow(BuildContext context, Bookmark bookmark) {
    final hasMemo = bookmark.memo.isNotEmpty;
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 10),
      child: Row(
        children: [
          SizedBox(
            width: 76,
            child: Text(
              dDay(bookmark.date),
              style: TextStyle(
                fontWeight: FontWeight.w700,
                color: AppColors.ofKind(bookmark.kind),
              ),
            ),
          ),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  bookmark.name,
                  style: const TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                Text(
                  '${bookmark.date.year}년 ${shortDate(bookmark.date)}',
                  style: const TextStyle(fontSize: 13, color: AppColors.muted),
                ),
                if (hasMemo)
                  Padding(
                    padding: const EdgeInsets.only(top: 6),
                    child: Text(bookmark.memo),
                  ),
              ],
            ),
          ),
          IconButton(
            tooltip: hasMemo ? '메모 수정' : '메모 쓰기',
            icon: Icon(hasMemo ? Icons.edit_note : Icons.note_add_outlined),
            onPressed: () => _editMemo(context, bookmark),
          ),
          IconButton(
            tooltip: '즐겨찾기 삭제',
            icon: const Icon(Icons.delete_outline),
            onPressed: () => runSigned(
              context,
              state,
              () => state.removeBookmark(bookmark.id),
              done: '즐겨찾기에서 뺐어요',
            ),
          ),
        ],
      ),
    );
  }

  Future<void> _editMemo(BuildContext context, Bookmark bookmark) async {
    final memo = await showDialog<String>(
      context: context,
      builder: (_) => _MemoDialog(bookmark: bookmark),
    );
    if (memo == null || !context.mounted) return;
    await runSigned(
      context,
      state,
      () => state.saveMemo(bookmark, memo),
      done: '메모를 저장했어요',
    );
  }
}

class _MemoDialog extends StatefulWidget {
  const _MemoDialog({required this.bookmark});
  final Bookmark bookmark;

  @override
  State<_MemoDialog> createState() => _MemoDialogState();
}

class _MemoDialogState extends State<_MemoDialog> {
  late final _memo = TextEditingController(text: widget.bookmark.memo);

  @override
  void dispose() {
    _memo.dispose();
    super.dispose();
  }

  void _save() => Navigator.of(context).pop(_memo.text.trim());

  @override
  Widget build(BuildContext context) => AlertDialog(
    title: Text('${widget.bookmark.name} 메모'),
    content: SizedBox(
      width: 360,
      child: TextField(
        controller: _memo,
        autofocus: true,
        maxLength: 60,
        onSubmitted: (_) => _save(),
        decoration: const InputDecoration(hintText: '예: 할머니 댁 기차표 예매하기'),
      ),
    ),
    actions: [
      TextButton(
        onPressed: () => Navigator.of(context).pop(),
        child: const Text('취소'),
      ),
      FilledButton(onPressed: _save, child: const Text('저장')),
    ],
  );
}
