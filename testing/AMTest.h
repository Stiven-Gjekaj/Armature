// AMTest: a small test runner that operates on macOS and on iOS 6.
// Each test is a function that AM_TEST makes and registers at load time.

#import <Foundation/Foundation.h>

typedef void (*AMTestFunction)(void);

void AMTestRegister(const char *name, AMTestFunction function);
void AMTestFail(const char *file, int line, NSString *message);
void AMTestSkip(void);

#define AM_TEST(name)                                                         \
    static void name(void);                                                   \
    __attribute__((constructor)) static void name##_register(void) {          \
        AMTestRegister(#name, name);                                          \
    }                                                                         \
    static void name(void)

#define AM_EXPECT(condition)                                                  \
    do {                                                                      \
        if (!(condition)) AMTestFail(__FILE__, __LINE__, @"expected: " #condition); \
    } while (0)

#define AM_EQUAL(actual, expected)                                            \
    do {                                                                      \
        id am_a = (actual), am_e = (expected);                                \
        if (!(am_a == am_e || [am_a isEqual:am_e]))                           \
            AMTestFail(__FILE__, __LINE__, [NSString stringWithFormat:        \
                @"%s is <%@>, expected <%@>", #actual, am_a, am_e]);           \
    } while (0)

#define AM_EQUAL_INT(actual, expected)                                        \
    do {                                                                      \
        long long am_a = (long long)(actual), am_e = (long long)(expected);   \
        if (am_a != am_e)                                                     \
            AMTestFail(__FILE__, __LINE__, [NSString stringWithFormat:        \
                @"%s is %lld, expected %lld", #actual, am_a, am_e]);           \
    } while (0)

// Put this first in a test that uses the network. The test runs only with
// AM_LIVE=1.
#define AM_LIVE_ONLY()                                                        \
    do {                                                                      \
        if (!AMTestIsLive()) {                                                \
            AMTestSkip();                                                     \
            return;                                                           \
        }                                                                     \
    } while (0)

BOOL AMTestIsLive(void);

// Runs the run loop until done is YES or the time is over.
BOOL AMTestWait(BOOL *done, NSTimeInterval seconds);

// Makes a new empty directory for one test and returns its path.
NSString *AMTestTemporaryDirectory(void);
