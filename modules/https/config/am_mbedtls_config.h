// The changes of the kit to the default configuration of mbedTLS.
// The library and the code that includes its headers must use the same file.

// iOS 6 has no clock_gettime. ms_time.c gives mbedtls_ms_time.
#define MBEDTLS_PLATFORM_MS_TIME_ALT

// Connections on different threads share one random generator, one table of
// keys, and one list of root certificates. The locks make this safe.
#define MBEDTLS_THREADING_C
#define MBEDTLS_THREADING_PTHREAD
