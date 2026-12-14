import { getRandomBytes } from "expo-crypto"

const ALPHABET = "ABCDEFGHIJKLMNOPQRSTUVWXYZabcdefghijklmnopqrstuvwxyz0123456789-_"

/** A random URL-safe string of `length` characters from the platform's secure
 *  generator (expo-crypto). 64 symbols, so each byte maps without bias. */
export function randomToken(length: number): string {
  const bytes = getRandomBytes(length)
  let out = ""
  for (let i = 0; i < length; i++) out += ALPHABET[bytes[i] & 63]
  return out
}
