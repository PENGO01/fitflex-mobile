// Links sent by SMS can come back damaged. Beem sends texts in the GSM 7-bit
// alphabet, where the byte of "_" shows as "§" on the phone, so a token with
// "_" in it arrives as "...r§KO7g..." and no longer matches (live test,
// 15 Dec 2026). Tokens made from then on use letters and digits only; this
// puts the "_" back in tokens that were sent before.

/// [token] with every "§" (raw, or percent-encoded as %C2%A7 as a browser
/// hands it over) turned back into "_". Anything else is left as it is.
String repairSmsLinkToken(String token) => token
    .replaceAll(RegExp('%C2%A7', caseSensitive: false), '_')
    .replaceAll('§', '_');
