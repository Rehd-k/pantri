import 'package:flutter_test/flutter_test.dart';
import 'package:pantri/core/network/api_exception.dart';
import 'package:pantri/core/router/deep_link.dart';
import 'package:pantri/features/auth/domain/auth_user.dart';
import 'package:pantri/features/auth/domain/user_role.dart';
import 'package:pantri/features/auth/domain/user_status.dart';
import 'package:pantri/features/notifications/domain/app_notification.dart';

AuthUser _user({UserRole role = UserRole.employee, String? employerId}) =>
    AuthUser(
      id: 'u1',
      email: 'a@b.com',
      firstName: 'Ada',
      lastName: 'Obi',
      role: role,
      status: UserStatus.active,
      employerId: employerId,
    );

void main() {
  group('push notification links', () {
    test('order status link opens the order', () {
      final link = parseDeepLink(
        Uri.parse('https://joinpantri.com/app/order/ord_123'),
      );
      expect(link, isA<OrderDeepLink>());
      expect((link! as OrderDeepLink).orderId, 'ord_123');
    });

    test('verification links open tabs', () {
      expect(
        parseDeepLink(Uri.parse('https://joinpantri.com/app/credit')),
        isA<TabDeepLink>(),
      );
      expect(
        parseDeepLink(Uri.parse('https://joinpantri.com/app/profile')),
        isA<TabDeepLink>(),
      );
    });
  });

  group('employer link gate', () {
    test('employee without employer must link before checkout', () {
      expect(_user().needsEmployerLink, isTrue);
      expect(_user(employerId: '').needsEmployerLink, isTrue);
      expect(_user(employerId: 'emp_1').needsEmployerLink, isFalse);
    });

    test('non-employees are never gated', () {
      expect(_user(role: UserRole.supplier).needsEmployerLink, isFalse);
    });

    test('server EMPLOYER_LINK_REQUIRED code is recognised', () {
      final e = ApiException(
        message: 'Link your employer',
        statusCode: 403,
        code: 'EMPLOYER_LINK_REQUIRED',
      );
      expect(e.isEmployerLinkRequired, isTrue);
    });
  });

  test('notification parses payload link and read state', () {
    final n = AppNotification.fromJson({
      'id': 'n1',
      'type': 'order.status',
      'title': 'Order on the way',
      'body': 'Your order is out for delivery',
      'payload': {'link': 'https://joinpantri.com/app/order/o1'},
      'readAt': null,
      'createdAt': '2026-12-21T10:00:00.000Z',
    });
    expect(n.link, 'https://joinpantri.com/app/order/o1');
    expect(n.isRead, isFalse);
    expect(n.markedRead().isRead, isTrue);
  });
}
