import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../app/localization.dart';
import '../../app/theme/app_theme.dart';
import '../../core/widgets/common.dart';
import '../../core/widgets/wide.dart';
import 'search.dart';

class SearchScreen extends ConsumerStatefulWidget {
  const SearchScreen({super.key});
  @override
  ConsumerState<SearchScreen> createState() => _SearchScreenState();
}

class _SearchScreenState extends ConsumerState<SearchScreen> {
  final _c = TextEditingController();
  Timer? _wait;
  var _query = '';

  @override
  void dispose() {
    _wait?.cancel();
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final l = context.l;
    return Scaffold(
      appBar: AppBar(
        title: TextField(
          controller: _c,
          autofocus: true,
          textInputAction: TextInputAction.search,
          decoration: InputDecoration(
              hintText: l.searchHint, filled: false, border: InputBorder.none, enabledBorder: InputBorder.none),
          onChanged: (v) {
            _wait?.cancel();
            _wait = Timer(const Duration(milliseconds: 250), () => setState(() => _query = v.trim()));
          },
        ),
        actions: [
          if (_query.isNotEmpty)
            IconButton(
                tooltip: l.clear,
                onPressed: () => setState(() {
                      _c.clear();
                      _query = '';
                    }),
                icon: const Icon(Icons.close_rounded)),
        ],
      ),
      body: _query.isEmpty
          ? EmptyState(icon: Icons.manage_search_rounded, title: l.search, body: l.searchBody)
          : AsyncBody(
              value: ref.watch(searchProvider(_query)),
              builder: (hits) => hits.isEmpty
                  ? EmptyState(icon: Icons.search_off_rounded, title: l.noResults, body: l.noResultsBody)
                  : ListView.builder(
                      padding: context.page(0, 24, side: 0),
                      itemCount: hits.length,
                      itemBuilder: (context, i) {
                        final h = hits[i];
                        final (icon, kind, path) = switch (h.kind) {
                          HitKind.subject => (Icons.menu_book_rounded, l.subject, '/subject/${h.id}'),
                          HitKind.lesson => (Icons.bookmark_outline_rounded, l.lesson, '/subject/${h.id}'),
                          HitKind.document => (Icons.description_outlined, l.file, '/document/${h.id}'),
                          HitKind.page => (Icons.find_in_page_outlined, l.pageN(h.page!), '/document/${h.id}?page=${h.page}'),
                          HitKind.note => (Icons.sticky_note_2_outlined, l.note, '/note/${h.id}'),
                          HitKind.definition => (Icons.menu_book_outlined, l.definition, '/note/${h.id}'),
                          HitKind.formula => (Icons.functions_rounded, l.formula, '/note/${h.id}'),
                          HitKind.studio => (Icons.auto_awesome_outlined, l.studio, '/studio/${h.id}'),
                          HitKind.card => (Icons.style_outlined, l.flashcard, '/cards?card=${h.id}'),
                        };
                        return ListTile(
                            leading: Icon(icon, color: context.colors.primary),
                            title: Text(h.title, maxLines: 2, overflow: TextOverflow.ellipsis),
                            subtitle: Text(h.snippet.isEmpty ? kind : '$kind · ${h.snippet}'),
                            onTap: () => context.push(path));
                      }),
            ),
    );
  }
}
