import 'case_data.dart';
import 'case_progress.dart';

/// What must be true before something in the phone appears: these evidence
/// or puzzle ids done, at least this chapter reached, every story flag in
/// [flags] set, at least one of [anyFlags] (when it isn't empty), and none
/// of [notFlags].
class Need {
  const Need({this.done = const {}, this.chapter = 0, this.flags = const {}, this.anyFlags = const {}, this.notFlags = const {}});
  final Set<String> done;
  final int chapter;
  final Set<String> flags;
  final Set<String> anyFlags;
  final Set<String> notFlags;

  bool met(CaseProgress p) =>
      p.chapter >= chapter &&
      done.every((id) => p.evidence.contains(id) || p.solved.contains(id)) &&
      flags.every(p.flags.contains) &&
      (anyFlags.isEmpty || anyFlags.any(p.flags.contains)) &&
      !notFlags.any(p.flags.contains);
}

/// Friendly contacts help; suspects lose patience; threats only send.
enum ContactKind { friendly, suspect, threat }

class Contact {
  const Contact({required this.id, required this.name, required this.kind, this.appears = const Need(), this.closedBy});
  final String id;
  final String name;
  final ContactKind kind;

  /// When the contact shows up in Chats (a question can also unlock them).
  final Need appears;

  /// Once this is met the chat ends for good (a witness dies).
  final Need? closedBy;
}

/// Something you can ask a contact. Bad questions cost a suspect patience.
class ChatQuestion {
  const ChatQuestion({
    required this.id,
    required this.contactId,
    required this.text,
    required this.reply,
    this.need = const Need(),
    this.bad = false,
    this.gives = const [],
    this.unlocksContact,
    this.unlocksPhone,
  });
  final String id;
  final String contactId;
  final String text;
  final Need need;
  final bool bad;
  final List<Line> reply;

  /// Evidence ids the answer gives.
  final List<String> gives;
  final String? unlocksContact;
  final String? unlocksPhone;
}

/// A message that arrives by itself once its need is met.
class IncomingMessage {
  const IncomingMessage({required this.id, required this.contactId, required this.text, this.need = const Need(), this.attach});
  final String id;
  final String contactId;
  final String text;
  final Need need;

  /// Evidence sent along with it (a photo, a result).
  final String? attach;
}

enum PhoneApp { messages, calls, gallery, deleted, location, smartHome }

/// One thing inside a seized phone. Opening it may give evidence.
class PhoneItem {
  const PhoneItem({required this.id, required this.app, required this.title, required this.body, required this.time, this.evidenceId});
  final String id;
  final PhoneApp app;
  final String title;
  final String body;
  final String time;
  final String? evidenceId;
}

/// Someone's phone, taken as evidence. It's available once its unlock
/// puzzle is solved or a question hands it over; a PIN may still guard it.
class SeizedPhone {
  const SeizedPhone({required this.id, required this.owner, required this.title, required this.items, this.unlockPuzzleId, this.pin});
  final String id;
  final String owner;
  final String title;
  final String? unlockPuzzleId;
  final String? pin;
  final List<PhoneItem> items;
}

/// Everything the detective's phone holds for one case.
class PhoneSetup {
  const PhoneSetup({this.contacts = const [], this.questions = const [], this.messages = const [], this.phones = const []});
  final List<Contact> contacts;
  final List<ChatQuestion> questions;
  final List<IncomingMessage> messages;
  final List<SeizedPhone> phones;
}
