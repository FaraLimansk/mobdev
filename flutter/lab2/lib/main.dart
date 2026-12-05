import 'package:flutter/material.dart';
import 'package:flutter_contacts/flutter_contacts.dart';
import 'package:flutter/services.dart';

void main() => runApp(const ContactsApp());

class ContactsApp extends StatelessWidget {
  const ContactsApp({super.key});
  @override
  Widget build(BuildContext context) => MaterialApp(
    debugShowCheckedModeBanner: false,
    title: 'Контакты',
    theme: ThemeData(colorSchemeSeed: Colors.teal, useMaterial3: true),
    home: const ContactsPage(),
  );
}

class ContactsPage extends StatefulWidget {
  const ContactsPage({super.key});
  @override
  State<ContactsPage> createState() => _ContactsPageState();
}

class _ContactsPageState extends State<ContactsPage>
    with WidgetsBindingObserver {
  static const _settingsChannel = MethodChannel('lab2/settings');
  final _searchController = TextEditingController();
  List<Contact> _contacts = [];
  String _query = '';
  bool _ascending = true, _loading = true, _denied = false, _loadedOnce = false;
  String? _error;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _loadContacts();
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _searchController.dispose();
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed && _denied) {
      Future<void>.delayed(const Duration(milliseconds: 400), () {
        if (mounted && _denied) _loadContacts(force: true);
      });
    }
  }

  Future<void> _loadContacts({bool force = false}) async {
    if (_loadedOnce && !force) return;
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      // Reading and writing are separate Android permissions. Reading is enough
      // for the list; write access is requested only when a new contact is saved.
      final allowed = await FlutterContacts.requestPermission(readonly: true);
      if (!allowed) {
        setState(() {
          _denied = true;
          _loading = false;
        });
        return;
      }
      final contacts = await FlutterContacts.getContacts(withProperties: true);
      contacts.sort(
        (a, b) => _name(a).toLowerCase().compareTo(_name(b).toLowerCase()),
      );
      if (!mounted) return;
      setState(() {
        _contacts = contacts;
        _denied = false;
        _loading = false;
        _loadedOnce = true;
      });
    } catch (_) {
      if (mounted)
        setState(() {
          _error = 'Ошибка чтения контактов';
          _loading = false;
        });
    }
  }

  String _name(Contact c) {
    final display = c.displayName.trim();
    if (display.isNotEmpty) return display;
    final structured = [
      c.name.first,
      c.name.middle,
      c.name.last,
    ].where((part) => part.trim().isNotEmpty).join(' ').trim();
    return structured.isEmpty ? '??? ?????' : structured;
  }

  List<Contact> get _filtered {
    final result = _contacts
        .where(
          (c) => _name(c).toLowerCase().contains(_query.trim().toLowerCase()),
        )
        .toList();
    result.sort((a, b) {
      final order = _name(a).toLowerCase().compareTo(_name(b).toLowerCase());
      return _ascending ? order : -order;
    });
    return result;
  }

  @override
  Widget build(BuildContext context) {
    final contacts = _filtered;
    return Scaffold(
      appBar: AppBar(
        title: const Text('Контакты'),
        actions: [
          IconButton(
            onPressed: () => setState(() => _ascending = !_ascending),
            tooltip: 'Сортировка',
            icon: Icon(_ascending ? Icons.sort_by_alpha : Icons.swap_vert),
          ),
        ],
      ),
      floatingActionButton: FloatingActionButton(
        onPressed: _addContact,
        tooltip: 'Добавить контакт',
        child: const Icon(Icons.person_add),
      ),
      body: SafeArea(
        child: Column(
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(12, 8, 12, 4),
              child: SearchBar(
                controller: _searchController,
                hintText: 'Поиск по имени',
                leading: const Icon(Icons.search),
                trailing: [
                  _query.isEmpty
                      ? const SizedBox.shrink()
                      : IconButton(
                          onPressed: () {
                            _searchController.clear();
                            setState(() => _query = '');
                          },
                          icon: const Icon(Icons.clear),
                        ),
                ],
                onChanged: (v) => setState(() => _query = v),
              ),
            ),
            if (!_loading && !_denied && _error == null)
              Padding(
                padding: const EdgeInsets.all(8),
                child: Align(
                  alignment: Alignment.centerLeft,
                  child: Text('Найдено: ${contacts.length}'),
                ),
              ),
            Expanded(child: _body(contacts)),
          ],
        ),
      ),
    );
  }

  Widget _body(List<Contact> contacts) {
    if (_loading) return const Center(child: CircularProgressIndicator());
    if (_denied)
      return _state(
        Icons.lock_outline,
        'Нет доступа к контактам',
        'Запросить доступ',
        () => _loadContacts(force: true),
        settings: true,
      );
    if (_error != null)
      return _state(
        Icons.error_outline,
        _error!,
        'Повторить',
        () => _loadContacts(force: true),
      );
    if (_contacts.isEmpty)
      return _state(
        Icons.contacts_outlined,
        'Адресная книга пуста',
        'Обновить',
        () => _loadContacts(force: true),
      );
    if (contacts.isEmpty) return const Center(child: Text('Ничего не найдено'));
    return ListView.builder(
      itemCount: contacts.length,
      itemBuilder: (_, i) => _tile(contacts[i]),
    );
  }

  Widget _state(
    IconData icon,
    String text,
    String action,
    VoidCallback callback, {
    bool settings = false,
  }) => Center(
    child: Padding(
      padding: const EdgeInsets.all(24),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 56),
          const SizedBox(height: 12),
          Text(text, textAlign: TextAlign.center),
          const SizedBox(height: 16),
          FilledButton(onPressed: callback, child: Text(action)),
          if (settings)
            TextButton(
              onPressed: () => _settingsChannel.invokeMethod('openAppSettings'),
              child: const Text('Открыть настройки'),
            ),
        ],
      ),
    ),
  );
  Widget _tile(Contact c) => ListTile(
    leading: CircleAvatar(child: Text(_name(c).substring(0, 1).toUpperCase())),
    title: Text(_name(c)),
    subtitle: Text(c.phones.isEmpty ? 'Нет телефона' : c.phones.first.number),
    trailing: c.emails.isEmpty ? null : const Icon(Icons.email_outlined),
    onTap: () async {
      final deleted = await Navigator.push<bool>(
        context,
        MaterialPageRoute(builder: (_) => ContactDetails(contact: c)),
      );
      if (deleted == true) await _loadContacts(force: true);
    },
  );

  Future<void> _addContact() async {
    final created = await Navigator.push<bool>(
      context,
      MaterialPageRoute(builder: (_) => const AddContactPage()),
    );
    if (created == true) await _loadContacts(force: true);
  }
}

class AddContactPage extends StatefulWidget {
  const AddContactPage({super.key});
  @override
  State<AddContactPage> createState() => _AddContactPageState();
}

class _AddContactPageState extends State<AddContactPage> {
  final _name = TextEditingController(),
      _phone = TextEditingController(),
      _email = TextEditingController();
  bool _saving = false;
  @override
  void dispose() {
    _name.dispose();
    _phone.dispose();
    _email.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    if (_name.text.trim().isEmpty) {
      ScaffoldMessenger.of(context)
          .showSnackBar(const SnackBar(content: Text('Введите имя')));
      return;
    }
    setState(() => _saving = true);
    try {
      if (!await FlutterContacts.requestPermission()) {
        if (mounted) {
          setState(() => _saving = false);
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(
              content: Text('Разрешите запись контактов в настройках'),
            ),
          );
        }
        return;
      }
      final name = _name.text.trim();
      final contact = Contact(
        displayName: name,
        name: Name(first: name),
      );
      if (_phone.text.trim().isNotEmpty)
        contact.phones = [Phone(_phone.text.trim())];
      if (_email.text.trim().isNotEmpty)
        contact.emails = [Email(_email.text.trim())];
      await contact.insert();
      if (mounted) Navigator.pop(context, true);
    } catch (_) {
      if (mounted) {
        setState(() => _saving = false);
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Не удалось сохранить контакт')),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(title: const Text('Новый контакт')),
    body: ListView(
      padding: const EdgeInsets.all(16),
      children: [
        TextField(
          controller: _name,
          textInputAction: TextInputAction.next,
          decoration: const InputDecoration(
            labelText: 'Имя',
            prefixIcon: Icon(Icons.person),
          ),
        ),
        const SizedBox(height: 12),
        TextField(
          controller: _phone,
          keyboardType: TextInputType.phone,
          textInputAction: TextInputAction.next,
          decoration: const InputDecoration(
            labelText: 'Телефон',
            prefixIcon: Icon(Icons.phone),
          ),
        ),
        const SizedBox(height: 12),
        TextField(
          controller: _email,
          keyboardType: TextInputType.emailAddress,
          decoration: const InputDecoration(
            labelText: 'Email',
            prefixIcon: Icon(Icons.email),
          ),
        ),
        const SizedBox(height: 24),
        FilledButton.icon(
          onPressed: _saving ? null : _save,
          icon: const Icon(Icons.save),
          label: Text(_saving ? 'Сохранение…' : 'Сохранить'),
        ),
      ],
    ),
  );
}

class ContactDetails extends StatelessWidget {
  final Contact contact;
  const ContactDetails({required this.contact, super.key});

  Future<void> _delete(BuildContext context) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Удалить контакт?'),
        content: Text('Контакт «$_contactName» будет удалён.'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Отмена'),
          ),
          FilledButton.tonal(
            onPressed: () => Navigator.pop(context, true),
            child: const Text('Удалить'),
          ),
        ],
      ),
    );
    if (confirmed != true) return;
    try {
      await contact.delete();
      if (context.mounted) Navigator.pop(context, true);
    } catch (_) {
      if (context.mounted)
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Не удалось удалить контакт')),
        );
    }
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(
      title: Text(_contactName),
      actions: [
        IconButton(
          tooltip: 'Удалить контакт',
          onPressed: () => _delete(context),
          icon: const Icon(Icons.delete_outline),
        ),
      ],
    ),
    body: ListView(
      padding: const EdgeInsets.all(16),
      children: [
        Text(_contactName, style: Theme.of(context).textTheme.headlineSmall),
        const SizedBox(height: 20),
        _section(
          'Телефоны',
          contact.phones.map((p) => '${p.label}: ${p.number}').toList(),
        ),
        _section(
          'Email',
          contact.emails.map((e) => '${e.label}: ${e.address}').toList(),
        ),
        _section('Дополнительно', [
          if (contact.organizations.isNotEmpty)
            ...contact.organizations.map(
              (o) => '${o.company} ${o.title}'.trim(),
            ),
          if (contact.addresses.isNotEmpty)
            ...contact.addresses.map((a) => a.address),
          if (contact.websites.isNotEmpty)
            ...contact.websites.map((w) => w.url),
        ]),
      ],
    ),
  );
  String get _contactName {
    final display = contact.displayName.trim();
    if (display.isNotEmpty) return display;
    final structured = [
      contact.name.first,
      contact.name.middle,
      contact.name.last,
    ].where((part) => part.trim().isNotEmpty).join(' ').trim();
    return structured.isEmpty ? '??? ?????' : structured;
  }

  Widget _section(String title, List<String> values) => ExpansionTile(
    title: Text(title),
    initiallyExpanded: true,
    children: values.isEmpty
        ? [const ListTile(title: Text('Нет данных'))]
        : values.map((v) => ListTile(title: Text(v))).toList(),
  );
}
