import 'package:flutter/material.dart';
import 'db.dart';
import 'note.dart';

void main() => runApp(const SecureNotesApp());

class SecureNotesApp extends StatelessWidget {
  const SecureNotesApp({super.key});
  @override
  Widget build(BuildContext context) => MaterialApp(
        title: 'Secure Notes',
        theme: ThemeData(colorSchemeSeed: Colors.teal, useMaterial3: true),
        darkTheme: ThemeData(
            colorSchemeSeed: Colors.teal,
            brightness: Brightness.dark,
            useMaterial3: true),
        home: const NotesPage(),
      );
}

class NotesPage extends StatefulWidget {
  const NotesPage({super.key});
  @override
  State<NotesPage> createState() => _NotesPageState();
}

class _NotesPageState extends State<NotesPage> {
  final _db = NoteDb.instance;
  List<Note> _notes = [];
  String _query = '';
  bool _loading = true;

  @override
  void initState() {
    super.initState();
    _refresh();
  }

  Future<void> _refresh() async {
    final data = await _db.all(query: _query);
    if (!mounted) return;
    setState(() {
      _notes = data;
      _loading = false;
    });
  }

  Future<void> _openEditor([Note? existing]) async {
    final saved = await showModalBottomSheet<bool>(
      context: context,
      isScrollControlled: true,
      builder: (_) => _NoteForm(existing: existing),
    );
    if (saved == true) _refresh();
  }

  Future<void> _delete(Note n) async {
    await _db.delete(n.id!);
    _refresh();
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(
      content: const Text('Note deleted'),
      action: SnackBarAction(
        label: 'UNDO',
        onPressed: () async {
          await _db.insert(n);
          _refresh();
        },
      ),
    ));
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Secure Notes'),
        bottom: PreferredSize(
          preferredSize: const Size.fromHeight(60),
          child: Padding(
            padding: const EdgeInsets.fromLTRB(16, 0, 16, 8),
            child: SearchBar(
              hintText: 'Search notes',
              leading: const Icon(Icons.search),
              onChanged: (v) {
                _query = v;
                _refresh();
              },
            ),
          ),
        ),
      ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () => _openEditor(),
        icon: const Icon(Icons.add),
        label: const Text('New note'),
      ),
      body: _loading
          ? const Center(child: CircularProgressIndicator())
          : _notes.isEmpty
              ? const Center(child: Text('No notes yet. Tap “New note”.'))
              : LayoutBuilder(builder: (context, c) {
                  // Responsive: list on phones, grid on tablets/landscape.
                  final cols = c.maxWidth >= 900 ? 3 : c.maxWidth >= 600 ? 2 : 1;
                  return GridView.builder(
                    padding: const EdgeInsets.all(12),
                    gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
                      crossAxisCount: cols,
                      mainAxisExtent: 120,
                      crossAxisSpacing: 8,
                      mainAxisSpacing: 8,
                    ),
                    itemCount: _notes.length,
                    itemBuilder: (_, i) {
                      final n = _notes[i];
                      return Dismissible(
                        key: ValueKey(n.id),
                        background: Container(
                          color: Colors.red,
                          alignment: Alignment.centerRight,
                          padding: const EdgeInsets.only(right: 20),
                          child: const Icon(Icons.delete, color: Colors.white),
                        ),
                        direction: DismissDirection.endToStart,
                        onDismissed: (_) => _delete(n),
                        child: Card(
                          margin: EdgeInsets.zero,
                          child: ListTile(
                            title: Text(n.title,
                                maxLines: 1, overflow: TextOverflow.ellipsis),
                            subtitle: Text(n.body,
                                maxLines: 3, overflow: TextOverflow.ellipsis),
                            onTap: () => _openEditor(n),
                          ),
                        ),
                      );
                    },
                  );
                }),
    );
  }
}

class _NoteForm extends StatefulWidget {
  final Note? existing;
  const _NoteForm({this.existing});
  @override
  State<_NoteForm> createState() => _NoteFormState();
}

class _NoteFormState extends State<_NoteForm> {
  final _formKey = GlobalKey<FormState>();
  late final _title = TextEditingController(text: widget.existing?.title);
  late final _body = TextEditingController(text: widget.existing?.body);

  Future<void> _save() async {
    if (!_formKey.currentState!.validate()) return;
    final note = Note(
      id: widget.existing?.id,
      title: _title.text.trim(),
      body: _body.text.trim(),
    );
    final db = NoteDb.instance;
    widget.existing == null ? await db.insert(note) : await db.update(note);
    if (mounted) Navigator.pop(context, true);
  }

  @override
  void dispose() {
    _title.dispose();
    _body.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: EdgeInsets.fromLTRB(
          16, 16, 16, MediaQuery.of(context).viewInsets.bottom + 16),
      child: Form(
        key: _formKey,
        child: Column(mainAxisSize: MainAxisSize.min, children: [
          TextFormField(
            controller: _title,
            decoration: const InputDecoration(labelText: 'Title'),
            validator: (v) =>
                (v == null || v.trim().isEmpty) ? 'Title is required' : null,
          ),
          const SizedBox(height: 12),
          TextFormField(
            controller: _body,
            decoration: const InputDecoration(labelText: 'Note'),
            maxLines: 5,
            validator: (v) =>
                (v == null || v.trim().isEmpty) ? 'Write something' : null,
          ),
          const SizedBox(height: 16),
          SizedBox(
            width: double.infinity,
            child: FilledButton(
                onPressed: _save,
                child: Text(widget.existing == null ? 'Save' : 'Update')),
          ),
        ]),
      ),
    );
  }
}
