"""Gemeinsamer HTTPS-Kontext für urllib-Aufrufe.

Im PyInstaller-Frozen-Modus findet ssl sonst ggf. keine Zertifikate
(kein OpenSSL-Default-Pfad unter Windows) -> CERTIFICATE_VERIFY_FAILED.
certifi liefert ein kombiniertes Bundle; ohne certifi bleibt der
System-Default (z.B. Windows-Zertifikatsspeicher in neueren Python).
"""
import ssl
import urllib.request

try:
    import certifi
    SSL_CTX = ssl.create_default_context(cafile=certifi.where())
except Exception:
    SSL_CTX = ssl.create_default_context()


def urlopen(req, timeout=15):
    return urllib.request.urlopen(req, timeout=timeout, context=SSL_CTX)
