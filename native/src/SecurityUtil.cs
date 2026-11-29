using System;
using System.Security.Cryptography;
using System.Text;

namespace StudentScreenManagerNative
{
    public static class SecurityUtil
    {
        public static string CreateSalt()
        {
            byte[] bytes = new byte[16];
            using (RNGCryptoServiceProvider provider = new RNGCryptoServiceProvider())
            {
                provider.GetBytes(bytes);
            }

            return Convert.ToBase64String(bytes);
        }

        public static string HashPassword(string password, string salt)
        {
            byte[] passwordBytes = Encoding.UTF8.GetBytes(password + "|" + salt);
            using (SHA256 sha = SHA256.Create())
            {
                byte[] hash = sha.ComputeHash(passwordBytes);
                return Convert.ToBase64String(hash);
            }
        }

        public static bool VerifyPassword(string password, string salt, string hash)
        {
            return string.Equals(HashPassword(password, salt), hash, StringComparison.Ordinal);
        }
    }
}
