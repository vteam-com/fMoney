/// Why a file the browser remembers did not reopen.
enum BrowserFileReopenFailure {
  /// The browser remembers no file by that name.
  notRemembered,

  /// The user must allow access again, which the browser only asks right after a click.
  needsPermission,

  /// The user did not allow access.
  denied,

  /// The file no longer exists.
  missing,
}
