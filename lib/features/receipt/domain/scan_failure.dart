sealed class ScanFailure {
  const ScanFailure();
}

class ScanOffline extends ScanFailure {
  const ScanOffline();
}

class ScanTimeout extends ScanFailure {
  const ScanTimeout();
}

class ScanNotAReceipt extends ScanFailure {
  const ScanNotAReceipt();
}

class ScanRateLimited extends ScanFailure {
  const ScanRateLimited();
}

class ScanUnauthorized extends ScanFailure {
  const ScanUnauthorized();
}

class ScanImageTooLarge extends ScanFailure {
  const ScanImageTooLarge();
}

class ScanUnsupportedFormat extends ScanFailure {
  const ScanUnsupportedFormat();
}

class ScanInvalid extends ScanFailure {
  const ScanInvalid();
}

class ScanServer extends ScanFailure {
  const ScanServer();
}
