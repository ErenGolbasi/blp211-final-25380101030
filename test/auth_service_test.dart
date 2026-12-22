// AuthService testleri: gerçek veritabanı yerine bellekteki depo kullanılır.
import 'package:flutter_test/flutter_test.dart';
import 'package:okibi/services/auth_service.dart';
import 'package:okibi/services/user_store.dart';

void main() {
  late AuthService auth;

  setUp(() {
    auth = AuthService(InMemoryUserStore());
  });

  test('kayıt ve doğru şifreyle giriş (K1)', () async {
    expect(
      await auth.register('test1', 'Test1234', 'Test1234'),
      RegisterResult.success,
    );
    final user = await auth.login('test1', 'Test1234');
    expect(user?.username, 'test1');
    expect(auth.currentUser?.username, 'test1');
  });
  test('yanlış şifreyle giriş null döner (K1)', () async {
    await auth.register('test1', 'Test1234', 'Test1234');
    expect(await auth.login('test1', 'yanlis123'), isNull);
    expect(auth.currentUser, isNull);
  });
  test('başarısız giriş önceki oturumu da temizler', () async {
    await auth.register('test1', 'Test1234', 'Test1234');
    await auth.login('test1', 'Test1234');
    expect(await auth.login('test1', 'yanlis123'), isNull);
    expect(auth.currentUser, isNull);
  });
  test('olmayan kullanıcı null döner', () async {
    expect(await auth.login('yok', 'Test1234'), isNull);
  });
  test('aynı kullanıcı adı reddedilir', () async {
    await auth.register('test1', 'Test1234', 'Test1234');
    expect(
      await auth.register('TEST1', 'Baska1234', 'Baska1234'),
      RegisterResult.usernameTaken,
    );
  });
  test('login büyük/küçük harf ve boşluk duyarsız', () async {
    await auth.register('Test1', 'Test1234', 'Test1234');
    expect(await auth.login(' test1 ', 'Test1234'), isNotNull);
  });
  test('kural hataları RegisterResult olarak döner', () async {
    expect(
      await auth.register('ab', 'Test1234', 'Test1234'),
      RegisterResult.usernameTooShort,
    );
    expect(
      await auth.register('test1', '123', '123'),
      RegisterResult.passwordTooShort,
    );
    expect(
      await auth.register('test1', 'Test1234', 'Test12345'),
      RegisterResult.passwordsDoNotMatch,
    );
  });
  test('logout oturumu siler', () async {
    await auth.register('test1', 'Test1234', 'Test1234');
    await auth.login('test1', 'Test1234');
    auth.logout();
    expect(auth.currentUser, isNull);
  });

  group('oturum hatırlama', () {
    late InMemoryUserStore store;

    setUp(() async {
      store = InMemoryUserStore();
      auth = AuthService(store);
      await auth.register('test1', 'Test1234', 'Test1234');
    });

    test('giriş yapılan oturum yeniden açılışta geri gelir', () async {
      await auth.login('test1', 'Test1234');

      final reopened = AuthService(store); // uygulama kapanıp açıldı
      final user = await reopened.restoreSession();

      expect(user?.username, 'test1');
      expect(reopened.currentUser?.id, user?.id);
    });

    test('çıkış yapılınca oturum geri gelmez', () async {
      await auth.login('test1', 'Test1234');
      await auth.logout();

      expect(await AuthService(store).restoreSession(), isNull);
    });

    test('yanlış şifre oturum açmaz', () async {
      await auth.login('test1', 'yanlis123');

      expect(await AuthService(store).restoreSession(), isNull);
    });
  });
}
