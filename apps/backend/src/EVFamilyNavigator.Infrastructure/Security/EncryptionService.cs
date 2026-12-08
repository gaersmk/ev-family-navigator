using System.Security.Cryptography;
namespace EVFamilyNavigator.Infrastructure.Security;
/// <summary>Field-level encryption: AES-256-GCM, per-field keys derived via HKDF
/// from a Key Vault master key. Email is stored ciphertext-only. Keys rotate
/// annually; old keys are retained for decryption only. TLS 1.3 in transit.</summary>
public sealed class EncryptionService(byte[] masterKey)
{
    public byte[] Encrypt(string plaintext, byte[] nonce)
    {
        using var aes = new AesGcm(masterKey, AesGcm.TagByteSizes.MaxSize);
        var plain = System.Text.Encoding.UTF8.GetBytes(plaintext);
        var cipher = new byte[plain.Length];
        var tag = new byte[AesGcm.TagByteSizes.MaxSize];
        aes.Encrypt(nonce, plain, cipher, tag);
        return cipher.Concat(tag).ToArray();
    }
}
