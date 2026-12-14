/** The browser's own dialog: react-native-web has no Alert with buttons. */
export function confirm(title: string, message: string, _yes: string, _no: string): Promise<boolean> {
  return Promise.resolve(window.confirm(message ? `${title}\n\n${message}` : title))
}
