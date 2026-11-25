import 'package:flutter/material.dart';

import '../../engine/case_data.dart';
import '../../engine/story_runner.dart';
import 'chat_screen.dart';
import 'phone_frame.dart';
import 'seized_phone_screen.dart';

/// Opens the detective's phone over the story.
Future<void> openPhone(BuildContext context, StoryRunner runner) =>
    Navigator.of(context).push(MaterialPageRoute<void>(builder: (_) => PhoneScreen(runner: runner)));

enum _App { home, chats, photos, notes, seized }

/// The detective's phone: Chats, Photos, Notes and Seized phones.
class PhoneScreen extends StatefulWidget {
  const PhoneScreen({super.key, required this.runner});

  final StoryRunner runner;

  @override
  State<PhoneScreen> createState() => _PhoneScreenState();
}

class _PhoneScreenState extends State<PhoneScreen> {
  StoryRunner get r => widget.runner;
  _App _app = _App.home;

  @override
  void initState() {
    super.initState();
    r.addListener(_changed);
  }

  @override
  void dispose() {
    r.removeListener(_changed);
    super.dispose();
  }

  void _changed() {
    if (mounted) setState(() {});
  }

  @override
  Widget build(BuildContext context) {
    final (title, body) = switch (_app) {
      _App.home => (null, _home()),
      _App.chats => ('Chats', _chats()),
      _App.photos => ('Photos', _photos()),
      _App.notes => ('Notes', _notes()),
      _App.seized => ('Seized phones', _seized()),
    };
    return PhoneFrame(
      time: phoneTime(r),
      title: title ?? 'Phone',
      onBack: _app == _App.home ? null : () => setState(() => _app = _App.home),
      child: body,
    );
  }

  Widget _home() {
    final apps = [
      (_App.chats, 'app_chats', 'Chats', Icons.chat, r.unreadTotal),
      (_App.photos, 'app_photos', 'Photos', Icons.photo, 0),
      (_App.notes, 'app_notes', 'Notes', Icons.sticky_note_2_outlined, 0),
      (_App.seized, 'app_seized', 'Seized phones', Icons.phonelink_lock, 0),
    ];
    return GridView.count(
      crossAxisCount: 3,
      padding: const EdgeInsets.all(22),
      mainAxisSpacing: 18,
      crossAxisSpacing: 14,
      // Taller than wide: an icon plus a label that may wrap to two lines.
      childAspectRatio: 0.72,
      children: [
        for (final (app, key, label, icon, badge) in apps)
          InkWell(
            key: Key(key),
            borderRadius: BorderRadius.circular(16),
            onTap: () => setState(() => _app = app),
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Badge(
                  isLabelVisible: badge > 0,
                  label: Text('$badge'),
                  child: Container(
                    width: 58,
                    height: 58,
                    decoration: BoxDecoration(color: const Color(0xFF2A2C36), borderRadius: BorderRadius.circular(15)),
                    child: Icon(icon, color: PhoneColors.text),
                  ),
                ),
                const SizedBox(height: 6),
                Text(label, textAlign: TextAlign.center, style: const TextStyle(color: PhoneColors.text, fontSize: 12)),
              ],
            ),
          ),
      ],
    );
  }

  Widget _chats() {
    final contacts = r.contacts;
    if (contacts.isEmpty) return const _Empty('No chats yet.');
    return ListView(
      children: [
        for (final c in contacts)
          ListTile(
            key: Key('contact_${c.id}'),
            leading: CircleAvatar(backgroundColor: const Color(0xFF2A2C36), child: Text(c.name.characters.first, style: const TextStyle(color: PhoneColors.text))),
            title: Text(c.name, style: const TextStyle(color: PhoneColors.text, fontWeight: FontWeight.w700)),
            subtitle: Text(_lastLine(c.id), maxLines: 1, overflow: TextOverflow.ellipsis, style: const TextStyle(color: PhoneColors.dim)),
            trailing: r.isSilenced(c.id) && !r.isClosed(c.id)
                ? const Icon(Icons.block, color: PhoneColors.alert, size: 18)
                : (r.unread(c.id) > 0 ? Badge(label: Text('${r.unread(c.id)}')) : null),
            onTap: () => Navigator.of(context).push(MaterialPageRoute<void>(builder: (_) => ChatScreen(runner: r, contactId: c.id))),
          ),
      ],
    );
  }

  String _lastLine(String contactId) {
    final entries = r.chatEntries(contactId);
    if (entries.isEmpty) return 'Say hello.';
    final e = entries.last;
    if (e.startsWith('m:')) return r.message(e.substring(2))?.text ?? '';
    final q = r.question(e.substring(2));
    return q == null || q.reply.isEmpty ? '' : q.reply.last.text;
  }

  Widget _photos() {
    final found = [for (final e in r.story.evidence.reversed) if (r.progress.evidence.contains(e.id)) e];
    if (found.isEmpty) return const _Empty('No photos yet.');
    return GridView.count(
      crossAxisCount: 2,
      padding: const EdgeInsets.all(10),
      mainAxisSpacing: 10,
      crossAxisSpacing: 10,
      childAspectRatio: 0.9,
      children: [
        for (final e in found)
          Container(
            padding: const EdgeInsets.all(10),
            decoration: BoxDecoration(color: const Color(0xFF22242E), borderRadius: BorderRadius.circular(12)),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Icon(e.kind == EvidenceKind.lie ? Icons.gpp_bad_outlined : Icons.photo_camera_back_outlined, color: PhoneColors.dim),
                const SizedBox(height: 6),
                Text(e.name, style: const TextStyle(color: PhoneColors.text, fontWeight: FontWeight.w800)),
                const SizedBox(height: 4),
                Expanded(child: Text(e.description, overflow: TextOverflow.fade, style: const TextStyle(color: PhoneColors.dim, fontSize: 12))),
              ],
            ),
          ),
      ],
    );
  }

  Widget _notes() {
    final p = r.progress;
    final past = r.story.chapters.take(p.finished ? r.story.chapters.length : p.chapter).toList();
    if (past.isEmpty) return const _Empty('Notes fill in as the case goes on.');
    return ListView(
      padding: const EdgeInsets.all(14),
      children: [
        for (final ch in past)
          Padding(
            padding: const EdgeInsets.only(bottom: 14),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(ch.title, style: const TextStyle(color: PhoneColors.text, fontWeight: FontWeight.w800)),
                const SizedBox(height: 4),
                Text(ch.recap, style: const TextStyle(color: PhoneColors.dim, height: 1.35)),
              ],
            ),
          ),
      ],
    );
  }

  Widget _seized() {
    final phones = r.seizedPhones;
    if (phones.isEmpty) return const _Empty('No phones seized yet.');
    return ListView(
      children: [
        for (final p in phones)
          ListTile(
            key: Key('seized_${p.id}'),
            leading: Icon(r.phoneOpen(p.id) ? Icons.phone_iphone : Icons.lock_outline, color: PhoneColors.text),
            title: Text(p.title, style: const TextStyle(color: PhoneColors.text, fontWeight: FontWeight.w700)),
            onTap: () => Navigator.of(context).push(MaterialPageRoute<void>(builder: (_) => SeizedPhoneScreen(runner: r, phoneId: p.id))),
          ),
      ],
    );
  }
}

class _Empty extends StatelessWidget {
  const _Empty(this.text);
  final String text;

  @override
  Widget build(BuildContext context) => Center(
    child: Text(text, style: const TextStyle(color: PhoneColors.dim)),
  );
}
