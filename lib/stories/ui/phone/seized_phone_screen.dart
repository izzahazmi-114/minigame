import 'package:flutter/material.dart';

import '../../../services/sound.dart';
import '../../engine/case_data.dart';
import '../../engine/phone_data.dart';
import '../../engine/story_runner.dart';
import 'phone_frame.dart';

const Map<PhoneApp, (String, IconData)> phoneAppInfo = {
  PhoneApp.messages: ('Messages', Icons.chat_bubble_outline),
  PhoneApp.calls: ('Calls', Icons.call),
  PhoneApp.gallery: ('Gallery', Icons.photo_library_outlined),
  PhoneApp.deleted: ('Recently deleted', Icons.delete_outline),
  PhoneApp.location: ('Location', Icons.place_outlined),
  PhoneApp.smartHome: ('Smart-home', Icons.home_outlined),
};

/// A phone taken as evidence: enter its PIN if it has one, then search
/// its apps. Some items are clues.
class SeizedPhoneScreen extends StatefulWidget {
  const SeizedPhoneScreen({super.key, required this.runner, required this.phoneId});

  final StoryRunner runner;
  final String phoneId;

  @override
  State<SeizedPhoneScreen> createState() => _SeizedPhoneScreenState();
}

class _SeizedPhoneScreenState extends State<SeizedPhoneScreen> {
  StoryRunner get r => widget.runner;
  String _pin = '';
  bool _wrong = false;
  PhoneApp? _app;
  PhoneItem? _open;
  Evidence? _found;

  SeizedPhone get phone => r.seizedPhone(widget.phoneId)!;

  void _digit(String d) {
    if (_pin.length >= (phone.pin?.length ?? 4)) return;
    Sound.play(Sfx.tap, volume: 0.4);
    setState(() {
      _wrong = false;
      _pin += d;
    });
    if (_pin.length == phone.pin!.length) {
      if (r.unlockPin(widget.phoneId, _pin)) {
        Sound.play(Sfx.lock);
        setState(() => _pin = '');
      } else {
        Sound.play(Sfx.error, volume: 0.5);
        setState(() {
          _pin = '';
          _wrong = true;
        });
      }
    }
  }

  void _openItem(PhoneItem item) {
    final e = r.openItem(widget.phoneId, item.id);
    if (e != null) Sound.play(Sfx.star, volume: 0.6);
    setState(() {
      _open = item;
      _found = e;
    });
  }

  @override
  Widget build(BuildContext context) {
    final open = r.phoneOpen(widget.phoneId);
    final item = _open;
    final app = _app;
    final String title;
    final VoidCallback? back;
    if (item != null) {
      title = item.title;
      back = () => setState(() => _open = null);
    } else if (app != null) {
      title = phoneAppInfo[app]!.$1;
      back = () => setState(() => _app = null);
    } else {
      title = phone.title;
      back = null;
    }
    return PhoneFrame(
      time: phoneTime(r),
      title: title,
      onBack: back,
      child: !open
          ? _pinPad()
          : item != null
          ? _itemView(item)
          : app != null
          ? _itemList(app)
          : _appGrid(),
    );
  }

  Widget _pinPad() {
    final n = phone.pin?.length ?? 4;
    return Column(
      children: [
        const SizedBox(height: 28),
        const Icon(Icons.lock_outline, color: PhoneColors.text, size: 34),
        const SizedBox(height: 10),
        Text(_wrong ? 'Wrong PIN' : 'Enter PIN', style: TextStyle(color: _wrong ? PhoneColors.alert : PhoneColors.text, fontSize: 18)),
        const SizedBox(height: 14),
        Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            for (var i = 0; i < n; i++)
              Container(
                width: 14,
                height: 14,
                margin: const EdgeInsets.all(6),
                decoration: BoxDecoration(shape: BoxShape.circle, color: i < _pin.length ? PhoneColors.text : Colors.transparent, border: Border.all(color: PhoneColors.text)),
              ),
          ],
        ),
        const SizedBox(height: 18),
        Expanded(
          child: GridView.count(
            crossAxisCount: 3,
            padding: const EdgeInsets.symmetric(horizontal: 36),
            mainAxisSpacing: 12,
            crossAxisSpacing: 18,
            children: [
              for (final d in ['1', '2', '3', '4', '5', '6', '7', '8', '9', '', '0', ''])
                d.isEmpty
                    ? const SizedBox()
                    : Material(
                        color: const Color(0xFF2A2C36),
                        shape: const CircleBorder(),
                        child: InkWell(
                          key: Key('pin_$d'),
                          customBorder: const CircleBorder(),
                          onTap: () => _digit(d),
                          child: Center(child: Text(d, style: const TextStyle(color: PhoneColors.text, fontSize: 26))),
                        ),
                      ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _appGrid() {
    final apps = PhoneApp.values.where((a) => phone.items.any((i) => i.app == a)).toList();
    return GridView.count(
      crossAxisCount: 3,
      padding: const EdgeInsets.all(20),
      mainAxisSpacing: 18,
      crossAxisSpacing: 14,
      // Taller than wide: an icon plus a label that may wrap to two lines.
      childAspectRatio: 0.72,
      children: [
        for (final a in apps)
          InkWell(
            key: Key('app_${a.name}'),
            onTap: () => setState(() => _app = a),
            borderRadius: BorderRadius.circular(16),
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Container(
                  width: 56,
                  height: 56,
                  decoration: BoxDecoration(color: const Color(0xFF2A2C36), borderRadius: BorderRadius.circular(14)),
                  child: Icon(phoneAppInfo[a]!.$2, color: PhoneColors.text),
                ),
                const SizedBox(height: 6),
                Text(phoneAppInfo[a]!.$1, textAlign: TextAlign.center, style: const TextStyle(color: PhoneColors.text, fontSize: 12)),
              ],
            ),
          ),
      ],
    );
  }

  Widget _itemList(PhoneApp app) {
    final items = phone.items.where((i) => i.app == app).toList();
    return ListView.separated(
      itemCount: items.length,
      separatorBuilder: (_, _) => const Divider(height: 1, color: Color(0x22FFFFFF)),
      itemBuilder: (_, k) {
        final i = items[k];
        final seen = r.progress.openedItems.contains(i.id);
        return ListTile(
          key: Key('item_${i.id}'),
          onTap: () => _openItem(i),
          title: Text(i.title, style: TextStyle(color: PhoneColors.text, fontWeight: seen ? FontWeight.w400 : FontWeight.w800)),
          subtitle: Text(i.body, maxLines: 1, overflow: TextOverflow.ellipsis, style: const TextStyle(color: PhoneColors.dim)),
          trailing: Text(i.time, style: const TextStyle(color: PhoneColors.dim, fontSize: 12)),
        );
      },
    );
  }

  Widget _itemView(PhoneItem item) {
    final found = _found;
    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        Text(item.time, style: const TextStyle(color: PhoneColors.dim)),
        const SizedBox(height: 8),
        Text(item.body, style: const TextStyle(color: PhoneColors.text, fontSize: 17, height: 1.4)),
        if (found != null) ...[
          const SizedBox(height: 16),
          Text('📓 Added to notebook: ${found.name}', style: const TextStyle(color: Color(0xFFE05A47), fontWeight: FontWeight.w800)),
        ],
      ],
    );
  }
}
