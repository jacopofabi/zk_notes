import 'dart:convert';
import 'dart:typed_data';
import 'dart:io';

import 'package:cryptography/cryptography.dart';
import 'package:path_provider/path_provider.dart';
import 'package:path/path.dart' as p;

class VaultCrypto {
  static const _fileName = 'zknotes.vault';

  static Future<String> getVaultPath() async {
    final dir = await getApplicationDocumentsDirectory();
    return p.join(dir.path, _fileName);
  }

  /// Crea e salva il vault cifrato
  static Future<Uint8List> encryptAndSaveVault({
    required String plainText,
    required String password,
  }) async {
    final algorithm = AesGcm.with256bits();
    final salt = await randomBytes(16);   // per Argon2id
    final nonce = await randomBytes(12);  // per AES-GCM
    final secretKey = await Argon2id(
      memory: 512 * 1024, 
      parallelism: 2,
      iterations: 4,
      hashLength: 32,
    ).deriveKeyFromPassword(
      password: password,
      nonce: salt,
    );

    final secretBox = await algorithm.encrypt(
      utf8.encode(plainText),
      secretKey: secretKey,
      nonce: nonce,
    );

    final vaultBytes = BytesBuilder()
      ..add(salt)
      ..add(nonce)
      ..add(secretBox.cipherText)
      ..add(secretBox.mac.bytes);

    final path = await getVaultPath();
    await File(path).writeAsBytes(vaultBytes.toBytes());
    return vaultBytes.toBytes();
  }

  /// Carica e decifra il vault
  static Future<String> loadAndDecryptVault({
    required String password,
  }) async {
    final algorithm = AesGcm.with256bits();
    final path = await getVaultPath();
    final data = await File(path).readAsBytes();

    final salt = data.sublist(0, 16);
    final nonce = data.sublist(16, 28);
    final tag = data.sublist(data.length - 16);
    final cipherText = data.sublist(28, data.length - 16);

    final secretKey = await Argon2id(
      memory: 512 * 1024,      // 512 MiB = 524288 KiB
      parallelism: 2,
      iterations: 4,
      hashLength: 32,
    ).deriveKeyFromPassword(   // restituisce una chiave con la lunghezza impostata da hashLength
      password: password,
      nonce: salt,
    );

    final secretBox = SecretBox(
      cipherText,
      nonce: nonce,
      mac: Mac(tag),
    );

    final clearText = await algorithm.decrypt(
      secretBox,
      secretKey: secretKey,
    );

    return utf8.decode(clearText);
  }

  static Future<Uint8List> randomBytes(int length) async {
    final secretKey = await AesGcm.with256bits().newSecretKey();
    final bytes = await secretKey.extractBytes();
    return Uint8List.fromList(bytes.sublist(0, length));
  }
}
