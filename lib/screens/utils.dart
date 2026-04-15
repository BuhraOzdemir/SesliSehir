import 'package:firebase_auth/firebase_auth.dart';

String getFirebaseErrorMessage(FirebaseAuthException e) {
  switch (e.code) {
    case 'invalid-email':
      return 'Geçersiz e-posta adresi.';
    case 'user-disabled':
      return 'Bu kullanıcı devre dışı bırakılmış.';
    case 'user-not-found':
      return 'Kayıtlı kullanıcı bulunamadı.';
    case 'wrong-password':
      return 'Yanlış şifre girdiniz.';
    case 'invalid-credential':
      return 'Geçersiz kimlik bilgileri girdiniz.';
    case 'operation-not-allowed':
      return 'Bu işlem şu anda izin verilmiyor.';
    case 'email-already-in-use':
      return 'Bu e-posta zaten kullanımda.';
    case 'weak-password':
      return 'Şifre çok zayıf.';
    default:
      return 'Bir hata oluştu: ${e.message}';
  }
}
