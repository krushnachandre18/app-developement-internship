import 'package:flutter_test/flutter_test.dart';
import 'package:contacts_manager/domain/contact.dart';

void main() {
  test('fullName joins first and last name', () {
    const contact = Contact(id: '1', firstName: 'Ada', lastName: 'Lovelace', email: 'ada@example.com', phone: '123456789');
    expect(contact.fullName, 'Ada Lovelace');
  });
}
