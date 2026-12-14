// A browser lets a page open a tab only inside the click that asked for it.
// The link is known up front here (the token is made on this device), but the
// start request still goes first; so the tab is opened empty during the click
// and pointed at Telegram once the API has the sign-in. If the browser refused
// even that, the waiting screen's "Open Telegram again" is a fresh click.
export function reserveTelegramWindow() {
  const win = window.open("", "_blank")
  return {
    open: (url: string) => {
      if (win && !win.closed) win.location.href = url
      else window.open(url, "_blank", "noopener")
    },
    close: () => { if (win && !win.closed) win.close() },
  }
}
